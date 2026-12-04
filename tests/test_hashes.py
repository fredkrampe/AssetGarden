"""Guards the per-tier input hashes (assetgarden/invalidate.py).

Mesh output is not repeatable: a hash that changes by accident marks approved assets stale and re-meshes
them into something that looks different. So these tests pin the hash *formulas*:

  * GOLDEN: exact hash values for fixed example assets. If one of these fails you changed a formula; every
    existing asset in the library would go stale. Only update GOLDEN together with a migration that adopts
    the new hashes (see state.json "inputs"), never to make a red test green.
  * placement and wording fields (rotate, offset, scale, prompt, ...) must not reach the mesh hash;
  * a field added to Part in the future must not reach the mesh hash by default (allow-list).

Run from the project root:  uv run python -m unittest discover -s tests -v
"""
from __future__ import annotations

import unittest
from types import SimpleNamespace

from assetgarden.invalidate import input_hashes
from assetgarden.manifest import Asset, Part, Style

STYLE = Style(name="test", prompt_prefix="PRE", prompt_suffix="SUF", negative_prompt="NEG", magic={}, materials=[])
PROJECT = SimpleNamespace(style=STYLE)  # input_hashes only reads .style


def single() -> Asset:
    return Asset(id="barrel", category="prop_small", prompt="oak barrel", size_m=0.9)


def parted(**over) -> Asset:
    """A frame + awning + leaf cards, with every placement field set."""
    frame = dict(name="frame", kind="mesh", category="prop_large", size_m=2.4, tri_budget=18000,
                 prompt="a frame", rotate=(0, 0, 90), offset=(0, 0, 0.1), scale=(1, 0.75, 1))
    awning = dict(name="awning", kind="mesh", category="prop_medium", size_m=2.4, tri_budget=12000,
                  prompt="an awning", offset=(0, 0, 2.4))
    leaves = dict(name="leaves", kind="foliage", prompt="leaf", cards=80, card_size_m=0.6, lobe_units="m",
                  lobes=[(0, 0, 1, 1, 1, 1, 1)], rng_seed=3)
    for k, v in over.items():
        part, field = k.split("__")
        {"frame": frame, "awning": awning, "leaves": leaves}[part][field] = v
    return Asset(id="stall", category="prop_large", prompt="a stall", size_m=2.6,
                 parts=[Part(**frame), Part(**awning), Part(**leaves)])


def hashes(a: Asset) -> dict[str, str]:
    return input_hashes(PROJECT, a)


# Computed with the deny-list implementation, before it became an allow-list, so the refactor is checked
# against what the library was actually built with.
GOLDEN = {
    "single": {"concept": "3e38125a2988", "mesh": "c065c3c026a8", "clean": "a2110c6b3b53"},
    "parted": {"concept": "80b1a0aeae39", "mesh": "d1d437e42781", "clean": "85c1eaf5b6d0"},
}


class Golden(unittest.TestCase):
    def test_single_mesh_asset(self):
        self.assertEqual(hashes(single()), GOLDEN["single"])

    def test_multi_part_asset(self):
        self.assertEqual(hashes(parted()), GOLDEN["parted"])


class MeshHashIgnores(unittest.TestCase):
    """Things that only change how parts are assembled or described must not re-mesh."""

    def test_placement_and_wording(self):
        base = hashes(parted())["mesh"]
        for change in ({"frame__rotate": (0, 0, 0)}, {"frame__offset": (1, 1, 1)}, {"frame__scale": (1, 1, 1)},
                       {"frame__prompt": "another frame"}, {"awning__offset": (0, 0, 0)},
                       {"leaves__lobe_units": "height"}):
            with self.subTest(change=change):
                self.assertEqual(hashes(parted(**change))["mesh"], base)

    def test_placement_reassembles(self):
        """...but placement does invalidate the clean tier (re-assemble)."""
        base = hashes(parted())["clean"]
        for change in ({"frame__rotate": (0, 0, 0)}, {"frame__offset": (1, 1, 1)}, {"frame__scale": (1, 1, 1)}):
            with self.subTest(change=change):
                self.assertNotEqual(hashes(parted(**change))["clean"], base)

    def test_collide_reassembles_only(self):
        """A part with `collide: false` re-assembles (its hull leaves the asset's) but never re-meshes."""
        base, new = hashes(parted()), hashes(parted(awning__collide=False))
        self.assertEqual(new["mesh"], base["mesh"])
        self.assertNotEqual(new["clean"], base["clean"])

    def test_wording_only_changes_concept(self):
        base = hashes(parted())
        new = hashes(parted(frame__prompt="another frame"))
        self.assertNotEqual(new["concept"], base["concept"])
        self.assertEqual((new["mesh"], new["clean"]), (base["mesh"], base["clean"]))


class MeshHashTracks(unittest.TestCase):
    """Things that change the mesh itself must re-mesh."""

    def test_mesh_inputs(self):
        base = hashes(parted())["mesh"]
        for change in ({"frame__size_m": 2.0}, {"frame__category": "prop_medium"}, {"frame__tri_budget": 9000},
                       {"awning__tri_budget": 6000}, {"frame__name": "posts"}):
            with self.subTest(change=change):
                self.assertNotEqual(hashes(parted(**change))["mesh"], base)

    def test_asset_category(self):
        a = parted()
        b = a.model_copy(update={"category": "prop_medium"})
        self.assertNotEqual(hashes(a)["mesh"], hashes(b)["mesh"])


class FuturePart(Part):
    """Stands in for a field somebody adds to Part later without thinking about the hash."""
    future_option: int = 0


class UnknownFieldsAreIgnored(unittest.TestCase):
    def build(self, value: int) -> Asset:
        a = parted()
        parts = [FuturePart(**p.model_dump(), future_option=value) if p.kind == "mesh" else p for p in a.parts]
        return a.model_copy(update={"parts": parts})

    def test_new_part_field_does_not_remesh_or_reassemble(self):
        # Neither mesh nor clean may react to a field the hashing code has never heard of.
        self.assertEqual(hashes(self.build(0)), hashes(self.build(7)))

    def test_new_part_field_does_not_move_existing_hashes(self):
        # ...and adding one must leave every existing asset's hashes exactly where they were.
        self.assertEqual(hashes(self.build(0)), hashes(parted()))


if __name__ == "__main__":
    unittest.main()
