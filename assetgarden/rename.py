"""Rename an asset id everywhere it is recorded: its group file (assets/<group>.yaml), the data folders (an asset and its parts),
the ids inside each state.json, the files already copied into the Godot project, the world sections
that place the asset (godot/world/sections/*.yaml), and the code that names it in quotes (the hedge, wall,
fence and gate in sections.py BOUNDARY_KINDS, the ground cover in cover.py, the bench woods, ...).

Built outputs (clean/, qa/, the Godot copy) carry the id in their file and texture names, so they are
deleted and the clean stage is reset; the next `ag run --only NEW` re-cleans from the kept meshes and
reassembles (no re-meshing, the geometry is identical). `ag rename` does that run for you by default.

Only the *id* changes. An approved asset stays approved: `reviewed_build` is dropped so the rebuild is
adopted as the approved build instead of showing up as "rebuilt since approved".
"""
from __future__ import annotations

import json
import re
import shutil
from dataclasses import dataclass, field
from pathlib import Path

from . import world
from .manifest import ROOT, Project, load_project, yaml_file_for
from .stages.godot_import import GODOT_PROJECT

ID_RE = re.compile(r"^[a-z0-9_]+$")
BUILT_STAGES = ("clean", "rig", "qa", "godot_import")  # state keys dropped; mesh/concept are kept
CODE_DIRS = (ROOT / "assetgarden", GODOT_PROJECT / "world", GODOT_PROJECT / "tools")  # searched for quoted ids


class RenameError(Exception):
    pass


@dataclass
class Plan:
    old: str
    new: str
    yaml_line: int
    yaml_path: Path | None = None                                    # the group file holding the entry
    folders: list[tuple[Path, Path]] = field(default_factory=list)   # (from, to), parent and parts
    delete_dirs: list[Path] = field(default_factory=list)            # built outputs under the *old* folders
    godot_files: list[Path] = field(default_factory=list)            # the old id's files in the Godot project
    section_files: list[Path] = field(default_factory=list)          # world sections that place this asset
    code_files: list[Path] = field(default_factory=list)             # code naming it in quotes (BOUNDARY_KINDS, ...)

    def describe(self) -> list[str]:
        where = f"{self.yaml_path.parent.name}/{self.yaml_path.name}" if self.yaml_path else "manifest"
        out = [f"{where}: id {self.old} -> {self.new} (line {self.yaml_line})"]
        out += [f"rename folder {a.name} -> {b.name}" for a, b in self.folders]
        out += [f"delete built outputs {d.parent.name}/{d.name}" for d in self.delete_dirs]
        out += [f"update ids and reset built stages in {b.name}/state.json" for _, b in self.folders]
        if self.godot_files:
            out.append(f"delete {len(self.godot_files)} file(s) in godot/assets belonging to {self.old}")
        out += [f"point world section {f.stem} at {self.new}.glb" for f in self.section_files]
        out += [f'update "{self.old}" in {_shown(f)}' for f in self.code_files]
        return out


def _shown(path: Path) -> str:
    try:
        return path.relative_to(ROOT).as_posix()
    except ValueError:
        return str(path)


def quoted_id(old: str) -> re.Pattern:
    """`old` as a whole quoted string ("old" or 'old'), as code names an asset."""
    return re.compile(rf"""(["']){re.escape(old)}\1""")


def swap_quoted(text: str, old: str, new: str) -> str:
    """Replace the quoted id `old` with `new`, keeping its quotes; longer ids are left alone."""
    return quoted_id(old).sub(lambda m: f"{m[1]}{new}{m[1]}", text)


def code_files(old: str, dirs=CODE_DIRS) -> list[Path]:
    """Python and GDScript files under `dirs` that name the asset in quotes."""
    pat, found = quoted_id(old), []
    for d in dirs:
        if d.is_dir():
            for f in sorted([*d.rglob("*.py"), *d.rglob("*.gd")]):
                if "__pycache__" not in f.parts and pat.search(f.read_text("utf-8")):
                    found.append(f)
    return found


def swap_ids(text: str, old: str, new: str) -> str:
    """Replace `old` where it is the whole id (or the id before `__part`), never inside a longer id."""
    return re.sub(rf"(?<![A-Za-z0-9_]){re.escape(old)}(?=__|(?![A-Za-z0-9_]))", new, text)


def godot_files(dest: Path, asset_id: str, all_ids: set[str]) -> list[Path]:
    """Files in godot/assets that belong to `asset_id`: `<id>.glb[.import]`, the textures Godot extracts from
    it (`<id>_<id>...png[.import]`, the texture names repeat the id) and the foliage atlas
    (`<id>_leaves_atlas.png`). Matching the whole pattern, not just the prefix, means renaming `well_stone`
    never touches `well_stone_gabled`'s files or leftovers of retired ids such as `well_stone_parts`."""
    if not dest.exists():
        return []
    longer = [i for i in all_ids if i != asset_id and i.startswith(asset_id)]
    mine = (f"{asset_id}.glb", f"{asset_id}_{asset_id}", f"{asset_id}_leaves_atlas")
    found = []
    for f in dest.iterdir():
        n = f.name
        if not any(n.startswith(p) for p in mine):
            continue
        if any(n.startswith(i + ".glb") or n.startswith(f"{i}_{i}") or n.startswith(f"{i}_leaves_atlas") for i in longer):
            continue
        found.append(f)
    return sorted(found)


def make_plan(project: Project, old: str, new: str, yaml_path: Path | None = None, code_dirs=CODE_DIRS) -> Plan:
    ids = {a.id for a in project.assets}
    if old not in ids:
        hint = " (parts are renamed with their asset)" if "__" in old else ""
        raise RenameError(f"unknown asset id: {old}{hint}")
    if not ID_RE.match(new) or "__" in new:
        raise RenameError(f"invalid new id {new!r}: lowercase letters, digits and single underscores only")
    if new == old:
        raise RenameError("old and new ids are the same")
    if new in ids:
        raise RenameError(f"{new} already exists in the manifest")
    yaml_path = yaml_path or yaml_file_for(old)
    if yaml_path is None:
        raise RenameError(f"could not find the line `id: {old},` in any assets/<group>.yaml")

    lines = yaml_path.read_text("utf-8").splitlines()
    pat = re.compile(rf"\bid:\s*{re.escape(old)}\s*,")
    hits = [i + 1 for i, ln in enumerate(lines) if pat.search(ln)]
    if len(hits) != 1:
        raise RenameError(f"expected `id: {old},` on exactly one line of {yaml_path.name}, found {len(hits)}; "
                          "write the entry with its id and status on one line")

    data = Path(project.config.data_root) / "assets"
    folders = [(d, data / (new + d.name[len(old):]))
               for d in sorted(data.glob(f"{old}*")) if d.name == old or d.name.startswith(old + "__")]
    clashes = [str(b) for _, b in folders if b.exists()]
    if clashes:
        raise RenameError(f"target folder(s) already exist: {', '.join(clashes)}")
    # a leftover folder named like the new id (e.g. from an old build) would be silently merged into
    stray = [p for p in data.glob(f"{new}*") if p.name == new or p.name.startswith(new + "__")]
    if stray:
        raise RenameError(f"data folder(s) already exist for {new}: {', '.join(p.name for p in stray)}")

    delete_dirs = [d / sub for d, _ in folders for sub in ("clean", "qa") if (d / sub).exists()]
    gf = godot_files(GODOT_PROJECT / "assets", old, ids)
    sections = [f for f in sorted(world.SECTIONS_DIR.glob("*.yaml")) if old in world.asset_refs(f)]         if world.SECTIONS_DIR.is_dir() else []
    return Plan(old, new, hits[0], yaml_path, folders, delete_dirs, gf, sections, code_files(old, code_dirs))


def apply_plan(plan: Plan, yaml_path: Path | None = None) -> None:
    yaml_path = yaml_path or plan.yaml_path
    original = yaml_path.read_text("utf-8")
    lines = original.splitlines(keepends=True)
    i = plan.yaml_line - 1
    lines[i] = re.sub(rf"\bid:(\s*){re.escape(plan.old)}(\s*,)", rf"id:\g<1>{plan.new}\g<2>", lines[i], count=1)
    yaml_path.write_text("".join(lines), "utf-8", newline="\n")
    try:
        load_project()  # the edited manifest must still validate
    except Exception:
        yaml_path.write_text(original, "utf-8", newline="\n")
        raise

    for d in plan.delete_dirs:
        shutil.rmtree(d, ignore_errors=True)
    for src, dst in plan.folders:
        src.rename(dst)
        st = dst / "state.json"
        if st.exists():
            data = json.loads(swap_ids(st.read_text("utf-8"), plan.old, plan.new))
            for key in (*BUILT_STAGES, "reviewed_build"):
                data.pop(key, None)
            st.write_text(json.dumps(data, indent=2), "utf-8", newline="\n")
    for f in plan.godot_files:
        f.unlink(missing_ok=True)
    if plan.section_files:
        world.rename_asset_refs(plan.old, plan.new)
    for f in plan.code_files:
        f.write_text(swap_quoted(f.read_text("utf-8"), plan.old, plan.new), "utf-8", newline="\n")
