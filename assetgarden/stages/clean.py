"""Stage 3: Blender headless cleanup (blender/clean_asset.py): decimate to the triangle budget,
re-UV, bake high->low, scale to real-world metres, pivot at base, collision hull, export GLB.

One Blender process per asset, under a memory cap and time limit (assetgarden/jobcap.py)."""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

from ..jobcap import run_capped
from ..manifest import ROOT

FONT_FALLBACKS = ("georgiab.ttf", "arialbd.ttf", "DejaVuSans-Bold.ttf")
MASK_H = 512  # height of the rendered text mask in px; width follows the text's aspect


def render_decal_mask(rule, path: Path) -> None:
    """Draw the decal text white-on-black with Pillow (Blender's Python has no PIL) and save it
    as a PNG; blender/clean_asset.py samples it onto the baked albedo."""
    from PIL import Image, ImageDraw, ImageFont
    names = ([rule.font] if rule.font else []) + list(FONT_FALLBACKS)
    font = None
    for n in names:
        try:
            font = ImageFont.truetype(n, MASK_H // 2)
            break
        except OSError:
            continue
    if font is None:
        raise FileNotFoundError(f"no usable font among {names}; set `decal.font` to a .ttf path")
    scratch = ImageDraw.Draw(Image.new("L", (1, 1)))
    l, t, r, b = scratch.multiline_textbbox((0, 0), rule.text, font=font, align="center")
    pad = MASK_H // 16
    img = Image.new("L", (r - l + 2 * pad, b - t + 2 * pad), 0)
    ImageDraw.Draw(img).multiline_text((pad - l, pad - t), rule.text, font=font, fill=255, align="center")
    img.save(path)


MEMORY_GB = 24      # Blender needs far less than the mesh worker; a runaway bake fails instead of thrashing
TIMEOUT_MIN = 20


def concept_colour(image: Path) -> dict:
    """Lab colour statistics of a cut concept image's foreground (alpha over half), for color_match."""
    import numpy as np
    from PIL import Image
    sys.path.insert(0, str(ROOT / "blender"))
    import color_match
    if not image.exists():
        raise FileNotFoundError(f"color_match needs the concept image the mesh was made from ({image} missing)")
    px = np.asarray(Image.open(image).convert("RGBA"), dtype=np.float64).reshape(-1, 4) / 255
    return color_match.lab_stats(px[px[:, 3] > 0.5])


def surface_rule(a) -> str:
    """How the asset's roughness and metallic were baked (blender/surface.py), kept in its clean record so a part
    cleaned under an older rule is cleaned again when its asset is."""
    return "metal" if a.metal else "matte"


def mesh_parts_with_budget(project, parent) -> list:
    """The parent's mesh parts as internal assets, each with its effective triangle budget. A part with no
    explicit tri_budget gets an equal share of the parent category's budget after reserving 2 triangles per
    foliage card (never more than the part's own category allows), so the assembled asset stays in budget."""
    cats = project.config.categories
    cards = sum(p.cards or 0 for p in parent.parts if p.kind == "foliage")
    meshes = [p for p in parent.parts if p.kind == "mesh"]
    share = max(1000, (cats[parent.category].tri_budget - 2 * cards) // max(1, len(meshes)))
    out = []
    for pa in parent.part_assets("mesh"):
        if pa.tri_budget is None:
            pa = pa.model_copy(update={"tri_budget": min(share, cats[pa.category].tri_budget)})
        out.append(pa)
    return out


def run(project, state, assets) -> None:
    parents =[a for a in assets if a.parts]
    if parents:
        # Clean each mesh part like a normal asset (skipping parts already done), then assemble.
        from .assemble import assemble
        # re-clean a part if it was never cleaned, or its despeckle setting or triangle budget changed since
        # (the mesh is kept). A budget missing from an older record is not treated as a change.
        def cleaned(p) -> bool:
            c = state.get(p.id).get("clean", {})
            same_budget = c.get("tri_budget") in (None, p.tri_budget)
            return (c.get("ok", False) and same_budget and c.get("surface") == surface_rule(p)
                    and c.get("despeckle") == (p.despeckle.model_dump() if p.despeckle else None))
        todo = [p for a in parents for p in mesh_parts_with_budget(project, a) if not cleaned(p)]
        todo += [a for a in assets if not a.parts]
        if todo:
            run(project, state, todo)
        for a in parents:
            assemble(project, state, a)
        return
    cfg = project.config
    blender = cfg.blender or shutil.which("blender")
    if not blender or not Path(blender).exists():
        raise FileNotFoundError("Blender not found; set `blender:` in config.yaml")
    script = ROOT / "blender" / "clean_asset.py"
    failed = []
    for a in assets:
        raw = state.asset_dir(a.id) / "mesh" / "raw.glb"
        if not raw.exists():
            raise FileNotFoundError(f"{a.id}: run `ag mesh` first ({raw} missing)")
        cat = cfg.categories[a.category]
        out_dir = state.asset_dir(a.id) / "clean"
        out_dir.mkdir(parents=True, exist_ok=True)
        out = out_dir / f"{a.id}.glb"
        out.unlink(missing_ok=True)
        decal = None
        if a.decal:
            mask = out_dir / "decal_mask.png"
            render_decal_mask(a.decal, mask)
            decal = {"mask": str(mask), "color": a.decal.color, "sides": a.decal.sides,
                     "scale": a.decal.scale, "offset": list(a.decal.offset)}
        color_match = None
        if a.color_match:
            color_match = {"strength": a.color_match.strength,
                           "target": concept_colour(state.asset_dir(a.id) / "concept"
                                                    / f"seed_{state.chosen_seed(a.id)}_cut.png")}
        job_file = Path(cfg.data_root) / "jobs" / f"clean_{a.id}.json"
        job_file.parent.mkdir(parents=True, exist_ok=True)
        job_file.write_text(json.dumps({
            "id": a.id, "in_glb": str(raw), "out_glb": str(out), "out_dir": str(out_dir),
            "size_m": a.size_m, "decal": decal, "color_match": color_match, "metal": a.metal,
            "despeckle": a.despeckle.model_dump() if a.despeckle else None, "tri_budget": a.tri_budget or cat.tri_budget, "texture": cat.texture,
            "emissive": ([r.model_dump() for r in a.emissive] if a.emissive is not None
                         else [{"match": c, "tolerance": 0.06, "emit": None, "strength": 2.0}
                               for c in project.style.accent.get("auto_emissive", [])]),
        }, indent=2), "utf-8")
        with open(out_dir / "clean.log", "w", encoding="utf-8") as log:
            res = run_capped(
                [str(blender), "-b", "--factory-startup", "--python-exit-code", "1", "-P", str(script), "--", str(job_file)],
                memory_gb=MEMORY_GB, timeout_s=TIMEOUT_MIN * 60, min_free_ram_gb=cfg.mesh_limits.min_free_ram_gb,
                stdout=log, stderr=log,
            )
        metrics_file = out_dir / "metrics.json"
        ok = res.ok and out.exists() and metrics_file.exists()
        if not ok:
            out.unlink(missing_ok=True)
            why = res.killed or f"blender exit code {res.returncode}, see {out_dir / 'clean.log'}"
            print(f"[clean] {a.id}: FAILED ({why})", flush=True)
            state.mark(a.id, "clean", False, error=why)
            failed.append(a.id)
            continue
        m = json.loads(metrics_file.read_text("utf-8"))
        d = m["dims_m"]
        over = " OVER BUDGET" if m.get("over_budget") else ""
        over += f" | glow {m['emissive_coverage'] * 100:.1f}% of texture" if m.get("emissive_coverage") else " | no glow"
        print(f"[clean] {a.id}: ok{over} | {m['high_tris']:,} -> {m['tris']:,} tris (budget {m['tri_budget']:,}) | "
              f"{d['x']} x {d['y']} x {d['z_up']} m | {m['glb_mb']} MB | peak {res.peak_gb:.1f} GB | {res.seconds:.0f} s",
              flush=True)
        ds = m.get("despeckled")
        if ds and ds["islands"]:
            print(f"[clean] {a.id}: despeckle removed {ds['islands']} floating piece(s), {ds['tris']:,} tris "
                  f"({ds['area_pct']}% of surface)", flush=True)
        state.mark(a.id, "clean", True, tris=m["tris"], over_budget=bool(m.get("over_budget")), dims_m=d, glb=str(out), tri_budget=m["tri_budget"],
                   despeckle=a.despeckle.model_dump() if a.despeckle else None, surface=surface_rule(a))
    if failed:
        raise SystemExit(f"clean failed for: {', '.join(failed)}")
