"""Re-roll ONE part of a multi-part asset and leave every other part exactly as it is.

Why this exists: an asset's concept hash covers all of its part prompts, so editing one part's prompt marks the
whole asset's concept tier stale, and `ag run` would then wipe and re-roll every part (mesh output is not
repeatable, so approved parts would come out looking different). `ag reroll ASSET PART` instead
  1. adopts the new concept hash (the edit is accounted for, so `ag run` will not re-roll the other parts),
  2. moves that part to the next block of concept seeds, so it gets fresh images even if its prompt is unchanged,
  3. deletes only that part's concept images, raw mesh and cleaned output, and resets its stages,
  4. resets the parent to the concept stage, so the parent's own mesh stage does not skip the part.
The build then regenerates just that part, re-assembles the asset and re-runs QA and the Godot import.

Safety: only the concept tier is adopted. If the mesh tier is stale too (a part's category, size_m or tri_budget
changed), adopting it would hide edits to other parts and `ag run` would re-mesh every part, so the plan refuses
unless you say the edit was to this part (`adopt_mesh`). A stale clean tier (offset, rotate, scale, place) is
left alone: it only re-assembles.
"""
from __future__ import annotations

import shutil
from dataclasses import dataclass, field
from pathlib import Path

from .invalidate import input_hashes, stale_tiers
from .state import State


class RerollError(Exception):
    pass


@dataclass
class Plan:
    asset: str
    part: str
    part_id: str
    old_seed_base: int
    new_seed_base: int
    kind: str                                              # "mesh" or "foliage"
    adopt: list[str] = field(default_factory=list)         # hash tiers adopted: "concept" (+ "mesh" with adopt_mesh)
    part_dir: Path = Path(".")
    delete: list[Path] = field(default_factory=list)       # the part's own files and folders
    keep: list[str] = field(default_factory=list)          # the other parts, untouched

    def describe(self) -> list[str]:
        out = [f"re-roll {self.part_id} ({self.kind} part); keeping: {', '.join(self.keep) or 'nothing else'}"]
        if self.new_seed_base != self.old_seed_base:
            out.append(f"seeds: block starting at {self.old_seed_base} -> {self.new_seed_base}")
        else:
            out.append(f"seeds: unchanged (starting at {self.old_seed_base})")
        if self.adopt:
            out.append(f"adopt current manifest hash for: {', '.join(self.adopt)} (other parts will not be re-rolled)")
        out += [f"delete {self.part_id}/{p.relative_to(self.part_dir).as_posix()}" for p in self.delete]
        out.append(f"reset {self.part_id} to the concept stage and {self.asset} to concept (it rebuilds, re-assembles, re-runs QA)")
        return out


def make_plan(project, state: State, asset_id: str, part: str, *, same_seeds: bool = False,
              adopt_mesh: bool = False) -> Plan:
    a = next((x for x in project.assets if x.id == asset_id), None)
    if a is None:
        raise RerollError(f"unknown asset id: {asset_id}")
    if not a.parts:
        raise RerollError(f"{asset_id} is not built from parts; re-roll a whole asset by setting status: rejected "
                          "and running `ag run`")
    names = [p.name for p in a.parts]
    if part not in names:
        raise RerollError(f"{asset_id} has no part {part!r} (parts: {', '.join(names)})")
    if a.status == "rejected":
        raise RerollError(f"{asset_id} is rejected: `ag run` regenerates every part of a rejected asset. "
                          "Set its status back to pending first, then re-roll the part.")

    stale = stale_tiers(project, state, a)
    adopt = []
    if "concept" in stale:
        adopt.append("concept")
    if "mesh" in stale:
        if not adopt_mesh:
            raise RerollError(
                f"{asset_id}: mesh settings changed in its assets/<group>.yaml (a part's category, size_m or tri_budget). "
                f"`ag run` would re-mesh every part. If that edit was only to {part!r}, pass --adopt-mesh to take it "
                f"as part of this re-roll; otherwise revert the other edits first.")
        adopt.append("mesh")

    pid = f"{a.id}__{part}"
    pdir = state.asset_dir(pid)
    n = project.config.concept["seeds_per_asset"]
    old = state.seed_base(pid)
    delete = [d for d in (pdir / "concept", pdir / "mesh" / "raw.glb", pdir / "clean") if d.exists()]
    kind = next(p.kind for p in a.parts if p.name == part)
    return Plan(a.id, part, pid, old, old if same_seeds else old + n, kind, adopt, pdir, delete,
                [n_ for n_ in names if n_ != part])


def apply_plan(project, state: State, plan: Plan) -> None:
    a = next(x for x in project.assets if x.id == plan.asset)
    if plan.adopt:  # take the new hash for those tiers only; anything else that is stale stays stale
        data = state.get(a.id)
        now = input_hashes(project, a)
        data.setdefault("inputs", {}).update({t: now[t] for t in plan.adopt})
        state.write(a.id, data)
    for p in plan.delete:
        shutil.rmtree(p, ignore_errors=True) if p.is_dir() else p.unlink(missing_ok=True)
    pd = state.get(plan.part_id)
    pd.pop("concept", None)
    state.write(plan.part_id, pd)
    state.set_seed_base(plan.part_id, plan.new_seed_base)
    state.reset(plan.part_id, "concept")
    state.reset(plan.asset, "concept")  # else the parent's mesh stage is "done" and skips the part
