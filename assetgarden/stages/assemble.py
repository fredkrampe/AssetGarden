"""Assemble step for multi-part assets (used by the clean stage; see Asset.parts in manifest.py).

Each mesh part has already been cleaned like a normal asset (its own full-resolution bake). Here the
parent asset's final GLB is built in Blender (blender/assemble_asset.py): mesh parts are imported and
placed, foliage parts become alpha-cut leaf cards scattered in an ellipsoid, and the whole assembly
is scaled to the asset's size_m, given a base-centre pivot, and exported with the mesh parts' hull as
collision (foliage is never collidable).

Foliage textures: every concept image a foliage part produced (its seeds) is cropped, packed into one
atlas PNG and used as a variant, so cards differ from each other while sharing one material."""
from __future__ import annotations

import json
import math
import shutil
from pathlib import Path

from ..jobcap import run_capped
from ..manifest import ROOT

MEMORY_GB = 24
TIMEOUT_MIN = 20
TILE = 1024          # atlas tile size per leaf variant
DARK_CUT = 45        # pixels whose brightest channel is below this are treated as background
ALPHA_CUT = 40       # alpha above this counts as leaf when cropping / bleeding colour
PAD = 8              # px of padding around a variant inside its tile


def build_atlas(cut_images: list[Path], out: Path) -> list[dict]:
    """Pack background-removed concept images into one RGBA atlas. Returns per-variant
    {"uv": [u0, v0, u1, v1], "aspect": w/h} (v up, as Blender wants). Edge pixels are eroded and the
    colour under transparent pixels is set to the leaf mean, so cards don't get white halos."""
    from PIL import Image, ImageChops, ImageFilter, ImageStat

    grid = max(1, math.ceil(math.sqrt(len(cut_images))))
    size = grid * TILE
    atlas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    variants = []
    for i, path in enumerate(cut_images):
        im = Image.open(path).convert("RGBA")
        # rembg sometimes leaves opaque near-black pixels in the gaps between leaves: make those transparent
        r, g, b, a = im.split()
        lit = ImageChops.lighter(ImageChops.lighter(r, g), b).point(lambda v: 255 if v > DARK_CUT else 0)
        alpha = ImageChops.multiply(a, lit).filter(ImageFilter.MinFilter(3))  # and shave the fringe
        solid = alpha.point(lambda v: 255 if v > ALPHA_CUT else 0)
        box = solid.getbbox()
        if box is None:
            continue
        rgb = im.convert("RGB")
        mean = tuple(int(c) for c in ImageStat.Stat(rgb, mask=solid).mean)
        rgb = Image.composite(rgb, Image.new("RGB", rgb.size, mean), solid)
        leaf = Image.merge("RGBA", (*rgb.split(), alpha)).crop(box)
        k = min((TILE - 2 * PAD) / leaf.width, (TILE - 2 * PAD) / leaf.height)
        leaf = leaf.resize((max(1, round(leaf.width * k)), max(1, round(leaf.height * k))), Image.LANCZOS)
        tx, ty = (i % grid) * TILE, (i // grid) * TILE
        x0, y0 = tx + (TILE - leaf.width) // 2, ty + (TILE - leaf.height) // 2
        atlas.paste(leaf, (x0, y0))
        variants.append({"uv": [x0 / size, 1 - (y0 + leaf.height) / size, (x0 + leaf.width) / size, 1 - y0 / size],
                         "aspect": leaf.width / leaf.height})
    if not variants:
        raise RuntimeError("no usable foliage concept images (all fully transparent?)")
    atlas.save(out)
    return variants


def assemble(project, state, a) -> None:
    cfg = project.config
    blender = cfg.blender or shutil.which("blender")
    if not blender or not Path(blender).exists():
        raise FileNotFoundError("Blender not found; set `blender:` in config.yaml")
    out_dir = state.asset_dir(a.id) / "clean"
    out_dir.mkdir(parents=True, exist_ok=True)
    out = out_dir / f"{a.id}.glb"
    out.unlink(missing_ok=True)
    (out_dir / "metrics.json").unlink(missing_ok=True)

    mesh_parts, foliage, emissive = [], [], 0.0
    first_cut = None
    for p in a.parts:
        pid = f"{a.id}__{p.name}"
        pdir = state.asset_dir(pid)
        if p.kind == "mesh":
            glb = pdir / "clean" / f"{pid}.glb"
            if not glb.exists():
                raise FileNotFoundError(f"{pid}: run `ag clean` first ({glb} missing)")
            mesh_parts.append({"name": p.name, "glb": str(glb), "offset": list(p.offset),
                               "rotate": list(p.rotate), "scale": list(p.scale), "orient": p.orient,
                               "collide": p.collide,
                               "place": ({"mode": p.place.mode, "targets": p.place.targets, "sink": p.place.sink,
                                          "align": p.place.align} if p.place else None)})
            mf = pdir / "clean" / "metrics.json"
            if mf.exists():
                emissive = max(emissive, json.loads(mf.read_text("utf-8")).get("emissive_coverage", 0))
            cut = pdir / "concept" / f"seed_{state.chosen_seed(pid)}_cut.png"
            first_cut = first_cut or cut
        else:
            cuts = sorted((pdir / "concept").glob("seed_*_cut.png"))
            if not cuts:
                raise FileNotFoundError(f"{pid}: run `ag concept` first (no leaf images in {pdir / 'concept'})")
            atlas = out_dir / f"{p.name}_atlas.png"
            variants = build_atlas(cuts, atlas)
            foliage.append({"name": p.name, "atlas": str(atlas), "variants": variants, "cards": p.cards,
                            "card_size_m": p.card_size_m, "center": list(p.center), "radius": list(p.radius), "lobes": p.lobes,
                            "lobe_units": p.lobe_units, "rng_seed": p.rng_seed})
    if not mesh_parts:
        raise ValueError(f"{a.id}: a multi-part asset needs at least one mesh part")

    # QA's contact sheet / review look for the asset's own concept image: reuse the first mesh part's.
    if first_cut and first_cut.exists():
        cdir = state.asset_dir(a.id) / "concept"
        cdir.mkdir(exist_ok=True)
        shutil.copy2(first_cut, cdir / f"seed_{state.chosen_seed(a.id)}_cut.png")

    cat = cfg.categories[a.category]
    job_file = Path(cfg.data_root) / "jobs" / f"assemble_{a.id}.json"
    job_file.parent.mkdir(parents=True, exist_ok=True)
    job_file.write_text(json.dumps({
        "id": a.id, "out_glb": str(out), "out_dir": str(out_dir), "size_m": a.size_m,
        "mesh_parts": mesh_parts, "foliage": foliage, "lib_dir": str(ROOT / "blender"),
    }, indent=2), "utf-8")
    with open(out_dir / "clean.log", "w", encoding="utf-8") as log:
        res = run_capped(
            [str(blender), "-b", "--factory-startup", "--python-exit-code", "1", "-P",
             str(ROOT / "blender" / "assemble_asset.py"), "--", str(job_file)],
            memory_gb=MEMORY_GB, timeout_s=TIMEOUT_MIN * 60, min_free_ram_gb=cfg.mesh_limits.min_free_ram_gb,
            stdout=log, stderr=log,
        )
    metrics_file = out_dir / "metrics.json"
    if not (res.ok and out.exists() and metrics_file.exists()):
        out.unlink(missing_ok=True)
        why = res.killed or f"blender exit code {res.returncode}, see {out_dir / 'clean.log'}"
        print(f"[clean] {a.id}: assemble FAILED ({why})", flush=True)
        state.mark(a.id, "clean", False, error=why)
        raise SystemExit(f"assemble failed for: {a.id}")
    m = json.loads(metrics_file.read_text("utf-8"))
    m.update({"tri_budget": cat.tri_budget, "over_budget": m["tris"] > cat.tri_budget * 1.02,
              "emissive_coverage": emissive})
    metrics_file.write_text(json.dumps(m, indent=2), "utf-8", newline="\n")
    d = m["dims_m"]
    print(f"[clean] {a.id}: assembled {len(mesh_parts)} mesh part(s) + {m['cards']:,} leaf cards | "
          f"{m['tris']:,} tris (budget {cat.tri_budget:,}){' OVER BUDGET' if m['over_budget'] else ''} | "
          f"{d['x']} x {d['y']} x {d['z_up']} m | {m['glb_mb']} MB | {res.seconds:.0f} s", flush=True)
    state.mark(a.id, "clean", True, tris=m["tris"], over_budget=m["over_budget"], dims_m=d, glb=str(out))
