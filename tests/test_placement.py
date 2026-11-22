"""Relative part placement: the pure maths (blender/placement.py), the manifest rules and the hash tier.

Run from the project root:  uv run python -m unittest discover -s tests -v
"""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

import pydantic

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import placement as pl  # noqa: E402
from test_hashes import GOLDEN, hashes, parted, single  # noqa: E402

from assetgarden.manifest import Asset, Part, Placement  # noqa: E402

FRAME = ((-1.0, -0.5, 0.0), (1.0, 0.5, 2.4))   # 2 x 1 x 2.4 m, base on the ground


class Shift(unittest.TestCase):
    def test_on_top_centres_and_rests_on_the_top(self):
        roof = ((0.0, 0.0, 0.0), (3.0, 2.0, 0.6))  # base-centred part that has not been moved yet
        dx, dy, dz = pl.placement_shift(FRAME, roof, "on")
        self.assertEqual((dx, dy, dz), (-1.5, -1.0, 2.4))  # roof centre (1.5, 1.0) -> frame centre (0, 0)
        moved = pl.moved(roof, (dx, dy, dz))
        self.assertAlmostEqual(moved[0][2], 2.4)                       # sits on the top surface
        self.assertAlmostEqual((moved[0][0] + moved[1][0]) / 2, 0.0)   # centred on x
        self.assertAlmostEqual((moved[0][1] + moved[1][1]) / 2, 0.0)   # centred on y

    def test_sink_embeds_the_part(self):
        part = ((-0.5, -0.5, 0.0), (0.5, 0.5, 1.0))
        self.assertAlmostEqual(pl.placement_shift(FRAME, part, "on", sink=0.3)[2], 2.1)

    def test_within_rests_on_the_targets_base(self):
        logs = ((-0.3, -0.3, 0.0), (0.3, 0.3, 0.4))
        ring = ((-0.6, -0.6, 0.1), (0.6, 0.6, 0.35))
        self.assertEqual(pl.placement_shift(ring, logs, "within"), (0.0, 0.0, 0.1))

    def test_align_none_keeps_x_and_y(self):
        part = ((5.0, 6.0, 0.0), (6.0, 7.0, 1.0))
        dx, dy, dz = pl.placement_shift(FRAME, part, "on", align="none")
        self.assertEqual((dx, dy), (0.0, 0.0))
        self.assertEqual(dz, 2.4)

    def test_several_targets_use_their_combined_box(self):
        left = ((-1.5, -0.3, 0.0), (-1.0, 0.3, 2.6))
        right = ((1.0, -0.3, 0.0), (1.5, 0.3, 2.4))
        top = pl.union([left, right])
        self.assertEqual(top, ((-1.5, -0.3, 0.0), (1.5, 0.3, 2.6)))
        lintel = ((-1.4, -0.4, 0.0), (1.4, 0.4, 0.5))
        dx, dy, dz = pl.placement_shift(top, lintel, "on")
        self.assertEqual((dx, dy, dz), (0.0, 0.0, 2.6))  # rests on the higher pillar

    def test_unknown_mode(self):
        with self.assertRaises(ValueError):
            pl.placement_shift(FRAME, FRAME, "beside")


class Gaps(unittest.TestCase):
    def test_touching_and_overlapping_boxes_have_no_gap(self):
        a = ((0, 0, 0), (1, 1, 1))
        self.assertEqual(pl.aabb_gap(a, ((1, 0, 0), (2, 1, 1))), 0.0)          # touching
        self.assertEqual(pl.aabb_gap(a, ((0.5, 0.5, 0.5), (2, 2, 2))), 0.0)    # overlapping
        self.assertEqual(pl.aabb_gap(a, ((0.2, 0.2, 0.2), (0.4, 0.4, 0.4))), 0.0)  # inside

    def test_gap_is_straight_line_distance(self):
        a = ((0, 0, 0), (1, 1, 1))
        self.assertAlmostEqual(pl.aabb_gap(a, ((1, 1, 1.3), (2, 2, 2))), 0.3)
        self.assertAlmostEqual(pl.aabb_gap(a, ((2, 1, 1), (3, 2, 2))), 1.0)
        self.assertAlmostEqual(pl.aabb_gap(a, ((4, 5, 1), (5, 6, 2))), 5.0)    # 3-4-5 in x and y

    def test_floating_part_is_reported(self):
        boxes = {"shaft": ((-0.4, -0.4, 0.0), (0.4, 0.4, 0.9)),
                 "bucket": ((-0.2, -0.2, 1.1), (0.2, 0.2, 1.5))}   # hangs 0.2 m above the shaft
        self.assertEqual(pl.floating_parts(boxes, 0.03), [("shaft", 0.2), ("bucket", 0.2)])
        self.assertEqual(pl.floating_parts(boxes, 0.25), [])

    def test_part_touching_any_neighbour_is_fine(self):
        boxes = {"a": ((0, 0, 0), (1, 1, 1)), "b": ((1, 0, 0), (2, 1, 1)), "c": ((2, 0, 0), (3, 1, 1))}
        self.assertEqual(pl.floating_parts(boxes, 0.01), [])

    def test_single_part_cannot_float(self):
        self.assertEqual(pl.floating_parts({"only": FRAME}, 0.01), [])


def asset_with(*parts: dict) -> Asset:
    return Asset(id="thing", category="prop_large", prompt="x", size_m=3.0, parts=[Part(**p) for p in parts])


def mesh(name: str, **kw) -> dict:
    return dict(name=name, kind="mesh", category="prop_medium", size_m=1.0, prompt=name, **kw)


class Manifest(unittest.TestCase):
    def test_string_or_list_targets_and_defaults(self):
        a = asset_with(mesh("frame"), mesh("roof", place={"on_top_of": "frame", "sink": 0.2}),
                       mesh("bell", place={"within": ["frame", "roof"]}))
        roof, bell = a.parts[1].place, a.parts[2].place
        self.assertEqual((roof.mode, roof.targets, roof.sink, roof.align), ("on", ["frame"], 0.2, "center"))
        self.assertEqual((bell.mode, bell.targets), ("within", ["frame", "roof"]))

    def test_rejected_placements(self):
        bad = {
            "needs a mode": [mesh("a"), mesh("b", place={"sink": 0.1})],
            "only one mode": [mesh("a"), mesh("b", place={"on_top_of": "a", "within": "a"})],
            "no targets": [mesh("a"), mesh("b", place={"on_top_of": []})],
            "unknown target": [mesh("a"), mesh("b", place={"on_top_of": "nope"})],
            "target listed later": [mesh("a", place={"on_top_of": "b"}), mesh("b")],
            "itself": [mesh("a", place={"on_top_of": "a"})],
            "unknown key": [mesh("a"), mesh("b", place={"on_top_of": "a", "beside": 1})],
            "bad align": [mesh("a"), mesh("b", place={"on_top_of": "a", "align": "left"})],
        }
        for why, parts in bad.items():
            with self.subTest(why):
                with self.assertRaises(pydantic.ValidationError):
                    asset_with(*parts)

    def test_foliage_cannot_be_placed_or_targeted(self):
        leaves = dict(name="leaves", kind="foliage", prompt="leaf", cards=10, card_size_m=0.5)
        with self.assertRaises(pydantic.ValidationError):
            asset_with(mesh("trunk"), dict(leaves, place={"on_top_of": "trunk"}))
        with self.assertRaises(pydantic.ValidationError):
            asset_with(leaves, mesh("bird", place={"on_top_of": "leaves"}))

    def test_error_message_names_the_problem(self):
        with self.assertRaisesRegex(pydantic.ValidationError, "listed after it"):
            asset_with(mesh("a", place={"on_top_of": "b"}), mesh("b"))
        with self.assertRaisesRegex(pydantic.ValidationError, "does not exist"):
            asset_with(mesh("a"), mesh("b", place={"on_top_of": "zzz"}))


class YamlText(unittest.TestCase):
    """The unit tests above pass Python dicts. assets.yaml is parsed by YAML, which reads a bare `on:` key as the
    boolean true, so check the real text path too."""

    PARTS = """
id: thing
category: prop_large
prompt: x
size_m: 3
parts:
  - {{ name: frame, kind: mesh, category: prop_medium, size_m: 1, prompt: f }}
  - {{ name: roof, kind: mesh, category: prop_medium, size_m: 1, prompt: r, place: {place} }}
"""

    def load(self, place: str) -> Asset:
        import yaml
        return Asset(**yaml.safe_load(self.PARTS.format(place=place)))

    def test_on_top_of_and_within_load_from_yaml(self):
        p = self.load("{ on_top_of: frame, sink: 0.25 }").parts[1].place
        self.assertEqual((p.mode, p.targets, p.sink), ("on", ["frame"], 0.25))
        p = self.load("{ within: [frame] }").parts[1].place
        self.assertEqual((p.mode, p.targets), ("within", ["frame"]))

    def test_bare_on_gets_a_helpful_error(self):
        with self.assertRaisesRegex(pydantic.ValidationError, "on_top_of"):
            self.load("{ on: frame }")


class Hashes(unittest.TestCase):
    @staticmethod
    def awning_placed(**place) -> Asset:
        """The `parted()` fixture with a placement on its awning."""
        a = parted()
        parts = [p.model_copy(update={"place": Placement(**place)}) if p.name == "awning" else p for p in a.parts]
        return a.model_copy(update={"parts": parts})

    def test_existing_hashes_do_not_move(self):
        # `place` is absent from every existing asset, so nothing may change for them.
        self.assertEqual(hashes(single()), GOLDEN["single"])
        self.assertEqual(hashes(parted()), GOLDEN["parted"])

    def test_placement_reassembles_but_never_remeshes(self):
        base, placed = hashes(parted()), hashes(self.awning_placed(on_top_of="frame"))
        self.assertEqual(placed["mesh"], base["mesh"])
        self.assertEqual(placed["concept"], base["concept"])
        self.assertNotEqual(placed["clean"], base["clean"])

    def test_changing_the_placement_changes_the_clean_hash(self):
        h1 = hashes(self.awning_placed(on_top_of="frame"))["clean"]
        for other in ({"on_top_of": "frame", "sink": 0.2}, {"within": "frame"}, {"on_top_of": "frame", "align": "none"},
                      {"on_top_of": "leaves"}):
            with self.subTest(other=other):
                self.assertNotEqual(h1, hashes(self.awning_placed(**other))["clean"])


class Orientation(unittest.TestCase):
    WIDE = ((-1.0, -0.4, 0.0), (1.0, 0.4, 1.0))     # 2.0 x 0.8: long along x
    DEEP = ((-0.4, -1.0, 0.0), (0.4, 1.0, 1.0))     # 0.8 x 2.0: long along y
    SQUARE = ((-0.5, -0.5, 0.0), (0.5, 0.5, 1.0))

    def test_long_axis(self):
        self.assertEqual(pl.long_axis(self.WIDE), "x")
        self.assertEqual(pl.long_axis(self.DEEP), "y")
        self.assertIsNone(pl.long_axis(self.SQUARE))
        self.assertIsNone(pl.long_axis(((0, 0, 0), (1.2, 1.0, 1))))   # 1.2 : 1 is not clearly elongated

    def test_turn_only_when_the_long_side_is_wrong(self):
        self.assertEqual(pl.orient_turn(self.DEEP, "x"), 90.0)
        self.assertEqual(pl.orient_turn(self.WIDE, "x"), 0.0)
        self.assertEqual(pl.orient_turn(self.WIDE, "y"), 90.0)
        self.assertEqual(pl.orient_turn(self.SQUARE, "x"), 0.0)

    def test_crossed_parts_flags_disagreement_only(self):
        self.assertEqual(pl.crossed_parts({"frame": self.DEEP, "awning": self.WIDE}), {"frame": "y", "awning": "x"})
        self.assertIsNone(pl.crossed_parts({"frame": self.WIDE, "awning": self.WIDE}))
        self.assertIsNone(pl.crossed_parts({"tower": self.SQUARE, "roof": self.SQUARE, "sails": self.WIDE}))
        self.assertIsNone(pl.crossed_parts({}))

    def test_orient_in_manifest_and_hash(self):
        a = parted()
        oriented = a.model_copy(update={"parts": [p.model_copy(update={"orient": "long_x"}) if p.name == "frame" else p
                                                  for p in a.parts]})
        h0, h1 = hashes(a), hashes(oriented)
        self.assertEqual((h1["mesh"], h1["concept"]), (h0["mesh"], h0["concept"]))   # never re-meshes
        self.assertNotEqual(h1["clean"], h0["clean"])                                # but re-assembles
        with self.assertRaises(pydantic.ValidationError):
            Part(**mesh("x", orient="sideways"))


class PartExtras(unittest.TestCase):
    def test_mesh_resolution_passes_to_part_assets_and_never_changes_hashes(self):
        a = parted()
        fast = a.model_copy(update={"parts": [p.model_copy(update={"mesh_resolution": "512"}) if p.name == "frame" else p
                                              for p in a.parts]})
        self.assertEqual(hashes(fast), hashes(a))
        self.assertEqual([w.mesh_resolution for w in fast.part_assets("mesh")], ["512", None])
        with self.assertRaises(pydantic.ValidationError):
            Part(**mesh("x", mesh_resolution="256"))

    def test_part_texture_check(self):
        from types import SimpleNamespace as NS
        from assetgarden.stages.qa import _part_texture_check
        cats = {"prop_small": NS(texture=1024), "prop_medium": NS(texture=2048)}
        project = NS(config=NS(categories=cats))
        a = Asset(id="pit", category="prop_medium", prompt="x", size_m=1.2, parts=[
            Part(**dict(mesh("ring"), category="prop_medium")),
            Part(**dict(mesh("logs"), category="prop_small", size_m=0.7)),      # major part, smaller texture
            Part(**dict(mesh("pin"), category="prop_small", size_m=0.1))])     # small attachment: fine
        (c,) = _part_texture_check(project, a)
        self.assertFalse(c["ok"])
        self.assertIn("logs", c["detail"])
        self.assertNotIn("pin", c["detail"])
        self.assertEqual(_part_texture_check(project, Asset(id="b", category="prop_small", prompt="x", size_m=1)), [])


if __name__ == "__main__":
    unittest.main()
