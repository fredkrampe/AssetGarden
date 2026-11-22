"""The world map (world.yaml) and its sections (godot/world/sections/<name>.tscn).

`ag world` validates the map, checks that every asset a section uses is in the Godot project, writes
godot/world/world.json for the Godot side, and opens the world. Connector matching between neighbours is
checked in Godot (godot/world/world.gd), which can read the section scenes. Conventions: docs/sections.md.
"""
from __future__ import annotations

import json
import re
from pathlib import Path

import yaml
from pydantic import BaseModel, Field, model_validator

from .manifest import NAME_RE, ROOT

GODOT_WORLD = ROOT / "godot" / "world"
SECTIONS_DIR = GODOT_WORLD / "sections"
ASSET_REF = re.compile(r'path="res://assets/([a-z0-9_]+)\.glb"')


class SectionEntry(BaseModel):
    name: str = Field(pattern=NAME_RE)
    grid: tuple[int, int]
    description: str = ""


class World(BaseModel):
    tile_m: float = 48.0
    sections: list[SectionEntry]

    @model_validator(mode="after")
    def _check(self) -> "World":
        names = [s.name for s in self.sections]
        dupes = sorted({n for n in names if names.count(n) > 1})
        if dupes:
            raise ValueError(f"section listed twice: {dupes}")
        cells: dict[tuple[int, int], str] = {}
        for s in self.sections:
            if s.grid in cells:
                raise ValueError(f"sections {cells[s.grid]} and {s.name} are both at grid {list(s.grid)}")
            cells[s.grid] = s.name
        return self


def load_world(root: Path = ROOT) -> World:
    return World(**yaml.safe_load((root / "world.yaml").read_text("utf-8")))


def section_file(name: str, sections_dir: Path = SECTIONS_DIR) -> Path:
    return sections_dir / f"{name}.tscn"


def asset_refs(tscn: Path) -> list[str]:
    """Asset ids a section scene instances (from its res://assets/<id>.glb references)."""
    return sorted(set(ASSET_REF.findall(tscn.read_text("utf-8"))))


def problems(world: World, imported: set[str], known: set[str], sections_dir: Path = SECTIONS_DIR) -> list[str]:
    """What stops the world from opening: missing section scenes, unknown or unimported assets."""
    out = []
    for s in world.sections:
        f = section_file(s.name, sections_dir)
        if not f.exists():
            out.append(f"{s.name}: no scene at {f.relative_to(ROOT) if f.is_relative_to(ROOT) else f}")
            continue
        for a in asset_refs(f):
            if a not in known:
                out.append(f"{s.name}: uses {a}, which is not in assets/*.yaml (renamed or removed?)")
            elif a not in imported:
                out.append(f"{s.name}: uses {a}, which is not imported yet (`ag run --only {a}`)")
    return out


def write_json(world: World, dest: Path = GODOT_WORLD / "world.json") -> None:
    data = {"tile_m": world.tile_m,
            "sections": [{"name": s.name, "grid": list(s.grid), "description": s.description} for s in world.sections]}
    dest.write_text(json.dumps(data, indent=2), "utf-8")


def rename_asset_refs(old: str, new: str, sections_dir: Path = SECTIONS_DIR) -> list[Path]:
    """Point every section at an asset's new id (called by `ag rename`). Returns the files changed."""
    changed = []
    if not sections_dir.is_dir():
        return changed
    pat = re.compile(rf'res://assets/{re.escape(old)}\.glb"')
    for f in sorted(sections_dir.glob("*.tscn")):
        text = f.read_text("utf-8")
        new_text = pat.sub(f'res://assets/{new}.glb"', text)
        new_text = re.sub(rf'id="a_{re.escape(old)}"', f'id="a_{new}"', new_text)
        new_text = re.sub(rf'ExtResource\("a_{re.escape(old)}"\)', f'ExtResource("a_{new}")', new_text)
        if new_text != text:
            f.write_text(new_text, "utf-8")
            changed.append(f)
    return changed
