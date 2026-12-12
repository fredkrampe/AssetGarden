"""The world map (world.yaml) and its sections (godot/world/sections/<name>.yaml, see sections.py).

`ag world` validates the map, checks that every asset a section uses is in the Godot project, builds each
section's .tscn from its YAML, writes godot/world/world.json for the Godot side, and opens the world. Connector matching between neighbours is
checked in Godot (godot/world/world.gd), which can read the section scenes. Conventions: docs/sections.md.
"""
from __future__ import annotations

import json
from pathlib import Path

import yaml
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from . import sections, terrain
from .terrain import Terrain
from .manifest import NAME_RE, ROOT

GODOT_WORLD = ROOT / "godot" / "world"
SECTIONS_DIR = GODOT_WORLD / "sections"
HOVERING_FILE = ".hovering.json"  # props left in the air after seating, by section (build_scenes writes it)


class SectionEntry(BaseModel):
    name: str = Field(pattern=NAME_RE)
    grid: tuple[int, int]
    title: str = ""  # the name as written, where capitalising the id gets it wrong ("God's Acre")
    description: str = ""


# The optional game systems (godot/world/world.gd OPTIONAL_SYSTEMS); the rest (walker, sections, terrain, water,
# daylight, weather, map, photos, the picker, Q interactions and finds, events, sounds, the editor link) always run.
OPTIONAL_SYSTEMS = ("night_lights", "signposts", "birds", "critters", "folk", "smoke", "tracks", "season_life",
                    "storm", "shelter", "field_guide", "progress", "year", "flight")
HEX_RE = r"^#[0-9a-fA-F]{6}$"


class Environment(BaseModel):
    """world.yaml `environment:`: how this world's light and ground differ from AssetGarden's. Tints multiply the
    daylight's colours (white = unchanged); the scales multiply its haze, cloud cover and stars (world.gd
    _environment_light). The defaults are AssetGarden's look."""
    model_config = ConfigDict(extra="forbid")
    sun_tint: str = Field(default="#ffffff", pattern=HEX_RE)
    sky_tint: str = Field(default="#ffffff", pattern=HEX_RE)
    fog_tint: str = Field(default="#ffffff", pattern=HEX_RE)
    cloud_tint: str = Field(default="#ffffff", pattern=HEX_RE)
    haze: float = Field(default=1.0, ge=0)
    clouds: float = Field(default=1.0, ge=0)
    stars: float = Field(default=1.0, ge=0)
    gravity: float = Field(default=9.8, gt=0)  # m/s2 (walker.gd)
    jump_speed: float = Field(default=4.5, gt=0)  # m/s


class World(BaseModel):
    tile_m: float = 48.0
    terrain: Terrain = Terrain()
    # The optional systems this world runs (OPTIONAL_SYSTEMS); left out = all of them.
    systems: list[str] | None = None
    environment: Environment = Environment()
    sections: list[SectionEntry]

    @field_validator("systems")
    @classmethod
    def _known_systems(cls, v):
        bad = sorted(set(v or []) - set(OPTIONAL_SYSTEMS))
        if bad:
            raise ValueError(f"unknown systems {bad}; optional systems are: {', '.join(OPTIONAL_SYSTEMS)}")
        return v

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
    """The section's source, <name>.yaml (its scene, <name>.tscn, is built from it)."""
    return sections_dir / f"{name}.yaml"


def asset_refs(path: Path) -> list[str]:
    """Asset ids a section places."""
    return sorted(sections.load(path).asset_ids())


def problems(world: World, imported: set[str], known: set[str], sections_dir: Path = SECTIONS_DIR,
             ground: terrain.World | None = None) -> list[str]:
    """What stops the world from opening: missing or invalid sections, unknown or unimported assets, lakes
    that are dry or spill. `ground`: terrain_world's result, if the caller has it already."""
    out = []
    try:
        ground = ground or terrain_world(world, load_sections(world, sections_dir))
        for lk in world.terrain.lakes:
            try:
                terrain.flood(ground, lk)
            except ValueError as e:
                out.append(f"world.yaml: {e}")
    except Exception:
        pass  # a section file that does not load: reported below
    for s in world.sections:
        f = section_file(s.name, sections_dir)
        if not f.exists():
            out.append(f"{s.name}: no section file at {f.relative_to(ROOT) if f.is_relative_to(ROOT) else f}"
                       f" (`ag edit {s.name}` starts one)")
            continue
        try:
            sec = sections.load(f)
        except Exception as e:
            out.append(f"{s.name}: {f.name}: {e}")
            continue
        if sec.name != s.name:
            out.append(f"{s.name}: {f.name} says name: {sec.name}")
        for a in sorted(sec.asset_ids()):
            if a not in known:
                out.append(f"{s.name}: uses {a}, which is not in assets/*.yaml (renamed or removed?)")
            elif a not in imported:
                out.append(f"{s.name}: uses {a}, which is not imported yet (`ag run --only {a}`)")
    return out


def warnings(world: World, sections_dir: Path = SECTIONS_DIR, ground: terrain.World | None = None) -> list[str]:
    """Things worth fixing that do not stop the world opening (connector off the edge, no walk path, a stream
    running on into a lake). `ground`: terrain_world's result, if the caller has it (the stream check needs it)."""
    out = []
    for s in world.sections:
        f = section_file(s.name, sections_dir)
        if f.exists():
            out += [f"{s.name}: {msg}" for msg in sections.load(f).problems()]
    if ground is not None:
        try:
            lakes = lake_areas(world, ground)
        except ValueError:
            lakes = []  # a dry or spilling lake: problems() reports it
        for stream, lake, m, (x, z) in terrain.streams_into_lakes(ground, lakes):
            col, row = round(x / sections.TILE_M), round(-z / sections.TILE_M)
            entry = next((s for s in world.sections if tuple(s.grid) == (col, row)), None)
            where = (f"{entry.name}: " if entry else "") + f"stream {stream}"
            if entry:
                ox, oz = origin(entry)
                where += f" (ends at {x - ox:.0f}, {z - oz:.0f})"
            out.append(f"{where} runs {m:.0f} m on under lake {lake}: it shows as a dark tongue in the water; "
                       "end it at the shore")
    hover_file = sections_dir / HOVERING_FILE
    if hover_file.exists():  # written by the last build_scenes
        for name, props in sorted(json.loads(hover_file.read_text("utf-8")).items()):
            worst = sorted(props, key=lambda p: -p[3])
            listed = ", ".join(f"{a} at ({x:g}, {z:g}) {h:g} m" for a, x, z, h in worst[:4])
            more = f" and {len(worst) - 4} more" if len(worst) > 4 else ""
            out.append(f"{name}: {len(worst)} prop(s) still in the air on the slope: {listed}{more}")
    return out


GRID_STEPS = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}  # rows run north
FAR_STEP_M = 12.0     # the hills beyond the built world: one height every 12 m (tile edges fall on the grid)...
FAR_REACH_M = 720.0   # ...out to this far past the built world's edge


def origin(entry: SectionEntry) -> tuple[float, float]:
    """A section's centre in Godot's world frame (rows run north, which is -z)."""
    return entry.grid[0] * sections.TILE_M, -entry.grid[1] * sections.TILE_M


def load_sections(world: World, sections_dir: Path = SECTIONS_DIR) -> dict[str, sections.Section]:
    """The sections in world.yaml that have a file, by name."""
    out = {}
    for s in world.sections:
        f = section_file(s.name, sections_dir)
        if f.exists():
            out[s.name] = sections.load(f)
    return out


def neighbour_themes(world: World, name: str, loaded: dict[str, sections.Section]) -> dict[str, str]:
    """{edge: theme} of the sections next to `name` (edges with no section are left out)."""
    me = next(s for s in world.sections if s.name == name)
    out = {}
    for edge, (dx, dy) in GRID_STEPS.items():
        other = next((s for s in world.sections if tuple(s.grid) == (me.grid[0] + dx, me.grid[1] + dy)), None)
        if other is not None and other.name in loaded:
            out[edge] = loaded[other.name].theme
    return out


def terrain_world(world: World, loaded: dict[str, sections.Section]) -> terrain.World:
    """The world's height function, levelled under every section's roads and buildings and cut by its streams."""
    lv, streams = [], []
    for s in world.sections:
        if s.name in loaded:
            lv += terrain.levellers_for(loaded[s.name], origin(s))
            streams += terrain.streams_for(loaded[s.name], origin(s))
    return terrain.World(world.terrain, lv, streams)


def lake_areas(world: World, ground: terrain.World) -> list[terrain.LakeArea]:
    """Where each lake in world.yaml lies (raises ValueError for a dry or spilling lake; `problems` reports it)."""
    return [terrain.flood(ground, lk) for lk in world.terrain.lakes]


def scene_text(world: World, name: str, loaded: dict[str, sections.Section],
               ground: terrain.World | None = None, lakes: list[terrain.LakeArea] | None = None,
               hover_out: list | None = None) -> str:
    """The .tscn for section `name` (its data from `loaded`, which may hold an unsaved edit). `hover_out`
    collects [asset id, x, z, metres] of props left in the air after seating (seating.py)."""
    entry = next(s for s in world.sections if s.name == name)
    ground = ground or terrain_world(world, loaded)
    lakes = lake_areas(world, ground) if lakes is None else lakes
    return sections.build_tscn(loaded[name], neighbour_themes(world, name, loaded),
                               tile_ground=terrain.sample_tile(ground, origin(entry)),
                               lakes=lakes, origin=origin(entry), streams=ground.beds, hover_out=hover_out)


def build_scenes(world: World, sections_dir: Path = SECTIONS_DIR, ground: terrain.World | None = None) -> list[Path]:
    """Write each section's .tscn from its YAML (only when it changed). Returns the scenes written.
    `ground`: terrain_world's result, if the caller has it already."""
    written = []
    stamp_file = sections_dir / ".scenes_stamp"
    stamp = _inputs_stamp(world, sections_dir)
    if (stamp_file.exists() and stamp_file.read_text("utf-8") == stamp
            and all(section_file(s.name, sections_dir).with_suffix(".tscn").exists() for s in world.sections)):
        return written  # nothing they are built from has changed since the last build
    loaded = load_sections(world, sections_dir)
    ground = ground or terrain_world(world, loaded)
    lakes = lake_areas(world, ground)
    names = [s.name for s in world.sections if s.name in loaded]
    built = _scene_texts(world, names, loaded, ground, lakes)
    texts = [t for t, _ in built]
    hovering = {n: h for n, (_, h) in zip(names, built) if h}
    (sections_dir / HOVERING_FILE).write_text(json.dumps(hovering, indent=1, sort_keys=True), "utf-8", newline="\n")
    for name, text in zip(names, texts):
        dest = section_file(name, sections_dir).with_suffix(".tscn")
        if not dest.exists() or dest.read_text("utf-8") != text:
            dest.write_text(text, "utf-8", newline="\n")
            written.append(dest)
    stamp_file.write_text(stamp, "utf-8", newline="\n")
    return written


def _inputs_stamp(world: World, sections_dir: Path) -> str:
    """A hash of everything the section scenes are built from: the world map, every section file, the asset
    manifests, the imported assets, and this package's code."""
    import hashlib
    from .manifest import asset_files
    h = hashlib.sha256(world.model_dump_json().encode())
    files = [section_file(s.name, sections_dir) for s in world.sections]
    files += list(asset_files(ROOT)) + sorted(Path(__file__).parent.glob("*.py"))
    for f in files:
        h.update(f.name.encode())
        h.update(f.read_bytes() if f.exists() else b"-")
    # which assets are imported, and each one's size and time: a re-meshed asset seats differently (seating.py)
    h.update(",".join(f"{f.stem}:{f.stat().st_size}:{f.stat().st_mtime_ns}"
                      for f in sorted((ROOT / "godot" / "assets").glob("*.glb"))).encode())
    return h.hexdigest()


_job: tuple | None = None  # a build_scenes worker's (world, loaded, ground, lakes)


def _start_worker(*job) -> None:
    global _job
    _job = job


def _scene_and_hover(world: World, name: str, loaded, ground, lakes) -> tuple[str, list]:
    hover: list = []
    return scene_text(world, name, loaded, ground, lakes, hover), hover


def _worker_scene(name: str) -> tuple[str, list]:
    return _scene_and_hover(*_job[:1], name, *_job[1:])


def _scene_texts(world: World, names: list[str], loaded, ground, lakes) -> list[tuple[str, list]]:
    """(scene_text, props left in the air) for each of `names`. Sampling a tile's ground is most of the work and the tiles do not depend
    on each other, so a big world is built on all the cores (the scenes come out exactly the same)."""
    import os
    workers = min(len(names) // 4, (os.cpu_count() or 1) - 1, 12)
    if workers < 2:
        return [_scene_and_hover(world, n, loaded, ground, lakes) for n in names]
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(workers, initializer=_start_worker, initargs=(world, loaded, ground, lakes)) as pool:
        return list(pool.map(_worker_scene, names, chunksize=2))


def far_terrain(world: World, ground: terrain.World) -> dict:
    """Heights for the land round the built world, on a FAR_STEP_M grid, for world.gd: {origin [x, z] of the
    north-west corner, step, count [x, z], heights row by row from the north}."""
    xs = [origin(s)[0] for s in world.sections] or [0.0]
    zs = [origin(s)[1] for s in world.sections] or [0.0]
    half = sections.TILE_M / 2
    x0, x1 = min(xs) - half - FAR_REACH_M, max(xs) + half + FAR_REACH_M
    z0, z1 = min(zs) - half - FAR_REACH_M, max(zs) + half + FAR_REACH_M
    nx, nz = int(round((x1 - x0) / FAR_STEP_M)) + 1, int(round((z1 - z0) / FAR_STEP_M)) + 1
    hs = [round(ground.natural(x0 + i * FAR_STEP_M, z0 + j * FAR_STEP_M), 2) for j in range(nz) for i in range(nx)]
    return {"origin": [x0, z0], "step": FAR_STEP_M, "count": [nx, nz], "heights": hs}


def write_json(world: World, dest: Path = GODOT_WORLD / "world.json", sections_dir: Path = SECTIONS_DIR,
               ground: terrain.World | None = None) -> None:
    ground = ground or terrain_world(world, load_sections(world, sections_dir))
    data = {"tile_m": world.tile_m,
            "sections": [{"name": s.name, "grid": list(s.grid), "title": s.title, "description": s.description}
                         for s in world.sections],
            "systems": list(OPTIONAL_SYSTEMS) if world.systems is None else world.systems,
            "environment": world.environment.model_dump(),
            "far_terrain": far_terrain(world, ground),
            "lakes": [{"name": lk.name, "level": lk.level, "rect": list(lk.rect), "wade_depth": terrain.WADE_DEPTH_M}
                      for lk in lake_areas(world, ground)]}
    dest.write_text(json.dumps(data, indent=2), "utf-8", newline="\n")
    if dest == GODOT_WORLD / "world.json":  # the real world (not a test's): its sounds too
        from . import sounds
        sounds.build()


def rename_asset_refs(old: str, new: str, sections_dir: Path = SECTIONS_DIR) -> list[Path]:
    """Point every section at an asset's new id (called by `ag rename`). Returns the files changed.
    The scenes pick the change up when `ag world` next builds them."""
    changed = []
    if not sections_dir.is_dir():
        return changed
    for f in sorted(sections_dir.glob("*.yaml")):
        sec = sections.load(f)
        if not any(p.id == old for p in sec.props):
            continue
        for p in sec.props:
            if p.id == old:
                p.id = new
        sections.save(sec, f)
        changed.append(f)
    return changed


# ------------------------------------------------------------------------------------------- new sections
SIDES = {"east": (1, 0), "west": (-1, 0), "north": (0, 1), "south": (0, -1)}  # grid steps; rows run north
OPPOSITE = {"east": "west", "west": "east", "north": "south", "south": "north"}


def new_section(world: World, name: str, next_to: str, side: str, theme: str = "",
                sections_dir: Path = SECTIONS_DIR) -> tuple[SectionEntry, sections.Section]:
    """A new, empty section on `side` of `next_to`, with a connector facing each of the neighbour's
    connectors on the shared edge (same offset, width and kind), so the roads meet. Nothing is written."""
    if any(s.name == name for s in world.sections) or section_file(name, sections_dir).exists():
        raise ValueError(f"there is already a section called {name}")
    base = next((s for s in world.sections if s.name == next_to), None)
    if base is None:
        raise ValueError(f"no section {next_to!r} in world.yaml")
    if side not in SIDES:
        raise ValueError(f"side must be one of {', '.join(SIDES)}")
    dx, dy = SIDES[side]
    grid = (base.grid[0] + dx, base.grid[1] + dy)
    taken = next((s.name for s in world.sections if tuple(s.grid) == grid), None)
    if taken:
        raise ValueError(f"grid {list(grid)} ({side} of {next_to}) is taken by {taken}")
    connectors = []
    f = section_file(next_to, sections_dir)
    if f.exists():
        for c in sections.load(f).connectors:
            if c.edge() != side:
                continue
            x, z = c.at
            at = (-x, z) if side in ("east", "west") else (x, -z)  # the same point, seen from the new tile
            connectors.append(sections.Connector(name=OPPOSITE[side].capitalize() + (c.name if c.name.lower() != side else ""),
                                                 at=at, width=c.width, kind=c.kind))
    return SectionEntry(name=name, grid=grid), sections.Section(name=name, theme=theme, connectors=connectors)


def add_to_world_yaml(entry: SectionEntry, root: Path = ROOT) -> None:
    """Append the section to world.yaml as one line, keeping the file's comments and layout."""
    path = root / "world.yaml"
    text = path.read_text("utf-8")
    desc = entry.description.replace('"', "'")
    title = f'title: "{entry.title}", ' if entry.title else ""
    line = f'  - {{ name: {entry.name}, grid: [{entry.grid[0]}, {entry.grid[1]}], {title}description: "{desc}" }}\n'
    path.write_text(text + ("" if text.endswith("\n") else "\n") + line, "utf-8", newline="\n")
