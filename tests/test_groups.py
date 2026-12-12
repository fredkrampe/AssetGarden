"""Asset groups: one manifest file per group in assets/, the group taken from the file name."""
import tempfile
import unittest
from pathlib import Path

from assetgarden import review
from assetgarden.manifest import ROOT, Asset, asset_files, load_assets, load_project, yaml_file_for
from assetgarden.rename import make_plan, swap_quoted


def _entry(i, extra=""):
    return f'  - {{ id: {i}, category: prop_small, size_m: 1, status: pending,{extra} prompt: "a {i}" }}\n'


class GroupFiles(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        (self.root / "assets").mkdir()

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, group, *entries):
        (self.root / "assets" / f"{group}.yaml").write_text("assets:\n" + "".join(entries), "utf-8")

    def test_group_comes_from_file_name_in_name_order(self):
        self.write("street", _entry("lamp"))
        self.write("market", _entry("crate"), _entry("barrel", " tags: [trial],"))
        got = [(e["id"], e["group"]) for e in load_assets(self.root)]
        self.assertEqual(got, [("crate", "market"), ("barrel", "market"), ("lamp", "street")])
        self.assertEqual(Asset(**load_assets(self.root)[1]).tags, ["trial"])

    def test_duplicate_id_across_files_names_both(self):
        self.write("a", _entry("crate"))
        self.write("b", _entry("crate"))
        with self.assertRaisesRegex(ValueError, r"assets/a\.yaml and assets/b\.yaml"):
            load_assets(self.root)

    def test_group_field_is_refused(self):
        self.write("a", '  - { id: crate, group: b, category: prop_small, size_m: 1, prompt: "x" }\n')
        with self.assertRaisesRegex(ValueError, "file name"):
            load_assets(self.root)

    def test_old_single_file_is_refused(self):
        self.write("a", _entry("crate"))
        (self.root / "assets.yaml").write_text("assets: []\n", "utf-8")
        with self.assertRaisesRegex(ValueError, "assets.yaml"):
            asset_files(self.root)

    def test_empty_group_file_is_fine(self):
        (self.root / "assets" / "empty.yaml").write_text("# nothing yet\n", "utf-8")
        self.write("a", _entry("crate"))
        self.assertEqual([e["id"] for e in load_assets(self.root)], ["crate"])

    def test_bad_tag_is_refused(self):
        with self.assertRaises(ValueError):
            Asset(id="x", category="prop_small", prompt="x", size_m=1, tags=["Not OK"])

    def test_yaml_file_for_matches_whole_id_only(self):
        self.write("a", _entry("barrel_rack"))
        self.write("b", _entry("barrel"))
        self.assertEqual(yaml_file_for("barrel", self.root).name, "b.yaml")
        self.assertEqual(yaml_file_for("barrel_rack", self.root).name, "a.yaml")
        self.assertIsNone(yaml_file_for("barr", self.root))

    def test_set_status_edits_the_owning_file_only(self):
        self.write("a", _entry("crate"))
        self.write("b", _entry("lamp"))
        a_before = (self.root / "assets" / "a.yaml").read_text("utf-8")
        self.assertTrue(review.set_status("lamp", "approved", yaml_file_for("lamp", self.root)))
        self.assertIn("status: approved", (self.root / "assets" / "b.yaml").read_text("utf-8"))
        self.assertEqual((self.root / "assets" / "a.yaml").read_text("utf-8"), a_before)


class RealManifest(unittest.TestCase):
    """The project's own assets/ folder."""

    def test_every_asset_has_a_group_and_a_file(self):
        project = load_project()
        for a in project.assets:
            self.assertTrue(a.group, a.id)
            self.assertEqual(yaml_file_for(a.id, ROOT).stem, a.group, a.id)

    def test_trial_pairs_share_a_group(self):
        by_prompt: dict[str, list[Asset]] = {}
        for a in load_project().assets:
            if "trial" in a.tags:
                by_prompt.setdefault(a.prompt, []).append(a)
        if not by_prompt:
            self.skipTest("no trial assets in this world's manifest")
        for pair in by_prompt.values():
            self.assertGreaterEqual(len(pair), 2, [a.id for a in pair])
            self.assertEqual(len({a.group for a in pair}), 1, [a.id for a in pair])

    def test_rename_plan_points_at_the_group_file(self):
        project = load_project()
        if not project.assets:
            self.skipTest("no assets in this world's manifest yet")
        a = project.assets[0]
        plan = make_plan(project, a.id, a.id + "_renamed_test")
        self.assertEqual(plan.yaml_path.stem, a.group)
        self.assertIn(f"assets/{a.group}.yaml", plan.describe()[0])

    def test_rename_plan_updates_code_that_names_the_asset(self):
        project = load_project()
        if "hedge_01" not in {a.id for a in project.assets}:
            self.skipTest("hedge_01 is AssetGarden's; this world has none")
        plan = make_plan(project, "hedge_01", "hedge_hawthorn_01")
        self.assertIn("sections.py", [f.name for f in plan.code_files])  # BOUNDARY_KINDS
        self.assertIn('update "hedge_01" in assetgarden/sections.py', plan.describe())

    def test_swap_quoted_touches_only_the_whole_quoted_id(self):
        text = '("hedge_01", 2.0), \'hedge_01\', "hedge_01_tall", hedge_01, "my_hedge_01"'
        self.assertEqual(swap_quoted(text, "hedge_01", "hedge_x"),
                         '("hedge_x", 2.0), \'hedge_x\', "hedge_01_tall", hedge_01, "my_hedge_01"')


if __name__ == "__main__":
    unittest.main()
