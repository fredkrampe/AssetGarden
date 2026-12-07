"""Bone labelling for auto-rigs (assetgarden/rigging.py), the rig spec, and the rig stage's choice of sample.

The skeletons here are drawn by hand in SkinTokens' frame (z up, about -1..1): a person facing -y (Blender's
front, Godot's +z) and a four-legged animal facing +x. Each joint gets a little cloud of vertices skinned to it
alone, so the "highest skin" test finds the head.

Run from the project root:  uv run python -m unittest tests.test_rigging -v
"""
from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace

import numpy as np
from pydantic import ValidationError

from assetgarden import rigging
from assetgarden.invalidate import input_hashes
from assetgarden.manifest import Asset, RigSpec, Style
from assetgarden.stages.rig import pick

# name: (parent, x, y, z)
PERSON = {
    "pelvis": (None, 0, 0, 0), "spine_01": ("pelvis", 0, 0, 0.15), "spine_02": ("spine_01", 0, 0, 0.3),
    "spine_03": ("spine_02", 0, 0, 0.45), "neck_01": ("spine_03", 0, 0, 0.6), "Head": ("neck_01", 0, 0, 0.75),
    "clavicle_l": ("spine_03", 0.08, 0, 0.55), "upperarm_l": ("clavicle_l", 0.18, 0, 0.5),
    "lowerarm_l": ("upperarm_l", 0.3, 0, 0.3), "hand_l": ("lowerarm_l", 0.38, 0, 0.12),
    "clavicle_r": ("spine_03", -0.08, 0, 0.55), "upperarm_r": ("clavicle_r", -0.18, 0, 0.5),
    "lowerarm_r": ("upperarm_r", -0.3, 0, 0.3), "hand_r": ("lowerarm_r", -0.38, 0, 0.12),
    "thigh_l": ("pelvis", 0.1, 0, -0.05), "calf_l": ("thigh_l", 0.1, 0, -0.5), "foot_l": ("calf_l", 0.1, 0, -0.92),
    "ball_l": ("foot_l", 0.1, -0.1, -0.97),
    "thigh_r": ("pelvis", -0.1, 0, -0.05), "calf_r": ("thigh_r", -0.1, 0, -0.5), "foot_r": ("calf_r", -0.1, 0, -0.92),
    "ball_r": ("foot_r", -0.1, -0.1, -0.97),
}

SHEEP = {
    "hips": (None, -0.4, 0, 0.3), "spine": ("hips", 0, 0, 0.32), "chest": ("spine", 0.4, 0, 0.32),
    "neck_1": ("chest", 0.6, 0, 0.45), "neck_2": ("neck_1", 0.75, 0, 0.5), "head": ("neck_2", 0.9, 0, 0.45),
    "nose": ("head", 1.0, 0, 0.4), "tail": ("hips", -0.6, 0, 0.3),
    "leg_fl_upper": ("chest", 0.4, 0.12, 0.25), "leg_fl_lower": ("leg_fl_upper", 0.4, 0.12, 0.0),
    "hoof_fl": ("leg_fl_lower", 0.4, 0.12, -0.25),
    "leg_fr_upper": ("chest", 0.4, -0.12, 0.25), "leg_fr_lower": ("leg_fr_upper", 0.4, -0.12, 0.0),
    "hoof_fr": ("leg_fr_lower", 0.4, -0.12, -0.25),
    "leg_hl_upper": ("hips", -0.4, 0.12, 0.25), "leg_hl_lower": ("leg_hl_upper", -0.4, 0.12, 0.0),
    "hoof_hl": ("leg_hl_lower", -0.4, 0.12, -0.25),
    "leg_hr_upper": ("hips", -0.4, -0.12, 0.25), "leg_hr_lower": ("leg_hr_upper", -0.4, -0.12, 0.0),
    "hoof_hr": ("leg_hr_lower", -0.4, -0.12, -0.25),
}


def build(spec: dict, flip_y: bool = False, drop: tuple[str, ...] = (), lift: dict[str, float] | None = None):
    """(rig dict like the worker's npz, joint names in index order)."""
    order = [n for n in spec if n not in drop]
    idx = {n: i for i, n in enumerate(order)}
    joints, parents = [], []
    for n in order:
        p, x, y, z = spec[n]
        joints.append([x, -y if flip_y else y, z + (lift or {}).get(n, 0.0)])
        parents.append(-1 if p is None else idx[p])
    joints = np.array(joints, float)
    rng = np.random.default_rng(0)
    per = 25
    vertices = np.concatenate([j + rng.normal(0, 0.005, (per, 3)) for j in joints])
    skin = np.zeros((len(vertices), len(joints)))
    for i in range(len(joints)):
        skin[i * per:(i + 1) * per, i] = 1.0
    return {"vertices": vertices, "faces": np.zeros((0, 3), int), "joints": joints,
            "parents": np.array(parents), "skin": skin}, order


class Humanoid(unittest.TestCase):
    def test_names_every_bone(self):
        rig, order = build(PERSON)
        names, problems = rigging.label_humanoid(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(problems, [])
        self.assertEqual({order[j]: n for j, n in names.items()}, {n: n for n in PERSON})

    def test_hip_joints_and_fingers(self):
        # SkinTokens often adds a joint between the pelvis and each thigh, and two fingers per hand
        spec = dict(PERSON)
        for s, x in (("l", 1), ("r", -1)):
            spec[f"hip_{s}"] = ("pelvis", 0.06 * x, 0, -0.02)
            spec[f"thigh_{s}"] = (f"hip_{s}",) + PERSON[f"thigh_{s}"][1:]
            for f, dz in (("a", 0.0), ("b", -0.03)):
                spec[f"finger_{f}1_{s}"] = (f"hand_{s}", 0.4 * x, -0.02, 0.08 + dz)
                spec[f"finger_{f}2_{s}"] = (f"finger_{f}1_{s}", 0.41 * x, -0.03, 0.05 + dz)
        rig, order = build(spec)
        names, problems = rigging.label_humanoid(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(problems, [])
        self.assertEqual({order[j]: n for j, n in names.items()}, {n: n for n in PERSON})

    def test_facing_the_other_way_swaps_left_and_right(self):
        rig, order = build(PERSON, flip_y=True)  # toes point +y: the character's left is now -x
        names, problems = rigging.label_humanoid(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(problems, [])
        swap = {"_l": "_r", "_r": "_l"}
        self.assertEqual({order[j]: n for j, n in names.items()},
                         {n: n[:-2] + swap[n[-2:]] if n[-2:] in swap else n for n in PERSON})

    def test_a_leg_off_the_ground_is_a_problem(self):
        lifted = {n: 0.4 for n in ("thigh_r", "calf_r", "foot_r", "ball_r")}
        rig, _ = build(PERSON, lift=lifted)
        _, problems = rigging.label_humanoid(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertTrue(any("above the ground" in p for p in problems), problems)

    def test_a_missing_arm_is_a_problem(self):
        rig, _ = build(PERSON, drop=("clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"))
        _, problems = rigging.label_humanoid(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertIn("did not find two arms", problems)

    def test_retarget_map_lists_both_library_spellings(self):
        self.assertEqual(rigging.retarget_map({0: "pelvis", 3: "hand_l", 9: "something"}),
                         {"pelvis": ["pelvis", "DEF-hips"], "hand_l": ["hand_l", "DEF-hand.L"]})


class Quadruped(unittest.TestCase):
    def test_roles(self):
        rig, order = build(SHEEP)
        roles, problems = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(problems, [])
        i = {n: k for k, n in enumerate(order)}
        self.assertEqual(roles["forward"], [1.0, 0.0, 0.0])
        self.assertEqual(roles["left"], [0.0, 1.0, 0.0])  # facing +x with z up, left is +y
        self.assertEqual(roles["head"], i["head"])
        self.assertEqual(roles["neck"], [i["neck_1"], i["neck_2"]])
        self.assertEqual(roles["hips"], i["hips"])
        self.assertEqual(roles["tail"], i["tail"])
        # diagonal pairs step together: front-left with hind-right, front-right with hind-left
        want = {(i["leg_fl_upper"], i["leg_fl_lower"], 0.0, 1), (i["leg_fr_upper"], i["leg_fr_lower"], 0.5, 1),
                (i["leg_hl_upper"], i["leg_hl_lower"], 0.5, -1), (i["leg_hr_upper"], i["leg_hr_lower"], 0.0, -1)}
        self.assertEqual({tuple(leg) for leg in roles["legs"]}, want)
        self.assertEqual(roles["names"][i["leg_hr_lower"]], "leg_hr_lower")

    def test_facing_minus_x(self):
        mirrored = {n: (p, -x, -y, z) for n, (p, x, y, z) in SHEEP.items()}  # turned round: left stays left
        rig, order = build(mirrored)
        roles, problems = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(problems, [])
        self.assertEqual(roles["forward"], [-1.0, 0.0, 0.0])
        self.assertEqual(roles["names"][order.index("leg_fl_upper")], "leg_fl_upper")

    def test_graze_dip(self):
        # the head held level or up (a cow) dips far; one already low (sheep_01 is modelled grazing) lifts instead
        rig, order = build(SHEEP)
        roles, _ = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertAlmostEqual(roles["graze_dip"], 45.0 - 7.125, places=2)  # neck_1 to nose points 7 degrees down
        low = dict(SHEEP, nose=("head", 1.0, 0, 0.0))
        rig, _ = build(low)
        roles, _ = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(roles["graze_dip"], -rigging.GRAZE_DIP_DEG)
        high = dict(SHEEP, nose=("head", 1.0, 0, 0.9))
        rig, _ = build(high)
        roles, _ = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(roles["graze_dip"], rigging.GRAZE_DIP_MAX)

    def test_hips_off_the_neck_are_not_a_leg(self):
        # fox_01: the rig's root is at the shoulders, the hips hang off it with the tail and both hind legs below,
        # and the hind legs start close in (not sideways enough to tell): the hips must not be taken as a leg
        fox = dict(SHEEP)
        fox["chest"] = (None, 0.4, 0, 0.32)
        fox["spine"] = ("chest", 0, 0, 0.32)
        fox["hips"] = ("spine", -0.4, 0, 0.3)
        for s, y in (("l", 0.01), ("r", -0.01)):
            fox[f"leg_h{s}_upper"] = ("hips", -0.4, y, 0.25)
            fox[f"leg_h{s}_lower"] = (f"leg_h{s}_upper", -0.4, y, 0.0)
            fox[f"hoof_h{s}"] = (f"leg_h{s}_lower", -0.4, y, -0.25)
        rig, order = build(fox)
        roles, problems = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(problems, [])
        i = {n: k for k, n in enumerate(order)}
        uppers = {leg[0] for leg in roles["legs"]}
        self.assertEqual(uppers, {i[f"leg_{e}_upper"] for e in ("fl", "fr", "hl", "hr")})

    def test_upright_neck_behind_the_shoulders(self):
        # deer_01: the neck rises from a joint just behind the front legs, so no neck joint is ahead of them; the
        # neck is still the spine between the joint the front legs hang from and the head, so the graze bends it
        deer = {n: v for n, v in SHEEP.items() if n not in ("neck_1", "neck_2", "head", "nose")}
        deer["neck"] = ("chest", 0.36, 0, 0.4)
        deer["head"] = ("neck", 0.6, 0, 0.8)
        deer["nose"] = ("head", 0.8, 0, 0.75)
        rig, order = build(deer)
        roles, problems = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual(problems, [])
        self.assertEqual(roles["head"], order.index("head"))
        self.assertEqual(roles["neck"], [order.index("neck")])
        # and a head joint sitting on the front legs' joint (cow_01) still has no neck
        cow = {n: v for n, v in SHEEP.items() if n not in ("neck_1", "neck_2", "head", "nose")}
        cow["head"] = ("chest", 0.7, 0, 0.45)
        cow["nose"] = ("head", 1.0, 0, 0.4)
        rig, order = build(cow)
        roles, _ = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual((roles["neck"], roles["head"]), ([], order.index("head")))

    def test_three_legs_is_a_problem(self):
        rig, _ = build(SHEEP, drop=("leg_fr_upper", "leg_fr_lower", "hoof_fr"))
        roles, problems = rigging.label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        self.assertEqual((roles, problems), ({}, ["found 3 legs reaching the ground, not 4"]))


class Pick(unittest.TestCase):
    def test_keeps_the_first_good_sample(self):
        with tempfile.TemporaryDirectory() as d:
            bad, _ = build(SHEEP, drop=("leg_fr_upper", "leg_fr_lower", "hoof_fr"))
            good, _ = build(SHEEP)
            files = [Path(d) / f"s{k}.npz" for k in range(4)]
            np.savez(files[1], **bad)
            np.savez(files[2], **good)
            np.savez(files[3], **good)
            k, labels, problems = pick("quadruped", files)
            self.assertEqual(k, 2)
            self.assertEqual(problems[0], ["SkinTokens wrote no rig"])
            self.assertEqual(len(problems), 3)  # stops at the first good one
            self.assertIn("legs", labels)

    def test_none_good(self):
        with tempfile.TemporaryDirectory() as d:
            k, labels, problems = pick("humanoid", [Path(d) / "missing.npz"])
            self.assertEqual((k, labels), (None, {}))


class Spec(unittest.TestCase):
    def test_defaults_and_limits(self):
        self.assertEqual(RigSpec(kind="humanoid").samples, 4)
        with self.assertRaises(ValidationError):
            RigSpec(kind="bird")
        with self.assertRaises(ValidationError):
            RigSpec(kind="quadruped", samples=0)
        with self.assertRaises(ValidationError):
            RigSpec(kind="quadruped", sample=3)  # a misspelt field is an error, not ignored

    def test_rig_hash_only_for_rigged_assets(self):
        style = Style(name="t", prompt_prefix="P", prompt_suffix="S", negative_prompt="N", magic={}, materials=[])
        project = SimpleNamespace(style=style)
        plain = Asset(id="man", category="prop_medium", prompt="a man", size_m=1.8)
        rigged = Asset(id="man", category="prop_medium", prompt="a man", size_m=1.8, rig={"kind": "humanoid"})
        more = Asset(id="man", category="prop_medium", prompt="a man", size_m=1.8,
                     rig={"kind": "humanoid", "samples": 8})
        h0, h1, h2 = (input_hashes(project, a) for a in (plain, rigged, more))
        self.assertNotIn("rig", h0)
        self.assertEqual({k: v for k, v in h1.items() if k != "rig"}, h0)  # adding a rig keeps the other tiers
        self.assertNotEqual(h1["rig"], h2["rig"])


if __name__ == "__main__":
    unittest.main()
