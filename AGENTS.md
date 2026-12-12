# AssetGarden: notes for coding agents

AssetGarden is two things in one repo:

1. **An asset pipeline** (`assetgarden/`, the `ag` CLI): text prompt -> concept image -> 3D mesh -> Blender
   cleanup -> QA -> a GLB imported into the Godot project. Manifests are `assets/<group>.yaml`
   (see `assets/README.md`); work files go under `data_root` in `config.yaml` (`D:/AssetGarden`).
   Machine settings (`blender`, `godot`, `hf_home`, `venv_root`, `rig`) are in `~/.assetgarden/machine.yaml`,
   shared by every world on this machine; a key in `config.yaml` overrides it.
2. **A walkable world** in Godot 4 (`godot/`): 48 m tiles laid on a grid by `world.yaml`, each tile a section
   (`godot/world/sections/<name>.yaml`) built from the imported assets, plus the game on top: timed events,
   interactions, photos, villagers' talk, finds, stories, wildlife, seasons and weather (`godot/world/*.gd`).

## Where to read first

| file | what it covers |
|---|---|
| `docs/sections.md` | the world: the section file, rules every section follows, terrain, lakes, streams, seasons, events, wildlife, sound, placing assets, render cost, and the table of every section |
| `.claude/skills/add-sections/SKILL.md` | the working method for adding sections, with their events, interactions and any new assets |
| `assets/README.md` | asset groups, tags and manifest fields |
| `docs/split-and-recompose.md` | multi-part assets (`parts:`: mesh parts and foliage cards) |
| `docs/rigging.md` | rigged and animated assets (people, livestock) |
| `docs/naming.md` | naming conventions |

## Commands

Run everything from the repo root. `ag` is not on PATH: use `uv run ag ...`.

| command | what it does |
|---|---|
| `uv run ag run --only ID` | all pipeline stages for an asset (a long GPU job: run it in the background) |
| `uv run ag import --only ID` | copy a built GLB into Godot and import it (use it after a QA failure you accept) |
| `uv run ag status` | which assets are built, pending or stale |
| `uv run ag world NAME --shots [--hour H] [--season S] [--day D] [--look X,Z]` | render screenshots of a section to `D:/AssetGarden/qa/world/NAME[_<H>h_<S>][_d<D>]/`; `--look` adds two pictures of that spot |
| `uv run ag world --check` | build every section and check the world (no window) |
| `uv run ag edit NAME` | top-view section editor in the browser (127.0.0.1:8765) |
| `uv run ag bench NAME [--world]` | render cost of a section |
| `uv run python -m unittest discover -s tests` | unit tests; run after changing Python in `assetgarden/` |
| `uv run python scripts/new_world.py NAME DEST --theme "..."` | start another world from this tooling in its own folder (see "Other worlds") |

Check that a GDScript file parses: `"$G" --headless --path godot --check-only --script res://world/X.gd`, where `G`
is the `godot:` path in `~/.assetgarden/machine.yaml` (or `config.yaml`, if it sets one).

## Hard rules

- **Never run plain `uv run ag world` (or `ag world NAME` without `--shots`/`--check`) from a script or a
  background job.** It opens an interactive walker window and waits until someone closes it.
- **Protect the player's saves.** A Godot run that starts the walker can rewrite the saves in
  `C:/Users/user/AppData/Roaming/Godot/app_userdata/AssetGarden Zoo/*.json` (field_guide, map, finds,
  events, talk, progress, photos, bird_perches...). `ag world --shots`, `ag zoo --shots` and `ag bench` run
  Godot with a user folder of their own (`D:/AssetGarden/godot_user`, `run_godot(..., isolated=True)`), so they
  leave the saves alone; keep it that way for any new scripted Godot run. Still, before a batch of Godot runs:
  1. Check that the user is not playing (`tasklist | grep -i godot`, and their terminal).
  2. Copy every `*.json` there to a scratch folder, with an `md5sum` list
     (`.claude/skills/add-sections/scripts/saves.py backup DIR` does both and refuses while Godot runs).
  3. Afterwards, `md5sum -c` the list (`saves.py check DIR`), and restore only the files your own runs changed
     (`saves.py restore DIR --only NAME --yes`). The user often plays while you work, and a blind restore once
     wiped their progress.
- **The section YAML is the source.** The `.tscn` files are built from it and gitignored: never hand-edit them.
- **Commit Godot `.uid` files** with their `.gd`/`.gdshader`. Move or delete them together. A new script gets
  its `.uid` once Godot scans the project (`"$G" --headless --path godot --import`).
- **New world content comes with something to do**: a timed event where it fits, and a Q interaction for any
  new prop worth looking at (see the skill, step 5).
- **Write files with LF line endings.** Python's text mode on Windows writes CRLF: pass `newline='\n'`.
- **Edit files with an editor tool, or with a Python script that asserts each replacement matches once.**
  Shell heredocs and `python -c` have mangled quoting and regex escapes before.
- **Commit only when the user asks.** The message is a short title saying what was added, then a body saying
  where, what each piece is, and any changes to existing sections or terrain.

## Other worlds

`scripts/new_world.py` copies the tooling (what git tracks, less this world's assets, sections, world.yaml, style
and sounds) into a new folder and writes a fresh world there: its own `data_root`, a `style/style.yaml` from
`--theme`, a `world.yaml` with one `start` section, `systems: []` and an `environment:` block, and a Godot project
named after it, so its saves live in `app_userdata/<NAME>` apart from AssetGarden's. The copy is a template: the two
drift apart, and a tooling fix here is carried over by hand. World-specific knobs: `systems:` and `environment:` in
`world.yaml` (docs/sections.md "Optional systems and the environment"), and the style's `accent:` (AssetGarden's
style calls it `magic:`; both are read).

## Layout

| path | what |
|---|---|
| `assetgarden/` | the pipeline and the `ag` CLI (`cli.py`), section building (`sections.py`), seating props on slopes (`seating.py`), ground cover, sounds |
| `assets/*.yaml` | asset manifests, one file per group |
| `blender/` | Blender scripts for the clean and rig stages (`clean_asset.py`) |
| `workers/` | the image, mesh and rigging model workers, each in its own environment |
| `godot/world/` | the world: `world.gd`, the section scripts and every game system (`events.gd`, `interactions.gd`, `photos.gd`, `talk.gd`, `finds.gd`, `stories.gd`, `seasons.gd`, `daylight.gd`...) |
| `godot/world/sections/*.yaml` | one file per section |
| `world.yaml` | the grid: which section sits on which tile, tile heights, lakes |
| `.claude/skills/` | agent skills (each a folder with a `SKILL.md`) |
