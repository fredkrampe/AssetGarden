"""Load and validate config.yaml, style/style.yaml and the asset manifests in assets/*.yaml.

Each file in assets/ is one group (assets/street.yaml -> group "street"); the group comes from the file
name, so an asset moves to another group by moving its entry to that file. Ids are unique across all files."""
from __future__ import annotations

import os
from pathlib import Path
from typing import Literal

import re

import yaml
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = "assets"  # one manifest file per group, relative to the project root
NAME_RE = r"^[a-z0-9_]+$"  # asset ids, group names and tags

Status = Literal["pending", "approved", "rejected"]


class CategoryCfg(BaseModel):
    tri_budget: int
    texture: int
    size_m_hint: float
    # Texel density guard (px per metre of surface, see assetgarden/stages/qa.py). Bigger things get
    # fewer texels per metre from the same texture, so each category has its own bar.
    texel_target: float = 256  # below this: QA warning
    texel_floor: float = 100   # below this: QA failure (asset is not game-ready; usually a mesh that fell back to 512)
    # Caps on the maps Godot imports, by map kind (albedo, normal, orm, ...), e.g. {normal: 2048, orm: 2048}: a
    # bigger map is shrunk on import (`process/size_limit`), the baked texture stays as it is. Saves video memory
    # and load time; QA and texel density still see the full-size maps. See assetgarden/stages/godot_import.py.
    import_maps: dict[str, int] = {}


class MeshLimits(BaseModel):
    """Safety limits for one mesh worker process (see assetgarden/jobcap.py)."""
    # Hard cap on the worker's committed memory. Measured on a 64 GB machine: ~31 GB baseline (model
    # weights held in RAM) plus backing for whatever VRAM is in use, so 40 GB starved the GPU.
    memory_gb: float = 48
    min_free_ram_gb: float = 6  # kill the worker if system free RAM drops below this
    timeout_min: float = 20    # kill the worker if one asset takes longer than this


HUMANOID_ANIMATIONS = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Idle_Talking_Loop", "Sitting_Idle_Loop",
                       "Interact", "Farm_Harvest", "Walk_Carry_Loop"]


class RigCfg(BaseModel):
    """The rig stage (assetgarden/stages/rig.py): where SkinTokens lives, and the animation library."""
    python: str  # the skintokens venv's python (scripts/setup_skintokens_env.sh)
    repo: str  # the SkinTokens clone
    # Humanoid animation GLBs (Quaternius Universal Animation Library, CC0): retargeted onto humanoid assets.
    library: list[str] = []
    animations: list[str] = HUMANOID_ANIMATIONS  # a humanoid's animations, unless its `rig` lists its own
    memory_gb: float = 40
    timeout_min: float = 30


class Config(BaseModel):
    mesh_limits: MeshLimits = MeshLimits()
    rig: RigCfg | None = None
    data_root: Path
    hf_home: Path
    # Where the model workers' venvs live (<venv_root>/<backend>); shared by every world on this machine.
    venv_root: Path | None = None
    blender: str | None = None
    godot: str | None = None
    backends: dict[str, str]
    concept: dict[str, int]
    categories: dict[str, CategoryCfg]

    @model_validator(mode="after")
    def _default_venv_root(self) -> "Config":
        if self.venv_root is None:
            self.venv_root = Path(self.data_root) / "venvs"
        return self


class EmissiveRule(BaseModel):
    """Make every part of the baked albedo that matches a colour glow (blender/clean_asset.py)."""
    match: str = Field(pattern=r"^#[0-9a-fA-F]{6}$", description="Colour to look for in the albedo")
    # Saturated colours match on hue (tolerance = fraction of the colour wheel);
    # greys/whites match on brightness (tolerance = brightness difference).
    tolerance: float = Field(default=0.06, gt=0, le=0.5)
    emit: str | None = Field(default=None, pattern=r"^#[0-9a-fA-F]{6}$",
                             description="Glow colour; default is the matched surface's own colour")
    strength: float = Field(default=2.0, gt=0)


class DecalRule(BaseModel):
    """Text painted onto the asset's largest flat vertical face (blender/clean_asset.py).
    Image models can't spell, so prompt for a *blank* board and put the lettering here."""
    text: str = Field(min_length=1, description="Use \n for several lines")
    color: str = Field(default="#2a1a0d", pattern=r"^#[0-9a-fA-F]{6}$")
    font: str | None = Field(default=None, description="Font file name or path; default tries Georgia Bold, then Arial Bold")
    sides: Literal[1, 2] = Field(default=2, description="2 = also paint the opposite face (hanging signs)")
    scale: float = Field(default=0.8, gt=0, le=1, description="Fraction of the face the text may fill")
    offset: tuple[float, float] = Field(default=(0.0, 0.0), description="Shift as a fraction of the face (right, up)")


class DespeckleRule(BaseModel):
    """Delete stray floating bits (e.g. twigs that image-to-3D left unattached). Opt-in per asset:
    `despeckle: {}` turns it on with the defaults. A connected piece is removed only if it is BOTH
    tiny (under max_area_pct of the asset's surface) AND floating (no vertex within min_gap_pct of
    the asset's size from any other piece). The largest piece is never removed; hairline gaps from
    decimation (the usual case) are left alone."""
    max_area_pct: float = Field(default=1.0, gt=0, le=20)
    min_gap_pct: float = Field(default=1.0, gt=0, le=20)


class ColorMatchRule(BaseModel):
    """Shift the baked texture's colour towards the concept image it was meshed from (blender/color_match.py).
    Image-to-3D returns textures paler than the concept (about half the saturation, and lighter); this restores
    the colour and overall lightness, keeping the texture's own pattern. Opt-in per asset: `color_match: {}`.
    strength: 0 = leave it, 1 = match the concept fully."""
    model_config = ConfigDict(extra="forbid")
    strength: float = Field(default=1.0, ge=0, le=1)


class Placement(BaseModel):
    """Place a mesh part relative to parts listed before it, instead of by absolute metres.

    on_top_of: [frame]  sit on top of the frame: this part's lowest point goes to the frame's highest point.
    within: [ring]   sit inside the ring: this part's lowest point goes to the ring's lowest point.
    A list uses the combined box of those parts (e.g. `on_top_of: [pillarl, pillarr]` for a lintel).
    (Not named `on`: YAML reads a bare `on:` key as the boolean true.)
    sink             metres to sink the part into the target (embeds it, so there is no hairline gap).
    align            "center" (default) centres it over the target in x and y; "none" leaves x and y alone.
    The part's own `offset` is still applied afterwards, as a nudge. Placement uses bounding boxes, so a target
    whose highest point is not its top surface (an arch with tall end posts) needs a `sink` to compensate.
    Only re-assembles; never re-meshes."""
    model_config = ConfigDict(extra="forbid")
    on_top_of: list[str] | None = None
    within: list[str] | None = None
    sink: float = 0.0
    align: Literal["center", "none"] = "center"

    @model_validator(mode="before")
    @classmethod
    def _bare_on(cls, data):
        if isinstance(data, dict) and (True in data or False in data):
            raise ValueError("write `on_top_of`, not `on`: YAML reads a bare `on:` key as true")
        return data

    @field_validator("on_top_of", "within", mode="before")
    @classmethod
    def _as_list(cls, v):
        return [v] if isinstance(v, str) else v

    @model_validator(mode="after")
    def _one_mode(self) -> "Placement":
        if (self.on_top_of is None) == (self.within is None):
            raise ValueError("place needs exactly one of `on_top_of` or `within`")
        if not (self.on_top_of or self.within):
            raise ValueError("place needs at least one target part")
        return self

    @property
    def mode(self) -> str:
        return "on" if self.on_top_of is not None else "within"

    @property
    def targets(self) -> list[str]:
        return self.on_top_of if self.on_top_of is not None else self.within


class Part(BaseModel):
    """One piece of a multi-part asset (see Asset.parts). Each part gets its own concept image(s).
    kind=mesh:    its own image-to-3D mesh, cleaned like a normal asset (full texture budget each).
    kind=foliage: no mesh; its concept images become alpha-cut leaf cards scattered in an ellipsoid
                  in the assemble step (blender/assemble_asset.py)."""
    name: str = Field(pattern=r"^[a-z0-9]+$", description="No underscores; the part's id is <asset>__<name>")
    kind: Literal["mesh", "foliage"]
    prompt: str
    # kind=mesh
    category: str | None = None
    size_m: float | None = Field(default=None, gt=0, description="Longest extent of this part, metres")
    tri_budget: int | None = Field(default=None, gt=0, description="Overrides the category's triangle budget")
    offset: tuple[float, float, float] = (0.0, 0.0, 0.0)
    despeckle: DespeckleRule | None = None
    # Euler degrees (X, Y, Z) applied to the cleaned part when assembling, for meshes that come out of
    # image-to-3D lying the wrong way. The part is then re-seated: centred on x/y, base on z=0, and `offset` applied.
    rotate: tuple[float, float, float] = (0.0, 0.0, 0.0)
    # Per-axis stretch (X, Y, Z) applied to the cleaned part when assembling, after `rotate` and before `offset`,
    # about the part's centre on x/y and its base on z. Use it to thin or shorten a part without re-meshing it,
    # e.g. [1, 0.7, 1] for a slimmer wall. It only re-assembles, like `rotate` and `offset`.
    scale: tuple[float, float, float] = (1.0, 1.0, 1.0)
    # Turn the part about z (0 or 90 degrees, after `rotate`) so its footprint's long side runs along x or y.
    # For parts that come out of image-to-3D sideways (a stall frame, a bridge deck). Ignored when the footprint is
    # about square. Only re-assembles.
    orient: Literal["long_x", "long_y"] | None = None
    # "512": run this part's image-to-3D at the reduced 512 pipeline straight away, skipping the full-resolution attempt
    # that is known to run out of memory (saves the ~3 minutes it takes to fail). Costs texture detail; QA's texel
    # check still reports it. Does not feed any hash: it only takes effect when the part is (re-)meshed.
    mesh_resolution: Literal["512"] | None = None
    # Relative placement (see Placement): sit on / inside parts listed earlier. Applied after rotate and scale,
    # before `offset`. Mesh parts only.
    place: Placement | None = None
    # False: the part gets no collision. Its hull is left out of the asset's one convex hull, so the hull is the
    # other parts' alone and the part can be walked through: a bridge's handrails, which would otherwise lift the
    # walkable top to the rails' height. Mesh parts only; at least one part must collide. Only re-assembles.
    collide: bool = True
    # kind=foliage. center/radius are fractions of the mesh parts' height, measured from their base.
    cards: int | None = Field(default=None, gt=0)
    card_size_m: float | None = Field(default=None, gt=0, description="Card width, in the mesh parts' own metres")
    center: tuple[float, float, float] = (0.0, 0.0, 0.9)
    radius: tuple[float, float, float] = (0.6, 0.6, 0.4)
    rng_seed: int = 1
    # Optional: several clusters instead of one ellipsoid, each [cx, cy, cz, rx, ry, rz, weight] (same
    # fractions as center/radius; weight = share of the cards). Gaps between lobes show the branches.
    lobes: list[tuple[float, float, float, float, float, float, float]] | None = None
    # "height" (default): lobe/center/radius values are fractions of the mesh parts' height.
    # "m": metres in the mesh parts' own space (as sized by their size_m, before the whole asset is
    # fitted to the asset's size_m; same space as card_size_m). cx, cy are from the parts' bbox centre, cz from their base.
    lobe_units: Literal["height", "m"] = "height"

    @model_validator(mode="after")
    def _check(self) -> "Part":
        if self.kind == "mesh" and (self.category is None or self.size_m is None):
            raise ValueError(f"mesh part {self.name!r} needs category and size_m")
        if self.kind == "foliage" and (self.cards is None or self.card_size_m is None):
            raise ValueError(f"foliage part {self.name!r} needs cards and card_size_m")
        if self.kind == "foliage" and not self.collide:
            raise ValueError(f"foliage part {self.name!r}: `collide` is for mesh parts (foliage never collides)")
        if self.kind == "foliage" and self.place is not None:
            raise ValueError(f"foliage part {self.name!r}: `place` is for mesh parts (foliage uses center/radius)")
        return self


class RigSpec(BaseModel):
    """Rig and animate the asset (the rig stage, after clean): SkinTokens predicts a skeleton and skin weights.
    humanoid: the library's animations are retargeted onto it (build it standing in an A-pose).
    quadruped: it gets a walk and a graze made in code (Walk_Loop, Graze_Loop)."""
    model_config = ConfigDict(extra="forbid")
    kind: Literal["humanoid", "quadruped"]
    animations: list[str] | None = None  # humanoid: library animation names; default config.yaml rig.animations
    samples: int = Field(default=4, ge=1, le=12, description="Rigs to sample; the first good one is kept")


class Asset(BaseModel):
    id: str = Field(pattern=NAME_RE)
    category: str
    # Set by the loader from the file the entry is in (assets/<group>.yaml); never written in the YAML.
    group: str = ""
    # Free labels that cut across groups, e.g. [trial, glowing]. Filter with --tag. Feed no hash.
    tags: list[str] = []
    prompt: str
    size_m: float = Field(gt=0, description="Real-world height of the longest vertical/main extent, metres")
    status: Status = "pending"
    # None = the style's automatic accent colours (style.yaml magic.auto_emissive); [] = no glow.
    emissive: list[EmissiveRule] | None = None
    decal: DecalRule | None = None
    despeckle: DespeckleRule | None = None
    color_match: ColorMatchRule | None = None
    # true: keep the model's metallic and roughness maps (iron, tin, brass). Otherwise the clean stage makes the
    # asset matte, since image-to-3D calls fur, grass and wood metal (blender/surface.py).
    metal: bool = False
    # Split-and-recompose: build the asset from parts instead of one image-to-3D run (e.g. a tree =
    # trunk mesh + leaf cards). The asset's own `prompt` is then only a description.
    parts: list[Part] | None = None
    tri_budget: int | None = Field(default=None, gt=0, description="Overrides the category budget (set on part assets)")
    mesh_resolution: Literal["512"] | None = None   # set on part assets from Part.mesh_resolution
    rig: RigSpec | None = None

    @field_validator("tags")
    @classmethod
    def _tags(cls, v: list[str]) -> list[str]:
        bad = [t for t in v if not re.match(NAME_RE, t)]
        if bad:
            raise ValueError(f"tags must be lowercase letters, digits and underscores: {bad}")
        return v

    @model_validator(mode="after")
    def _check_places(self) -> "Asset":
        """A part can only be placed relative to mesh parts listed before it (parts are placed in order)."""
        seen: dict[str, Part] = {}
        for p in self.parts or []:
            if p.place:
                for t in p.place.targets:
                    if t == p.name:
                        raise ValueError(f"asset {self.id!r} part {p.name!r}: cannot be placed relative to itself")
                    if t not in seen:
                        known = {q.name for q in self.parts or []}
                        why = ("is listed after it, move it earlier" if t in known
                               else f"does not exist (parts: {sorted(known)})")
                        raise ValueError(f"asset {self.id!r} part {p.name!r}: place target {t!r} {why}")
                    if seen[t].kind != "mesh":
                        raise ValueError(f"asset {self.id!r} part {p.name!r}: place target {t!r} is not a mesh part")
            seen[p.name] = p
        return self

    def part_assets(self, kind: str | None = None) -> list["Asset"]:
        """The parts as ordinary internal assets (id <asset>__<part>) that run through the stages."""
        out = []
        for p in self.parts or []:
            if kind and p.kind != kind:
                continue
            out.append(Asset(id=f"{self.id}__{p.name}", category=p.category or self.category, prompt=p.prompt,
                             size_m=p.size_m or 1.0, status=self.status, tri_budget=p.tri_budget,
                             despeckle=p.despeckle, mesh_resolution=p.mesh_resolution, metal=self.metal))
        return out


class Style(BaseModel):
    name: str
    prompt_prefix: str
    prompt_suffix: str
    negative_prompt: str
    # The accent palette and motifs (colours, `auto_emissive`...). AssetGarden's style calls it `magic:`; a world
    # with another theme may call it `accent:` (neon trim, bioluminescence...). Both read as `accent`.
    accent: dict = {}
    materials: list[str]

    @model_validator(mode="before")
    @classmethod
    def _magic_is_accent(cls, data):
        if isinstance(data, dict) and "magic" in data:
            if "accent" in data:
                raise ValueError("style: give `accent:` or `magic:`, not both")
            data = {**data, "accent": data["magic"]}
            del data["magic"]
        return data

    @property
    def magic(self) -> dict:  # the old name
        return self.accent


class Project(BaseModel):
    config: Config
    style: Style
    assets: list[Asset]

    @model_validator(mode="after")
    def _check(self) -> "Project":
        ids = [a.id for a in self.assets]
        dupes = {i for i in ids if ids.count(i) > 1}
        if dupes:
            raise ValueError(f"duplicate asset ids: {sorted(dupes)}")
        for a in self.assets:
            for p in a.parts or []:
                if p.category and p.category not in self.config.categories:
                    raise ValueError(f"asset {a.id!r} part {p.name!r}: unknown category {p.category!r}")
            if a.parts and len({p.name for p in a.parts}) != len(a.parts):
                raise ValueError(f"asset {a.id!r}: duplicate part names")
            if a.category not in self.config.categories:
                raise ValueError(f"asset {a.id!r}: unknown category {a.category!r}")
        return self


def _load(path: Path) -> dict:
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def asset_files(root: Path = ROOT) -> list[Path]:
    """The group manifests, in name order (that is also the order assets are listed and built in)."""
    d = root / ASSETS_DIR
    if (root / "assets.yaml").exists():
        raise ValueError("found assets.yaml: entries now live in assets/<group>.yaml; move them there and delete it")
    if not d.is_dir():
        raise ValueError(f"no {ASSETS_DIR}/ folder with group manifests in {root}")
    files = sorted(d.glob("*.yaml"))
    bad = [f.name for f in files if not re.match(NAME_RE, f.stem)]
    if bad:
        raise ValueError(f"group file names must be lowercase letters, digits and underscores: {bad}")
    return files


def load_assets(root: Path = ROOT) -> list[dict]:
    """Raw asset entries from every group file, each with `group` set from its file name."""
    out: list[dict] = []
    where: dict[str, str] = {}
    for f in asset_files(root):
        entries = (_load(f) or {}).get("assets") or []
        for e in entries:
            if not isinstance(e, dict):
                raise ValueError(f"{ASSETS_DIR}/{f.name}: every entry under `assets:` must be a mapping")
            if "group" in e:
                raise ValueError(f"{ASSETS_DIR}/{f.name}: asset {e.get('id')!r} has a `group:` field; the group is the "
                                 f"file name, so move the entry to {ASSETS_DIR}/<group>.yaml instead")
            aid = e.get("id")
            if aid in where:
                raise ValueError(f"asset id {aid!r} is in both {where[aid]} and {ASSETS_DIR}/{f.name}")
            where[aid] = f"{ASSETS_DIR}/{f.name}"
            out.append({**e, "group": f.stem})
    return out


def yaml_file_for(asset_id: str, root: Path = ROOT) -> Path | None:
    """The group file holding the asset's `id: <asset_id>,` line (entries keep id on one line), or None."""
    pat = re.compile(rf"\bid:\s*{re.escape(asset_id)}\s*,")
    for f in asset_files(root):
        if pat.search(f.read_text("utf-8")):
            return f
    return None


def machine_file() -> Path:
    """Settings for this machine, shared by every world made from AssetGarden: blender, godot, hf_home, venv_root,
    rig. Set ASSETGARDEN_MACHINE to use another file."""
    return Path(os.environ.get("ASSETGARDEN_MACHINE") or Path.home() / ".assetgarden" / "machine.yaml")


def load_config(root: Path = ROOT) -> dict:
    """The machine file (if any) overlaid by the world's config.yaml: a key in config.yaml wins."""
    m = machine_file()
    machine = (_load(m) or {}) if m.exists() else {}
    cfg = {**machine, **(_load(root / "config.yaml") or {})}
    if "hf_home" not in cfg:
        raise ValueError(f"no hf_home: write the machine settings to {m} (see AGENTS.md) or put them in config.yaml")
    return cfg


def load_project(root: Path = ROOT) -> Project:
    return Project(
        config=load_config(root),
        style=_load(root / "style" / "style.yaml"),
        assets=load_assets(root),
    )


def concept_prompt(style: Style, asset: Asset) -> str:
    """Compose the full text-to-image prompt for one asset from the style bible."""
    return f"{style.prompt_prefix.format(subject=asset.prompt)} {style.prompt_suffix}".replace("\n", " ").strip()
