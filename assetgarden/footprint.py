"""Where an asset meets the ground: the footprint of its lowest part (a tree's trunk, a bench's legs).

The manifest's `dims_m` is the whole bounding box, so a tree counts as its canopy. The editor spaces, picks
and checks props by this base instead, and draws the full box faintly. Read straight from the .glb (positions
are plain float32; no numpy needed). Collision-only meshes (`-colonly` nodes) are skipped.
"""
from __future__ import annotations

import json
import os
import struct
import time
from pathlib import Path

GLB_MAGIC = 0x46546C67


def _mat_mul(a: list[float], b: list[float]) -> list[float]:
    # 4x4 column-major, as glTF stores them
    return [sum(a[k * 4 + r] * b[c * 4 + k] for k in range(4)) for c in range(4) for r in range(4)]


def _node_matrix(node: dict) -> list[float]:
    if "matrix" in node:
        return list(node["matrix"])
    tx, ty, tz = node.get("translation", (0, 0, 0))
    x, y, z, w = node.get("rotation", (0, 0, 0, 1))
    sx, sy, sz = node.get("scale", (1, 1, 1))
    r = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w),
         2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w),
         2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)]
    return [r[0] * sx, r[1] * sx, r[2] * sx, 0, r[3] * sy, r[4] * sy, r[5] * sy, 0,
            r[6] * sz, r[7] * sz, r[8] * sz, 0, tx, ty, tz, 1]


def points(path: Path) -> list[tuple[float, float, float]]:
    """Every vertex of the visible meshes, in the asset's frame (y up, as in Godot)."""
    data = path.read_bytes()
    if struct.unpack_from("<I", data, 0)[0] != GLB_MAGIC:
        raise ValueError(f"{path.name}: not a .glb")
    jlen = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20:20 + jlen])
    bin_start = 20 + jlen + 8
    views, accessors = gltf.get("bufferViews", []), gltf.get("accessors", [])
    out: list[tuple[float, float, float]] = []

    def walk(i: int, parent: list[float]) -> None:
        node = gltf["nodes"][i]
        m = _mat_mul(parent, _node_matrix(node))
        if "mesh" in node and "colonly" not in node.get("name", "").lower():
            for prim in gltf["meshes"][node["mesh"]]["primitives"]:
                acc = accessors[prim["attributes"]["POSITION"]]
                if acc.get("componentType") != 5126 or acc.get("type") != "VEC3":
                    continue
                view = views[acc["bufferView"]]
                start = bin_start + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
                stride = view.get("byteStride", 12)
                for k in range(acc["count"]):
                    x, y, z = struct.unpack_from("<3f", data, start + k * stride)
                    out.append((m[0] * x + m[4] * y + m[8] * z + m[12],
                                m[1] * x + m[5] * y + m[9] * z + m[13],
                                m[2] * x + m[6] * y + m[10] * z + m[14]))
        for c in node.get("children", []):
            walk(c, m)

    ident = [1.0, 0, 0, 0, 0, 1.0, 0, 0, 0, 0, 1.0, 0, 0, 0, 0, 1.0]
    scene = gltf["scenes"][gltf.get("scene", 0)]
    for i in scene["nodes"]:
        walk(i, ident)
    return out


def base(path: Path) -> dict:
    """The box round the vertices in the bottom band of the asset (10% of its height, 0.15 to 0.5 m):
    bw across (x), bd front to back (z), centred at (bx, bz) from the asset's origin."""
    pts = points(path)
    if not pts:
        raise ValueError(f"{path.name}: no mesh")
    lo = min(p[1] for p in pts)
    hi = max(p[1] for p in pts)
    band = min(0.5, max(0.15, 0.1 * (hi - lo)))
    low = [p for p in pts if p[1] <= lo + band]
    x0, x1 = min(p[0] for p in low), max(p[0] for p in low)
    z0, z1 = min(p[2] for p in low), max(p[2] for p in low)
    r = lambda v: round(v, 3)  # noqa: E731
    return {"bw": r(max(x1 - x0, 0.05)), "bd": r(max(z1 - z0, 0.05)), "bx": r((x0 + x1) / 2), "bz": r((z0 + z1) / 2)}


# Measuring an asset means reading every vertex of its .glb in pure Python (about 30 ms each, seconds for the
# whole world), and `ag world` asks for every prop of every section. So each measurement is kept, in memory and
# in CACHE_FILE between runs, against the file's (mtime_ns, size); and a file's stamp is looked at again at most
# every STAMP_TTL_S seconds (a stat is slow on Windows, and the world asks tens of thousands of times).
CACHE_FILE = Path(__file__).resolve().parent.parent / ".cache" / "footprints.json"
STAMP_TTL_S = 2.0

_stamps: dict[str, tuple[float, tuple[int, int] | None]] = {}  # path -> (when looked, (mtime_ns, size) or None)
_memo: dict[str, dict] | None = None  # path -> {"stamp": [mtime_ns, size], "base": {...}, "contact": {...}}
_dirty = False


def _stamp(path: Path) -> tuple[int, int] | None:
    key = str(path)
    now = time.monotonic()
    hit = _stamps.get(key)
    if hit is not None and now - hit[0] < STAMP_TTL_S:
        return hit[1]
    try:
        st = path.stat()
        stamp = (st.st_mtime_ns, st.st_size)
    except OSError:
        stamp = None
    _stamps[key] = (now, stamp)
    return stamp


def _entries() -> dict[str, dict]:
    global _memo
    if _memo is None:
        try:
            _memo = json.loads(CACHE_FILE.read_text("utf-8"))
        except (OSError, ValueError):
            _memo = {}
    return _memo


def _remembered(path: Path, what: str, measure) -> dict | None:
    """`measure(path)` (base or contact), remembered against the file's stamp; None if it can't be read."""
    global _dirty
    stamp = _stamp(path)
    if stamp is None:
        return None
    entries = _entries()
    key = str(path)
    e = entries.get(key)
    if e is None or tuple(e.get("stamp", ())) != stamp:
        e = entries[key] = {"stamp": list(stamp)}
    if what not in e:
        try:
            e[what] = measure(path)
        except (ValueError, KeyError, struct.error, json.JSONDecodeError):
            e[what] = None
        _dirty = True
        save_cache()
    return e[what]


def save_cache() -> None:
    """Writes the measurements to CACHE_FILE (at once and atomically; another run may be writing too)."""
    global _dirty
    if not _dirty or _memo is None:
        return
    try:
        CACHE_FILE.parent.mkdir(parents=True, exist_ok=True)
        tmp = CACHE_FILE.with_name(f"{CACHE_FILE.name}.{os.getpid()}.tmp")
        tmp.write_text(json.dumps(_memo, separators=(",", ":")), "utf-8")
        os.replace(tmp, CACHE_FILE)
        _dirty = False
    except OSError:
        pass  # a cache: next run measures again


def cached_base(path: Path) -> dict | None:
    """base(), remembered per file until it changes; None if the file can't be read."""
    return _remembered(path, "base", base)


CONTACT_BAND_M = 0.15  # contact(): the bottom this many metres of an asset is what stands on the ground


def contact(path: Path) -> dict | None:
    """Where the asset touches the ground, for seating it on a slope (seating.py): the box round the vertices in
    its bottom CONTACT_BAND_M (a tree's trunk, not the low branches base() can catch; a bench's feet), as
    bw/bd/bx/bz like base(), plus lo and hi, its lowest and highest y. Remembered per file until it changes;
    None if the file can't be read."""
    return _remembered(path, "contact", _contact)


def _contact(path: Path) -> dict | None:
    pts = points(path)
    if not pts:
        return None
    lo = min(p[1] for p in pts)
    hi = max(p[1] for p in pts)
    low = [p for p in pts if p[1] <= lo + CONTACT_BAND_M]
    x0, x1 = min(p[0] for p in low), max(p[0] for p in low)
    z0, z1 = min(p[2] for p in low), max(p[2] for p in low)
    r = lambda v: round(v, 3)  # noqa: E731
    c = {"bw": r(max(x1 - x0, 0.05)), "bd": r(max(z1 - z0, 0.05)), "bx": r((x0 + x1) / 2), "bz": r((z0 + z1) / 2),
         "lo": r(lo), "hi": r(hi)}
    return c
