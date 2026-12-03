"""Stage 3b: rig and animate the assets that have `rig:` (between clean and qa; the others pass straight through).

1. SkinTokens (workers/skintokens/run.py, in its own venv) predicts a skeleton and skin weights for the cleaned
   mesh, `samples` times with different seeds: its sampling is random and an odd rig now and then has no legs.
2. assetgarden/rigging.py names the bones from the skeleton's shape (humanoid: the animation library's names;
   quadruped: legs, neck, head) and lists what is wrong with each rig; the first rig with nothing wrong is kept.
3. Blender (blender/rig_asset.py) binds it to the textured asset, animates it (humanoid: the library retargeted;
   quadruped: a walk and a graze made in code), measures how far the mesh stretches, renders a check sheet and
   exports rig/<id>.glb, which the import stage copies into Godot instead of the clean GLB.

Output in <data_root>/assets/<id>/rig/: samples/*.npz, <id>.glb, metrics.json, sheet.png, renders/.
"""
from __future__ import annotations

import json
import shutil
from pathlib import Path

import numpy as np

from .. import rigging
from ..jobcap import run_capped
from ..manifest import ROOT

BLENDER_MEMORY_GB = 24
BLENDER_TIMEOUT_MIN = 20
STRETCH_WARN = 1.6  # an animation whose 99th-percentile edge stretch is past this gets a warning (squash: 1/x); auto-skinned
# clothes stretch to about 1.5 in a walk (a tunic between the legs), which looks fine


def rigged_glb(state, asset_id: str) -> Path | None:
    """The animated GLB if the asset is rigged (the import stage takes it instead of the clean one)."""
    r = state.get(asset_id).get("rig", {})
    p = Path(r["glb"]) if r.get("ok") and r.get("rigged") and r.get("glb") else None
    return p if p is not None and p.exists() else None


def _load(npz: Path) -> dict:
    z = np.load(npz, allow_pickle=True)
    return {k: z[k] for k in ("vertices", "faces", "joints", "parents", "skin")}


def pick(kind: str, samples: list[Path]) -> tuple[int | None, dict, list[list[str]]]:
    """The first sample whose labelling finds nothing wrong: (index or None, its labels, every sample's problems)."""
    all_problems = []
    for i, f in enumerate(samples):
        if not f.exists():
            all_problems.append(["SkinTokens wrote no rig"])
            continue
        labels, problems = rigging.label(kind, _load(f))
        all_problems.append(problems)
        if not problems:
            return i, labels, all_problems
    return None, {}, all_problems


def _sheet(renders: Path, out: Path) -> None:
    from PIL import Image
    shots = [renders / "bones_front.png", renders / "bones_side.png"] + sorted(renders.glob("anim_*.png"))
    shots = [s for s in shots if s.exists()]
    if not shots:
        return
    cols, cell = 6, 256
    rows = (len(shots) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * cell), (150, 150, 150))
    for i, s in enumerate(shots):
        sheet.paste(Image.open(s).convert("RGB").resize((cell, cell)), ((i % cols) * cell, (i // cols) * cell))
    sheet.save(out)


def run(project, state, assets) -> None:
    cfg = project.config
    todo = []
    for a in assets:
        if a.rig is None:
            state.mark(a.id, "rig", True, rigged=False)
        else:
            todo.append(a)
    if not todo:
        return
    if cfg.rig is None:
        raise SystemExit("assets with `rig:` need a `rig:` section in config.yaml (see docs/rigging.md)")
    blender = cfg.blender or shutil.which("blender")
    if not blender or not Path(blender).exists():
        raise FileNotFoundError("Blender not found; set `blender:` in config.yaml")

    # 1. sample rigs, all assets in one worker run (the model loads once)
    jobs = []
    for a in todo:
        clean = state.asset_dir(a.id) / "clean" / f"{a.id}.glb"
        if not clean.exists():
            raise FileNotFoundError(f"{a.id}: run `ag clean` first ({clean} missing)")
        rig_dir = state.asset_dir(a.id) / "rig"
        state.reset(a.id, "rig")  # qa and the import showed the old rig (or none)
        shutil.rmtree(rig_dir, ignore_errors=True)  # a fresh start: the clean mesh may have changed
        (rig_dir / "renders").mkdir(parents=True)
        jobs.append({"id": a.id, "in_glb": str(clean),
                     "out": [str(rig_dir / "samples" / f"sample_{k}.npz") for k in range(a.rig.samples)],
                     "seeds": [1000 + k for k in range(a.rig.samples)]})
    job_file = Path(cfg.data_root) / "jobs" / "rig.json"
    job_file.parent.mkdir(parents=True, exist_ok=True)
    job_file.write_text(json.dumps({"repo_dir": cfg.rig.repo, "hf_home": str(cfg.hf_home), "num_beams": 10,
                                    "jobs": jobs}, indent=2), "utf-8", newline="\n")
    log_path = Path(cfg.data_root) / "logs" / "rig_skintokens.log"
    log_path.parent.mkdir(parents=True, exist_ok=True)
    with open(log_path, "w", encoding="utf-8") as log:
        res = run_capped([cfg.rig.python, str(ROOT / "workers" / "skintokens" / "run.py"), str(job_file)],
                         memory_gb=cfg.rig.memory_gb, timeout_s=cfg.rig.timeout_min * 60,
                         min_free_ram_gb=cfg.mesh_limits.min_free_ram_gb, stdout=log, stderr=log)
    print(f"[rig] SkinTokens: {'ok' if res.ok else 'FAILED (' + (res.killed or f'exit code {res.returncode}') + ')'}"
          f" | {sum(len(j['out']) for j in jobs)} rigs | {res.seconds:.0f} s | log {log_path}", flush=True)

    failed = []
    for a, j in zip(todo, jobs):
        rig_dir = state.asset_dir(a.id) / "rig"
        # 2. keep the first good rig
        k, labels, problems = pick(a.rig.kind, [Path(p) for p in j["out"]])
        if k is None:
            why = "; ".join(f"rig {i}: {', '.join(p)}" for i, p in enumerate(problems))
            print(f"[rig] {a.id}: FAILED, no good rig ({why})", flush=True)
            state.mark(a.id, "rig", False, error=why)
            failed.append(a.id)
            continue
        # 3. bind, animate, check, export
        names = labels.get("names", {})
        bjob = {"id": a.id, "in_glb": j["in_glb"], "npz": j["out"][k], "out_glb": str(rig_dir / f"{a.id}.glb"),
                "renders_dir": str(rig_dir / "renders"), "metrics": str(rig_dir / "metrics.json"),
                "kind": a.rig.kind, "names": {str(i): n for i, n in names.items()}}
        if a.rig.kind == "humanoid":
            bjob.update(retarget=rigging.retarget_map(names), sources=cfg.rig.library,
                        animations=a.rig.animations or cfg.rig.animations)
        else:
            bjob["roles"] = {key: v for key, v in labels.items() if key != "names"}
        bjob_file = Path(cfg.data_root) / "jobs" / f"rig_{a.id}.json"
        bjob_file.write_text(json.dumps(bjob, indent=2), "utf-8", newline="\n")
        with open(rig_dir / "rig.log", "w", encoding="utf-8") as log:
            res = run_capped([str(blender), "-b", "--factory-startup", "--python-exit-code", "1", "-P",
                              str(ROOT / "blender" / "rig_asset.py"), "--", str(bjob_file)],
                             memory_gb=BLENDER_MEMORY_GB, timeout_s=BLENDER_TIMEOUT_MIN * 60,
                             min_free_ram_gb=cfg.mesh_limits.min_free_ram_gb, stdout=log, stderr=log)
        out, metrics_file = Path(bjob["out_glb"]), Path(bjob["metrics"])
        if not (res.ok and out.exists() and metrics_file.exists()):
            why = res.killed or f"blender exit code {res.returncode}, see {rig_dir / 'rig.log'}"
            print(f"[rig] {a.id}: FAILED ({why})", flush=True)
            state.mark(a.id, "rig", False, error=why)
            failed.append(a.id)
            continue
        m = json.loads(metrics_file.read_text("utf-8"))
        _sheet(rig_dir / "renders", rig_dir / "sheet.png")
        warn = [f"{n} stretches x{v['stretch_p99']}" for n, v in m["actions"].items() if v["stretch_p99"] > STRETCH_WARN]
        warn += [f"{n} squashes x{v['squash_p01']}" for n, v in m["actions"].items() if v["squash_p01"] < 1 / STRETCH_WARN]
        wanted = (a.rig.animations or cfg.rig.animations) if a.rig.kind == "humanoid" else []
        missing = [n for n in wanted if n not in m["animations"]]
        if missing:
            warn.append("not in the library: " + ", ".join(missing))
        print(f"[rig] {a.id}: ok | {a.rig.kind} | rig {k + 1} of {len(j['out'])} | {m['joints']} bones, "
              f"{m['named']} named | {len(m['animations'])} animations{' | WARN ' + '; '.join(warn) if warn else ''} "
              f"| sheet {rig_dir / 'sheet.png'}", flush=True)
        state.mark(a.id, "rig", True, rigged=True, kind=a.rig.kind, sample=k, glb=str(out), joints=m["joints"],
                   animations=m["animations"], warnings=warn)
    if failed:
        raise SystemExit(f"rig failed for: {', '.join(failed)}")
