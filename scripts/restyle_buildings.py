"""Restyle the world's buildings by area for the countryside building kit (godot/world/house_placeholder.gd), once.

    uv run python scripts/restyle_buildings.py            # what it would change, by area
    uv run python scripts/restyle_buildings.py --apply    # change the section files

Each section with buildings is put in an area (AREAS, by name, or by where it lies on the grid), and each building
gets its area's walls and roof for its old style: half-timbered stays half-timbered (its infill colour kept),
stone becomes the area's stone (grey gritstone and granite in the uplands and on the coast, honey limestone in the
heartland and the vale, flint on the chalk downs, brick in the fens), and plaster the area's render, thatched in
the villages of the vale, the downs, the fens and the north. Shops in the market streets become Georgian brick.
The choice within an area (which cottage is thatched, which colour) is fixed by a hash of the section and building
names, so a rerun gives the same answer. Only the buildings' `style`, `roofing`, `wall`, `roof` and (thatch)
`roof_height` lines change; the rest of each file is left as it is.
"""
from __future__ import annotations

import hashlib
import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
SECTIONS = ROOT / "godot" / "world" / "sections"

UPLAND = {"shieling", "kingshouse", "mountain_foot", "refuge_hut", "lead_mine", "watch_tower", "hermits_rock",
          "smugglers_bothy", "corrie_lake", "mirror_lochan", "lime_kilns", "toll_house", "reed_lough", "tan_yard",
          "wheelwrights"}
COAST = {"coastguard_row", "lighthouse", "lifeboat_slip", "gull_ness", "tide_mill", "post_mill", "wrestling_green",
         "net_lofts", "cockle_sands", "martello", "oyster_creek"}
DOWNS = {"winterbourne", "coombe_farm", "pest_house", "furze_down", "knappers_yard", "hawking_mews", "cottars_end",
         "butter_cross", "bee_boles", "perry_orchard"}
VILLAGE_EAST = {"guildhall", "blind_house", "wise_womans", "hunt_kennels", "saffron_close", "bleach_green",
                "flax_garth"}  # Wake Green's lanes: timber and pink plaster
MARKET = {"market_lane", "ashby_market"}

STONE = {"honey": ["#c9a66b", "#bf9a5f", "#d2b27a"], "grey": ["#8a8780", "#7f7b73", "#96928a"]}
FLINT = ["#8c8880", "#7e7a72", "#918d84"]
BRICK = ["#9c4f3a", "#8f4634", "#a65a40"]
RENDER = {"cream": ["#ece4d2", "#e8dcc0", "#f1ebde"], "white": ["#f2f0ea", "#eeece4", "#f4f1e8"],
          "suffolk": ["#e9c9bd", "#e2cd96", "#ece4d2", "#e6c3b4"]}
ROOF = {"slate": ["#4a4d52", "#52555a", "#45484c"], "tile": ["#8a4630", "#7d4030", "#93502f"],
        "stone_slate": ["#8f8670", "#857c66", "#958b74"], "thatch": ["#8f7650", "#7e6a4a", "#9a8258"]}


def area(name: str, grid: tuple[int, int]) -> str:
    col, row = grid
    if name in UPLAND:
        return "upland"
    if name in COAST:
        return "coast"
    if name in DOWNS:
        return "downs"
    if name in VILLAGE_EAST:
        return "village_east"
    if row <= -17 and col >= 5:
        return "fen"
    if row <= -9:
        return "vale"
    if row >= 4:
        return "north"
    return "heartland"


def pick(options: list, *key: str):
    h = int(hashlib.md5("/".join(key).encode()).hexdigest(), 16)
    return options[h % len(options)]


def chance(p: float, *key: str) -> bool:
    return int(hashlib.md5(("?" + "/".join(key)).encode()).hexdigest(), 16) % 1000 < p * 1000


def restyle(a: str, sec: str, b: dict) -> dict:
    """The new style, roofing, wall and roof (and roof_height for thatch) for building `b` in area `a`."""
    k = (sec, b["name"])
    old = b.get("style", "plaster")
    out: dict = {}
    thatch_share = {"vale": 0.6, "downs": 0.7, "fen": 0.8, "north": 0.6, "village_east": 0.4, "heartland": 0.25}
    if old == "timber":
        out["style"] = "timber"
        out["wall"] = b.get("wall")
        if a in ("upland", "coast"):
            out["roofing"] = "slate"
        else:
            out["roofing"] = "thatch" if chance(thatch_share.get(a, 0.3) * 0.6, *k) else "tile"
    elif old == "stone":
        if a in ("upland", "coast"):
            out.update(style="stone", wall=pick(STONE["grey"], *k), roofing="slate")
        elif a == "downs":
            out.update(style="flint", wall=pick(FLINT, *k), roofing="thatch" if chance(0.4, *k) else "tile")
        elif a == "fen":
            out.update(style="brick", wall=pick(BRICK, *k), roofing="tile")
        else:
            out.update(style="stone", wall=pick(STONE["honey"], *k), roofing="stone_slate" if a != "vale" or chance(0.5, *k) else "tile")
    else:  # plaster
        if a in MARKET_AREAS(sec) and b.get("shop_front"):
            out.update(style="brick", wall=pick(BRICK, *k), roofing="slate")
        elif a == "upland":
            out.update(style="stone", wall=pick(STONE["grey"], *k), roofing="slate")
        elif a == "coast":
            out.update(style="plaster", wall=pick(RENDER["white"], *k), roofing="slate")
        else:
            render = RENDER["suffolk"] if a in ("fen", "village_east") else RENDER["cream"]
            out.update(style="plaster", wall=pick(render, *k),
                       roofing="thatch" if chance(thatch_share.get(a, 0.3), *k) else "tile")
    out["roof"] = pick(ROOF[out["roofing"]], *k)
    if out["roofing"] == "thatch":  # a thatch wants a steep pitch, about 50 degrees
        d = float(b["size"][2])
        out["roof_height"] = round(max(float(b.get("roof_height") or 2.5), min(4.5, max(1.6, 0.6 * d))), 2)
    return out


def MARKET_AREAS(sec: str) -> set:
    return {"heartland"} if sec in MARKET else set()


def edit_block(lines: list[str], new: dict) -> list[str]:
    """One building's lines (`- key: ...` then `  key: ...`) with these keys set: an existing key's line replaced,
    a missing one added at the end."""
    out = list(lines)
    for key, value in new.items():
        if value is None:
            continue
        text = f"'{value}'" if isinstance(value, str) and value.startswith("#") else (
            f"{value:g}" if isinstance(value, float) else str(value))
        pat = re.compile(rf"^(- |  ){key}: .*$")
        for i, ln in enumerate(out):
            m = pat.match(ln)
            if m:
                out[i] = f"{m[1]}{key}: {text}"
                break
        else:
            out.append(f"  {key}: {text}")
    return out


def main() -> None:
    apply = "--apply" in sys.argv
    world = yaml.safe_load((ROOT / "world.yaml").read_text("utf-8"))
    grids = {s["name"]: tuple(s["grid"]) for s in world["sections"]}
    summary: dict = {}
    changed = 0
    for f in sorted(SECTIONS.glob("*.yaml")):
        text = f.read_text("utf-8")
        m = re.search(r"(?m)^buildings:\n", text)
        if not m:
            continue
        lines = text[m.end():].split("\n")
        n = 0
        while n < len(lines) and (lines[n].startswith("- ") or lines[n].startswith("  ")):
            n += 1
        if n == 0:
            continue
        data = yaml.safe_load("x:\n" + "\n".join(lines[:n]))["x"]
        starts = [i for i in range(n) if lines[i].startswith("- ")]
        assert len(starts) == len(data), f.name
        a = area(f.stem, grids.get(f.stem, (0, 0)))
        new_lines: list[str] = []
        for j, (s, b) in enumerate(zip(starts, data)):
            e = starts[j + 1] if j + 1 < len(starts) else n
            new = restyle(a, f.stem, b)
            key = (a, new["style"], new["roofing"])
            summary[key] = summary.get(key, 0) + 1
            new_lines += edit_block(lines[s:e], new)
        check = yaml.safe_load("x:\n" + "\n".join(new_lines))["x"]
        assert [b["name"] for b in check] == [b["name"] for b in data], f.name
        out = text[:m.end()] + "\n".join(new_lines + lines[n:])
        if out != text:
            changed += 1
            if apply:
                f.write_text(out, "utf-8", newline="\n")
    for (a, s, r), c in sorted(summary.items()):
        print(f"{a:<13} {s:<8} {r:<12} {c}")
    print(f"{'changed' if apply else 'would change'} {changed} section files")


if __name__ == "__main__":
    main()
