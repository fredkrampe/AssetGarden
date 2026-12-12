---
name: add-sections
description: Add new world sections (48 m tiles) to AssetGarden — pick empty cells that open connectors face, make any new assets they need, shape the terrain in world.yaml, lay each section out with a generator script, check, render shots, wire in their events, interactions, photos and villager talk, document and commit. Use when asked to "add N more sections", "grow the world", or add a named section next to an existing one.
---

# Adding world sections

The conventions live in `docs/sections.md` (read "The section file", "Rules every section follows", "Hills and
terrain", "Lakes", "Streams", "Hedges, walls and fences" before starting). This skill is the working method that
has produced the batches of six and eight so far. Run everything from the repo root,
`C:\Users\user\Claude\AssetGarden`; `ag` is `uv run ag`.

Helper scripts are in `.claude/skills/add-sections/scripts/` (call it `$K`; `$SCRATCH` is the session
scratchpad, where the batch's own files go):

| script | what it does |
|---|---|
| `cells.py` | empty grid cells that existing connectors face, with height and neighbours |
| `names.py [NAME ...] [SPEC.yaml ...] [--asset ID ...]` | planned section, asset, event and kind names against the world: taken (`!!`), near (`~~`), already in a description (`..`) |
| `register.py SPEC.yaml [--dry-run]` | adds/updates heights, lakes and sections in `world.yaml`, keeping its layout; refuses a taken cell |
| `probe.py C,R ... [--step 6] [--lake C,R --levels L ...]` | height grids of cells; flood-tests a lake at several levels (extent, size, depth, leaves its tile?) |
| `gen.py` | `Layout` (skeleton, ground heights, placement with clearance, save) and set pieces: `crag`, `skirt`, `bridge`, `stones_across`, `boardwalk`, `ring`, `reeds_along`, `along` |
| `batch.py $SCRATCH NAME ...` | generates the sections in order, then connectors, `ag world --check`, slopes vs base, steepest walk points |
| `wire.py SPEC.yaml [--dry-run]` | events, photos, villager talk and interactions into the four `godot/world/` scripts from one spec, then a parse check of each; refuses ids already there |
| `docs.py SPEC.yaml [--dry-run]` | section rows (grid and connectors filled in), lake entries, "to NAME" links on neighbours' rows, the events/interactions rows and Seasons paragraph, the album count; `--sweep-open` turns any row's stale "(open)" into the place it now leads to |
| `sheet.py NAME ...` | one contact sheet per section of its `--shots` pictures, flagging stale ones |
| `fill.py NAME ... [--cell 8]` | tall/low props per 8 m square; flags bare squares (open land with nothing on it) before you render |
| `fillin.py s_NAME.py --trees A,B --bushes C,D` | adds a scatter loop for fill.py's bare squares to a section script, before its `L.save()` |
| `render.py $SCRATCH/bNN NAME ... [--events ID ...]` | the review renders in one go: saves backed up, `--shots` per section (logged), events, sheets, saves checked |
| `state.py DIR init NAME ...\|done N\|note TEXT` | the batch's checklist in `bNN/state.md`: where a batch stands after a reboot or in a new session |
| `counts.py NAME ... [--check]` | props per family with scale ranges, for the docs row; `--check` compares the row with the section |
| `facing.py ASSET ...` | the four sides of an asset as a picture (`<data_root>/qa/facing/`), a guess at its front and the turn for it |
| `wait_run.py LOG [ID ...]` | waits on an `ag run` log: exits 0 when all are imported, 1 on a failure, 2/3 on timeout or a stalled log |
| `saves.py backup\|check\|restore DIR` | the player's saves around Godot runs: back up (refuses while Godot runs), list what changed, put back only what you name |
| `addpath.py SECTION --points X,Z ...` | adds a footpath to an existing section: surface, walk, edge connector; drops props in its way, keeps the rest |
| `event_shots.py EVENT ...` | renders an event's section at a time it is on (season, hour, weather, day from events.gd) with two pictures looking at it; `--sheet` puts them all on one sheet; `--list` |
| `match.py [new ...]` | connector check on its own (batch.py runs it) |
| `slopes.py OUT.json [BASE.json]` | steepest walk stretch per section and lake sizes; prints what changed vs BASE |
| `examples/*.py` | real section scripts to copy: reed_lough (lake, jetty, boat, bridge, building), manor_garden (buildings, boundaries, rows), fairy_ring (ring, hovering props), grey_crags (crags, dark woods) |
| `examples/docs_b03.yaml` | a real `docs.py` spec: eight rows, the events and interactions rows and a Seasons sentence |
| `examples/wire_b03.yaml` | a real `wire.py` spec: eight events (a lamp, folk at work and play, processions, a dance, a pulse), three album props, five new interaction kinds and two section kinds |

Write files with the Write tool, and edit them with Edit, not shell heredocs or `python -c`: shell quoting has
broken scripts before and silently turned `\b` in a regex into a backspace character. Keep each batch's files in
their own folder (`$SCRATCH/bNN/`: state.md, register.yaml, s_*.py, wire.yaml, docs.yaml, base.json).

Start each batch with `uv run python $K/state.py $SCRATCH/bNN init NAME ... --assets ID ...`, a checklist of
the steps below in `bNN/state.md`. Tick each step as it is done (`state.py DIR done N "note"`) and note anything
the next step needs (`state.py DIR note "..."`). After a reboot or in a new session, `state.py DIR` shows where
the batch stands and the next step.
Python's text mode on Windows writes CRLF; the scripts here all write LF.

## 1. Pick the cells

1. `uv run python $K/cells.py`. Each empty cell is listed with the connectors that face it (section, edge,
   offset). Every connector into a cell must be met by one at the same offset and width on the new section.
2. Choose a cluster of cells, so the new sections connect to each other as well as to the world. Look at
   `world.yaml` `sections` and the table at the end of `docs/sections.md` for what already exists, and give each
   new section a clearly different character (a lake, a camp, a manor, a wood, a mystic spot...).
3. Only put a connector on an edge facing a built section if that section has one there. A connector facing an
   empty cell is fine (that's where the world grows); list those as open in the docs.
4. Prefer imported assets (`ls godot/assets/*.glb`). Count how often each is used
   (`grep -l "\[ID," godot/world/sections/*.yaml | wc -l`) and favour ones never or rarely placed. A new asset
   needs `ag run --only ID` (a long GPU job), so add one only when it really carries the section. Build crags with
   `crag()` (great overlapping boulders), then crown a big one with a `crag_face_01` slab (docs "Crag slabs").
5. Check the names before settling them: `uv run python $K/names.py NAME ... --asset ID ...` (or pass the
   register.yaml once written, and wire.yaml before wiring). Several planned names (cider_orchard,
   dovecote_farm, charcoal_wood, sheep_wash, tan_yard, rope_walk) turned out to exist. `!!` is taken: pick
   another name. `~~` shares a distinctive word with an existing section or asset (fairy_glen and Fairy Bridge):
   fine if the places differ, but read its row. `..` means a section's description already has one (withy beds at
   Withy Mill, a dovecote at the Priory Grange): make the new place clearly different. When a planned piece
   already exists, put the batch's new asset into that section instead (see below).

### New assets

Start any new asset as soon as the cells are chosen: the GPU run takes a long time, and it can go on in the
background while you shape the land and lay out.

1. Add an entry to the right `assets/<group>.yaml` (groups in `assets/README.md`), with `status: pending`:
   `{ id, category, size_m, prompt }`. The category is `prop_small`, `prop_medium`, `prop_large` or `landmark`, and
   `size_m` is the longest side. An optional `tri_budget` (props default to about 6,000) goes up for a big or
   detailed thing. A tree or bush has `parts:` (a trunk mesh and foliage cards) and goes in `woods.yaml`: copy
   `tree_apple` and see `docs/split-and-recompose.md`.
2. Write the prompt as one object on a plain background, saying what it is made of and how it lies, and saying
   what must not be there. The world adds smoke, fire and light itself (events.gd), so leave them out:
   `charcoal_clamp` with smoke in its prompt broke the clean stage.
3. `uv run ag run --only A --only B ... > $SCRATCH/bNN/run.log 2>&1` in the background, then
   `uv run python $K/wait_run.py $SCRATCH/bNN/run.log A B` in the background too: it exits (and you are told)
   when every asset has its `[import] ID: ok` line, or on `... failed for:`, and prints the `[clean]`, `[qa]` and
   `[import]` lines. A mesh-worker traceback followed by "fell back to 512" is not a failure. Don't wait on the
   `ag.exe` process (an `ag edit` server is one too).
4. If QA fails (`qa failed for: X`), nothing is imported. Look at `D:/AssetGarden/qa/index.html`. If the failure is
   only a budget or texel-density number and the asset looks right, import it anyway with
   `uv run ag import --only X`. If clean fails, read `D:/AssetGarden/assets/X/clean/clean.log`. Then change the
   prompt and run again, or use `uv run ag reroll ASSET PART` for one part of a multi-part asset.
5. Read the imported size (the `[clean]` line gives it) before placing the asset. `gen.py`'s `radius()` reads the
   GLB; for an asset not imported yet it guesses from the best thing the run has made so far, and says which: the
   cleaned GLB (exact), the raw mesh scaled to `size_m` (right in proportion), the concept cutouts when they stand
   taller than wide (a mast, a tower), else half the manifest's `size_m` (right for low, long things; far too big
   for a tall one before its concept exists). So you can lay out while the GPU run goes on, best once the concept
   stage is done (a few minutes in). Re-run the section script once the asset is imported.
   For anything with a front (a building's door, a portico, a bench, a shrine), `uv run python $K/facing.py A`
   and read `<data_root>/qa/facing/A_sides.png`: generated meshes often face +x or -z, not +z. If the front is on
   side A (+z 0, +x 90, -z 180, -x -90), place it with `turn = face(frm, to) - A`. The mausoleum faced the wrong
   way until a render showed it.
6. A new asset can also upgrade existing sections: replace a stand-in (small oaks used as apple trees, a
   `Building` used as a dovecote, a stone hearth used as a clamp) by editing their YAML as text with a Python
   script that asserts each match, so the rest of the layout is kept. Regenerate nothing for those; just render
   them again.

## 2. Shape the land and register

1. Snapshot first: `uv run python $K/slopes.py $SCRATCH/base.json`.
2. Write `$SCRATCH/register.yaml` with the batch's `heights` (`[col, row, metres, relief, "name: comment"]`),
   `lakes` and `sections` (`{ name, grid, description }`, plus `title: "Smith's Croft"` where the name needs an
   apostrophe: signposts and cards show the title, else the capitalised id), and a `heading:` line for the new heights, then
   `uv run python $K/register.py $SCRATCH/register.yaml`. Re-run it after tuning: a cell already listed is
   updated in place. Unlisted cells sit at `base` (0). The surface is Catmull-Rom through cell centres, so a cell
   affects tiles up to two cells away, and a steep neighbour makes it overshoot (a hollow next to a high cell has
   its lowest point pulled off-centre); diagonal neighbours count too.
3. `uv run python $K/probe.py C,R ...` prints each new cell's heights (columns x west to east, rows z north to
   south) to plan where paths go. For a lake, `probe.py --lake C,R --levels ...` and pick a level whose water stays
   inside the tile; raise a rim cell if it spills or leaves it (Mirk Pool needed `[3, 9]` and `[2, 9]` raised, Reed
   Lough `[4, 2]`).
4. Every path levels the ground under it to the natural height at its centre line, and round its ends (a path
   ending at a connector, a branch leaving another walk) that makes a small flat pad. On a steep slope a pad leaves
   a step, so put connectors where the ground across the edge is gentle on both sides (under ~20 degrees), keep two
   connectors of one section well apart (not both by the same corner), and run paths along the contour on a
   hillside rather than straight down it. Wildwood/Giant's Scree hit 34-37 degrees until the connector moved and the
   scree's relief came down from 3 to 1.5; Linn Pool's west and south connectors had to move apart. Check a cell
   edge's cross-slope with `probe.py --step 4` on both cells before fixing a connector there.
5. Lowering a cell steepens its neighbours' walks toward it (Linn Pool's hollow made Blackfir Wood's east path 29
   degrees until its connector moved). A connector of an existing section that only faces an empty cell can be
   moved: edit that section's script, regenerate it with the batch, and docs.py relinks it.
6. To run a path from a new section into an existing one that has no connector on that edge, add the path to
   the existing section with `uv run python $K/addpath.py SECTION --points X,Z ... --name NAME`: one end on the
   tile edge (it gets the connector), the other within 1.5 m of one of its walks. It keeps the layout, drops the
   props in the way (and lists them) and warns of a walk through a boundary. `--from-head` redoes it from the
   committed file while you move the path; `--dry-run` shows what it would do. Then name that section in
   batch.py's list (`--no-gen`, so its YAML isn't regenerated) and give it a row change in docs.yaml.

## 3. Lay out

1. For each section, write `$SCRATCH/s_NAME.py`, a script that builds a `Layout` (copy the nearest example):
   - `surfaces` (paths: dirt, width 1.6-1.8, `ruts=False`; roads 4-6 m with ruts), `connectors`, `walk`
     (connector to connector), `walks` (each starts and ends on a connector or another walk, within 1.5 m: no
     dead-end spurs; a jetty or yard can have a surface with no walk), `streams`, `buildings`, `boundaries`,
     `lake` level (it only tells placement where the water is: the water comes from the lake in world.yaml,
     and `L.ground()` stops if there is none at that level over the tile, or warns `lake:` when a lake lies
     over a tile whose Layout has no `lake=`). Where a walk meets a hedge, wall or fence, end that boundary and start another past the path
     (a gap of 2.5 m or so): a gate is closed and solid, and `ag world --check` flags a walk through one.
   - `L.ground()` saves the skeleton and loads the ground **with this section's levelling**, so heights for
     jetties, boats and bridges are right. Then `put` the set pieces by hand and `scatter`/`cluster` the
     filler (`scatter` keeps clear of walks, surfaces, streams, buildings, boundaries, water and other props).
   - Frame: x east, z south, -24..24. `turn` 0 faces south (+z), 90 east. `face(frm, to)` turns a prop to look
     at a point; `turn_along(a, b)` lays a long prop (bridge, jetty, boardwalk) along a line.
2. A stream that runs from one new section into another chains when its start is within 0.5 m of the other's
   end (same name); the upstream section must be generated first, because the downstream bed (and a bridge's `y`)
   depends on it. A stream may end in a lake: end its line at the shore, or the world check warns that it runs
   on under the lake (it shows there as a dark tongue in the water).

### Placement rules worth remembering

- Boulders and stones sink: `gen.SINK` (boulder_01 0.48, boulder_03 0.44, boulder_02 0.21, stones_01 0.15 times
  the scale); `put` applies it when `y` is not given.
- On slopes the builder seats props for you (`assetgarden/seating.py`, docs "Placing assets"). Benches, tables,
  carts and landmarks get a level pad, rocks lean, and trees and the rest sink until no foot hangs. Don't work
  out a slope sink by hand: a `y` below -0.3 counts as sunk on purpose and skips the pad. Stacks (crates, bales,
  cairns: `y` set to the top of what's under) come down with what they rest on, so stack as before. `batch.py`'s
  `ag world --check` lists anything still more than 15 cm in the air.
- Crags: `crag(L, cx, cz, r, n, scale=(2.6, 4.6))` crowds n boulders within r, biggest in the middle (up to
  1.35x the range); under scale ~2.5 they read as lone rocks. `skirt()` lays fallen stones round one. Keep trees
  off a crag (a scatter predicate keeping them r + 5 m from its centre; r + 2.5 still let the canopy hide Hob
  Crags' rocks from above).
- Dark sections: the `woods` theme gives the dark floor; darkness itself comes from many tall trees (scale
  1.2-1.7, 60-110 per tile) and small clearings. Glowing props (`mushrooms_glow_01`, `lantern_mote`,
  `lantern_spirit`, `flower_glow_01`) give the mystery.
- Jetty (`jetty_01`, deck top 1.21 m): `y = level + 0.2 - 1.21 - ground`. Moored boat: `y = level - 0.3 - ground`.
- Boardwalk over a bog or marsh: `boardwalk(L, stretch)` lays the pieces along a stretch of the walk at one deck
  height; split the path's dirt surface so it stops at both ends of the stretch (Peat Hags).
- Bridge: `bridge(L, a, b, stream)` seats `bridge_stone` (scale 1.3, ends at 2.6 m) where walk segment a-b
  crosses the stream. Stepping stones: `stones_across(L, a, b, stream, width)`.
- Over water: a prop's `y` is relative to the lake bed, so a light over a lake takes `L.lake - L.h(x, z) + 1.2`.
- Stacking: `y` = height of what it rests on (`crate_01` is 0.34 m tall; measure others with
  `footprint.points`). Stack exactly over the lower prop, or it floats.
- Hovering props (`lantern_mote`) take a `y` of 1-1.5 m.
- Archways are solid: never across a walk. Gates: `gates` on a boundary, never across a walk (leave a gap in the
  boundary for the walk; the world check warns "walk N crosses boundary ...").
- `scatter` prints `scatter: placed 3 of 18 ...` when it places under 60% of what you asked (batch.py shows these
  under the section's line): the area is too full, the `gap` too wide, or the predicate too narrow. Small ground
  cover (grass, flowers, moss, ferns, mushrooms, heather, reeds) doesn't block bigger props, so it can go first;
  a big `gap` (4-6 m) still counts every tree, rock and bush already placed, so keep tree gaps at 1.5-2.5 m.
- Wall gate distances are metres along the boundary line from its first point to the gate's middle.

## 4. Generate and check

1. `uv run python $K/batch.py $SCRATCH NAME1 NAME2 ...` (upstream sections first). It runs every `s_NAME.py`,
   then:
   - generate: each section's prop count, and any `scatter:` shortfall under it;
   - connectors: must print `connectors ok`; lists the open connectors;
   - `ag world --check`: `clean`, or its warnings (walks that don't join, walks through a boundary or gate, gates
     that don't fit, unknown assets, dry or spilling lakes);
   - slopes vs `$SCRATCH/base.json`: existing sections must not get meaningfully steeper, lakes keep their size;
   - the steepest walk points of each named section (slope over 2 m, like slopes.py), one per stretch, flagging
     over 30 degrees, points by an edge connector (see 2.4) and stream crossings (a ford reads steep where the bed
     cuts the path). Walks stay under about 30 degrees; stepping stones down a bank may go over.
   Name existing sections you regenerated too (an edited neighbour): their slope change still shows against the
   base. `--no-gen` re-checks without regenerating, `--no-check` skips the slow world build; a quick loop while
   moving paths is `batch.py $SCRATCH NAME --no-check`.
2. `uv run python $K/fill.py NAME ...` for the bare patches the renders would show: fill each `!` square (and
   `.` squares in a wood) with trees, scrub or a set piece, regenerate, and run it again. Open heath, lawns and
   yards may stay thin on purpose. `uv run python $K/fillin.py $SCRATCH/bNN/s_NAME.py --trees A,B --bushes C,D`
   finds the `!` squares itself and adds a scatter loop for them before the script's `L.save()`; regenerate and
   run fill.py again (a square with a path or pond in it, or inside a fence, may need a hand-placed set piece).
   `--skip "X,Z;X,Z"` (a value starting with a minus is fine) leaves the squares centred there open (a green, a fair ground, a yard, flint pits): without
   it fillin plants trees on them. fill.py counts an asset not imported yet as 0 m tall, so run it after import.
   `scatter` never plants inside a closed wall or fence, so a walled churchyard or yard is planted by hand.
3. **Never run plain `ag world` in a script**: it opens an interactive walker window and waits.
4. **Back up the player's saves before the first render** (AGENTS.md "Hard rules"): check the user's terminal
   that they are not playing, then `uv run python $K/saves.py backup $SCRATCH/bNN/saves` (it refuses while Godot
   runs). At the end `saves.py check $SCRATCH/bNN/saves` lists what changed, with times; restore only what your
   runs changed: `saves.py restore $SCRATCH/bNN/saves --only NAME --yes`. `--shots` renders and benches run
   Godot with their own user folder (`<data_root>/godot_user`) and should change nothing; anything changed is
   the user playing, or a run that was not isolated (fix that run, see `run_godot(..., isolated=True)`).
5. Render: `uv run python $K/render.py $SCRATCH/bNN NAME ... [--events ID ...]` in the background does steps 4-6
   in one go: it refuses while Godot runs, backs up the saves to `bNN/saves` (keeping an earlier backup), runs
   `uv run ag world NAME --shots` per section (half a minute to a minute each, logged to `bNN/shot_NAME.log`; a
   failure is reported and the rest go on), renders the events (`event_shots.py --sheet`), makes the sheets,
   checks the saves and prints the sheets to read. By hand: `ag world NAME --shots` per section, to
   `D:/AssetGarden/qa/world/NAME/`, then `uv run python $K/sheet.py NAME ...`. Read each
   `D:/AssetGarden/qa/world/sheets/NAME_sheet.png`: the overview on top, the walk shots below. Fix floating props,
   props in paths, odd turns, crags hidden by trees, big boulders looming over a path (keep a crag's centre a few
   metres further off a path than its radius). The walk shots follow the walk route, which runs on into the
   neighbours, so a shot may show a neighbour's props; one past an open connector looks out over empty land. STALE
   means the shot is older than the section file (it may only have been regenerated unchanged).
   Things the sheets have caught:
   - **Empty land beside a river or past the yard.** Fill it with trees, scrub and grazing beasts.
   - **A fenced plot left empty.** `scatter` never places inside a closed boundary, so plant it by hand with a
     jittered grid of `put`s and a small `r=`.
   - **Trees that won't fit.** Scatter calls run in order and each keeps clear of what is already placed, so
     scatter trees before bushes, or the bushes take the trees' room.
   - **Small plants missing from the overview.** Flowers and grass are not drawn that far off, so judge them
     from the walk shots.
6. Render each new event at its time: `uv run python $K/event_shots.py EVENT_ID ...` reads its hours, season,
   weather and every-how-many-nights from events.gd, runs `ag world SECTION --shots` with the `--hour`,
   `--season`, `--weather fair`, `--day` and `--look X,Z` that put it under way in view, and prints the command
   and the folder (`D:/AssetGarden/qa/world/SECTION_<H>h[_fair]_<S>[_d<D>]/`). `08_look` and `09_look_high`
   look at the event (a small figure may stand half behind a prop: look closely). `--sheet` puts every event named
   on one sheet, `sheets/events_sheet.png`, a row each with its two look pictures (`--dry-run --sheet` remakes it
   from the renders already there). Check that the fires, lamps, lanterns and lit windows show. `--at 0.2` renders
   earlier in its hours, `--list SECTION` lists a section's events.
7. If no Python in `assetgarden/` changed, the unit tests are optional; otherwise
   `uv run python -m unittest discover -s tests`.

## 5. Events and interactions

Every batch gives its new places something to happen and something to do. Each one goes into four scripts in
`godot/world/`, and each script's doc comment at the top stays in step with what is added. Write it all in one
spec, `$SCRATCH/bNN/wire.yaml` (the format is in `wire.py`'s docstring; `examples/wire_b03.yaml` is a whole batch),
then `uv run python $K/wire.py $SCRATCH/bNN/wire.yaml`:

- It adds each event to `EVENTS`, its line to the seasonal list in the top comment (or `all_year` to the all-year
  paragraph), its album row, its villager talk and its coming talk; each landmark prop to the album with its
  `AIM_UP`; and each new interaction kind to `KINDS`, `SECTION_KINDS`, `REACH`, `LINES`, `prompt()` and the shared
  branch of `act()` with its card head, with the top comment and the comment above `SECTION_KINDS`.
- `!!` lines are warnings: an event with no talk or photo, a seasonal one with no coming talk, a section not in
  `world.yaml`, a kind with no lines, an asset not imported.
- It refuses an id or kind already there and writes nothing, so to redo it, `git checkout` the four scripts and
  run it again. `--dry-run` shows what it would add.
- It ends by checking that each changed script parses, and prints the album count for the docs.

What goes in the spec:

1. **Events** (`events.gd` `EVENTS`): `id`, `name`, `at: [[section, x, z], ...]`, `hours: [from, to]`, `weather`,
   `every`, `kind`, `size`, `see`, `hint`, and the kind's own fields. The comment above `EVENTS` documents every
   field.
   - **Hours** are a clock hour or `"rise+1.5"` / `"set-0.5"` (hours from today's sunrise or sunset).
   - **`every`** is every how many days or nights (1 is every one).
   - **`weather`** is `""` (any), `"dry"` or `"clear"`.
   - **`season: [a, b]`** (written as `Vector2(a, b)`) limits it to a time of year. The year runs 0 spring, 1 summer, 2 autumn,
     3 winter: midsummer 1.5, midwinter 3.5, Christmas about 3.45-3.62, Twelfth Night 3.62-3.72, Easter
     0.38-0.52. A range may wrap past 4.
   - **Kinds used most:**
     - `fire`
     - `forge` (fires with smoke; `"smoke": [x, y, z]` sets where the smoke rises)
     - `folk`: `count` and `scale` people, the rigged villagers in turn. `mode: work` puts them at `spots`,
       `[x, z]` off the middle, turned to it and playing `anim` (default `Farm_Harvest`; `Interact` for handling
       a thing), each with a basket unless `basket: false`; `mode: play` has them jogging about within `size` m.
     - `procession`: lanterns along a `path`, with `count`, `speed`, `gap`, `lift`, `pause`
     - `wisps`

     Others are `candles`, `pulse`, `dance`, `maypole`, `drove`, `bounds` and `cheeses`. Copy the nearest existing
     event's fields.
   - **`doc`** (seasonal) is its line in the top comment's seasonal list; an all-year event goes into the
     batch's `all_year` text, which joins the end of the all-year paragraph.
2. **`photo`**: each event's album row (`page` 5, `near` m, `hint`). Each new landmark prop goes under `photos:`
   with `prop`, `name`, `near`, `hint` and, for a tall one, `aim_up` (how far above its base to aim, m).
3. **`talk`**: a villager telling of the event when it has not been seen (`EVENT_TALK`). A seasonal event also
   gets **`coming`** (`COMING_TALK`), with `%s` for how many days off it is.
4. **`interactions`**: for a new prop worth a look, `kinds` (asset id -> kind) and under `things` the kind's
   `reach` (if not 3.5 m), `prompt` (shown as `"Q  Lift the eel trap"`), card `head` and four `lines`, taken in
   turn. An asset that is something else in one section goes in `section_kinds`, described by `section_doc`. `doc`
   is the batch's piece of the top comment's list of things to do, ending with a comma.
5. **Check a hand edit**: wire.py checks its own edits. After changing one of these scripts by hand, check it
   parses: `"$G" --headless --path godot --check-only --script res://world/events.gd`, where `G` is the `godot:`
   path in `~/.assetgarden/machine.yaml` (or `config.yaml`).

## 6. Document and commit

1. Write `$SCRATCH/docs.yaml` with `rows:` (each new section's description column: a detailed description
   naming the theme and the assets used, counts and scales of the main filler) and `lakes:` (each new lake's
   comment: how it holds and its size and depth, from `probe.py`), then `uv run python $K/docs.py
   $SCRATCH/docs.yaml`. It fills in the grid and connectors columns, adds "to NAME" to the neighbours' rows (and turns
   the "(open)" of that way out in their description into "to the Title") and places the lake entries; anything it can't link it prints with `!!`. If an existing lake changed size, list it
   under `lakes:` too with its full new comment (docs.py replaces the entry and rewraps it); an existing section
   whose connectors moved goes under `rows:` with its whole description, and so does one a new asset upgraded.
   Take counts and prop names from the generated YAML, not from memory: `uv run python $K/counts.py NAME ...`
   prints each section's props by family ("oaks (37)" is `tree_oak_01` and `_02` together) with scale ranges.
   After docs.py, `counts.py NAME ... --check` compares each row with its section: `!!` is a count that matches
   nothing or an `asset` id not placed (fix it); `??` names a tree or beast not placed (drift, or a stand-in or a
   place name, which is fine); "not checked" words ("thorn scrub (43)") need a look by eye.
2. The same `docs.yaml` carries the rest of `docs/sections.md` (format in `docs.py`'s docstring,
   `examples/docs_b03.yaml` is a whole batch):
   - `events_row`: the batch's events for the `events.gd` row in the table of pieces, each with its kind
     ("the lamp at the Pest House every other evening (kind `candles`), ... and a glow ... (kind `pulse`)"); the
     row's old last "and" becomes a comma, or start the text with ";" to join it as written
   - `interactions_row`: the batch's things to do for the `interactions.gd` row, with asset ids and reaches
   - `seasons`: a sentence on the batch's seasonal events for the Seasons paragraph

   The album count in the `photos.gd` row is set from `photos.gd` itself, so run docs.py after wire.py. Text
   already there is left alone, and a changed `events_row` or `interactions_row` replaces its earlier version,
   so docs.py can be rerun after changing the spec.
3. Only commit when the user asks. Previous batches used one commit titled like
   "Add eight wild sections: a tor, a black pool, the wildwood and a boulder field", with a body saying where they
   are, what each is, the new events and assets, and any changes to existing sections or terrain. `.tscn` files are build output and gitignored.
4. Optional: `ag bench thorn_green --world` (three runs) to add a cost note under "Dense sections and render
   cost", as some earlier batches did.
