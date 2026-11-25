# Asset naming

Asset ids follow **`<noun>_<kind>_<NN>`**, broadest word first, so related assets sort together
(`ag status`, the zoo, file listings) and a scene or scatter tool can find a whole family by prefix.

| part | meaning | examples |
|---|---|---|
| `noun` | what the thing is | `tree`, `shrub`, `statue`, `bench`, `lamp`, `well` |
| `kind` (optional) | a variety you would choose on purpose | `tree_oak`, `statue_lion`, `lamp_street`, `well_moon` |
| `_NN` (optional) | interchangeable copies, for random picks and scatter | `crate_01`, `shrub_01`, `rock_crystal_01` |

Rules:

- **Noun first.** `statue_lion`, not `stone_lion`; `table_cafe`, not `cafe_table`.
- **Compound nouns stay whole** when splitting them would read wrong: `fire_pit`, `hay_bale`, `log_pile`,
  `phone_booth`, `trash_can`, `bell_tower`, `beehive_skep`, `signpost_crossroads`.
- **Material only when it tells two things apart.** `well_stone` vs `well_moon`; `bench_park` vs `bench_park_ornate`.
- **A two-digit `_NN` means "one of a family of interchangeable copies".** Use it from the first copy
  (`crate_01`) for anything you are likely to place many of: rocks, shrubs, crates, barrels, stumps, hay,
  piles, mushrooms, crystals, fence sections. A descriptive word without a number means a distinct asset
  you place on purpose.
- **Trial versions** of the same asset (same prompt, built differently) add a descriptive suffix:
  `fountain` / `fountain_tiered`. When a trial is decided, delete the loser; the winner may then drop its suffix.
- Ids are lowercase letters, digits and single underscores (`__` is reserved for parts).

Renaming a built asset: `ag rename OLD NEW` (keeps meshes and approval; re-runs clean, qa and import). It
also updates the world sections that place it and any code that names it in quotes (`BOUNDARY_KINDS`, the
ground cover lists); `--dry-run` lists every file it would touch.
For many renames, use `--no-build` on each and then one `ag run`, which batches the rebuild by stage.

## Rename of 2026-11-22

The library was renamed to this scheme in one batch (15 ids were already fine and kept):

| group | old | new |
|---|---|---|
| countryside | fence_section | fence_iron_01 |
| countryside | rock | rock_crystal_01 |
| countryside | stone_well | well_stone |
| countryside | stone_well_gabled | well_stone_gabled |
| countryside | picnic_table | table_picnic |
| countryside | wooden_cart | cart_hand |
| countryside | hay_bale | hay_bale_01 |
| countryside | hand_pump | pump_water |
| countryside | water_trough | trough_water |
| countryside | tree_stump | stump_01 |
| countryside | rowboat | boat_row |
| countryside | milk_churn | churn_milk |
| countryside | wooden_ladder | ladder_step |
| countryside | log_pile | log_pile_01 |
| countryside | pumpkin_pile | pumpkin_pile_01 |
| garden | bench | bench_park |
| garden | park_bench_iron | bench_park_ornate |
| garden | stone_statue | statue_robed |
| garden | stone_statue_plinth | statue_robed_plinth |
| garden | stone_lion | statue_lion |
| garden | bird_bath | birdbath |
| garden | garden_gnome | gnome |
| garden | flower_planter | planter_flower |
| garden | shrub | shrub_01 |
| landmarks | stone_archway | archway |
| landmarks | stone_archway_pillared | archway_pillared |
| landmarks | stone_bridge_small | bridge_stone |
| landmarks | stone_bridge_walled | bridge_stone_walled |
| landmarks | stone_obelisk | obelisk |
| landmarks | ancient_tree | tree_oak_ancient |
| landmarks | windmill_small | windmill |
| landmarks | bell_tower_small | bell_tower |
| market | crate | crate_01 |
| market | market_stall | stall_market |
| market | market_stall_awning | stall_market_awning |
| market | barrel | barrel_01 |
| market | clay_urn | urn_clay |
| market | tavern_sign | sign_tavern |
| market | treasure_chest | chest_treasure |
| market | anvil_stump | anvil |
| market | wine_barrel_rack | rack_wine |
| market | wine_barrel_rack_split | rack_wine_split |
| market | market_scale | scale_balance |
| mystic | magic_lantern | lantern_mote |
| mystic | glow_mushrooms | mushrooms_glow_01 |
| mystic | rune_stone | runestone |
| mystic | crystal_cluster | crystals_01 |
| mystic | iron_cauldron | cauldron |
| mystic | orb_pedestal | pedestal_orb |
| mystic | glow_flower | flower_glow_01 |
| mystic | spirit_lantern | lantern_spirit |
| mystic | moon_well | well_moon |
| street | street_lamp | lamp_street |
| street | street_sign | sign_street |
| street | fire_hydrant | hydrant |
| street | cafe_table | table_cafe |
| street | cafe_table_solid | table_cafe_solid |
| street | street_clock | clock_street |
| street | lantern_post | lamp_lantern |

Kept as they were: scarecrow, wheelbarrow, beehive_skep, signpost_crossroads, fire_pit, fire_pit_hearth,
fountain, fountain_tiered, sundial, windmill_capped, bell_tower_pavilion, mailbox, trash_can, bollard, phone_booth.
