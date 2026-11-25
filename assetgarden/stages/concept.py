"""Stage 1: concept images. Real work is done by a worker in its own venv (workers/zimage)."""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from ..manifest import ROOT, concept_prompt


def run(project, state, assets) -> None:
    parents = [a for a in assets if a.parts]  # multi-part assets: their parts get the concept images
    assets = [w for a in assets for w in (a.part_assets() if a.parts else [a])]
    backend = project.config.backends["concept"]
    worker = ROOT / "workers" / backend / "run.py"
    if not worker.exists():
        raise NotImplementedError(f"concept worker not written yet: {worker}")
    cfg = project.config
    jobs = []
    for a in assets:
        out = state.asset_dir(a.id) / "concept"
        out.mkdir(exist_ok=True)
        jobs.append({
            "id": a.id,
            "prompt": concept_prompt(project.style, a),
            "negative": project.style.negative_prompt.strip(),
            "seed_base": state.seed_base(a.id),
            "seeds": cfg.concept["seeds_per_asset"],
            "size": cfg.concept["size"],
            "out_dir": str(out),
        })
    job_file = Path(cfg.data_root) / "jobs" / "concept.json"
    job_file.parent.mkdir(parents=True, exist_ok=True)
    job_file.write_text(json.dumps({"hf_home": str(cfg.hf_home), "jobs": jobs}, indent=2), "utf-8", newline="\n")
    venv_py = Path(cfg.data_root) / "venvs" / backend / "Scripts" / "python.exe"
    subprocess.run([str(venv_py if venv_py.exists() else sys.executable), str(worker), str(job_file)], check=True)
    for a in assets:  # the worker skips images that exist, so a sibling part that was not re-rolled keeps its record
        state.mark_new(a.id, "concept", True, backend=backend)
    for a in parents:
        state.mark(a.id, "concept", True, backend=backend, parts=[p.name for p in a.parts])
