"""Stage 2: image-to-3D (TRELLIS.2). Worker: workers/trellis2/run.py, launched through
scripts/run_in_env.cmd so MSVC/CUDA are on PATH (nvdiffrast JIT-compiles on first use)."""
from __future__ import annotations

import json
from pathlib import Path

from ..jobcap import run_capped
from ..manifest import ROOT

TRELLIS_REPO = "D:/AssetGarden/src/TRELLIS.2"


def run(project, state, assets) -> None:
    parents = [a for a in assets if a.parts]  # multi-part assets: only their mesh parts are meshed
    assets = [w for a in assets for w in (a.part_assets("mesh") if a.parts else [a])]
    cfg = project.config
    jobs = []
    by_id = {a.id: a for a in assets}
    for a in assets:
        seed = state.chosen_seed(a.id)
        image = state.asset_dir(a.id) / "concept" / f"seed_{seed}_cut.png"
        if not image.exists():
            raise FileNotFoundError(f"{a.id}: run `ag concept` first ({image} missing)")
        cat = cfg.categories[a.category]
        jobs.append({
            "id": a.id,
            "image": str(image),
            "out_glb": str(state.asset_dir(a.id) / "mesh" / "raw.glb"),
            "seed": seed,
            "texture_size": cat.texture,
            "decimation_target": max(cat.tri_budget * 20, 100000),  # generous; Blender does the real budget
        })
    runner = ROOT / "scripts" / "run_in_env.cmd"
    worker = ROOT / "workers" / "trellis2" / "run.py"
    lim = cfg.mesh_limits
    failed = []
    # One worker process per asset, each under a memory cap: an asset that blows up fails alone
    # instead of exhausting RAM and freezing the machine (which happened with a single batch process).
    for j in jobs:
        out = Path(j["out_glb"])
        if out.exists():  # the worker would skip it anyway; don't pay for a model load
            state.mark_new(j["id"], "mesh", True, backend=cfg.backends["mesh"])  # keep its pipeline_type / peak_gb
            continue
        job_file = Path(cfg.data_root) / "jobs" / f"mesh_{j['id']}.json"
        job_file.parent.mkdir(parents=True, exist_ok=True)
        # Full resolution first; if that fails (usually out of memory), retry once at 512.
        a_ = by_id[j["id"]]
        for pipeline_type in (("512",) if a_.mesh_resolution == "512" else (None, "512")):
            job = {**j, **({"pipeline_type": pipeline_type} if pipeline_type else {})}
            job_file.write_text(json.dumps({"hf_home": str(cfg.hf_home), "repo_dir": TRELLIS_REPO, "jobs": [job]}, indent=2), "utf-8", newline="\n")
            res = run_capped(
                ["cmd", "/c", str(runner), str(worker), str(job_file)],
                memory_gb=lim.memory_gb, timeout_s=lim.timeout_min * 60, min_free_ram_gb=lim.min_free_ram_gb,
            )
            ok = res.ok and out.exists()
            if not ok and out.exists():
                out.unlink()  # never keep a GLB from a worker that was killed or crashed mid-write
            label = pipeline_type or "default"
            why = "" if ok else f" ({res.killed or f'worker exit code {res.returncode}'})"
            print(f"[mesh] {j['id']} [{label}]: {'ok' if ok else 'FAILED'}{why} | peak memory {res.peak_gb:.1f} GB "
                  f"of {lim.memory_gb:g} GB cap | {res.seconds:.0f} s", flush=True)
            if ok:
                if pipeline_type == "512" and a_.mesh_resolution != "512" and "__" in j["id"]:
                    part = j["id"].split("__", 1)[1]
                    print(f"[mesh] {j['id']}: fell back to 512. To skip the failed full-resolution attempt next time "
                          f"set `mesh_resolution: \"512\"` on part {part!r} in its assets/<group>.yaml", flush=True)
                break
        state.mark(j["id"], "mesh", ok, backend=cfg.backends["mesh"], pipeline_type=label,
                   peak_gb=round(res.peak_gb, 1), **({} if ok else {"error": why.strip(" ()")}))
        if not ok:
            failed.append(j["id"])
    if failed:
        raise SystemExit(f"mesh failed for: {', '.join(failed)}")
    for a in parents:
        state.mark(a.id, "mesh", True, backend=cfg.backends["mesh"], parts=[p.name for p in a.parts if p.kind == "mesh"])
