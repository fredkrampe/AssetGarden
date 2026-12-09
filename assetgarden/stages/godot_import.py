"""Stage 5: copy cleaned GLBs into godot/assets/, run `godot --headless --import`, then verify every
asset inside the engine (godot/tools/verify.gd): it loads, has a textured mesh and a convex collision
body, is the manifest size, and sits on the ground.

The zoo scene (godot/zoo/) reads godot/assets/manifest.json, written here. See `ag zoo`.

Textures are imported VRAM-compressed (`vram_compress_textures`): Godot's default for the textures it
extracts from a GLB is lossless, which is decoded on the CPU at every load and sits uncompressed in video
memory (the five sections took 25 s to load and 5.4 GB of video memory that way). A category's `import_maps`
(config.yaml) caps the size of some maps on import: landmarks import 2K normal and orm maps from their 4K bake."""
from __future__ import annotations

import json
import os
import re
import shutil
from pathlib import Path

from ..jobcap import run_capped
from ..manifest import ROOT

GODOT_PROJECT = ROOT / "godot"
MEMORY_GB = 16
TIMEOUT_MIN = 15


def godot_exe(cfg) -> str:
    exe = cfg.godot or shutil.which("godot")
    if not exe or not Path(exe).exists():
        raise FileNotFoundError("Godot not found; set `godot:` in config.yaml")
    return str(exe)


def render_user_dir(cfg) -> Path:
    """Where Godot's `user://` lives for scripted runs (screenshots, bench): `<data_root>/godot_user`, apart
    from the player's saves (field guide, map, finds, progress, photos, bird perches...)."""
    return Path(cfg.data_root) / "godot_user"


def render_env(cfg) -> dict[str, str]:
    """The environment for a scripted Godot run that must not touch the player's saves. Godot puts `user://`
    under %APPDATA% on Windows (XDG_DATA_HOME on Linux), so pointing those at `render_user_dir` gives the run
    a user folder of its own; it is kept between runs, so caches there (bird perches, shaders) stay warm."""
    root = render_user_dir(cfg)
    root.mkdir(parents=True, exist_ok=True)
    return {**os.environ, "APPDATA": str(root), "XDG_DATA_HOME": str(root)}


def run_godot(cfg, args: list[str], log_path: Path, *, timeout_min: float = TIMEOUT_MIN, isolated: bool = False):
    """Run Godot on the project, output to `log_path`. `isolated` gives it its own user folder (render_env):
    use it for every run that starts the world or the zoo, so screenshots and benches never rewrite saves."""
    log_path.parent.mkdir(parents=True, exist_ok=True)
    with open(log_path, "w", encoding="utf-8") as log:
        return run_capped(
            [godot_exe(cfg), "--path", str(GODOT_PROJECT), *args],
            memory_gb=MEMORY_GB, timeout_s=timeout_min * 60, min_free_ram_gb=cfg.mesh_limits.min_free_ram_gb,
            stdout=log, stderr=log, **({"env": render_env(cfg)} if isolated else {}),
        )


VRAM_COMPRESSED = 2  # compress/mode in a texture's .import file (0 is lossless)


def map_limits(project) -> dict[str, dict[str, int]]:
    """Asset id -> its category's `import_maps` caps (map kind -> px), for the assets whose category has any."""
    cats = project.config.categories
    return {a.id: cats[a.category].import_maps for a in project.assets
            if a.category in cats and cats[a.category].import_maps}


def _size_limit(name: str, ids: list[str], limits: dict[str, dict[str, int]]) -> int:
    """The `process/size_limit` for texture file `name` (`<asset id>_<material>_<kind>.png`): its asset
    category's cap for that map kind, or 0 (no limit). `ids` longest first, so `windmill_capped_...`
    is not taken for `windmill`."""
    owner = next((i for i in ids if name.startswith(i + "_")), None)
    kind = name.removesuffix(".png.import").rsplit("_", 1)[-1]
    return limits.get(owner, {}).get(kind, 0)


def vram_compress_textures(dest: Path, limits: dict[str, dict[str, int]] | None = None) -> list[Path]:
    """Set every texture in `dest` to import VRAM-compressed (normal maps as normal maps, two channels), and
    shrink the maps that `limits` caps (asset id -> map kind -> px; see `map_limits`). A texture already at or
    under its cap is not touched by Godot. Returns the .import files changed; Godot re-imports those textures
    on the next `--import`."""
    limits = limits or {}
    ids = sorted({g.stem for g in dest.glob("*.glb")} | set(limits), key=len, reverse=True)  # every asset, so an
    # uncapped `mill_big`'s maps are not taken for capped `mill`'s
    changed = []
    for f in sorted(dest.glob("*.png.import")):
        text = f.read_text("utf-8")
        new = re.sub(r"(?m)^compress/mode=\d+$", f"compress/mode={VRAM_COMPRESSED}", text)
        if f.name.endswith("_normal.png.import"):
            new = re.sub(r"(?m)^compress/normal_map=\d+$", "compress/normal_map=1", new)
        new = re.sub(r"(?m)^process/size_limit=\d+$", f"process/size_limit={_size_limit(f.name, ids, limits)}", new)
        if new != text:
            f.write_text(new, "utf-8", newline="\n")
            changed.append(f)
    return changed


def _engine_errors(log_path: Path) -> list[str]:
    lines = log_path.read_text("utf-8", errors="replace").splitlines()
    return [ln.strip() for ln in lines if ln.lstrip().startswith(("ERROR", "SCRIPT ERROR"))]


def run(project, state, assets) -> None:
    cfg = project.config
    dest = GODOT_PROJECT / "assets"
    dest.mkdir(parents=True, exist_ok=True)
    from .rig import rigged_glb
    for a in assets:
        src = rigged_glb(state, a.id) or state.asset_dir(a.id) / "clean" / f"{a.id}.glb"  # animated, if rigged
        if not src.exists():
            raise FileNotFoundError(f"{a.id}: run `ag clean` first ({src} missing)")
        shutil.copy2(src, dest / f"{a.id}.glb")

    # The manifest lists every asset present in the Godot project, not just this run's.
    manifest = []
    for a in project.assets:
        metrics = state.asset_dir(a.id) / "clean" / "metrics.json"
        if (dest / f"{a.id}.glb").exists() and metrics.exists():
            manifest.append({"id": a.id, "group": a.group, "tags": a.tags, "category": a.category, "size_m": a.size_m,
                             "dims_m": json.loads(metrics.read_text("utf-8"))["dims_m"]})
    (dest / "manifest.json").write_text(json.dumps(manifest, indent=2), "utf-8", newline="\n")

    logs = Path(cfg.data_root) / "logs"
    res = run_godot(cfg, ["--headless", "--import"], logs / "godot_import.log")
    # a new asset's textures get their .import files on that first import, lossless: compress them and import again
    if res.ok and vram_compress_textures(dest, map_limits(project)):
        res = run_godot(cfg, ["--headless", "--import"], logs / "godot_import.log")
    errors = _engine_errors(logs / "godot_import.log")
    if not res.ok or errors:
        for a in assets:
            state.mark(a.id, "godot_import", False, error="godot --import failed")
        detail = res.killed or (errors[0] if errors else f"exit code {res.returncode}")
        raise SystemExit(f"godot --import failed ({detail}); see {logs / 'godot_import.log'}")
    print(f"[import] godot --import ok | {len(manifest)} assets in project | {res.seconds:.0f} s", flush=True)

    result_file = Path(cfg.data_root) / "jobs" / "godot_verify.json"
    result_file.parent.mkdir(parents=True, exist_ok=True)
    result_file.unlink(missing_ok=True)
    res = run_godot(cfg, ["--headless", "--script", "res://tools/verify.gd", "--", f"--out={result_file.as_posix()}"],
                    logs / "godot_verify.log")
    if not result_file.exists():
        raise SystemExit(f"godot verify did not run ({res.killed or f'exit code {res.returncode}'}); "
                         f"see {logs / 'godot_verify.log'}")
    results = {r["id"]: r for r in json.loads(result_file.read_text("utf-8"))}
    failed = []
    for a in assets:
        r = results.get(a.id, {"ok": False, "errors": ["not in verify results"]})
        if r["ok"]:
            s = r["size_m"]
            print(f"[import] {a.id}: ok | {r['tris']:,} tris | {s['x']} x {s['y_up']} (up) x {s['z']} m | "
                  f"{r['collision_shapes']} collision shape(s) | "
                  f"{'glow x' + format(r['emission_energy'], 'g') if r.get('emission_energy') else 'no glow'}", flush=True)
            state.mark(a.id, "godot_import", True, tris=r["tris"], collision_shapes=r["collision_shapes"])
        else:
            print(f"[import] {a.id}: FAILED ({'; '.join(r['errors'])})", flush=True)
            state.mark(a.id, "godot_import", False, error="; ".join(r["errors"]))
            failed.append(a.id)
    if failed:
        raise SystemExit(f"import failed for: {', '.join(failed)}")
