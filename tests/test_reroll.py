"""`ag reroll ASSET PART`: re-rolls one part and leaves the others alone (assetgarden/reroll.py).

Builds a small fake library on disk (state.json plus the concept / mesh / clean files of a parent and its parts)
so the real invalidate.apply() that `ag run` uses can be checked against it, without Blender or a GPU.

Run from the project root:  uv run python -m unittest discover -s tests -v
"""
from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_hashes import PROJECT as HASH_PROJECT, parted  # noqa: E402

from assetgarden import invalidate, reroll  # noqa: E402
from assetgarden.invalidate import input_hashes, stale_tiers  # noqa: E402
from assetgarden.manifest import Asset  # noqa: E402
from assetgarden.state import State  # noqa: E402

ID = "stall"
PARTS = {"frame": "mesh", "awning": "mesh", "leaves": "foliage"}


def pid(part: str) -> str:
    return f"{ID}__{part}"


class Library(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.root = Path(self._tmp.name)
        self.state = State(self.root)
        self.asset = parted()
        self.project = self.project_for(self.asset)
        self.build_everything()

    def project_for(self, asset: Asset):
        return SimpleNamespace(style=HASH_PROJECT.style, assets=[asset],
                               config=SimpleNamespace(concept={"seeds_per_asset": 4}, data_root=self.root))

    def edit(self, **changes_by_part) -> Asset:
        """The asset with fields of some parts changed, like editing assets.yaml; also swaps it into the project."""
        parts = [p.model_copy(update=changes_by_part.get(p.name, {})) for p in self.asset.parts]
        new = self.asset.model_copy(update={"parts": parts})
        self.project = self.project_for(new)
        return new

    def build_everything(self):
        """Every stage done for the parent and each part, with files on disk."""
        stages = ("concept", "mesh", "clean", "qa", "godot_import")
        for part, kind in PARTS.items():
            d = self.state.asset_dir(pid(part))
            (d / "concept").mkdir()
            (d / "concept" / "seed_0_cut.png").write_bytes(b"png")
            if kind == "mesh":
                (d / "mesh").mkdir()
                (d / "mesh" / "raw.glb").write_bytes(b"raw " + part.encode())
                (d / "clean").mkdir()
                (d / "clean" / f"{pid(part)}.glb").write_bytes(b"clean " + part.encode())
            for s in stages[:3] if kind == "mesh" else stages[:1]:
                self.state.mark(pid(part), s, True)
        for s in stages:
            self.state.mark(ID, s, True)
        data = self.state.get(ID)
        data["inputs"] = input_hashes(self.project, self.asset)
        data["reviewed_build"] = "2026-11-21T10:00:00"
        self.state.write(ID, data)

    def files(self, part: str) -> list[str]:
        d = self.state.asset_dir(pid(part))
        return sorted(p.relative_to(d).as_posix() for p in d.rglob("*") if p.is_file() and p.name != "state.json")

    def plan_and_apply(self, part: str, **kw) -> reroll.Plan:
        plan = reroll.make_plan(self.project, self.state, ID, part, **kw)
        reroll.apply_plan(self.project, self.state, plan)
        return plan


class OnlyThatPartChanges(Library):
    def test_other_parts_are_untouched_and_the_part_is_reset(self):
        before = {p: (self.files(p), json.dumps(self.state.get(pid(p)), sort_keys=True)) for p in ("awning", "leaves")}
        self.plan_and_apply("frame")
        for p in ("awning", "leaves"):
            self.assertEqual((self.files(p), json.dumps(self.state.get(pid(p)), sort_keys=True)), before[p], p)
        self.assertEqual(self.files("frame"), [])                       # concept, raw mesh and clean all gone
        frame = self.state.get(pid("frame"))
        self.assertEqual([k for k in frame if k in ("concept", "mesh", "clean")], [])
        self.assertEqual(frame["seed_base"], 4)                         # next block of seeds
        self.assertEqual(self.state.seed_base(pid("awning")), 0)

    def test_parent_is_reset_so_its_mesh_stage_does_not_skip_the_part(self):
        self.plan_and_apply("awning")
        parent = self.state.get(ID)
        self.assertEqual([k for k in parent if k in ("concept", "mesh", "clean", "qa", "godot_import")], [])
        self.assertIn("reviewed_build", parent)      # review history survives: it will show "rebuilt since approved"
        self.assertIn("inputs", parent)

    def test_foliage_part_has_no_mesh_to_delete(self):
        plan = self.plan_and_apply("leaves")
        self.assertEqual(plan.kind, "foliage")
        self.assertEqual(self.files("leaves"), [])
        self.assertEqual(self.files("frame"), ["clean/stall__frame.glb", "concept/seed_0_cut.png", "mesh/raw.glb"])

    def test_same_seeds_keeps_the_seed_block(self):
        plan = self.plan_and_apply("frame", same_seeds=True)
        self.assertEqual((plan.old_seed_base, plan.new_seed_base), (0, 0))
        self.assertEqual(self.state.seed_base(pid("frame")), 0)

    def test_a_second_reroll_moves_on_again(self):
        self.plan_and_apply("frame")
        self.assertEqual(self.plan_and_apply("frame").new_seed_base, 8)


class PromptEdits(Library):
    """The reason the command exists."""

    def test_without_reroll_a_prompt_edit_wipes_every_part(self):
        new = self.edit(frame={"prompt": "a different frame"})
        self.assertEqual(stale_tiers(self.project, self.state, new), ["concept"])
        invalidate.apply(self.project, self.state, [new], log=lambda *_: None)
        # the limitation: the unrelated awning loses its concept images and raw mesh too, so it would be re-rolled
        self.assertEqual(self.files("awning"), ["clean/stall__awning.glb"])

    def test_reroll_adopts_the_edit_so_run_leaves_the_other_parts_alone(self):
        new = self.edit(frame={"prompt": "a different frame"})
        self.plan_and_apply("frame")
        self.assertEqual(stale_tiers(self.project, self.state, new), [])
        awning_before = self.files("awning")
        invalidate.apply(self.project, self.state, [new], log=lambda *_: None)   # what `ag run` does first
        self.assertEqual(self.files("awning"), awning_before)
        self.assertEqual(self.files("leaves"), ["concept/seed_0_cut.png"])
        self.assertEqual(self.state.seed_base(pid("frame")), 4)                  # and apply() did not reset the seeds


class Safety(Library):
    def test_mesh_tier_edits_are_refused_unless_adopted(self):
        new = self.edit(awning={"tri_budget": 9000})
        with self.assertRaisesRegex(reroll.RerollError, "--adopt-mesh"):
            reroll.make_plan(self.project, self.state, ID, "awning")
        self.assertEqual(stale_tiers(self.project, self.state, new), ["mesh"])   # nothing was changed by refusing
        self.plan_and_apply("awning", adopt_mesh=True)
        self.assertEqual(stale_tiers(self.project, self.state, new), [])

    def test_only_the_concept_tier_is_adopted_by_default(self):
        """A pending placement edit must stay pending: it re-assembles at the next run, it is not hidden."""
        new = self.edit(frame={"prompt": "a different frame", "offset": (0, 0, 0.5)})
        plan = self.plan_and_apply("frame")
        self.assertEqual(plan.adopt, ["concept"])
        self.assertEqual(stale_tiers(self.project, self.state, new), ["clean"])

    def test_refusals(self):
        cases = {
            "unknown asset": (("nope", "frame"), "unknown asset"),
            "unknown part": ((ID, "roof"), "no part 'roof'"),
        }
        for why, ((asset, part), message) in cases.items():
            with self.subTest(why):
                with self.assertRaisesRegex(reroll.RerollError, message):
                    reroll.make_plan(self.project, self.state, asset, part)

    def test_single_mesh_asset_is_refused(self):
        single = Asset(id="barrel", category="prop_small", prompt="x", size_m=1.0)
        project = SimpleNamespace(style=HASH_PROJECT.style, assets=[single],
                                  config=SimpleNamespace(concept={"seeds_per_asset": 4}, data_root=self.root))
        with self.assertRaisesRegex(reroll.RerollError, "not built from parts"):
            reroll.make_plan(project, self.state, "barrel", "x")

    def test_rejected_asset_is_refused(self):
        rejected = self.asset.model_copy(update={"status": "rejected"})
        self.project = self.project_for(rejected)
        with self.assertRaisesRegex(reroll.RerollError, "rejected"):
            reroll.make_plan(self.project, self.state, ID, "frame")

    def test_a_refused_plan_changes_nothing(self):
        before = {p: self.files(p) for p in PARTS}
        with self.assertRaises(reroll.RerollError):
            reroll.make_plan(self.project, self.state, ID, "roof")
        self.assertEqual({p: self.files(p) for p in PARTS}, before)


class Describe(Library):
    def test_dry_run_text_names_the_part_and_what_is_kept(self):
        text = "\n".join(reroll.make_plan(self.project, self.state, ID, "awning").describe())
        self.assertIn("stall__awning", text)
        self.assertIn("keeping: frame, leaves", text)
        self.assertIn("stall__awning/mesh/raw.glb", text)
        self.assertIn("0 -> 4", text.replace("starting at ", ""))


if __name__ == "__main__":
    unittest.main()
