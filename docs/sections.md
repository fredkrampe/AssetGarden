# World sections

The world is built from **sections**: named, square tiles of town, countryside or woods that are built one at a
time, changed later, and joined into one walkable world. Walk it with `ag world` (all sections) or
`ag world <name>` (one section). Edit one from above with `ag edit <name>`.

## The pieces

| file | what it is |
|---|---|
| `world.yaml` | the map: each section's name and grid position |
| `godot/world/sections/<name>.yaml` | one section as data: roads and paths, buildings, props, connectors, walk path. **The source**; edit it with `ag edit <name>` or by hand |
| `godot/world/sections/<name>.tscn` | the Godot scene built from the YAML by `ag world` and by every save in the editor. Do not edit; not in git |
| `assetgarden/sections.py` | the section data model and the scene builder |
| `assetgarden/editor.py`, `assetgarden/editor_static/` | the top-view editor (`ag edit`) |
| `godot/world/section.gd` | the script on every section's root node: collision floor, connectors, checks |
| `godot/world/world.tscn` / `world.gd` | places the sections, checks their connections, starts the walker |
| `godot/world/walker.gd` | the first-person walker (strolls the walk paths from section to section; WASD takes over, P resumes) |
| `godot/world/surface_patch.gd`, `ground.gdshader` | placeholder ground: grass, cobbles, dirt road |
| `godot/world/house_placeholder.gd` | stand-in houses until the building kit exists: style (plaster, timber, stone), wall/roof/trim colours, door position, chimney, shop front with awning |

`godot/world/world.json` is written by `ag world` from `world.yaml`; do not edit it.

## The section file

```yaml
name: mill_road
theme: countryside
surfaces:                 # drawn in order, later ones on top
- name: road
  kind: dirt              # dirt, cobbles or grass
  width: 6
  points: [[0, -24], [0, -14], [3.5, -7], [9, 0]]   # centre line; a patch per stretch plus one at each bend
buildings:
- name: Farmhouse
  at: [13, -15]
  turn: -90               # the front (door) faces this way
  size: [9, 5.5, 8]       # width, wall height, depth
  style: timber           # plaster, timber or stone
  wall: '#ebe0c7'
  roof: '#6b5433'
  trim: '#594026'
  chimney: true           # also: roof_height, door_offset (-0.5..0.5), shop_front, awning
props:                    # [asset id, x, z, turn] or [asset id, x, z, turn, scale]
- [well_stone, 7, -17, -90]
connectors:
- {name: North, at: [0, -24], width: 6, kind: road}
walk: [[0, -24], [0, -14], [3.5, -7], [9, 0]]
```

Frame: x east, z south, both -24..24 m. `turn` in degrees: 0 faces south (+z), 90 east, -90 west, 180 north.
The editor rewrites the file in this layout when it saves, so comments added by hand are not kept.

## The editor (`ag edit <name>`)

Opens the section from above in the browser (served from this machine only; Ctrl+C in the terminal stops it).

- **Palette** (left): every imported asset by group, with its footprint. Drag one onto the map, or click it
  and click the map (Shift keeps placing). New props get a small random turn, so repeats don't line up.
- **Map**: props drawn as their real footprint with a triangle on the front, buildings with roof, door and
  name, roads and paths, connectors (orange), the walk path (dashed, arrow shows its direction), and the
  neighbouring sections faintly beyond the edges. Props that crowd the walk path are outlined red.
- **Select** by clicking, Shift+click to add, or drag a box on empty ground. **Move** by dragging or with the
  arrow keys (0.1 m, Shift 1 m). **Turn** with R / Shift+R (15 degrees) or Alt+wheel (5 degrees).
  Ctrl+D duplicates, Del deletes, Ctrl+Z / Ctrl+Y undo and redo, G snaps to 0.5 m.
- **Roads, paths and the walk path**: select one, then drag its points. Double-click the line to add a point,
  double-click a point to remove it. Line ends and connectors snap onto the tile edge. "Walk along it" copies
  a road's points to the walk path.
- **Inspector** (right): exact values for the selection; for a prop, the asset can be swapped (its `_NN`
  variants are listed first). Add buildings, roads, paths and connectors with the buttons at the top.
- **Save** (Ctrl+S) writes the YAML and rebuilds the scene; **Walk it** saves and opens the section in Godot.

## Rules every section follows

- **One tile, 48 x 48 m**, centred on the section's root node: x and z both run from -24 to +24. Something too
  big for one tile (a town square, a lake) becomes a 2 x 2 group of sections that connect to each other.
- **Compass**: north is -z, south is +z, east is +x, west is -x. In `world.yaml`, `grid: [column, row]`:
  columns run east, rows run north.
- **Ground level is y = 0** everywhere along the edges, so neighbours meet without a step.
- **Connectors** mark every road or path that leaves the tile: a `Marker3D` under `Connectors`, placed exactly
  on the edge (x or z = +-24) at the centre line of the road, with metadata `width` (metres) and `kind`
  (`road`, `path`, ...). Two neighbouring sections connect when their connectors on the shared edge have the
  same offset along it and the same width. The world checks this when it loads (`world: connections ok`).
  A connector facing an empty tile is fine: it is where the world will grow.
- **Walk path**: a `Path3D` named `WalkPath`, from one connector to another, kept clear of props. Start and
  end it exactly on connectors: where two sections' paths meet at a shared connector (ends within 1.5 m), the
  walker carries straight on from one into the other. At an end with no neighbour it turns round. The walker
  strolls at 1.1 m/s. When the world loads it prints where each path's ends lead
  (`world: market_lane path start: walks on into mill_road`).
- **Bending roads**: lay them as a chain of rotated surface patches, one per straight stretch, plus a short
  patch at each bend to fill its outside corner. Dirt ruts follow each patch, so they follow the bend;
  footpaths set `ruts = false`.
- **Node layout** of the built scene: `Ground` (surface patches; grass first, roads on top with a higher
  `layer`), `Buildings`, `Props` (instanced `res://assets/<id>.glb`), `Connectors`, `WalkPath`.

## Placing assets

- Assets face **+Z** (toward the viewer in the zoo). Turn each one to face where it is seen from: on the west
  side of a north-south street (x < 0) that is a 90 degree turn about y, on the east side -90.
- **Rotations in the `.tscn`** (the builder handles this; it matters only when reading a scene): Godot stores the 3 x 3 part of `Transform3D(...)` row by row.
  A turn of θ about y (as `rotation_degrees.y = θ` would give) at position (x, 0, z) is
  `Transform3D(cos θ, 0, sin θ, 0, 1, 0, -sin θ, 0, cos θ, x, 0, z)`, so +90 is
  `Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, x, 0, z)` and makes an asset face +x.
  Writing the numbers column by column turns everything the wrong way round.
- Assets stand on their base at their origin, so `y = 0` puts them on the ground.
- Use the ids from `assets/*.yaml`; `ag world` stops if a section uses an asset that is unknown or not imported.
  `ag rename` updates the section files that place the renamed asset.
- For things placed many times, prefer the `_NN` families (`crate_01`, `shrub_01`), so variants can be swapped in.

## Adding a section

1. Pick a name (lowercase, underscores) and a free grid cell next to an existing section.
2. Add it to `world.yaml` with its grid cell.
3. `ag edit <name>` starts it empty. Put connectors where it meets its neighbours (shown beyond the edges),
   lay the roads, draw the walk path from connector to connector, then buildings and props. Save.
4. `ag world --check`, then `ag world <name>`.
5. `ag world <name> --shots` renders an overview and views along the walk path to `<data_root>/qa/world/<name>/`.

## Sections

| name | grid | what it is | connectors |
|---|---|---|---|
| `market_lane` | 0, 0 | village street, fountain square on the west side, market stalls and a tavern on the east; the south end turns to a dirt road into the countryside | north (road, 6 m), south (road, 6 m) |
| `mill_road` | 0, -1 | the dirt road from Market Lane bends east through farmland: farmhouse and barn with their yard, a windmill, a fire pit with stump seats, a hay field with a scarecrow, an ancient oak; a footpath branches south at a signpost | north (road, 6 m, to market_lane), east (road, 6 m), south (path, 2 m) |
