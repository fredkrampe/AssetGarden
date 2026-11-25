"""Review tracking: which assets still need your eyes, and editing `status` in assets/<group>.yaml.

An asset "needs review" when its status is pending or rejected, or when it is approved but was
rebuilt after that approval (e.g. you resized it, or a rebuild produced a new mesh).

How "rebuilt since approved" is known: state.json keeps
  seen_status    - the status we last saw in the manifest
  reviewed_build - the Godot-import time of the build you approved
Whenever the status is observed (ag status / zoo / review / run) and has just become `approved`,
the current build is recorded as the approved one; a later import with a newer time means the asset
changed since. Assets approved before this existed get their current build adopted as the baseline.
"""
from __future__ import annotations

import re
from pathlib import Path

from .manifest import Asset, Project, yaml_file_for
from .state import State


def _import_at(state: State, a: Asset) -> str | None:
    imp = state.get(a.id).get("godot_import", {})
    return imp.get("at") if imp.get("ok") else None  # ISO timestamps compare correctly as strings


def observe(project: Project, state: State) -> set[str]:
    """Record seen statuses and return the ids that are approved but rebuilt since approval."""
    rebuilt: set[str] = set()
    for a in project.assets:
        data = state.get(a.id)
        at = _import_at(state, a)
        changed = False
        if data.get("seen_status") != a.status:
            data["seen_status"] = a.status
            changed = True
            if a.status == "approved" and at:  # just approved: this build is the one you approved
                data["reviewed_build"] = at
        if a.status == "approved" and at:
            if "reviewed_build" not in data:
                data["reviewed_build"] = at  # approved before tracking existed: adopt as baseline
                changed = True
            elif at > data["reviewed_build"]:
                rebuilt.add(a.id)
        if changed:
            state.write(a.id, data)
    return rebuilt


def mark_reviewed(state: State, a: Asset) -> None:
    """Acknowledge the current build as reviewed (call after setting status to approved)."""
    data = state.get(a.id)
    at = _import_at(state, a)
    if at:
        data["reviewed_build"] = at
    data["seen_status"] = "approved"
    state.write(a.id, data)


def needs_review(a: Asset, rebuilt: set[str]) -> bool:
    return a.status in ("pending", "rejected") or a.id in rebuilt


def set_status(asset_id: str, new: str, path: Path | None = None) -> bool:
    """Set `status:` on the asset's line in its group file (adding it if missing), keeping comments."""
    path = path or yaml_file_for(asset_id)
    if path is None:
        return False
    lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
    id_pat = re.compile(rf"\bid:\s*{re.escape(asset_id)}\s*,")
    for i, line in enumerate(lines):
        if not id_pat.search(line):
            continue
        if re.search(r"\bstatus:\s*\w+", line):
            lines[i] = re.sub(r"\bstatus:\s*\w+", lambda _: f"status: {new}", line, count=1)
        else:
            lines[i] = id_pat.sub(lambda m: f"{m.group(0)} status: {new},", line, count=1)
        path.write_text("".join(lines), encoding="utf-8", newline="\n")
        return True
    return False
