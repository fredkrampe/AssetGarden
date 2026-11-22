# World sections

The world is built from **sections**: named, square tiles of town, countryside or woods that are built one at a
time, changed later, and joined into one walkable world. Walk it with `ag world` (all sections) or
`ag world <name>` (one section).

## The pieces

| file | what it is |
|---|---|
| `world.yaml` | the map: each section's name and grid position |
| `godot/world/sections/<name>.tscn` | one section, a Godot scene (text; edit it here or in the Godot editor) |
| `godot/world/section.gd` | the script on every section's root node: collision floor, connectors, checks |
| `godot/world/world.tscn` / `world.gd` | places the sections, checks their connections, starts the walker |
| `godot/world/walker.gd` | the first-person walker (strolls the walk path; WASD takes over) |
| `godot/world/surface_patch.gd`, `ground.gdshader` | placeholder ground: grass, cobbles, dirt road |
| `godot/world/house_placeholder.gd` | stand-in houses until the building kit exists: style (plaster, timber, stone), wall/roof/trim colours, door position, chimney, shop front with awning |

`godot/world/world.json` is written by `ag world` from `world.yaml`; do not edit it.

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
- **Walk path**: a `Path3D` named `WalkPath`, from one connector to another (or a loop), kept clear of props.
  The walker strolls it at 1.3 m/s and turns round at the ends. Later the walker will chain paths across
  connected sections.
- **Node layout** under the root: `Ground` (surface patches; grass first, roads on top with a higher `layer`),
  `Buildings`, `Props` (instanced `res://assets/<id>.glb`), `Connectors`, `WalkPath`.

## Placing assets

- Assets face **+Z** (toward the viewer in the zoo). Turn each one to face where it is seen from: on the west
  side of a north-south street (x < 0) that is a 90 degree turn about y, on the east side -90.
- **Writing a rotation by hand in the `.tscn`**: Godot stores the 3 x 3 part of `Transform3D(...)` row by row.
  A turn of θ about y (as `rotation_degrees.y = θ` would give) at position (x, 0, z) is
  `Transform3D(cos θ, 0, sin θ, 0, 1, 0, -sin θ, 0, cos θ, x, 0, z)`, so +90 is
  `Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, x, 0, z)` and makes an asset face +x.
  Writing the numbers column by column turns everything the wrong way round.
- Assets stand on their base at their origin, so `y = 0` puts them on the ground.
- Use the ids from `assets/*.yaml`; `ag world` stops if a section uses an asset that is unknown or not imported.
  `ag rename` updates sections that place the renamed asset.
- For things placed many times, prefer the `_NN` families (`crate_01`, `shrub_01`), so variants can be swapped in.

## Adding a section

1. Pick a name (lowercase, underscores) and a free grid cell next to an existing section.
2. Create `godot/world/sections/<name>.tscn` with `section.gd` on the root and `section_name` set; copy
   `market_lane.tscn` as a starting point.
3. Put connectors where it meets its neighbours, matching theirs.
4. Add it to `world.yaml`, then `ag world --check`, then `ag world <name>`.
5. `ag world <name> --shots` renders an overview and views along the walk path to `<data_root>/qa/world/<name>/`.

## Sections

| name | grid | what it is | connectors |
|---|---|---|---|
| `market_lane` | 0, 0 | village street, fountain square on the west side, market stalls and a tavern on the east; the south end turns to a dirt road into the countryside | north (road, 6 m), south (road, 6 m) |
