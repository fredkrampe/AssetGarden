"""Reading an auto-rig (SkinTokens, workers/skintokens/run.py): which bone is which, and whether the rig is good.

SkinTokens predicts a skeleton without bone names, in its own frame (the asset's bounding box centred, its longest
side from -1 to 1, Blender axes: z up). These functions find the parts from the skeleton's shape:

- humanoid: the two toes are the lowest leaf joints, the two hands the outermost of the other leaves, the head the
  joint whose skin sits highest; the spine is the path from the root to the head. Limbs are named from the body
  out: a leg is the last four joints of its chain (thigh, calf, foot, ball; three when the last bone points down,
  not forward: no toe), an arm ends at
  the joint where the fingers branch. Bones get the names of the
  animation library's rig (HUMANOID: Quaternius' Unreal-style names), so its animations can be retargeted.
- quadruped: the four legs are the leaf joints at the ground that make the best rectangle (front pair and hind
  pair, a left and a right in each); the front is the end with the longer overhang beyond its legs (the neck and
  head); the neck runs from the front legs to the head (an upright neck rising from behind the front legs, as
  deer_01's, is the spine between the joint the front legs hang from and the head; it may be empty: then the head's
  joint sits at the neck's base, as cow_01's, and the head and neck dip from there; the joint behind it carries the
  front legs). A graze
  (graze_dip, degrees, + down) dips a head held up far enough to point it GRAZE_HEAD_DOWN below level, from the
  neck's base to the head's end, between GRAZE_DIP_DEG and GRAZE_DIP_MAX (cow_01); an animal modelled grazing,
  head down already (sheep_01), lifts it GRAZE_DIP_DEG instead and lowers it again.

Each returns the labels and a list of problems; a rig with none is good. Sampling is random, so the rig stage
asks for a few rigs and keeps the first good one (assetgarden/stages/rig.py).
"""
from __future__ import annotations

from itertools import combinations

import numpy as np

GROUND = 0.15  # a foot or hoof joint this near the lowest point of the mesh (SkinTokens units) is on the ground
SIDEWAYS = 0.06  # a joint this far off the middle line is on one side
GRAZE_DIP_DEG = 20.0  # the least a graze dips the head, in all (spread over the neck)
GRAZE_DIP_MAX = 90.0  # an upright neck (deer_01) starts ~40 degrees above level at its base and needs ~85
GRAZE_HEAD_DOWN = 45.0  # degrees below level the head points at the bottom of a graze

# Library bone names (Quaternius Universal Animation Library 2, Unreal style) and the same bone in the first
# library (Rigify style). Retargeting takes whichever the source rig has.
HUMANOID = {
    "pelvis": "DEF-hips", "spine_01": "DEF-spine.001", "spine_02": "DEF-spine.002", "spine_03": "DEF-spine.003",
    "neck_01": "DEF-neck", "Head": "DEF-head",
    "clavicle_l": "DEF-shoulder.L", "upperarm_l": "DEF-upper_arm.L", "lowerarm_l": "DEF-forearm.L", "hand_l": "DEF-hand.L",
    "clavicle_r": "DEF-shoulder.R", "upperarm_r": "DEF-upper_arm.R", "lowerarm_r": "DEF-forearm.R", "hand_r": "DEF-hand.R",
    "thigh_l": "DEF-thigh.L", "calf_l": "DEF-shin.L", "foot_l": "DEF-foot.L", "ball_l": "DEF-toe.L",
    "thigh_r": "DEF-thigh.R", "calf_r": "DEF-shin.R", "foot_r": "DEF-foot.R", "ball_r": "DEF-toe.R",
}
HUMANOID_NEEDED = ("pelvis", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r",
                   "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r")


def retarget_map(names: dict[int, str]) -> dict[str, list[str]]:
    """Target bone -> the source bone names to look for (both libraries' spellings)."""
    return {n: [n, HUMANOID[n]] for n in names.values() if n in HUMANOID}


def _children(parents) -> dict[int, list[int]]:
    out = {i: [] for i in range(len(parents))}
    for i, p in enumerate(parents):
        if p >= 0:
            out[int(p)].append(i)
    return out


def _path_up(j: int, parents) -> list[int]:
    """j, its parent, ... up to the root."""
    out = [j]
    while parents[out[-1]] >= 0:
        out.append(int(parents[out[-1]]))
    return out


def _skin_height(skin, vertices, j: int) -> float | None:
    """Mean height of the vertices this joint moves most (None if it moves few)."""
    m = skin[:, j] > 0.3
    return float(vertices[m, 2].mean()) if m.sum() >= 20 else None


def label_humanoid(joints, parents, skin, vertices) -> tuple[dict[int, str], list[str]]:
    joints, parents = np.asarray(joints), np.asarray(parents)
    kids = _children(parents)
    leaves = [j for j in kids if not kids[j]]
    zmin = float(vertices[:, 2].min())
    problems: list[str] = []
    names: dict[int, str] = {}

    heights = {j: h for j in range(len(joints)) if (h := _skin_height(skin, vertices, j)) is not None}
    if not heights:
        return {}, ["no bone moves enough of the mesh"]
    head = max(heights, key=heights.get)

    toes = sorted((j for j in leaves if j != head), key=lambda j: joints[j][2])[:2]
    if len(toes) < 2:
        return {}, ["fewer than two legs"]
    for t in toes:
        if joints[t][2] - zmin > GROUND:
            problems.append(f"a leg ends {joints[t][2] - zmin:.2f} above the ground")
    if np.sign(joints[toes[0]][0]) == np.sign(joints[toes[1]][0]):
        problems.append("both legs are on one side")

    # which way it faces: toes point forward from the ankles
    fwd = []
    legs = {}
    for t in toes:
        # the leg from the pelvis down: [hip joint,] thigh, calf, foot[, ball]; the last four when it has a toe
        chain = list(reversed(_path_up(t, parents)))[1:]
        if len(chain) < 3:
            problems.append("a leg has too few bones")
            continue
        last = joints[chain[-1]] - joints[chain[-2]]
        has_toe = len(chain) >= 4 and abs(last[2]) < np.hypot(last[0], last[1])  # a toe points forward, not down
        thigh, calf, foot, ball = chain[-4:] if has_toe else (*chain[-3:], None)
        if not (joints[thigh][2] > joints[calf][2] > joints[foot][2]):
            problems.append("a leg's joints are not one above the other")
        legs[t] = (thigh, calf, foot, ball)
        tip = joints[ball] if ball is not None else joints[foot]
        fwd.append(tip[1] - joints[calf][1])
    facing_minus_y = (np.mean(fwd) if fwd else -1.0) <= 0  # Godot assets face +z, which is Blender's -y
    left_sign = 1.0 if facing_minus_y else -1.0  # facing -y, the character's left is +x

    def side(j) -> str:
        return "l" if np.sign(joints[j][0]) == left_sign else "r"

    for t, (thigh, calf, foot, ball) in legs.items():
        s = side(t)
        names.update({thigh: f"thigh_{s}", calf: f"calf_{s}", foot: f"foot_{s}"})
        if ball is not None:
            names[ball] = f"ball_{s}"

    spine = list(reversed(_path_up(head, parents)))  # root ... head
    names[spine[0]] = "pelvis"
    names[head] = "Head"
    mids = spine[1:-1]
    neck = mids[-1] if len(mids) >= 4 else None
    rest = mids[:-1] if neck is not None else mids
    if neck is not None:
        names[neck] = "neck_01"
    picks = [rest[0], rest[len(rest) // 2], rest[-1]] if len(rest) >= 3 else rest
    for j, n in zip(dict.fromkeys(picks), ("spine_01", "spine_02", "spine_03")):
        names[j] = n

    hip_z = float(np.mean([joints[legs[t][0]][2] for t in legs])) if legs else zmin
    leg_bones = {b for v in legs.values() for b in v if b is not None}
    arms = [j for j in leaves if j not in toes and j != head and j not in leg_bones
            and hip_z - 0.2 < joints[j][2] < joints[head][2]]
    hands = []
    for s in (1.0, -1.0):
        cand = [j for j in arms if np.sign(joints[j][0]) == s and abs(joints[j][0]) > SIDEWAYS]
        if cand:
            hands.append(max(cand, key=lambda j: abs(joints[j][0])))
    if len(hands) < 2:
        problems.append("did not find two arms")
    on_spine = set(spine)
    for h in hands:
        s = side(h)
        # the arm from the spine out: [clavicle,] upper arm, lower arm, hand; the hand is where the fingers
        # branch, if they do (otherwise the leaf itself)
        chain = [j for j in reversed(_path_up(h, parents)) if j not in on_spine]
        wrist = next((k for k, j in enumerate(chain) if len(kids[j]) >= 2), len(chain) - 1)
        arm = chain[:wrist + 1]
        if len(arm) < 3:
            problems.append("an arm has too few bones")
            continue
        names[arm[-1]], names[arm[-2]], names[arm[-3]] = f"hand_{s}", f"lowerarm_{s}", f"upperarm_{s}"
        if len(arm) > 3:
            names[arm[-4]] = f"clavicle_{s}"

    missing = [n for n in HUMANOID_NEEDED if n not in names.values()]
    if missing and not problems:
        problems.append("missing " + ", ".join(missing))
    if len(set(names.values())) != len(names):
        problems.append("one name given to two bones")
    return names, problems


def label_quadruped(joints, parents, skin, vertices) -> tuple[dict, list[str]]:
    """Roles for blender/rig_asset.py's walk and graze: {"legs": [[upper, lower, phase, knee], ...], "neck": [...],
    "head": j, "hips": j, "tail": j or None, "forward": [x, y, z], "left": [x, y, z], "names": {j: name}}."""
    joints, parents = np.asarray(joints), np.asarray(parents)
    kids = _children(parents)
    leaves = [j for j in kids if not kids[j]]
    zmin = float(vertices[:, 2].min())
    ext = vertices.max(0) - vertices.min(0)
    ax = 0 if ext[0] >= ext[1] else 1  # the body runs along x or y
    lat = 1 - ax
    low = [j for j in leaves if joints[j][2] - zmin <= GROUND and len(_path_up(j, parents)) >= 3]
    if len(low) < 4:
        return {}, [f"found {len(low)} legs reaching the ground, not 4"]
    best, best_score = None, None
    for four in combinations(low, 4):
        four = sorted(four, key=lambda j: joints[j][ax])
        a, b = four[:2], four[2:]
        if np.sign(joints[a[0]][lat]) == np.sign(joints[a[1]][lat]) or np.sign(joints[b[0]][lat]) == np.sign(joints[b[1]][lat]):
            continue
        score = (abs(joints[a[0]][ax] - joints[a[1]][ax]) + abs(joints[b[0]][ax] - joints[b[1]][ax])
                 - abs(np.mean([joints[j][ax] for j in b]) - np.mean([joints[j][ax] for j in a])))
        if best_score is None or score < best_score:
            best, best_score = (a, b), score
    if best is None:
        return {}, ["no front and hind pair of legs, one each side"]
    end_lo, end_hi = float(vertices[:, ax].min()), float(vertices[:, ax].max())
    pair_lo = float(np.mean([joints[j][ax] for j in best[0]]))
    pair_hi = float(np.mean([joints[j][ax] for j in best[1]]))
    front_hi = (end_hi - pair_hi) >= (pair_lo - end_lo)  # the neck and head overhang more than the rump
    front, hind = (best[1], best[0]) if front_hi else (best[0], best[1])
    f = np.zeros(3)
    f[ax] = 1.0 if front_hi else -1.0
    left = np.cross([0.0, 0.0, 1.0], f)
    problems: list[str] = []

    legs_set = set(front) | set(hind)
    rest_leaves = [j for j in leaves if j not in legs_set]
    ahead = [j for j in rest_leaves if (joints[j][ax] - (pair_hi if front_hi else pair_lo)) * f[ax] > 0]
    if not ahead:
        return {}, ["no head beyond the front legs"]
    tip = max(ahead, key=lambda j: joints[j][ax] * f[ax])
    shoulder = float(np.mean([joints[j][ax] for j in front]))
    path = list(reversed(_path_up(tip, parents)))
    beyond = [j for j in path[:-1] if (joints[j][ax] - shoulder) * f[ax] > 0]
    head = beyond[-1] if beyond else int(parents[tip])
    neck = beyond[:-1] if len(beyond) > 1 else []
    if not neck:
        # An upright neck (deer_01) rises from a joint level with or behind the front legs, so none of it is "ahead":
        # take the spine joints after the one the front legs hang from, up to the head. A cow's head joint sits on
        # that branch joint, so it still gets none.
        legs_up = set().union(*(set(_path_up(leaf, parents)) for leaf in front))
        branch = max((k for k, j in enumerate(path) if j in legs_up), default=-1)
        neck = [j for j in path[branch + 1:path.index(head)]] if head in path else []
    dip = _graze_dip(joints, neck[0] if neck else head, tip, ax, f)

    behind = [j for j in rest_leaves if (joints[j][ax] - (pair_lo if front_hi else pair_hi)) * f[ax] < 0]
    tail = min(behind, key=lambda j: joints[j][ax] * f[ax]) if behind else None
    # The body: the way to the head, the way to the tail, and any bone two legs hang from (fox_01's hips grew off
    # its neck, the tail and both hind legs below them: swinging that as a leg tipped the whole fox nose down).
    on_spine = set(path)
    if tail is not None:
        on_spine |= set(_path_up(tail, parents))
    ups = [set(_path_up(leaf, parents)) for leaf in legs_set]
    on_spine |= {j for j in set().union(*ups) if sum(j in u for u in ups) >= 2}
    roles_legs, names = [], {}
    for pair, phase_left, knee, tag in ((front, 0.0, 1, "f"), (hind, 0.5, -1, "h")):
        for leaf in pair:
            up = _path_up(leaf, parents)
            chain = []
            for j in up:
                if j in on_spine:
                    break
                chain.append(j)
            chain.reverse()  # top ... hoof
            upper = next((j for j in chain if abs(float(np.dot(joints[j], left))) > SIDEWAYS), chain[0])
            lower = int(parents[leaf]) if int(parents[leaf]) != upper else leaf
            is_left = float(np.dot(joints[leaf], left)) > 0
            phase = phase_left if is_left else (phase_left + 0.5) % 1.0
            roles_legs.append([int(upper), int(lower), phase, knee])
            s = "l" if is_left else "r"
            names[int(upper)], names[int(lower)] = f"leg_{tag}{s}_upper", f"leg_{tag}{s}_lower"
    root = int(next(i for i, p in enumerate(parents) if p < 0))
    names.update({root: "hips", int(head): "head"})
    for k, j in enumerate(neck):
        names[int(j)] = f"neck_{k + 1}"
    if tail is not None:
        names[int(tail)] = "tail"
    return {"legs": roles_legs, "neck": [int(j) for j in neck], "head": int(head), "hips": root,
            "tail": None if tail is None else int(tail), "forward": f.tolist(), "left": left.tolist(),
            "graze_dip": dip, "names": names}, problems


def _graze_dip(joints, pivot: int, tip: int, ax: int, f) -> float:
    """Degrees (+ down) to swing the head round `pivot` (the neck's base) at the bottom of a graze: down till the
    line to `tip` (the head's end) points GRAZE_HEAD_DOWN below level, between GRAZE_DIP_DEG and GRAZE_DIP_MAX; or,
    for a head already lower than that less GRAZE_DIP_DEG, up GRAZE_DIP_DEG. (The joints sit inside the head, short
    of the muzzle, so aiming the head beats aiming a joint at the ground.)"""
    p, t = np.asarray(joints[pivot], float), np.asarray(joints[tip], float)
    out = (t[ax] - p[ax]) * f[ax]  # how far ahead of the pivot the head's end is
    now = float(np.degrees(np.arctan2(t[2] - p[2], max(out, 1e-6))))
    down = now + GRAZE_HEAD_DOWN
    if down < GRAZE_DIP_DEG:
        return -GRAZE_DIP_DEG  # modelled grazing: it lifts its head and lowers it again
    return float(min(down, GRAZE_DIP_MAX))


def label(kind: str, rig) -> tuple[dict, list[str]]:
    """Labels for an .npz rig (see the worker): humanoid -> {"names": {joint: name}}; quadruped -> its roles."""
    if kind == "humanoid":
        names, problems = label_humanoid(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
        return {"names": names}, problems
    return label_quadruped(rig["joints"], rig["parents"], rig["skin"], rig["vertices"])
