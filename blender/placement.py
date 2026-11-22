"""Pure placement maths for multi-part assets, shared by blender/assemble_asset.py (runs inside Blender) and the
unit tests (plain Python, no Blender, no numpy).

A box is ((x0, y0, z0), (x1, y1, z1)): the axis-aligned bounding box of a part, in metres, z up.
"""
from __future__ import annotations

Box = tuple[tuple[float, float, float], tuple[float, float, float]]


def union(boxes: list[Box]) -> Box:
    return (tuple(min(b[0][i] for b in boxes) for i in range(3)),
            tuple(max(b[1][i] for b in boxes) for i in range(3)))


def placement_shift(target: Box, part: Box, mode: str, sink: float = 0.0, align: str = "center"):
    """How far to move `part` so it sits `on` top of `target`, or `within` it.

    on:     the part's lowest point goes to the target's highest point, minus `sink` (embed it a little).
    within: the part's lowest point goes to the target's lowest point, minus `sink`.
    align:  "center" centres the part on the target in x and y; "none" leaves x and y alone.
    Returns (dx, dy, dz)."""
    if mode not in ("on", "within"):
        raise ValueError(f"unknown placement mode {mode!r}")
    (tx0, ty0, tz0), (tx1, ty1, tz1) = target
    (px0, py0, pz0), (px1, py1, pz1) = part
    dx = dy = 0.0
    if align == "center":
        dx = (tx0 + tx1) / 2 - (px0 + px1) / 2
        dy = (ty0 + ty1) / 2 - (py0 + py1) / 2
    dz = (tz1 if mode == "on" else tz0) - sink - pz0
    return dx, dy, dz


def moved(box: Box, d) -> Box:
    return (tuple(box[0][i] + d[i] for i in range(3)), tuple(box[1][i] + d[i] for i in range(3)))


def aabb_gap(a: Box, b: Box) -> float:
    """Straight-line distance between two boxes; 0 when they touch or overlap."""
    s = 0.0
    for i in range(3):
        g = max(a[0][i] - b[1][i], b[0][i] - a[1][i], 0.0)
        s += g * g
    return s ** 0.5


def floating_parts(boxes: dict[str, Box], tol: float) -> list[tuple[str, float]]:
    """Parts whose nearest neighbour is further away than `tol` metres: [(name, gap), ...], largest gap first.
    A heuristic on bounding boxes: it catches a roof hovering over its walls or a bucket hanging in the air, not a
    part that merely fails to touch inside an overlapping box."""
    if len(boxes) < 2:
        return []
    out = []
    for name, box in boxes.items():
        gap = min(aabb_gap(box, other) for n, other in boxes.items() if n != name)
        if gap > tol:
            out.append((name, round(gap, 3)))
    return sorted(out, key=lambda t: -t[1])


# ---------------------------------------------------------------- orientation
ELONGATED = 1.3   # a footprint counts as having a long axis when one side is at least this much longer than the other


def long_axis(box: Box, ratio: float = ELONGATED) -> str | None:
    """"x" or "y" when the part's footprint (its x/y extent) is clearly longer one way; None when it is roughly
    square or round, which says nothing about orientation."""
    dx, dy = box[1][0] - box[0][0], box[1][1] - box[0][1]
    if dx >= dy * ratio:
        return "x"
    if dy >= dx * ratio:
        return "y"
    return None


def orient_turn(box: Box, want: str, ratio: float = ELONGATED) -> float:
    """Degrees about z (0 or 90) that make the part's long axis run along `want` ("x" or "y"). A part with no clear
    long axis is left alone."""
    have = long_axis(box, ratio)
    return 0.0 if have in (None, want) else 90.0


def crossed_parts(boxes: dict[str, Box], ratio: float = ELONGATED) -> dict[str, str] | None:
    """The long axis of each elongated part, but only when they disagree (some run along x, others along y), else
    None. Parts that are square or round are ignored. A heuristic: it catches a stall frame turned 90 degrees from
    its awning, not a part that is meant to cross the others (such as windmill sails)."""
    axes = {n: a for n, b in boxes.items() if (a := long_axis(b, ratio))}
    return axes if len(set(axes.values())) > 1 else None
