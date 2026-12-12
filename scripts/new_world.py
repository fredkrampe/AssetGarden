"""Start a new world from AssetGarden's tooling, in a folder of its own (a template copy: the two drift apart after).

    uv run python scripts/new_world.py NAME DEST --theme "a coral reef city under a green sea" [--data-root D:/Worlds/x]
                                      [--accent "#33ffcc,#ff66aa"] [--git]

Copies what git tracks here, less AssetGarden's own world: no assets/*.yaml entries, no sections, no world.yaml,
no style, no supplied sounds, no built GLBs (godot/assets is never tracked). Then writes a fresh world:

- config.yaml: AssetGarden's categories and backends, with data_root set to DEST's own (D:/Worlds/<slug> by default).
  The machine settings (blender, godot, hf_home, venv_root, rig) come from ~/.assetgarden/machine.yaml, so the
  models, venvs and animation library are shared, not installed again.
- style/style.yaml from --theme: the prompt every concept image gets. Refine it by hand before building assets.
- world.yaml: one start section at [0, 0], `systems: []` (core only: switch on the optional systems you want) and
  an `environment:` block at AssetGarden's defaults.
- godot/project.godot named NAME, so its saves land in app_userdata/NAME and never touch AssetGarden's.
- assets/start.yaml (empty), and AGENTS.md headed with what this world is.

The game scripts come over whole. Their village content (events, villagers' talk, Q interactions by asset id) is
inert without those sections and assets; replace it with the new world's as it grows.
"""
from __future__ import annotations

import argparse
import datetime
import re
import shutil
import subprocess
import sys
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent

# Tracked paths left behind: AssetGarden's own world. Matched against the posix path relative to the repo root.
LEAVE = [
    r"^world\.yaml$",
    r"^config\.yaml$",
    r"^style/",
    r"^assets/(?!README\.md$)",
    r"^godot/world/sections/",
    r"^sounds/(?!README\.md$)",
]

START_SECTION = """\
# Section start: edit with `ag edit start` (or by hand). `ag world` builds start.tscn from it.
# Frame: x east, z south, both -24..24 m. turn: degrees, 0 faces south (+z), 90 east, -90 west, 180 north.
name: start
theme: start

surfaces:
- name: path
  kind: dirt
  width: 2
  ruts: false
  points: [[0, -24], [0, 24]]

boundaries: []

buildings: []

# [asset id, x, z, turn], [.., scale] or [.., scale, y] (y: base height, e.g. stacked on another prop)
props: []

connectors:
- {name: North, at: [0, -24], width: 2, kind: path}
- {name: South, at: [0, 24], width: 2, kind: path}

walk: [[0, -24], [0, 24]]
"""

WORLD_YAML = """\
# The world map: which sections exist and where each sits on the grid of 48 m tiles.
# A section is godot/world/sections/<name>.yaml (edit with `ag edit <name>`); `ag world` builds its .tscn.
# grid: [column, row]. Columns run east (+x in Godot), rows run north (-z in Godot).
tile_m: 48
terrain:
  base: 0
  relief: 1.5

# The optional game systems this world runs (assetgarden/world.py OPTIONAL_SYSTEMS): night_lights, signposts,
# birds, critters, folk, smoke, tracks, season_life, storm, shelter, field_guide, progress, year, flight.
# [] = core only (walker, sections, terrain, water, daylight, weather, map, photos, picker, Q interactions and finds,
# events, sounds, the editor). Leave the key out to run them all.
systems: []

# How this world's light and ground differ from AssetGarden's (assetgarden/world.py Environment). Tints multiply
# the daylight's colours (#ffffff = unchanged); haze, clouds and stars scale it; gravity in m/s2.
environment:
  sun_tint: "#ffffff"
  sky_tint: "#ffffff"
  fog_tint: "#ffffff"
  cloud_tint: "#ffffff"
  haze: 1.0
  clouds: 1.0
  stars: 1.0
  gravity: 9.8
  jump_speed: 4.5

sections:
  - { name: start, grid: [0, 0], description: "Where the walk begins" }
"""


def style_yaml(name: str, theme: str, accent: list[str]) -> str:
    colors = ", ".join(f'"{c}"' for c in accent)
    return f"""\
# Style bible for {name}: applied to every concept prompt so all assets share one look (assetgarden/manifest.py Style).
# Written by scripts/new_world.py from --theme; refine it before building assets, since every concept image follows it.
name: {re.sub(r'[^a-z0-9]+', '-', theme.lower()).strip('-')[:60]}

prompt_prefix: >-
  product photograph of a single {{subject}},
prompt_suffix: >-
  isolated on a seamless pure white studio background, three-quarter view, centered,
  entire object in frame, soft shadowless ambient lighting from all sides,
  highly detailed realistic PBR materials,
  designed for {theme}
negative_prompt: >-
  multiple objects, text, watermark, people, harsh shadows, cropped, blurry,
  cartoon, low poly, ground plane, scenery

# The accent palette: details that glow. auto_emissive colours glow wherever they appear in a baked texture
# (blender/clean_asset.py); keep them apart in hue from the world's ordinary materials.
accent:
  colors: [{colors}]
  motifs: []
  rule: "Accent only: at most ~10% of surface area, always emissive, never the base color."
  auto_emissive: [{colors}]

materials: []
"""


def tracked() -> list[str]:
    out = subprocess.run(["git", "ls-files"], cwd=SRC, capture_output=True, text=True, check=True).stdout
    return [p for p in out.splitlines() if p and not any(re.search(r, p) for r in LEAVE)]


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, "utf-8", newline="\n")


def rewrite(path: Path, old: str, new: str, count: int | None = 1) -> None:
    s = path.read_text("utf-8")
    n = s.count(old)
    if count is not None and n != count:
        sys.exit(f"{path}: expected {count} of {old!r}, found {n}")
    path.write_text(s.replace(old, new), "utf-8", newline="\n")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("name", help="The world's name, as the player sees it (also its Godot project and save folder)")
    ap.add_argument("dest", type=Path, help="An empty or new folder for it")
    ap.add_argument("--theme", required=True, help="One line: what the world is (goes into every concept prompt)")
    ap.add_argument("--data-root", help="Its work files (concepts, meshes, QA); default D:/Worlds/<slug>")
    ap.add_argument("--accent", default="#5ee6d0,#b48cff", help="Glowing accent colours, comma separated")
    ap.add_argument("--git", action="store_true", help="git init and make a first commit")
    a = ap.parse_args()

    slug = re.sub(r"[^a-z0-9]+", "_", a.name.lower()).strip("_")
    if not slug:
        sys.exit("give the world a name with letters or digits in it")
    dest: Path = a.dest.resolve()
    if dest == SRC or SRC in dest.parents:
        sys.exit("put the new world outside AssetGarden")
    files = tracked()
    # A folder that already holds things of yours (reference images...) is fine, as long as nothing is overwritten.
    ours = set(files) | {"config.yaml", "world.yaml", "style/style.yaml", "assets/start.yaml",
                         "godot/world/sections/start.yaml"}
    clash = sorted(r for r in ours if (dest / r).exists())
    if clash:
        sys.exit(f"{dest} already has {len(clash)} of the files it would write, e.g. {', '.join(clash[:5])}")
    accent = [c.strip() for c in a.accent.split(",") if c.strip()]
    if not all(re.fullmatch(r"#[0-9a-fA-F]{6}", c) for c in accent):
        sys.exit("--accent: colours like #33ffcc, comma separated")
    data_root = (a.data_root or f"D:/Worlds/{slug}").replace("\\", "/")

    for rel in files:
        target = dest / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(SRC / rel, target)

    cfg = (SRC / "config.yaml").read_text("utf-8")
    cfg, n = re.subn(r"(?m)^data_root:.*$", f"data_root: {data_root}", cfg)
    if n != 1:
        sys.exit("config.yaml: expected one data_root: line")
    write(dest / "config.yaml", cfg)
    write(dest / "style" / "style.yaml", style_yaml(a.name, a.theme, accent))
    write(dest / "world.yaml", WORLD_YAML)
    write(dest / "godot" / "world" / "sections" / "start.yaml", START_SECTION)
    write(dest / "assets" / "start.yaml", f"# Assets for {a.name}. Add with `uv run ag add ... -g start`, or by hand"
                                          " (assets/README.md).\nassets: []\n")
    (dest / "godot" / "assets").mkdir(parents=True, exist_ok=True)

    project = dest / "godot" / "project.godot"
    old_name = re.search(r'(?m)^config/name="([^"]*)"', project.read_text("utf-8"))
    if not old_name:
        sys.exit("godot/project.godot: no config/name")
    rewrite(project, old_name[0], f'config/name="{a.name}"')

    agents = dest / "AGENTS.md"  # made from AssetGarden or from another world made from it
    rewrite(agents, f"app_userdata/{old_name[1]}/", f"app_userdata/{a.name}/", None)
    old_root = re.search(r"(?m)^data_root:\s*(\S+)", (SRC / "config.yaml").read_text("utf-8"))[1]
    rewrite(agents, f"(`{old_root}`)", f"(`{data_root}`)", None)
    head = (f"# {a.name}\n\n"
            f"A world made from AssetGarden's tooling ({datetime.date.today().isoformat()}, scripts/new_world.py): "
            f"{a.theme}.\nThe notes below are AssetGarden's and still hold for the tooling; docs/sections.md and the "
            "add-sections skill\ndescribe AssetGarden's English countryside, so read their examples as examples. "
            "This world's look is\n`style/style.yaml`, its optional systems and light are `systems:` and "
            "`environment:` in `world.yaml`.\n\n")
    s = agents.read_text("utf-8")
    if s.startswith("# AssetGarden: notes for coding agents\n\n"):
        s = s.replace("# AssetGarden: notes for coding agents\n\n", "## Notes for coding agents\n\n", 1)
    else:  # another world's AGENTS.md: drop its own heading, down to its notes
        s = s[s.index("## Notes for coding agents"):]
    write(agents, head + s)

    readme = dest / "assets" / "README.md"
    s = readme.read_text("utf-8")
    start, end = s.index("| group"), s.index("\n\n", s.index("| group"))
    write(readme, s[:start] + "| group   | what goes in it                       |\n|---------|---------------------------------------|\n"
                  "| `start` | the first assets of this world        |" + s[end:])

    print(f"{a.name}: {len(files)} files copied to {dest}; data root {data_root}")
    if a.git:
        subprocess.run(["git", "init", "-q"], cwd=dest, check=True)
        subprocess.run(["git", "add", "-A"], cwd=dest, check=True)
        subprocess.run(["git", "commit", "-q", "-m", f"Start {a.name} from AssetGarden's tooling"], cwd=dest, check=True)
        print("git: first commit made")
    print("next, in that folder:\n"
          "  uv sync\n"
          "  uv run ag world --check\n"
          '  "$G" --headless --path godot --import      (G: the godot: path in ~/.assetgarden/machine.yaml)\n'
          "  uv run ag world start --shots\n"
          "then refine style/style.yaml, add assets (`uv run ag add`), and grow sections (the add-sections skill).")


if __name__ == "__main__":
    main()
