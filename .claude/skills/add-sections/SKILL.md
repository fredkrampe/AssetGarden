---
name: add-sections
description: Add new world sections (48 m tiles) to AssetGarden — pick empty cells that open connectors face, shape the terrain in world.yaml, lay each section out with a generator script, check, render shots, document and commit. Use when asked to "add N more sections", "grow the world", or add a named section next to an existing one.
---

# Adding world sections

The conventions live in `docs/sections.md` (read "The section file", "Rules every section follows", "Hills and
terrain", "Lakes", "Streams", "Hedges, walls and fences" before starting). This skill is the working method that
has produced the batches of six so far. Run everything from the repo root, `C:\Users\user\Claude\AssetGarden`;
`ag` is `uv run ag`.

Helper scripts are in `.claude/skills/add-sections/scripts/` (call it `$K`):

| script | what it does |
|---|---|
| `cells.py` | empty grid cells that existing connectors face, with height and neighbours |
| `slopes.py OUT.json [BASE.json]` | steepest walk stretch per section and each lake's size; prints what changed vs BASE |
| `match.py [new ...]` | checks every connector against its neighbour's; lists the open ones of the new sections |
| `gen.py` | `Layout` class: skeleton, ground heights, prop placement with clearance, save |
| `examples/*.py` | real section scripts from the last batch, to copy |

Write your own section scripts in the session scratchpad, not in the repo.

## 1. Pick the cells

1. `uv run python $K/cells.py`. Each empty cell is listed with the connectors that face it (section, edge,
   offset). Every connector into a cell must be met by one at the same offset and width on the new section.
2. Choose a cluster of cells (six per batch so far), so the new sections connect to each other as well as to the
   world. Look at `world.yaml` `sections` and the table at the end of `docs/sections.md` for what already exists,
   and give each new section a clearly different character (a lake, a camp, a manor, a wood, a mystic spot...).
3. Only put a connector on an edge facing a built section if that section has one there. A connector facing an
   empty cell is fine (that's where the world grows); list those as open in the docs.
4. Prefer imported assets (`ls godot/assets/*.glb`). Count how often each is used
   (`grep -l "\[ID," godot/world/sections/*.yaml | wc -l`) and favour ones never or rarely placed. A new asset
   needs `ag run --only ID` (a long GPU job), so add one only when it really carries the section.

## 2. Shape the land

1. Snapshot first: `uv run python $K/slopes.py $SCRATCH/base.json`.
2. Add `heights` rows for the new cells to `world.yaml` (`[col, row, metres, relief]`, commented with the section
   name). Unlisted cells sit at `base` (0). The surface is Catmull-Rom through cell centres, so a cell affects
   tiles up to two cells away, and a steep neighbour makes it overshoot (a hollow next to a high cell has its lowest
   point pulled off-centre).
3. For a lake add a `terrain.lakes` row and probe levels: flood with `terrain.flood` and print the rect relative
   to the tile centre (cell `[c, r]` centre is `x = 48c, z = -48r`). Keep the water inside its tile; raise a rim
   cell if it spills or runs off into a neighbour (Reed Lough needed `[4, 2]` lifted to 3 m).
4. Print a 9x9 height grid for each new cell (`g.height(ox + x, oz + z)` every 6 m) to plan where paths go.
5. Re-run `slopes.py NEW.json base.json`: existing sections must not get meaningfully steeper. Walks stay under
   about 30 degrees.

## 3. Register and lay out

1. Append the sections to `world.yaml` `sections:` (`{ name, grid: [c, r], description }`). Editing by hand is
   fine; `ag new NAME --next-to X --side S` also works for a single section.
2. For each section, write a script that builds a `Layout` (copy the nearest example):
   - `surfaces` (paths: dirt, width 1.8, `ruts=False`; roads 4-6 m with ruts), `connectors`, `walk` (connector to
     connector), `walks` (each starts and ends on a connector or another walk, within 1.5 m: no dead-end spurs;
     a jetty or yard can have a surface with no walk), `streams`, `buildings`, `boundaries`, `lake` level.
   - `L.ground()` saves the skeleton and loads the ground **with this section's levelling**, so heights for
     jetties, boats and bridges are right. Then `put` the set pieces by hand and `scatter`/`cluster` the
     filler (`scatter` keeps clear of walks, surfaces, streams, buildings, boundaries, water and other props).
   - Frame: x east, z south, -24..24. `turn` 0 faces south (+z), 90 east. `face(frm, to)` turns a prop to look
     at a point; `turn_along(a, b)` lays a long prop (bridge, jetty, boardwalk) along a line.
3. Generate in dependency order: a stream that runs from one new section into another must exist upstream first,
   because the downstream bed (and a bridge's `y`) depends on the chained stream. Re-run the downstream script
   after the upstream one.
4. Run: `PYTHONPATH=$K uv run python $SCRATCH/s_NAME.py`.

### Placement rules worth remembering

- Boulders and stones sink: `gen.SINK` (boulder_01 0.48, boulder_03 0.44, boulder_02 0.21, stones_01 0.15 times
  the scale); `put` applies it when `y` is not given.
- Jetty (`jetty_01`, deck top 1.21 m): `y = level + 0.2 - 1.21 - ground`. Moored boat: `y = level - 0.3 - ground`.
- Bridge (`bridge_stone`, `bridge_stone_walled`, scale 1.3, ends at 2.6 m along its x): centre on the crossing,
  `turn_along` the walk, `y = min(ground at both ends) - ground at centre - 0.85`.
- Stacking: `y` = height of what it rests on (`crate_01` is 0.34 m tall; measure others with
  `footprint.points`). Stack exactly over the lower prop, or it floats.
- Hovering props (`lantern_mote`) take a `y` of 1-1.5 m.
- Archways are solid: never across a walk. Gates: `gates` on a boundary, never across a walk.
- Wall gate distances are metres along the boundary line from its first point to the gate's middle.

## 4. Check

1. `uv run python $K/match.py NAME1 NAME2 ...`: must print `connectors ok`; it lists the open connectors.
2. `uv run ag world --check` (builds all scenes and checks; it prints warnings for walks that don't join, gates
   that don't fit, unknown assets, dry or spilling lakes). **Never run plain `ag world` in a script**: it opens an
   interactive walker window and waits.
3. `uv run python $K/slopes.py $SCRATCH/after.json $SCRATCH/base.json` once more, and look for walk points under
   a lake's level if there is water.
4. `uv run ag world NAME --shots` per section (renders and exits; about a minute each) to
   `D:/AssetGarden/qa/world/NAME/`. Read `00_overview.png` and a couple of walk views; fix floating props,
   props in paths, odd turns.
5. If no Python in `assetgarden/` changed, the unit tests are optional; otherwise
   `uv run python -m unittest discover -s tests`.

## 5. Document and commit

1. `docs/sections.md`: add a table row per section at the end of "## Sections" (name, grid, a detailed
   description naming the assets used, connectors with "to <neighbour>"), update the neighbours' rows where a
   connector now leads somewhere ("north (path, 2 m)" becomes "north (path, 2 m, to NAME)"), and add any new lake
   to the code block under "## Lakes" with a comment on how it holds and its size.
2. Edit files with LF line endings. Python's text mode on Windows writes CRLF: use
   `open(..., newline='\n')`, or fix afterwards with `sed -i 's/\r$//' FILE`.
3. Only commit when the user asks. Previous batches used one commit titled like
   "Add six more sections: a fairy ring, a lough, a tinkers' camp and a manor", with a body saying where they
   are, what each is, and any terrain changes to existing cells. `.tscn` files are build output and gitignored.
4. Optional: `ag bench thorn_green --world` (three runs) to add a cost note under "Dense sections and render
   cost", as some earlier batches did.
