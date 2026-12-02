"""How a prop meets the ground on a slope, so nothing stands with feet in the air.

A section places each prop at the ground height under its origin; on a slope that leaves the downhill side of
its base hanging. When a section is built (sections.build_tscn), every prop is seated by what kind it is:

- **Pad** (benches, tables, carts, wells, troughs and other rigid made things, and anything whose contact
  footprint is wider than PAD_WIDE_M: landmarks, huts): the ground under it is levelled, like a building's plot but tighter (PAD_MARGIN_M, PAD_EASE_M),
  so it stands upright on flat ground as a real bench on a hillside does; a pad that cuts or fills a lot of
  ground eases back over a wider bank (PAD_BANK). terrain.levellers_for adds the pads.
- **Tilt** (rocks, stones, fallen logs, moss): it leans with the ground, up to TILT_MAX_DEG, then sinks as below.
- **Sink** (everything else: trees, shrubs, ferns, crates, animals): it stays upright and is lowered until no
  part of its contact footprint is above the ground, by at most SINK_MAX of its height (PLANT_SINK_MAX for
  bushes, ferns and stumps). A trunk sunk into the bank is how a tree grows on a slope.
- **Keep**: bridges, jetties, boardwalks, boats and stepping stones (their height is worked out when they are
  placed), props standing in water, and props with a base height above SET_Y_M (stacked on another prop, or
  hanging in the air) keep exactly the height the section gives them.

A prop's own base height (`y`, negative: sunk on purpose) is kept when it is already deeper than seating asks;
one sunk deeper than SUNK_Y_M gets no pad.
The contact footprint is footprint.contact: the bottom 15 cm of the asset (a trunk, a bench's feet).
`hovering` lists what is still in the air after seating (`ag world --check` warns about it).
"""
from __future__ import annotations

import math
from pathlib import Path

from . import footprint
from .manifest import ROOT

ASSETS_DIR = ROOT / "godot" / "assets"

PAD_PREFIXES = ("bench_", "table_", "cart_", "log_pile", "well_", "trough_", "pump_", "sundial", "fountain",
                "birdbath", "anvil", "stall_", "wheelbarrow", "scale_balance", "rack_wine")  # rigid, made things
PAD_WIDE_M = 2.5        # a non-tree prop whose contact footprint is wider than this stands on a pad
PAD_MARGIN_M = 0.4      # level ground round a pad's footprint...
PAD_EASE_M = 1.8        # ...easing back to the slope over this distance at least...
PAD_BANK = 0.4          # ...or further, so the bank it leaves rises at most this much per metre (about 22 deg)
TILT_PREFIXES = ("boulder_", "stones_", "log_fallen", "moss_", "rock_crystal_", "crystals_")
TILT_MAX_DEG = 35.0
SINK_MAX = 0.35         # sink at most this share of the prop's height (tilted props and plants: more)
TILT_SINK_MAX = 0.6
PLANT_PREFIXES = ("bush_", "shrub_", "fern_", "grass_", "flowers_", "flower_", "mushrooms_", "stump_", "reeds_",
                  "hedge_")
PLANT_SINK_MAX = 0.6    # a bush or fern is a mound of leaves: it can sink further into a bank
KEEP_PREFIXES = ("bridge_", "jetty_", "boardwalk_", "boat_", "stepping_stone", "water_lily")
SET_Y_M = 0.05          # a base height above this is set on purpose (stacked, hovering): keep it
SUNK_Y_M = -0.3         # a base height below this is sunk on purpose (an arch set into a hill, a cart sunk in the
                        # peat): no pad levels the ground round it, it only sinks further if it still hangs
HOVER_WARN_M = 0.15     # hovering(): a corner this far above the ground after seating is worth a warning


def contact(asset_id: str) -> dict | None:
    return footprint.contact(ASSETS_DIR / f"{asset_id}.glb")


def kind(asset_id: str, prop_y: float = 0.0) -> str:
    """"pad", "tilt", "sink" or "keep" for a prop of `asset_id` with base height `prop_y`."""
    if prop_y > SET_Y_M or asset_id.startswith(KEEP_PREFIXES):
        return "keep"
    c = contact(asset_id)
    if c is None:
        return "keep"  # not imported yet: nothing to measure
    if asset_id.startswith(TILT_PREFIXES):
        return "tilt"
    if prop_y >= SUNK_Y_M and (asset_id.startswith(PAD_PREFIXES)
                               or (not asset_id.startswith("tree_") and max(c["bw"], c["bd"]) > PAD_WIDE_M)):
        return "pad"
    return "sink"


def pads(section) -> list[tuple[float, float, float, float, float]]:
    """(x, z, turn, half width, half depth) of the level pads under a section's props (section frame)."""
    out = []
    for p in section.props:
        if kind(p.id, p.y) != "pad":
            continue
        c = contact(p.id)
        r = math.radians(p.turn)
        cs, sn = math.cos(r), math.sin(r)
        lx, lz = c["bx"] * p.scale, c["bz"] * p.scale  # the footprint's centre, turned as the prop is
        out.append((p.x + cs * lx + sn * lz, p.z - sn * lx + cs * lz, p.turn,
                    c["bw"] * p.scale / 2, c["bd"] * p.scale / 2))
    return out


def _matmul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def _tilt(nx: float, ny: float, nz: float) -> list[list[float]]:
    """The rotation that turns straight up towards the ground normal (nx, ny, nz), at most TILT_MAX_DEG."""
    angle = min(math.acos(max(-1.0, min(1.0, ny))), math.radians(TILT_MAX_DEG))
    kx, kz = nz, -nx  # up x normal (its y part is 0)
    k = math.hypot(kx, kz)
    if k < 1e-6 or angle < 1e-4:
        return [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
    kx, kz = kx / k, kz / k
    c, s, t = math.cos(angle), math.sin(angle), 1 - math.cos(angle)
    # Rodrigues with the axis (kx, 0, kz)
    return [[c + t * kx * kx, -s * kz, t * kx * kz],
            [s * kz, c, -s * kx],
            [t * kx * kz, s * kx, c + t * kz * kz]]


def _corners(c: dict) -> list[tuple[float, float, float]]:
    """The contact footprint's corners, edge middles and centre at the asset's lowest point (its own frame)."""
    return [(c["bx"] + u * c["bw"], c["lo"], c["bz"] + v * c["bd"]) for u in (-0.5, 0, 0.5) for v in (-0.5, 0, 0.5)]


def seat(p, ground, water=None) -> tuple[list[list[float]], float, float]:
    """(basis rows, base height, hover left over) for prop `p` on `ground(x, z)` (section frame). The basis
    includes the prop's turn and scale; the base height is where its origin goes. `water(x, z)` (a level or
    None) marks props standing in water, which keep their height."""
    r = math.radians(p.turn)
    cs, sn = math.cos(r) * p.scale, math.sin(r) * p.scale
    basis = [[cs, 0.0, sn], [0.0, p.scale, 0.0], [-sn, 0.0, cs]]
    h0 = ground(p.x, p.z)
    y = h0 + p.y
    k = kind(p.id, p.y)
    if k != "keep" and water is not None:
        w = water(p.x, p.z)
        if w is not None and w > h0 + 0.02:
            k = "keep"
    if k == "keep":
        return basis, y, 0.0
    c = contact(p.id)
    if k == "tilt":
        reach = max(0.5, max(c["bw"], c["bd"]) * p.scale / 2)
        gx = (ground(p.x + reach, p.z) - ground(p.x - reach, p.z)) / (2 * reach)
        gz = (ground(p.x, p.z + reach) - ground(p.x, p.z - reach)) / (2 * reach)
        n = math.sqrt(gx * gx + 1 + gz * gz)
        basis = _matmul(_tilt(-gx / n, 1 / n, -gz / n), basis)
    gaps = []
    for lx, ly, lz in _corners(c):
        wx = p.x + basis[0][0] * lx + basis[0][1] * ly + basis[0][2] * lz
        wy = basis[1][0] * lx + basis[1][1] * ly + basis[1][2] * lz
        wz = p.z + basis[2][0] * lx + basis[2][1] * ly + basis[2][2] * lz
        gaps.append(y + wy - ground(wx, wz))
    hover = max(gaps)
    if hover > 0:
        share = TILT_SINK_MAX if k == "tilt" else PLANT_SINK_MAX if p.id.startswith(PLANT_PREFIXES) else SINK_MAX
        most = (c["hi"] - c["lo"]) * p.scale * share
        drop = min(hover, most)
        y -= drop
        hover -= drop
    return basis, y, max(0.0, hover)


def hovering(section, ground, water=None) -> list[tuple[str, float, float, float]]:
    """(asset id, x, z, metres in the air) of the props still above the ground after seating."""
    out = []
    for p in section.props:
        _, _, hover = seat(p, ground, water)
        if hover > HOVER_WARN_M:
            out.append((p.id, p.x, p.z, round(hover, 2)))
    return out
