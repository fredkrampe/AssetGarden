# Asset manifests

Each `*.yaml` file in this folder is one **group** of assets, named after the file:
`street.yaml` is the group `street`. Groups are themes / settings:

| group         | what goes in it                                                      |
|---------------|----------------------------------------------------------------------|
| `street`      | town streets: lamps, signs, hydrants, street furniture               |
| `market`      | market square and tavern: stalls, barrels, crates, trade goods       |
| `countryside` | farms and countryside: carts, hay, wells, fences, campfires          |
| `garden`      | gardens and parks: benches, fountains, statues, planters             |
| `mystic`      | magical things: glowing plants, runes, crystals, spirit lights       |
| `landmarks`   | big set pieces: towers, windmills, bridges, arches, the ancient tree |
| `woods`       | forest and wild land: trees, bushes, ferns, boulders, fallen logs   |
| `waterside`   | lakes and ponds: reeds, water lilies (ground cover), a jetty        |
| `people`      | villagers and travellers, built in an A-pose to be rigged and animated |
| `churchyard`  | graveyards: headstones, crosses, chest tombs, crypts                 |
| `facade`      | ornaments the house builder hangs on fronts: porches, lanterns, roses, window boxes, signs (docs/sections.md "Houses") |

- **Moving an asset to another group** means moving its entry (with any comment lines above it) to the other
  file. Nothing gets rebuilt: the group feeds no hash, and the files in the Godot project keep their names.
- **New group**: create `assets/<name>.yaml` with an `assets:` list, or run `ag add ... -g <name>`.
- Ids must be unique across all files (the loader names both files if one is repeated).
- Do not write a `group:` field; the file name decides it.
- `assets.yaml` at the project root is no longer read. If it exists, `ag` stops with an error.

## Tags

`tags: [trial, glowing]` on an entry adds free labels that cut across groups. Tags feed no hash.
In use now:

- `trial`: both sides of each single-mesh vs split-mesh comparison pair (the two entries share a prompt).
  `ag zoo -t trial` shows only those; `ag compare A B` compares one pair.

## Selecting by group or tag

`-g/--group` and `-t/--tag` work on `run`, the stage commands, `status`, `zoo` and `review`
(repeatable; several values of one option mean "any of them"):

    ag status -g market
    ag zoo -g garden -g mystic
    ag zoo -t trial
    ag run -g countryside
    ag add stone_trough "mossy stone water trough" -g countryside -c prop_medium -s 1.4

## Entry fields

Add entries with `ag add`, or by hand; then build with `ag run --only <id>`. Keep `id` and `status` on the
entry's first line (`ag review`, `ag rename` and the reject reset edit that line in place).

- `status` (you set it after reviewing the asset in `ag zoo`, or with `ag review`):
  - `pending`: not reviewed yet (default)
  - `approved`: you are happy with it; informational only
  - `rejected`: the next `ag run` rebuilds it from new concept seeds, then resets this to pending
- `category` is the build tier (triangle budget, texture size; see config.yaml), not the group.
- `parts: [...]` builds an asset from several pieces (mesh parts + foliage cards); see `tree_oak_ancient` in
  landmarks.yaml and docs/split-and-recompose.md.
- `decal: { text, color, font, sides, scale, offset }` paints lettering on the largest flat vertical face
  (prompt for a blank board; image models cannot spell).
- `color_match: { strength }` (strength 0-1, default 1) shifts the baked texture's colour back towards the
  concept image. Image-to-3D textures come out paler than the concept (about half the saturation, and
  lighter): use it when a strongly coloured asset looks washed out (squirrel_01). It reruns clean onward only.
- `metal: true` keeps the model's own metallic and roughness maps. Leave it out for anything not mostly metal:
  the clean stage otherwise makes the surface matte (metallic 0, roughness at least 0.45), because image-to-3D
  calls fur, grass and wood metal and those go black against the sun (blender/surface.py). Set on iron, tin,
  steel, copper and brass things (fence_iron_01, cauldron, trash_can); wood or stone with metal fittings stays matte.
- `rig: { kind: humanoid | quadruped, animations, samples }` auto-rigs and animates the asset after clean
  (people walk, idle, sit, talk...; animals walk and graze); see docs/rigging.md. Prompt people in an A-pose.
- Editing prompt, category, size_m, emissive, decal, color_match, metal or rig on a built asset marks it stale in `ag status`;
  the next `ag run` rebuilds only the affected stages.
