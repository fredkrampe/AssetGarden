"""Stage 4: QA. Per asset: Blender turntable under one fixed HDRI + measurements (blender/turntable.py),
then automatic checks against the manifest and budgets. Afterwards rebuilds, for ALL assets that
have QA results: <data_root>/qa/contact_sheet.png, index.html and metrics.json.

Review index.html, then approve/reject by setting `status` in assets/<group>.yaml (or with `ag review`)."""
from __future__ import annotations

import html
import json
import shutil
from pathlib import Path

from ..jobcap import run_capped
from ..manifest import ROOT

VIEWS = 4
RENDER_PX = 512
HDRI = "city.exr"          # bundled with Blender (datafiles/studiolights/world); most neutral and even of the set
MEMORY_GB = 24
TIMEOUT_MIN = 15
SIZE_TOLERANCE = 0.02      # longest extent vs manifest size_m
BUDGET_TOLERANCE = 1.02
PIVOT_TOLERANCE_M = 0.002


def _hdri_path(blender: str) -> Path | None:
    hits = sorted(Path(blender).parent.glob(f"*/datafiles/studiolights/world/{HDRI}"))
    return hits[-1] if hits else None


def _mesh_fallback(state, a) -> bool:
    """True if image-to-3D ran at the reduced 512 pipeline (it falls back there when full resolution
    runs out of memory), for this asset or any of its mesh parts."""
    return any(state.get(w.id).get("mesh", {}).get("pipeline_type") == "512"
               for w in (a.part_assets("mesh") if a.parts else [a]))


def _texel_check(cat, m: dict, fallback: bool) -> dict:
    """Texel-density guard. Fails below the category's floor, warns below its target. A 512 mesh
    fallback is the usual cause of a very low value, so name it."""
    d = m["texel_density_px_per_m"]
    why = f" ({cat.texture}px texture" + ("; mesh fell back to 512, re-run it at full resolution" if fallback else "") + ")"
    return {"name": "texel density", "level": "fail" if d < cat.texel_floor else "warn", "ok": d >= cat.texel_target,
            "detail": f"{d:,} px/m, want {cat.texel_target:g}+, floor {cat.texel_floor:g}{why}"}


def _parts_check(clean: dict | None) -> list[dict]:
    """Multi-part assets: warn about a mesh part hovering clear of all the others (measured while assembling, as the
    bounding-box gap to the nearest other part; see blender/placement.py). Assets assembled before this existed
    have no such measurement and are simply not checked."""
    if not clean or "floating_parts" not in clean or clean.get("mesh_parts", 0) < 2:
        return []
    fl = clean["floating_parts"]
    out = [{"name": "parts connected", "level": "warn", "ok": not fl,
            "detail": (f"all {clean['mesh_parts']} mesh parts touch" if not fl else
                       "; ".join(f"{f['part']} is {f['gap_m']:g} m clear of the rest" for f in fl))}]
    if "crossed_parts" in clean:   # long sides that disagree: a part probably came out sideways (fix: `orient`)
        cr = clean["crossed_parts"]
        out.append({"name": "parts aligned", "level": "warn", "ok": not cr,
                    "detail": ("elongated parts all run the same way" if not cr else
                               "long side differs: " + ", ".join(f"{n} along {a}" for n, a in cr.items())
                               + " (set `orient: long_x` or `long_y` on the sideways part)")})
    return out


def _part_texture_check(project, a) -> list[dict]:
    """Multi-part assets: warn when a major mesh part (at least a third of the asset's size) is in a category with a
    smaller texture than the asset's own, e.g. prop_small (1024 px) logs in a prop_medium (2048 px) fire pit: that
    part comes out blurrier than the rest. Small attachments are allowed to use a small category."""
    if not a.parts:
        return []
    cats = project.config.categories
    own = cats[a.category].texture
    low = [(p.name, cats[p.category].texture) for p in a.parts
           if p.kind == "mesh" and p.category in cats and cats[p.category].texture < own and p.size_m >= a.size_m / 3]
    return [{"name": "part textures", "level": "warn", "ok": not low,
             "detail": ("no major part has a smaller texture than the asset" if not low else
                        "; ".join(f"{n} has {t}px (asset {own}px): may look softer than the rest" for n, t in low))}]


def _mesh_maps(textures: dict) -> list[int]:
    """Sizes of a multi-part asset's baked mesh maps: not the foliage atlas or its flat orm/normal maps."""
    return [s[0] for n, s in textures.items() if not n.endswith("_atlas") and "_foliage_" not in n]


def _checks(asset, cat, m: dict, fallback: bool = False, clean: dict | None = None) -> list[dict]:
    """Hard checks (fail = asset is not game-ready) and informational warnings."""
    longest = max(m["dims_m"].values())
    return [
        {"name": "triangle budget", "level": "fail",
         "ok": m["tris"] <= cat.tri_budget * BUDGET_TOLERANCE,
         "detail": f"{m['tris']:,} of {cat.tri_budget:,}"},
        {"name": "real-world size", "level": "fail",
         "ok": abs(longest - asset.size_m) <= asset.size_m * SIZE_TOLERANCE,
         "detail": f"{longest:g} m, manifest {asset.size_m:g} m"},
        {"name": "pivot at base centre", "level": "fail",
         "ok": abs(m["base_z_m"]) <= PIVOT_TOLERANCE_M and m["pivot_offset_xy_m"] <= PIVOT_TOLERANCE_M,
         "detail": f"base z {m['base_z_m']:g} m, xy offset {m['pivot_offset_xy_m']:g} m"},
        {"name": "PBR textures", "level": "fail",
         # multi-part assets also carry a foliage atlas (always 2048) and tiny flat maps; the mesh maps must be full size
         "ok": len(m["textures"]) >= 3 and (max(_mesh_maps(m["textures"]), default=0) >= cat.texture if asset.parts
                                              else all(s[0] == cat.texture for s in m["textures"].values())),
         "detail": f"{len(m['textures'])} maps at {'/'.join(sorted({str(s[0]) for s in m['textures'].values()})) or '-'} px"},
        {"name": "collision hull", "level": "fail", "ok": m["collision_faces"] > 0,
         "detail": f"{m['collision_faces']} faces"},
        _texel_check(cat, m, fallback),
        {"name": "watertight", "level": "warn", "ok": m["boundary_edges"] == 0 and m["multi_face_edges"] == 0,
         "detail": f"{m['boundary_edges']:,} open edges, {m['multi_face_edges']:,} non-manifold"},
        *_parts_check(clean),
    ]


def run(project, state, assets) -> None:
    cfg = project.config
    blender = cfg.blender or shutil.which("blender")
    if not blender or not Path(blender).exists():
        raise FileNotFoundError("Blender not found; set `blender:` in config.yaml")
    hdri = _hdri_path(blender)
    script = ROOT / "blender" / "turntable.py"
    failed = []
    for a in assets:
        glb = state.asset_dir(a.id) / "clean" / f"{a.id}.glb"
        if not glb.exists():
            raise FileNotFoundError(f"{a.id}: run `ag clean` first ({glb} missing)")
        cat = cfg.categories[a.category]
        out_dir = state.asset_dir(a.id) / "qa"
        out_dir.mkdir(parents=True, exist_ok=True)
        (out_dir / "measure.json").unlink(missing_ok=True)
        job_file = Path(cfg.data_root) / "jobs" / f"qa_{a.id}.json"
        job_file.parent.mkdir(parents=True, exist_ok=True)
        job_file.write_text(json.dumps({
            "id": a.id, "glb": str(glb), "out_dir": str(out_dir), "views": VIEWS, "size": RENDER_PX,
            "hdri": str(hdri) if hdri else None,
        }, indent=2), "utf-8")
        with open(out_dir / "qa.log", "w", encoding="utf-8") as log:
            res = run_capped(
                [str(blender), "-b", "--factory-startup", "--python-exit-code", "1", "-P", str(script), "--", str(job_file)],
                memory_gb=MEMORY_GB, timeout_s=TIMEOUT_MIN * 60, min_free_ram_gb=cfg.mesh_limits.min_free_ram_gb,
                stdout=log, stderr=log,
            )
        measure_file = out_dir / "measure.json"
        renders = [out_dir / f"turn_{i}.png" for i in range(VIEWS)]
        if not (res.ok and measure_file.exists() and all(r.exists() for r in renders)):
            why = res.killed or f"blender exit code {res.returncode}, see {out_dir / 'qa.log'}"
            print(f"[qa] {a.id}: FAILED to run ({why})", flush=True)
            state.mark(a.id, "qa", False, error=why)
            failed.append(a.id)
            continue
        m = json.loads(measure_file.read_text("utf-8"))
        cm = state.asset_dir(a.id) / "clean" / "metrics.json"
        clean = json.loads(cm.read_text("utf-8")) if a.parts and cm.exists() else None
        checks = _checks(a, cat, m, _mesh_fallback(state, a), clean) + _part_texture_check(project, a)
        hard = [c["name"] for c in checks if c["level"] == "fail" and not c["ok"]]
        warn = [c["name"] for c in checks if c["level"] == "warn" and not c["ok"]]
        seed = state.chosen_seed(a.id)
        metrics = {"id": a.id, "category": a.category, "passed": not hard, "failed_checks": hard, "warnings": warn,
                   "checks": checks, "concept_seed": seed, **m}
        (out_dir / "metrics.json").write_text(json.dumps(metrics, indent=2), "utf-8", newline="\n")
        verdict = "pass" if not hard else "FAIL: " + ", ".join(hard)
        print(f"[qa] {a.id}: {verdict}{' | warn: ' + ', '.join(warn) if warn else ''} | {m['tris']:,} tris | "
              f"{m['texel_density_px_per_m']:,} px/m | {res.seconds:.0f} s", flush=True)
        # "ok" means QA ran and the hard checks passed; a failing asset is re-run after it is fixed.
        state.mark(a.id, "qa", not hard, failed_checks=hard, warnings=warn,
                   texel_density_px_per_m=m["texel_density_px_per_m"])
        if hard:
            failed.append(a.id)

    report_dir = _report(project, state)
    print(f"[qa] report: {report_dir / 'index.html'}", flush=True)
    if failed:
        raise SystemExit(f"qa failed for: {', '.join(failed)}")


# ---------------------------------------------------------------- report (all assets with QA results)
def _collect(project, state) -> list[tuple]:
    rows = []
    for a in project.assets:
        f = state.asset_dir(a.id) / "qa" / "metrics.json"
        if f.exists():
            rows.append((a, json.loads(f.read_text("utf-8"))))
    return rows


def _report(project, state) -> Path:
    rows = _collect(project, state)
    report_dir = Path(project.config.data_root) / "qa"
    report_dir.mkdir(parents=True, exist_ok=True)
    (report_dir / "metrics.json").write_text(json.dumps([m for _, m in rows], indent=2), "utf-8", newline="\n")
    _contact_sheet(rows, state, report_dir / "contact_sheet.png")
    (report_dir / "index.html").write_text(_html(rows, state), "utf-8", newline="\n")
    return report_dir


def _concept_image(state, asset_id: str, seed: int) -> Path:
    return state.asset_dir(asset_id) / "concept" / f"seed_{seed}_cut.png"


def _contact_sheet(rows, state, out: Path, tile: int = 256) -> None:
    from PIL import Image, ImageDraw, ImageFont

    try:
        font = ImageFont.truetype("arial.ttf", 15)
        bold = ImageFont.truetype("arialbd.ttf", 17)
    except OSError:
        font = bold = ImageFont.load_default()
    text_w = 330
    sheet = Image.new("RGB", (tile * (VIEWS + 1) + text_w, tile * max(len(rows), 1)), (28, 28, 30))
    d = ImageDraw.Draw(sheet)
    for r, (a, m) in enumerate(rows):
        y = r * tile
        concept = _concept_image(state, a.id, m.get("concept_seed", 0))
        if concept.exists():
            img = Image.open(concept).convert("RGBA").resize((tile, tile))
            bg = Image.new("RGBA", (tile, tile), (107, 107, 107, 255))
            sheet.paste(Image.alpha_composite(bg, img).convert("RGB"), (0, y))
        for i in range(VIEWS):
            sheet.paste(Image.open(state.asset_dir(a.id) / "qa" / f"turn_{i}.png").resize((tile, tile)), (tile * (i + 1), y))
        x = tile * (VIEWS + 1) + 14
        d.text((x, y + 12), a.id, font=bold, fill=(255, 255, 255))
        ok = m["passed"]
        d.text((x, y + 38), "PASS" if ok else "FAIL: " + ", ".join(m["failed_checks"]), font=bold,
               fill=(110, 220, 130) if ok else (255, 110, 100))
        dm = m["dims_m"]
        lines = [
            f"{a.category}, manifest: {a.status}",
            f"{m['tris']:,} tris",
            f"{dm['x']:g} x {dm['y']:g} x {dm['z_up']:g} m",
            f"{m['texel_density_px_per_m']:,} px/m texel density",
            f"{m['glb_mb']} MB, collision {m['collision_faces']} faces",
        ] + [f"warn: {w}" for w in m["warnings"]]
        for k, line in enumerate(lines):
            d.text((x, y + 66 + k * 22), line, font=font, fill=(230, 200, 120) if line.startswith("warn") else (205, 205, 210))
        d.line([(0, y), (sheet.width, y)], fill=(60, 60, 64))
    d.text((8, 6), "concept", font=font, fill=(255, 235, 120))
    d.text((tile + 8, 6), "cleaned mesh, fixed HDRI", font=font, fill=(255, 235, 120))
    sheet.save(out)


def _html(rows, state) -> str:
    def rel(p: Path) -> str:  # report lives in <data_root>/qa/
        return "../" + p.relative_to(state.data_root).as_posix()

    passed = sum(1 for _, m in rows if m["passed"])
    cards = []
    for a, m in rows:
        dm = m["dims_m"]
        concept = _concept_image(state, a.id, m.get("concept_seed", 0))
        views = "".join(f'<img src="{rel(state.asset_dir(a.id) / "qa" / f"turn_{i}.png")}" alt="view {i + 1}" loading="lazy">'
                        for i in range(VIEWS))
        checks = "".join(
            f'<li class="{"ok" if c["ok"] else c["level"]}"><span>{"✓" if c["ok"] else ("✗" if c["level"] == "fail" else "!")}</span>'
            f'{html.escape(c["name"])} <em>{html.escape(c["detail"])}</em></li>' for c in m["checks"])
        cards.append(f"""
<section class="{'pass' if m['passed'] else 'fail'}">
  <header><h2>{html.escape(a.id)}</h2><b class="verdict">{'PASS' if m['passed'] else 'FAIL'}</b>
    <span class="tag">{html.escape(a.category)}</span><span class="tag">manifest: {html.escape(a.status)}</span></header>
  <p class="prompt">{html.escape(a.prompt)}</p>
  <div class="imgs">{f'<img class="concept" src="{rel(concept)}" alt="concept" loading="lazy">' if concept.exists() else ''}{views}</div>
  <div class="cols">
    <ul class="checks">{checks}</ul>
    <table>
      <tr><th>Triangles</th><td>{m['tris']:,}</td></tr>
      <tr><th>Size (x × y × up)</th><td>{dm['x']:g} × {dm['y']:g} × {dm['z_up']:g} m</td></tr>
      <tr><th>Texel density</th><td>{m['texel_density_px_per_m']:,} px/m</td></tr>
      <tr><th>UV coverage</th><td>{m['uv_coverage'] * 100:.0f}%</td></tr>
      <tr><th>File size</th><td>{m['glb_mb']} MB</td></tr>
    </table>
  </div>
</section>""")
    return f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>AssetGarden QA</title>
<style>
:root {{ color-scheme: dark; --bg:#17181b; --card:#212327; --line:#33363c; --text:#e6e7ea; --dim:#9da1aa; --ok:#6fd58a; --bad:#ff7a6e; --warn:#e8c26a; }}
* {{ box-sizing: border-box; }}
body {{ margin:0; padding:24px 16px 48px; background:var(--bg); color:var(--text); font:15px/1.45 system-ui, "Segoe UI", sans-serif; }}
main {{ max-width:1180px; margin:0 auto; }}
h1 {{ margin:0 0 4px; font-size:24px; }} .sub {{ color:var(--dim); margin:0 0 24px; }}
section {{ background:var(--card); border:1px solid var(--line); border-left:4px solid var(--ok); border-radius:8px; padding:16px; margin-bottom:16px; }}
section.fail {{ border-left-color:var(--bad); }}
header {{ display:flex; flex-wrap:wrap; align-items:center; gap:10px; }}
h2 {{ margin:0; font-size:18px; }} .verdict {{ color:var(--ok); }} .fail .verdict {{ color:var(--bad); }}
.tag {{ font-size:12px; color:var(--dim); border:1px solid var(--line); border-radius:99px; padding:1px 9px; }}
.prompt {{ color:var(--dim); margin:6px 0 12px; }}
.imgs {{ display:grid; grid-template-columns:repeat(5, 1fr); gap:6px; }}
.imgs img {{ width:100%; aspect-ratio:1; object-fit:cover; border-radius:4px; background:#6b6b6b; display:block; }}
.cols {{ display:grid; grid-template-columns:1fr 1fr; gap:16px; margin-top:12px; }}
ul.checks {{ list-style:none; margin:0; padding:0; }} .checks li {{ padding:2px 0; }}
.checks span {{ display:inline-block; width:20px; font-weight:700; color:var(--ok); }}
.checks .fail span {{ color:var(--bad); }} .checks .warn span {{ color:var(--warn); }} .checks em {{ color:var(--dim); font-style:normal; }}
table {{ border-collapse:collapse; width:100%; }} th {{ text-align:left; color:var(--dim); font-weight:400; padding:2px 12px 2px 0; }}
td {{ font-variant-numeric:tabular-nums; }}
@media (max-width:720px) {{ .imgs {{ grid-template-columns:repeat(3, 1fr); }} .cols {{ grid-template-columns:1fr; }} }}
</style></head><body><main>
<h1>AssetGarden QA</h1>
<p class="sub">{passed} of {len(rows)} assets pass the automatic checks. First image is the concept; the rest are the cleaned mesh
under one fixed HDRI. Approve or reject each asset by setting <code>status</code> in <code>assets/&lt;group&gt;.yaml</code> (or run <code>ag review</code>).</p>
{''.join(cards)}
</main></body></html>
"""
