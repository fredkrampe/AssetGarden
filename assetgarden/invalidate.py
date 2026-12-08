"""Decide which assets need rebuilding: `rejected` status, and manifest edits made after a build.

Each asset's build inputs are hashed per tier and stored in state.json under "inputs":
  concept -> the composed concept prompt   (change => regenerate everything)
  mesh    -> category                      (change => redo mesh onward; texture size differs)
  clean   -> size_m + emissive rules + decal + color_match + metal   (change => redo clean onward)
  rig     -> the `rig` spec, only for assets that have one (change => redo rig onward)
The first time an asset is seen its current values are adopted as the baseline, so assets built
before this existed are not reported stale.
"""
from __future__ import annotations

import hashlib
import json
import re
import shutil

from .manifest import Asset, Project, concept_prompt, yaml_file_for
from .state import State

TIERS = ("concept", "mesh", "clean", "rig")  # earliest stage each tier invalidates


def _h(obj) -> str:
    return hashlib.sha1(json.dumps(obj, sort_keys=True, default=str).encode()).hexdigest()[:12]


# Which Part fields feed each hash. This is an ALLOW-list on purpose: a field added to Part later is ignored
# by the hashes until somebody lists it here, so adding one can never mark the whole library stale (mesh
# output is not repeatable, so a surprise re-mesh changes approved assets). Everything else about a part
# either has its own, narrower rule in input_hashes() (offset, rotate, scale, orient, place, collide, despeckle,
# lobe_units) or only
# affects the concept images (prompt).
# The cards/card_size_m/center/radius/rng_seed/lobes entries for mesh parts are legacy: they never differ
# from their defaults on a mesh part, and are kept so every existing hash stays byte-identical.
MESH_PART_FIELDS = ("name", "kind", "category", "size_m", "tri_budget",
                    "cards", "card_size_m", "center", "radius", "rng_seed", "lobes")
FOLIAGE_PART_FIELDS = ("name", "kind", "category", "size_m", "tri_budget", "despeckle",
                       "cards", "card_size_m", "center", "radius", "rng_seed", "lobes")


def _parts(a: Asset, kind: str, fields: tuple[str, ...]) -> list:
    return [p.model_dump(include=set(fields)) for p in a.parts or [] if p.kind == kind]


def input_hashes(project: Project, a: Asset) -> dict[str, str]:
    out = _base_hashes(project, a)
    if a.rig is not None:  # only rigged assets have a rig hash, so every other asset's hashes stay as they were
        out["rig"] = _h(a.rig.model_dump())
    return out


def _base_hashes(project: Project, a: Asset) -> dict[str, str]:
    # Part specs are appended only when present, so assets without parts keep their old hashes.
    return {
        "concept": _h([concept_prompt(project.style, a)] + [[p.name, p.prompt] for p in a.parts or []]
                      if a.parts else concept_prompt(project.style, a)),
        "mesh": _h([a.category, _parts(a, "mesh", MESH_PART_FIELDS)] if a.parts else a.category),
        # decal is appended only when set, so assets built before it existed keep their old hash
        "clean": _h([a.size_m, [r.model_dump() for r in a.emissive] if a.emissive is not None else None]
                    + ([a.decal.model_dump()] if a.decal else [])
                    + ([{"despeckle": a.despeckle.model_dump()}] if a.despeckle else [])
                    + ([{"color_match": a.color_match.model_dump()}] if a.color_match else [])
                    + ([{"metal": True}] if a.metal else [])
                    + ([{"part_despeckle": [p.despeckle.model_dump() if p.despeckle else None for p in a.parts]}]
                       if any(p.despeckle for p in a.parts or []) else [])
                    + ([_parts(a, "foliage", FOLIAGE_PART_FIELDS)] if a.parts else [])
                    # placement only matters when assembling, so it re-assembles but never re-meshes
                    + ([{"offset": [list(p.offset) for p in a.parts]}]
                       if any(any(p.offset) for p in a.parts or []) else [])
                    + ([{"rotate": [list(p.rotate) for p in a.parts]}]
                       if any(any(p.rotate) for p in a.parts or []) else [])
                    # appended only when some part is stretched, so every existing hash stays put
                    + ([{"scale": [list(p.scale) for p in a.parts]}]
                       if any(tuple(p.scale) != (1.0, 1.0, 1.0) for p in a.parts or []) else [])
                    # relative placement likewise: only appended when some part uses it
                    + ([{"place": [p.place.model_dump() if p.place else None for p in a.parts]}]
                       if any(p.place for p in a.parts or []) else [])
                    + ([{"orient": [p.orient for p in a.parts]}]
                       if any(p.orient for p in a.parts or []) else [])
                    # collision left out of a part: only appended when some part does it
                    + ([{"collide": [p.collide for p in a.parts]}]
                       if any(not p.collide for p in a.parts or []) else [])
                    # lobe units are appended only when not the default, so existing hashes stay put
                    + ([{"lobe_units": [p.lobe_units for p in a.parts]}]
                       if any(p.lobe_units != "height" for p in a.parts or []) else [])),
    }


def _stored(state: State, a: Asset, project: Project) -> dict[str, str]:
    data = state.get(a.id)
    if "inputs" not in data:
        data["inputs"] = input_hashes(project, a)  # baseline
        state.write(a.id, data)
    return data["inputs"]


def stale_tiers(project: Project, state: State, a: Asset) -> list[str]:
    stored, now = _stored(state, a, project), input_hashes(project, a)
    return [t for t in TIERS if stored.get(t) != now.get(t)]


def _wipe(state: State, a: Asset, from_tier: str) -> None:
    # A multi-part asset's parts are separate internal assets with their own folders and state.
    # Part cleans depend only on the part's own inputs, so a `clean`-tier change just reassembles.
    for w in ([a, *a.part_assets()] if from_tier not in ("clean", "rig") else [a]):
        d = state.asset_dir(w.id)
        if from_tier == "concept":
            shutil.rmtree(d / "concept", ignore_errors=True)
            data = state.get(w.id)
            data.pop("concept", None)
            state.write(w.id, data)
        if from_tier in ("concept", "mesh"):
            (d / "mesh" / "raw.glb").unlink(missing_ok=True)
        state.reset(w.id, {"concept": "concept", "mesh": "mesh", "clean": "clean", "rig": "rig"}[from_tier])


def _set_yaml_status(asset_id: str, old: str, new: str) -> bool:
    """Edit `status: <old>` -> `status: <new>` on the asset's line, keeping comments/formatting."""
    path = yaml_file_for(asset_id)
    if path is None:
        return False
    lines = path.read_text("utf-8").splitlines(keepends=True)
    for i, line in enumerate(lines):
        if re.search(rf"\bid:\s*{re.escape(asset_id)}\s*,", line):
            new_line, n = re.subn(rf"\bstatus:\s*{old}\b", f"status: {new}", line)
            if n:
                lines[i] = new_line
                path.write_text("".join(lines), "utf-8", newline="\n")
                return True
            return False
    return False


def apply(project: Project, state: State, assets: list[Asset], log=print) -> None:
    """Reset what must be rebuilt so the normal stages pick it up. Called by `ag run`."""
    n_seeds = project.config.concept["seeds_per_asset"]
    for a in assets:
        stale = stale_tiers(project, state, a)
        if a.status == "rejected":
            # Same seeds give the same images, so move to a fresh block of seeds (unless the prompt
            # changed, which already yields new images from the same seeds).
            prior = {w.id: state.seed_base(w.id) for w in [a, *a.part_assets()]}  # read before the wipe
            _wipe(state, a, "concept")
            for wid, old in prior.items():
                base = 0 if "concept" in stale else old + n_seeds
                state.set_seed_base(wid, base)
                log(f"[reject] {wid}: regenerating from seed {base}")
            if not _set_yaml_status(a.id, "rejected", "pending"):
                log(f"[reject] {a.id}: could not reset `status` in its assets/<group>.yaml; set it to pending yourself")
        elif stale:
            first = stale[0]
            _wipe(state, a, first)
            if first == "concept":
                for w in [a, *a.part_assets()]:
                    state.set_seed_base(w.id, 0)
            log(f"[stale] {a.id}: {', '.join(stale)} changed in the manifest; rebuilding from {first}")
        else:
            continue
        data = state.get(a.id)
        data["inputs"] = input_hashes(project, a)
        state.write(a.id, data)
