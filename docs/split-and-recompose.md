# Split and recompose: building an asset from parts

An asset with `parts:` in its `assets/<group>.yaml` is not meshed in one go. Each mesh part gets its own concept images, its own
TRELLIS mesh and its own full texture bake, and Blender then assembles them into the asset's GLB
(`blender/assemble_asset.py`). Foliage parts become alpha-cut leaf cards instead of a mesh.

## When it helps, when it does not

- **Helps:** assets made of distinct pieces, where one piece would otherwise get a small share of the texture
  (bridge deck plus walls, a stall frame plus its awning, a fire pit ring plus logs). Texel density roughly doubled
  for the bridge, stall and fire pit.
- **No gain:** one smooth hull (a rowboat), or an asset already at its category's texture limit. The windmill
  gained nothing (143 vs 149 px/m), and the original bell tower gains nothing either.
- Compare before keeping: `ag compare ORIGINAL SPLIT` shows the QA numbers side by side, then opens the zoo on both.

## Part fields (in the asset's `assets/<group>.yaml`, under `parts:`)

| field | what it does | re-meshes? |
| --- | --- | --- |
| `prompt`, `category`, `size_m`, `tri_budget` | what the part is | yes (`prompt` re-rolls every part, see below) |
| `rotate: [x, y, z]` | Euler degrees; fixes a part that came out lying the wrong way, then re-seats it | no |
| `orient: long_x` / `long_y` | turns the part 90 degrees about z if its footprint's long side runs the other way | no |
| `scale: [x, y, z]` | stretches the part (thin a wall with `[1, 0.75, 1]`) | no |
| `place: { on_top_of: [a] }` / `{ within: [a] }` | positions the part relative to parts listed **earlier**; `sink` embeds it, `align: none` keeps x/y | no |
| `offset: [x, y, z]` | final nudge, applied after everything else | no |
| `collide: false` | the part gets no collision: its hull is left out of the asset's one convex hull, so it can be walked through and never lifts the hull (a bridge's handrails, `footbridge_plank`). At least one part must still collide | no |
| `mesh_resolution: "512"` | skip the full-resolution attempt that is known to run out of memory | no (not hashed) |

Order of operations when assembling: `rotate`, `orient`, `scale`, `place`, `offset`. Never write `on:` in YAML: it parses as
the boolean true (use `on_top_of`).

New `Part` fields never change existing hashes unless they are listed in `assetgarden/invalidate.py`
(`MESH_PART_FIELDS`). Run `uv run python -m unittest discover -s tests` after touching `manifest.py` or `invalidate.py`.

## Re-rolling one part

Editing one part's prompt makes `ag run` re-roll **every** part (the concept hash covers all prompts), and TRELLIS output is not
repeatable, so approved parts would come out different. Use:

```
uv run ag reroll ASSET PART          # --dry-run, --no-build, --same-seeds, --adopt-mesh
```

It moves that part to the next seed block, deletes only its files, and rebuilds the asset around the other parts as they are.

## What QA tells you for parts assets

- **parts connected:** a part hovering more than 2% of `size_m` clear of the others. Fix with `place` or `offset`.
- **parts aligned:** elongated parts whose long sides disagree (one runs along x, another along y): one came out sideways.
  Fix with `orient` (or `rotate`).
- **part textures:** a major part (at least a third of the asset's size) in a category with a smaller texture than the asset's own.
  It will look softer than the rest.
- **texel density** names a 512 fallback when a part's mesh was generated at reduced resolution.

These checks only exist for assets assembled after they were added; reassemble to get them.

## Lessons about TRELLIS

- Generated parts often bring their own supports (an awning with poles). "No poles" in a prompt is unreliable;
  "fabric only, on its own" works better. Make small attachments separate parts.
- Parts come out in arbitrary orientations. Check the top view and use `rotate` / `orient`.
- Thin or flat pieces tend to come out as shards; give them a little thickness in the prompt.
- At full resolution the mesh stage can run out of memory and retries at 512 (about 3 minutes wasted each time). The log then
  suggests `mesh_resolution: "512"` for that part.
- Output is not repeatable: the same prompt and seed can give a different mesh. Keep a good one; do not re-mesh approved parts.
- Every asset still carries the "watertight" warning. It is a TRELLIS limitation, not something a part fixes.
