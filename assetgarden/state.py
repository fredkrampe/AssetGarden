"""Per-asset, per-stage status records so runs are resumable."""
from __future__ import annotations

import json
import time
from pathlib import Path

STAGES = ["concept", "mesh", "clean", "rig", "qa", "godot_import"]  # names match assetgarden/stages modules


class State:
    def __init__(self, data_root: Path):
        self.data_root = Path(data_root)

    def asset_dir(self, asset_id: str) -> Path:
        d = self.data_root / "assets" / asset_id
        d.mkdir(parents=True, exist_ok=True)
        return d

    def _file(self, asset_id: str) -> Path:
        return self.asset_dir(asset_id) / "state.json"

    def get(self, asset_id: str) -> dict:
        f = self._file(asset_id)
        return json.loads(f.read_text("utf-8")) if f.exists() else {}

    def write(self, asset_id: str, data: dict) -> None:
        self._file(asset_id).write_text(json.dumps(data, indent=2), encoding="utf-8", newline="\n")

    def seed_base(self, asset_id: str) -> int:
        """First concept seed for this asset; moves up when an asset is rejected and regenerated."""
        return self.get(asset_id).get("seed_base", 0)

    def set_seed_base(self, asset_id: str, base: int) -> None:
        data = self.get(asset_id)
        data["seed_base"] = base
        self.write(asset_id, data)

    def chosen_seed(self, asset_id: str) -> int:
        return self.get(asset_id).get("concept", {}).get("chosen_seed", self.seed_base(asset_id))

    def done(self, asset_id: str, stage: str) -> bool:
        return self.get(asset_id).get(stage, {}).get("ok", False)

    def mark(self, asset_id: str, stage: str, ok: bool, **info) -> None:
        data = self.get(asset_id)
        data[stage] = {"ok": ok, "at": time.strftime("%Y-%m-%dT%H:%M:%S"), **info}
        self._file(asset_id).write_text(json.dumps(data, indent=2), encoding="utf-8", newline="\n")

    def mark_new(self, asset_id: str, stage: str, ok: bool, **info) -> None:
        """Like mark(), but leaves a stage that is already done alone. A stage that runs over a mix of assets (one
        part just re-rolled, its siblings not) would otherwise overwrite the siblings' records with a bare
        "ok": their mesh pipeline_type / peak_gb (QA names a 512 fallback from it) and a seed chosen with `ag pick`."""
        if not self.done(asset_id, stage):
            self.mark(asset_id, stage, ok, **info)

    def reset(self, asset_id: str, from_stage: str = "concept") -> None:
        data = self.get(asset_id)
        for s in STAGES[STAGES.index(from_stage):]:
            data.pop(s, None)
        self._file(asset_id).write_text(json.dumps(data, indent=2), encoding="utf-8", newline="\n")
