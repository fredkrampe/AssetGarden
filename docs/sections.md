# World sections

The world is built from **sections**: named, square tiles of town, countryside or woods that are built one at a
time, changed later, and joined into one walkable world. Walk it with `ag world` (all sections) or
`ag world <name>` (one section). Edit one from above with `ag edit <name>`.

## The pieces

| file | what it is |
|---|---|
| `world.yaml` | the map: each section's name and grid position, and the lie of the land (`terrain`) |
| `assetgarden/terrain.py` | the height of the ground everywhere: hills, levelled roads and building plots, lakes, stream beds |
| `assetgarden/seating.py` | how each prop meets the ground on a slope: a level pad, a lean, or sunk so no foot hangs (see Placing assets) |
| `godot/world/water.gdshader` | lake and stream water: ripples (carried downstream in a stream) that follow the wind, rings from rain drops, what lies under it showing through, darker with depth |
| `godot/world/stream_water.gd` | a stream's water: a ribbon along its line where it crosses a section |
| `godot/world/sections/<name>.yaml` | one section as data: roads and paths, buildings, props, connectors, walk path. **The source**; edit it with `ag edit <name>` or by hand |
| `godot/world/sections/<name>.tscn` | the Godot scene built from the YAML by `ag world` and by every save in the editor. Do not edit; not in git |
| `assetgarden/sections.py` | the section data model and the scene builder |
| `assetgarden/editor.py`, `assetgarden/editor_static/` | the top-view editor (`ag edit`) |
| `godot/world/editor_link.gd` | E while walking: opens `ag edit` on the section you are in, with where you stand marked (see The editor) |
| `godot/world/section.gd` | the script on every section's root node: collision floor, connectors, checks |
| `godot/world/world.tscn` / `world.gd` | places the sections, checks their connections, starts the walker, runs the clock |
| `godot/world/daylight.gd` | the time of day: the sun's path, and the light, sky, haze and wildlife by hour (see Sky and light) |
| `godot/world/weather.gd` | the weather: fair, overcast, rain or fog, laid over the time of day (see Sky and light) |
| `godot/world/mist.gdshader` | the low mist: a volumetric fog that pools in the hollows in the morning (see Sky and light) |
| `godot/world/night_lights.gd` | windows that light up in the evening, lit street lamps and lantern motes (see Sky and light) |
| `godot/world/birds.gd`, `birds.gdshader` | the birds and bats you see: rooks crossing by day, small birds flitting between perches near you (robins among them in winter), pigeons feeding in the streets, swallows over the lake in summer, bats at dusk, skeins of geese over in autumn and flocks of redwings in winter (see Birds and bats) |
| `godot/world/critters.gd`, `beasts.gd`, `critter_wings.gdshader`, `critter_glow.gdshader`, `critter_ripple.gdshader` | wildlife that moves: rabbits, squirrels, hedgehogs, butterflies, fireflies, will-o'-wisps and fairies, fish jumping in the lakes (critters.gd); ducks, frogs, bees, deer, a fox, an owl and a rare dragon (beasts.gd, which extends critters.gd) (see Small wildlife) |
| `godot/world/folk.gd` | people and livestock: villagers walking the paths by day, stopping to talk, sitting on benches, working at the props of their trade, going home in the evening; the placed sheep grazing and wandering (see People and livestock) |
| `godot/world/smoke.gd` | smoke from the chimneys, by the hour and the weather, leaning with the wind (see Wind) |
| `godot/world/storm.gd` | thunderstorms in heavy rain: lightning flashes and the thunder after them (see Sky and light) |
| `godot/world/local_sounds.gd` | sounds of places: fountains, bees, the smithy, the market, the tavern, the farm dog, the church bell (see Sound) |
| `godot/world/sky.gdshader` | the sky: blue overhead to a hazy horizon, the sun's disc and glow, clouds drifting downwind, lightning lighting them up |
| `godot/world/foliage.gdshader` / `foliage_shadow.gdshader` / `wind.gdshaderinc` | leaf cards and their shadows swaying in the wind (set on import) |
| `godot/world/seasons.gd` / `season.gdshaderinc` | the time of year: leaves, grass, ground, snow and the day's length through the seasons |
| `godot/world/season_life.gd` / `snow_pass.gdshader` | snow on props and buildings, the leaf-litter map, your breath in the cold |
| `godot/world/tracks.gd` / `tracks.gdshader` | tracks in the snow: the animals' prints, your boots, and old trails across the snow round you (see Seasons) |
| `godot/world/year.gd` | the year as you have lived it: the journal's Year page (where the year is, days till the next season, what each season brought and what you saw in it). Kept in `user://year.json` (see Seasons) |
| `godot/world/walker.gd` | the first-person walker (strolls the walk paths from section to section; WASD takes over, P resumes, H puts it back on the nearest path; `ag walk FROM TO...` sends it to sections, F picks one; flight.gd flies it, `flying` leaving it alone meanwhile) |
| `godot/world/destination_picker.gd` | F: every section nearest first by the paths, with how far; type to narrow it, Enter walks there, Shift+Enter flies there (`flight.gd`; Tab goes round the bird, the magic carpet, the balloon, the broomstick, the will-o'-the-wisp and thistledown, as the keys line says), Ctrl+Enter jumps there |
| `godot/world/flight.gd` | flying to a section (the picker's Shift+Enter, the map's Shift+click), one of six ways (`way`, Tab in the picker). As a bird: a rook by day, a barn owl by night, its wings beating at the lower corners of the view. On the magic carpet (`carpet.gdshader`): sitting cross-legged at the back of a woven rug (a navy border with a running diamond, a crimson field of lozenges, a medallion with a gold star, tassels at both ends), its cloth rippling more the faster it goes, banking deeply into turns, bobbing on the air, a trail of gold sparkles behind and a burst of them at take-off and landing; slower and lower (11 m/s, 24 m up); at night its gold threads glow and it gives off a faint warm light. In the balloon (`balloon.gdshader`, `flame.gdshader`): standing in a wicker basket with a leather rim, the uprights holding the burner coil over your head, cables up to a striped envelope (gores in red, cream and blue, a gold band round its widest part); the burner roars (`burner`, synthesized in sounds.py) as it climbs and in blasts after, its flame and light glowing through the envelope (bright at night); slowest and highest (7 m/s, 40 m up), rising steeply, turning lazily, the basket swaying; at take-off you look up into the envelope as it fires. On the broomstick: astride a knobbly ash handle running ahead of you, your arms in green wool sleeves reaching to its cord grip in leather gloves, a lantern swinging from its tip (lit at night); the fastest (21 m/s), skimming just over the treetops (27 m) and swooping from side to side of the straight line (up to 9 m, a swoop every 90 m or so), rolling hard into the turns and pitching its nose down as it dives; it rises and lands in a whirl of autumn leaves. As a will-o'-the-wisp (`wisp_veil.gdshader`): your body dissolves into blue-green motes and the world is seen pale and ghostly, bluer towards the edges, wavering (a veil on the camera, faded in and out); a wisp floats ahead leading the way with a trail of motes and a light of its own (brighter at night), three small ones circle you, the view breathes a little wider and narrower; it meanders, swaying up to 14 m to the sides and 3 m up and down over the trees (13 m/s, 30 m up), to a faint glassy shimmer (`wisp`, synthesized in sounds.py); as you land the motes gather into you. As thistledown: a thistle seed adrift under the parasol of its down (thirty feathery plumes arching out and down from a hub over your head, each a textured shaft with silky barbs), other seeds floating round you; a thermal lifts it in a lazy spiral (7 m across, 1.25 turns or more, until it heads off for the section), then it drifts slowly (8 m/s) on the breeze, faster in the gusts and slower in the lulls, swaying under its down, which turns slowly, wavering from side to side and up and down; it sinks softly down over a long glide and lands in a puff of down. A straight line there (the broomstick, the wisp and thistledown sway from side to side of it; thistledown rises first in a spiral), lifting off nearly straight up clear of the trees round you (22 m within 5 m), then climbing well over the highest ground and trees round the way (34 m, less for a short hop), keeping over roofs and anything solid as it comes down, landing on the section's path near its middle. Space lands at once. Sections flown over are not counted as explored. `--fly=NAME` takes off once the world loads, `--fly-way=bird|carpet|balloon|broom|wisp|thistle` picks the way; `--fly-shots=DIR` saves a picture every 1.5 s, quits on landing and leaves the saves alone |
| `godot/world/info_panel.gd` | the info panel, toggled with I: the section you are in and its description, the time and day, sun or moon, weather, wind, how wet the ground is, what you can hear, your position in the section and the world, height, facing, slope underfoot, how you are moving, where you are heading and how far is left, distance walked, sections seen, frame rate |
| `godot/world/field_guide.gd` | the field guide, toggled with J: the 23 kinds of wildlife, which you have seen (looked at a moment, near the middle of the view, close enough, nothing in the way), when and where you first saw each and how often, and a hint for those not yet seen; a note comes up at each new one. Kept in `user://field_guide.json` from one walk to the next; each wildlife script's `sightings()` says what is on show (see Small wildlife) |
| `godot/world/photos.gd` | photo mode, C: a viewfinder, the wheel zooms up to 5x, a click takes a photo (saved to `user://photos/`); V shows the album of 137 shots to get (a fox at dusk, sheep in the fog, the beacons lit, the windmill at sunset, an oak in autumn colour, a fox on snow, the frost fair...) with each photo got and a hint for the rest. Kept in `user://photos.json` (see Photos) |
| `godot/world/map.gd` | the map, opened with M: the sections you have explored, drawn from what they hold (ground by theme, lakes, streams, paths, buildings in their roof colour, trees, bushes, rocks, hedges, walls, fences), the unexplored sections next to them as a "?", the rest dark; an arrow where you are and which way you face. Point at a section for its description, click to walk there, Shift+click to fly, Ctrl+click to jump. Explored sections are kept in `user://map.json` |
| `godot/world/finds.gd` | finds to collect, in eight sets (runestones, wayside shrines, wells, ancient stones, statues, sundials, hoards, garden gnomes), each counting once per section that has any of its props (`SETS`). Within 4.5 m and looked at, Q looks closer: a card with a line about the find (its set's `LINES`, taken in turn so none repeats until a set outgrows them) and it counts as found. K lists the sets, how many found and where, with hints for the rest. Kept in `user://finds.json`; placing one of a set's props in a new section adds a find |
| `godot/world/stories.gd` | the story threads, looked closer at with Q like the finds (finds.gd): four chains of five clues across neighbouring sections (the lady of the lost house, Black Jack Rudd's gold, the boy who followed the music, the abbey bell), each clue at a prop already in its section. Only a thread's next clue can be found, and each says where the next is. Tab shows the journal: one story at a time (Left and Right for the others), the clues read and where to look next. Progress is kept in `user://finds.json`; a clue's section and prop must stay (moving or removing that prop breaks the chain) |
| `godot/world/events.gd` | timed events, built from fire, smoke, glowing motes and lights at places and hours in `EVENTS` (in screenshots too): the bonfire on Bonfire Hill every third night, the beacons on the Watch Tower, Beacon Hill and the Hill Fort for two hours from three quarters of an hour after sunset, the bloomery's furnaces by day, the fallen star waking on clear nights, the fairy dance near midnight, the lantern procession on the Corpse Road past midnight, dawn at the Stone Circle, and the lantern men (pale lights wandering low over Lantern Moss, each going out and coming back: kind `wisps`) after dark, now and then on a clear night near midnight the white hind among the boulders of the Hind Fell (kind `pulse`) and the moonbow in the spray of High Force (kind `pulse`), every fifth night near midnight the grey lady going round the broken top of the Peel Ruin (a `procession` of one, carried 11 m up round a closed loop with no `pause`, so it is never out of sight), every third night after dark the knockers round the fallen-in shaft at the Engine House (kind `wisps`), now and then on a dry night near midnight the drowned bell, a light swinging in the belfry of the church tower out in the Drowned Hamlet's mere (a `procession` of one, `lift` 11, round a closed loop just outside the tower's walls, as a light inside them is hidden), every fourth dry evening the hermit's fire in the ruined cell in Wildcat Wood (kind `fire`), now and then on a clear night the king's watch, a slow light on the fallen stone king's brow (kind `pulse`), every third dry night the angel lights among the stone angels in the Weeping Garden (kind `wisps`), the delvers at their dig by day when it is dry (kind `folk`, `work`) and their fire in the Delvers' Camp of an evening (kind `fire`), every fourth night in the small hours the night watch, three lights going slowly along the line of stone guardians on the Watchers Ridge (a `procession`), now and then on a clear night the drowned hand, a pale light in the palm of the colossal hand in Hand Mere (a `pulse` may set `lift`, metres above its point), every third night near midnight the kings' vigil, a pale light going slowly between the rows of tombs at the Kings' Rest (a `procession` of one), on clear nights the star motes among the standing stones of the Star Court (kind `wisps`), every seventh evening the mourners' candles at the knees of the stone mourners on the Mourners' Fell (kind `candles`), now and then on a clear night the lions' eyes at Lions Tarn (a `pulse` at two points, one per lion), every other night late the watchman's round, one lantern going round the paths of God's Acre (a `procession` of one), the masons at work in the Masons' Yard by day when it is dry (kind `folk`, `work`), now and then in the small hours the gibbet light round the gibbet on Gallows Heath (kind `wisps`), the sawyers at the saw pit in Sawyers' Dell by day when it is dry (kind `folk`, `work`), on midsummer evenings the temple lanterns round Temple Mere and out along its landing (a `procession`), every third night the highwayman's lantern riding the coach road through Rogue's Hollow (a `procession` of one, fast: a procession may set `count`, `speed`, `gap`, `lift` and `pause`), and the bottle kiln at the Brickfield fired (a `forge` whose `smoke` rises from the kiln's neck, [x, y, z] off the fire); every other night after dark the still in the Smugglers' Bothy run (a small `forge`); every dry morning, for half an hour, break at the Dame School (kind `folk` in `play` mode: children running loops round the yard); and in their season lambing at the sheepfold, haymaking, the harvest supper, lanterns on the bowling green one summer evening in seven, candles on the graves in the Lych Yard at All Souls (kind `candles`), the well dressing at Ladywell (candles round the holy well), midsummer sunrise at the Hoarstone (kind `dawn`), the Lammas fair on Lammas Field (kind `fair`, by day), the stone stag on Stag Summit glowing on clear midwinter nights (kind `pulse`, seen 300 m off), beating the bounds at the Mark Oak at Rogationtide (kind `bounds`: figures with wands walking a loop), the cheese rolling on Cheese Hill at Whitsun (kind `cheeses`: cheeses and runners down a line, crowds at both ends), candles in the Lazar House chapel at Candlemas, dancing the maypole on Maypole Green at May Day (kind `maypole`: eight dancers going round opposite ways, weaving in and out, each with a ribbon to the pole's crown), the lavender harvest at the Lavender Still at midsummer and hop picking at Oast Farm at summer's end (kind `folk` in `work` mode: people bending to it at their `spots` between the rows, a basket by each), lights among the Seven Yews on Midsummer Eve (kind `wisps`), the flitting to the shieling at Beltane (kind `drove`: six cattle walking a `path` nose to tail with a drover before them and one behind, then a pause before they come round again), cutting the peats at the Peat Banks in spring and the lads trying the Lifting Stones at the summer's end gathering (kind `folk`, `work`), the drovers' supper before the Kingshouse on autumn evenings (kind `supper`), the Samhain fire before the broch on Broch Knowe (kind `fire`, seen 300 m off), the travellers' fire among the wagons on the common from spring to autumn (kind `fire`), shearing at the Shearing Fold in early summer and gleaning in the Gleaners' Field at harvest (kind `folk`, `work`), glow-worms in Glow-worm Lane on summer nights (kind `wisps`), baking day at the Bakehouse one morning a week (kind `forge`, its smoke from the oven), the mummers' play on Mummers' Green at Christmas and children running the Turf Maze at Easter (kind `folk`, `play`), hurdle making in Hurdle Copse through the winter and washing day at the Washing Place one morning a week (kind `folk`, `work`), the dye vats fired at the Dyers' Yard every third day and the charcoal clamp smouldering in Charcoal Wood every third night (kind `forge`), lanterns going out to the eel traps at the Eel Weir on autumn nights and the wassailers in the Cider Orchard at Twelfth Night (kind `procession`), the bog lights over Cotton Moss on autumn nights (kind `wisps`), the midwinter sunrise looking into the Long Cairn (kind `dawn`), hoar frost lit gold at sunrise in the Frost Hollow on clear winter mornings (kind `dawn`), the shepherds' watch fire in the Shepherds' Bield at lambing time, late winter into spring (kind `fire`, seen 160 m off), the midsummer sunrise down the colonnade on Temple Hill and between the broken colossus's legs (kind `dawn`), bonfire night's fireworks, carol singers at the Clock Cross and a frost fair on the frozen mill pond (see Seasons). Walking, looking towards one under way counts it as seen (a note comes up); the journal's happenings page (Tab, then Left three times) lists them in two columns with when to look. Hours are clock hours or `rise±h` / `set±h` (`today_hours`), so the night and dawn happenings follow the season's sunrise and sunset. Kept in `user://events.json`. An event's place is a section and a point in its frame, so a moved prop does not move it |
| `godot/world/interactions.gd` | small things to do, sharing finds.gd's prompt and Q (after a clue or a find not looked at yet): sit on a bench (`bench_park`, `bench_park_ornate`) and rest till the next part of the day (the eye drops, the clock hurries on as with N; moving or Q gets up), read a signpost (`signpost_crossroads`: the sections beyond each edge of its section with a way out), ring a bell (`bell_tower`, `bell_tower_pavilion`), drink from a pump or a well, light or put out a lantern (`lamp_lantern`: night_lights.gd keeps it so till the lamps next change at dusk or dawn), pat the sheep and cows, read a gravestone's epitaph (`gravestone_01`-`05`), peer into a crypt (`crypt_01`, `crypt_02`, reach 5.5 m: other lines after dark), make a wish at the moon well (`well_moon`), look over a market stall (`stall_market`, `stall_market_awning`), watch the deer (`deer_01`) or a windmill's sails (`windmill`, `windmill_capped`), lay a hand on a stone stag (`statue_stag`: reach 8 m times its scale, so the great one on Stag Summit can be touched from its path), look over the ducking stool, walk round the maypole, admire the topiary peacocks, look into the bottle kiln or in at the oast house (`ducking_stool`, `maypole`, `topiary_peacock`, `kiln_bottle`, `oast_house`), pick a sprig of lavender (`lavender_bush`), look out at the crannog (`crannog`, reach 10 m, from the shore) or into the broch (`broch`), look over the bothy still (`pot_still`), take a peat (`peat_stack`), try a lifting stone (`lifting_stone`: the small ones go up, the middle ones nearly, the big ones not at all, by its scale), admire a painted wagon (`vardo`), look at the cloth on the tenters (`tenter_frame`), warm your hands at the bread oven (`bread_oven`), look through the hag stone (`holed_stone`; by night it answers back, like the crypt), pull an ear from a stook (`corn_stook`), look for eels in a trap (`eel_trap`), reach for an apple (`tree_apple`), look at the cider press (`cider_press`), watch the doves at the dovecote (`dovecote`), look at the charcoal burning (`charcoal_clamp`), add a stone to a walkers' cairn (`cairn_01`), lay a hand on an old pine (`tree_pine_scots`), look down into the grikes of a limestone pavement (`limestone_pavement`), watch the beavers' lodge (`beaver_lodge`, reach 10 m, from the shore), look up at the ruined pele tower (`peel_ruin`, reach 9 m), look into the old engine house (`engine_house_ruin`, reach 9 m), look in at an empty cottage (`cottage_ruin`, reach 6 m), look at the broken bridge (`bridge_broken`, reach 7 m), listen for the drowned bell (`church_tower_ruin`, reach 24 m, from the mere's shore), look at the fallen king (`statue_fallen_king`, reach 8 m), the sunken head (`statue_head_giant`, reach 5 m), a broken column (`column_broken`) and a weathered angel (`statue_angel_weathered`), look into a delvers' tent (`tent_canvas`), up at a stone guardian (`statue_guardian`, reach 4 m), at the ruined arch (`arch_ruin`, reach 7 m), the aqueduct (`aqueduct_ruin`, reach 10 m) and the drowned hand (`statue_hand_giant`, reach 20 m, from the mere's shore), look at a king's tomb (`sarcophagus_stone`), the bronze armillary sphere (`armillary_ruin`, reach 4 m), a stone mourner (`statue_mourner`) and the broken colossus (`statue_legs_colossal`, reach 8 m), look at the domed mausoleum in God's Acre (`mausoleum_domed`, reach 6 m), the temple on Temple Mere (`rotunda_ruin`, reach 6 m), look into the old orangery (`orangery_ruin`, reach 9 m) and look at the gibbet on Gallows Heath (`gibbet`), look at the saw pit in Sawyers' Dell (`saw_trestle`) and the wattle hurdles of the lambing pens at the Shepherds' Bield (`hurdle_wattle`), talk to a villager within 3.2 m (talk.gd says what), fish where open water is ahead (fishing.gd) and, in rain, sit out of it under a tree or a house's eaves (shelter.gd). `KINDS` maps asset ids to what they do |
| `godot/world/fishing.gd` | fishing: Q casts where a lake or stream lies ahead, a bite comes, Q strikes; 13 fish, a rare old pike and now and then junk, weighed in lb and oz; the journal's fishing page. Kept in `user://fishing.json` (see Fishing) |
| `godot/world/shelter.gd` | what is over you in rain: a roof, a house's eaves or a tree's crown (by season), how open the ground is to the wind, and the wind's gusts; stops the rain under cover and sets the rain's sounds (see Shelter) |
| `godot/world/talk.gd` | what the villagers say when you talk to them (see Talking to villagers) |
| `godot/world/errands.gd` | favours the villagers ask: deliveries, strays to send home, messages to carry (see Errands) |
| `godot/world/progress.gd` | how far you have got, and titles earned at milestones: the journal's last page (see Progress and the ending) |
| `godot/world/gathering.gd` | the ending: the villagers round the fire on Fair Green of an evening once all four stories are told, and the epilogue (see Progress and the ending) |
| `godot/world/surface_patch.gd`, `ground.gdshader` | placeholder ground: grass, cobbles, dirt road, woods floor |
| `assetgarden/cover.py`, `godot/world/ground_cover.gd` | ground cover (grass tufts, wildflowers, verge plants, reeds, lilies) scattered by theme and drawn as MultiMeshes |
| `sections.py` `BOUNDARY_KINDS`, `boundary_pieces` | hedges, walls and fences laid along a section's `boundaries` lines |
| `assetgarden/sounds.py`, `sounds/`, `godot/world/ambience.gd` | ambient sound: synthesized loops or your recordings, placed by theme, stream, wind and time of day (see Sound) |
| `godot/world/house_placeholder.gd` | stand-in houses until the building kit exists: style (plaster, timber, stone), wall/roof/trim colours, door position, chimney, shop front with awning; floors fitted to the wall height (see Placeholder houses) |
| `godot/tests/house_windows.gd`, `tests/test_houses.py` | builds a house in each style at every wall height from 2 to 10 m and fails if anything on the walls pokes onto the roof or a window leaves its floor |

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
boundaries:               # hedges, dry-stone walls and fences (left out when there are none)
- name: yard_wall
  kind: wall              # hedge, wall or fence
  points: [[4.5, -24], [4.5, -15.5], [7.3, -9.4]]
  gates: [5]              # metres along the line to the middle of each field gate (3 m wide)
streams:                  # left out when there are none
- name: brook
  width: 1.4              # the bed's width; banks rise either side
  points: [[16, 8], [10.5, 3.2], [6, -2]]   # flows from the first point to the last
buildings:
- name: Farmhouse
  at: [13, -15]
  turn: -90               # the front (door) faces this way
  size: [9, 5.5, 8]       # width, wall height, depth (floors are fitted to the wall height: see below)
  style: timber           # plaster, timber or stone
  wall: '#ebe0c7'
  roof: '#6b5433'
  trim: '#594026'
  chimney: true           # also: roof_height, door_offset (-0.5..0.5), shop_front, awning
props:                    # [asset id, x, z, turn], [.., scale] or [.., scale, y]; y = base height when stacked
- [well_stone, 7, -17, -90]
connectors:
- {name: North, at: [0, -24], width: 6, kind: road}
walk: [[0, -24], [0, -14], [3.5, -7], [9, 0]]
walks:                    # more ways the walker may take (left out when there are none)
- [[-24, -8], [-18.6, -9.3], [-2.5, -15.35], [-0.5, -15.35]]   # from a connector to a point on the walk
```

Frame: x east, z south, both -24..24 m. `turn` in degrees: 0 faces south (+z), 90 east, -90 west, 180 north.
The editor rewrites the file in this layout when it saves, so comments added by hand are not kept.

## The editor (`ag edit <name>`)

Opens the section from above in the browser (served from this machine only; Ctrl+C in the terminal stops it).
It serves on port 8765 (`--port`), or the next free one if another `ag edit` already has it, and says so.
(Until 2026-11-25 a second editor could take the same port on Windows, and the page answered from either.)

- **Palette** (left): every imported asset by group, with its footprint. Drag one onto the map, or click it
  and click the map (Shift keeps placing). New props get a random turn and size (the "turn ±" and "size ± %"
  settings), so repeats don't line up.
- **Map**: props drawn as their real footprint with a triangle on the front, buildings with roof, door and
  name, roads and paths, connectors (orange), the walk path (dashed, arrow shows its direction), and the
  neighbouring sections faintly beyond the edges. Props that crowd the walk path are outlined red.
- **Select** by clicking, Shift+click to add, or drag a box on empty ground. **Move** by dragging or with the
  arrow keys (0.1 m, Shift 1 m). **Turn** with R / Shift+R (15 degrees) or Alt+wheel (5 degrees).
  Ctrl+D duplicates, Del deletes, Ctrl+Z / Ctrl+Y undo and redo, G snaps to 0.5 m.
- **Hedges, walls and fences**: "Hedge / wall" adds one; pick its kind and type its gates (metres along the
  line) in the inspector, or "Gate in the middle". Drawn as a dark green band (hedge), grey (wall) or dashed
  brown (fence), each as thick as the real thing, with gates as pale bars across a gap.
- **Streams**: "Stream" adds one. Drawn as a blue band as wide as its bed, with an arrow at its mouth showing
  which way it flows; "Reverse" turns it round. The water itself shows in the ground shading (blue where the
  bed lies below the water) once you save.
- **Roads, paths, boundaries, streams and the walk path**: select one, then drag its points. Double-click the line to add a point,
  double-click a point to remove it. Line ends and connectors snap onto the tile edge. "Walk along it" copies
  a road's points to the walk path; "Walk it too" adds them as another walk (a branch, drawn thinner and
  paler). A branch can be selected, reshaped, reversed and deleted like the walk path.
- **Base and canopy**: each prop is drawn filled where it meets the ground (measured from the .glb: the lowest
  10% of its height, so a tree's trunk, a bench's legs) and, if its whole box is much bigger (a tree's canopy,
  a shrub, a table top), with a faint dashed outline around that. Clicking picks bases first, so a shrub under
  a canopy can still be selected. The walk-path warning and the brush's road, building and edge checks use the
  base; the brush spaces props halfway between base and canopy, so canopies overlap a little.
- **Stacking**: drop a prop onto another one up to 2 m tall and solid to the ground (a bale, crate, barrel) and
  it rests on its top (shrubs, trees and tables carry nothing; props over 2 m tall never stack);
  moving the bottom prop carries the pile. The inspector's height field and "Put on the ground" adjust it.
- **Scatter brush** (B): click assets in the palette to load it (several are mixed at random), then drag or
  hold on the map to scatter them. Each dab tries `density` random spots in the circle (radius: slider or
  `[` `]`) and skips any that would come closer than `gap` to another prop, or (when ticked) sit on a road,
  against a building or on the walk path. Ctrl+drag erases the brush's assets in the circle (any prop if none
  is loaded). One stroke is one undo step.
- **Vary** (V): new random turn (around the current one) and size for the selected props. The brush, single
  placement, duplicate and Vary all use the same "turn ±" (180 = any direction) and "size ± %" settings,
  which the browser remembers.
- **Inspector** (right): exact values for the selection; for a prop, the asset can be swapped (its `_NN`
  variants are listed first). Add buildings, roads, paths and connectors with the buttons at the top.
- **Save** (Ctrl+S) writes the YAML and rebuilds the scene; **Walk it** saves and opens the section in Godot.

### From the game: E

Walking (`ag world`, `ag walk`, or the editor's Walk it), **E** opens the editor on the section you are standing
in (`godot/world/editor_link.gd`). The walker stops strolling (P strolls on), full screen drops to a window, and
the page opens in the browser zoomed in on a red **you are here** mark, with a cone showing which way you were
looking (H in the editor goes back to it). There is no Walk it button here, because you are already walking it.

- **Save**, and within about two seconds the game swaps the section in where you stand. The walker stays put,
  lifted onto the ground if it has risen under it. If the walk piece it was on has changed, it takes the nearest
  new one, and a way being walked to a destination is planned again. Lit windows, wildlife, smoke and sounds are
  made again with it, which costs a hitch of about 2 s in the whole world.
- The game watches every section's `.tscn` (`world.gd` `_watch_sections`), not only the one being edited. A
  section rebuilt any other way while walking (`ag world --check` after editing the YAML by hand, or a generator
  script) is swapped in the same way.
- **E again** in the same section moves the mark there instead of starting a second editor. If the page was
  closed, it opens it again. Each section gets its own editor, on the next free port from 8765.
- An editor started this way stops by itself when the game closes. Under the hood the game runs
  `python -m assetgarden edit NAME --at=X,Z,YAW --url-file=... --parent-pid=... --from-game` with the Python that
  started it (`--edit-with`). A world started straight from Godot, without that, says that E needs `ag world`.
- Only the section's own scene is rebuilt on save. If a change reshapes ground right at the tile edge, the
  neighbours catch up at the next `ag world`.

## Rules every section follows

- **One tile, 48 x 48 m**, centred on the section's root node: x and z both run from -24 to +24. Something too
  big for one tile (a town square, a lake) becomes a 2 x 2 group of sections that connect to each other.
- **Compass**: north is -z, south is +z, east is +x, west is -x. In `world.yaml`, `grid: [column, row]`:
  columns run east, rows run north.
- **The ground comes from the terrain** (see Hills and terrain below), one height function for the whole world,
  so neighbours meet without a step. Positions in a section's YAML are x and z only; `y` on a prop is its
  height above the ground.
- **Connectors** mark every road or path that leaves the tile: a `Marker3D` under `Connectors`, placed exactly
  on the edge (x or z = +-24) at the centre line of the road, with metadata `width` (metres) and `kind`
  (`road`, `path`, ...). Two neighbouring sections connect when their connectors on the shared edge have the
  same offset along it and the same width. The world checks this when it loads (`world: connections ok`).
  A connector facing an empty tile is fine: it is where the world will grow.
- **Walk paths**: the main one (`walk`, built as the `Path3D` `WalkPath`) runs from one connector to another;
  `walks` adds more, such as a footpath that crosses the road or branches off it. Each starts and ends on a
  connector or on another walk path (within 1.5 m, `JOIN_M`; `ag world` warns otherwise). Keep them clear of
  props, and never put a gate, wall or anything solid across one (`ag world --check` warns of a walk that crosses
  a hedge, wall or fence, gate or not: leave a gap in the boundary for it).
  - **Pieces and junctions**: when the scene is built, every walk path is cut where another ends on it or
    crosses it (`sections.py` `walk_pieces`), and the pieces go under `Walks`. So every junction is where
    pieces end, and so is every shared connector between two sections.
  - **Choosing the way**: at the end of a piece, the walker looks for every piece that starts or ends there,
    in this section or the next (`world.gd` `continue_from`). It takes the one it has walked least lately (a
    way never walked first, ties at random), and never goes straight back. So a long stroll covers every path
    in time. Where nothing carries on, it turns round. It strolls at 1.1 m/s.
  - **Steepness**: keep walk paths under about 30 degrees. The walker climbs up to 45, and the terrain is
    steepest where two cells' heights differ most (see Hills and terrain). If it is held up and four hops
    don't get it past (`walker.gd` `GIVE_UP_HOPS`), it turns round rather than stand there.
  - **Unstuck**: H puts the walker back on its feet on the nearest walk path and strolls on (pressed again within
    10 s, 3 m further along). Strolling, it does this by itself after 10 s without getting 2.5 m from where it
    was (wedged, or turning round and round on one spot; `RESCUE_AFTER_S`), 3 m further along, and prints
    `walker: stuck in <section> at (x, z)`: that line says where a prop or collision shape needs fixing.
  - **Walking somewhere**: `ag walk chapel_hill alder_wood` loads the whole world, starts the walker in the
    first section and walks it to the second by the shortest way along the walk paths (`world.gd` `plan_route`:
    Dijkstra over the pieces, each costing its length, joined where their ends meet within `JOIN_M`, the same
    rule as Choosing the way). It prints the route (`walker: walking to alder_wood, 303 m by the paths:
    chapel_hill > thorn_green > ...`) and `walker: reached alder_wood` when it sets off along that section's
    first piece, then strolls on as usual. The info panel's "Heading for" row shows how far is left. Take over
    with WASD and hand back with P or H, and it plans again from where it is, either way along its path.
    - **Tours**: name more sections (`ag walk thorn_green fairy_ring ladys_well thorn_green`) and it walks to
      each in turn, heading straight on to the next as it reaches one (back out the way it came if that is
      shorter).
    - **`--stop`**: it stops at each section it reaches, on its path nearest the middle of the tile (at least
      `HALT_IN_M` in; `walker.gd` `halt_at`) and stands as if you had taken over; P walks on to the next.
    - **`--scenic`**: a metre of path in a section it has already walked in counts as `SCENIC_SEEN` (3), so it
      takes a longer way through new ones where there is one (on that tour, back from Fairy Ring over the hills).
    - **F, in any walk**: the destination picker lists every section nearest first by the paths, with how far;
      type any part of a name to narrow it, Up and Down to choose, Enter walks there (`world.gd` `walk_to`),
      Ctrl+Enter jumps there (`jump_to`: onto its path nearest the middle), Esc closes. The walker ignores its
      keys while it is open.
    - **`ag world --at NAME`** loads the whole world and starts in that section (`ag world NAME` loads it alone); `--at random` picks the section at random and prints which.
    - `--hour` and `--weather` work as for `ag world`; in Godot the arguments are `--from=NAME --to=A,B,...
      [--stop] [--scenic]`. The searches keep the piece ends in `JOIN_M` squares, so even the picker's search
      of the whole world takes a few milliseconds.
  - **At load**, the world prints where each section's main walk leads at its ends
    (`world: market_lane path start: walks on into mill_road`).
- **Bending roads**: lay them as a chain of rotated surface patches, one per straight stretch, plus a short
  patch at each bend to fill its outside corner. Dirt ruts follow each patch, so they follow the bend;
  footpaths set `ruts = false`.
- **Node layout** of the built scene: `Ground` (surface patches; grass or woods floor first, roads on top
  with a higher `layer`), `Buildings`, `Props` (instanced `res://assets/<id>.glb`), `GroundCover` (woods
  only), `Connectors`, `WalkPath`.

## Hills and terrain

The ground is not flat: `assetgarden/terrain.py` gives its height everywhere, and `ag world` builds each
section on it. You shape the land in `world.yaml`, not in the sections:

```yaml
terrain:
  base: 0          # height of every grid cell not listed
  relief: 1.5      # height of the rolling bumps everywhere (metres)
  heights:         # [column, row, metres] or [column, row, metres, relief]
    - [0, 0, 0, 0.3]     # market_lane: flat village
    - [1, -1, 6, 2.2]    # east_woods: higher, and rougher
    - [10, -1, 120, 10]  # a mountain top, far east; cells need no section
```

- **Tile heights**: each entry is the ground height at the centre of that grid cell, with or without a section
  on it. A smooth surface passes through all of them, so a high cell is a hilltop and a low one a valley.
  The slope between two cells is spread over their 48 m spacing. A mountain needs several cells around its
  summit stepping up, or it comes out as a cone (see the one in `world.yaml`).
- **Relief** adds rolling bumps a few metres across on top. Give a village cell a small relief (0.3) and a
  rugged hill a big one; it blends smoothly between cells.
- **Levelling**: every road and path is level across its width (it still climbs and falls along its length),
  with a shoulder before the ground eases back to the hills: over 6 m beside a 6 m road, less beside a
  narrower one (1.5 times its width: 3 m for a 2 m footpath). Every building stands on a level plot
  with 1.5 m to spare, easing back over 5 m. Benches, tables, carts, wells and other wide or rigid props stand on
  a small level pad (see Placing assets). Roads in neighbouring sections are levelled too, so the levelling
  matches across tile edges.
- **In the scene**: the section's root holds the heights on a 0.5 m grid (`heights`, 97 x 97; `terrain.py` `GRID_STEP_M`). The ground patches
  drape over it (the base patch has a vertex on every sample, and roads lie 4 cm or more above it), the collision floor
  is a height map of the same grid (scaled down to it), and props, buildings, connectors, the walk path and the ground cover are
  set on it. The base patch hangs a 3 m skirt from its edges.
- **Beyond the built world**: `world.json` holds the same land on a 12 m grid, 720 m out past the built tiles.
  `world.gd` draws it as grassy hills (with collision, so you can walk out onto them), leaving holes where the
  sections lie. That is where the hills and the mountain on the horizon come from.
- **In the editor** (`ag edit`) the ground is shaded from the north-west, with a contour line every metre
  (every 5 m bolder), lakes in blue, and the ground height under the cursor in the footer. It shows the ground
  as last saved: levelling round a road you have just moved appears when you save.
- **Stitched seams**: the hills beyond have a point only every 12 m, but where they border a loaded tile their
  edge takes a point on every one of the tile's edge grid points, at its heights (`world.gd` `_build_far_terrain`), so the
  ground runs on with no step. The tile's skirt stays hidden below. (Until 2026-11-24 the hills were instead
  tucked 0.6 m down at tile edges, which showed as a stripy grass step wherever a section met open land.)

## Lakes

```yaml
terrain:
  lakes:
    - { name: mill_pond, at: [-1, -2], level: -1.0 }   # a grid cell under water, and the water level
    - { name: tarn, at: [2, 2], level: 3.0 }           # Tarn Hollow: a cell at 1 m with higher cells all round
    - { name: fen_pond, at: [0, -7], level: -1.0 }     # Fen Pond: a shallow bowl (-1.4 m), so only its bottom
                                                       # floods and wide shallows and marsh ring the pond
    - { name: duck_mere, at: [-3, 0], level: -0.4 }    # Duck Mere: a hollow at -0.8 m; at -0.4 it floods
                                                       # about 22 m across, never deeper than 0.6 m
    - { name: corrie_lake, at: [4, 0], level: 2.0 }    # Corrie Lake: a bowl under the mountain, closed on the
                                                       # east by raising cell [5, 0] to 12 m; about 28 x 24 m
    - { name: reed_lough, at: [4, 3], level: -1.2 }    # Reed Lough: a hollow at -2 m; cell [4, 2] lifted to 3 m
                                                       # so it closes on the south; about 22 x 44 m
    - { name: lily_mere, at: [3, 6], level: 1.0 }      # Lily Mere: a hollow at 0.5 m under the beacon; [4, 7]
                                                       # raised to 8 m to close it; about 30 x 24 m, under 1 m deep
    - { name: black_tarn, at: [5, 6], level: 2.0 }     # Black Tarn: a hollow at 0.5 m between the beacon and
                                                       # the bog; about 32 x 36 m and 1.5 m deep, so it shows dark
    - { name: swan_mere, at: [6, -4], level: -1.1 }    # Swan Mere: the Wend ends in it; a hollow at -2 m held by
                                                       # hills raised on the east and south ([7, -4], [6, -5]) and
                                                       # Otter Mill lifted to 1.5 m; about 42 x 30 m, 1 m deep
    - { name: decoy_pond, at: [8, -5], level: 2.4 }    # Decoy Pond: a hollow at 1 m east of Wyrm's Hollow, closed by
                                                       # the toll road's slope and cells raised round it to the south
                                                       # and east (pumpkin_patch, villa_ruins...); about 38 x 34 m,
                                                       # 1.7 m deep
    - { name: mirk_pool, at: [3, 8], level: 2.6 }    # Mirk Pool: a hollow at 1.5 m under the crags, closed by
                                                       # the cleft (9 m), the wildwood (13 m) and a rim raised at
                                                       # [3, 9] and [2, 9]; about 34 x 28 m, 1.2 m deep
    - { name: linn_pool, at: [7, 8], level: -1.2 }     # Linn Pool: a hollow at -2.5 m under the falls, closed by
                                                       # Blackfir Wood's rise and cells raised round it to 6 m
                                                       # ([8, 8], [7, 9], [8, 9], [8, 7]) and 4 m ([6, 9]); about
                                                       # 30 x 28 m, 1.8 m deep
    - { name: blind_tarn, at: [8, 6], level: 1.0 }     # Blind Tarn: a hollow at -1 m under Raven Gill with no
                                                       # outflow, closed by the cairn ridge on the west, Deer Fell on
                                                       # the east and Moss Oaks on the south, with rims raised to 8 m
                                                       # ([9, 7]) and 6 m ([9, 5]); about 26 x 38 m, 2 m deep
    - { name: drowned_wood, at: [7, 4], level: -1.2 }  # Drowned Wood: a hollow at -2 m under Fox Hanger, between the
                                                       # coffin road and Hob Crags, its south rim raised to 6 m
                                                       # ([7, 3]) where the holy beck comes in; about 26 x 30 m, 1.1 m
                                                       # deep
    - { name: teal_water, at: [-6, 0], level: -2.2 }   # Teal Water: a hollow at -3 m held by rim cells [-6, 1],
                                                       # [-7, 1], [-7, 0] and [-7, -1] (3-6 m) and Clock Cross at 3 m
                                                       # on the east; at -2.2 it is about 36 x 34 m, 1 m deep
    - { name: rush_mere, at: [-3, -4], level: -2.2 }   # Rush Mere: a shallow bowl (-3 m, relief 0.4) fed by
                                                       # carr_brook, held on the south by pinfold's cell [-3, -5] at
                                                       # 2.5 m; about 30 x 36 m and 0.8 m deep
    - { name: broad_water, at: [-4, -7], level: -1.2 } # Broad Water: a wide bowl (-4 m, relief 0.3) held by
                                                       # lake_hanger and obelisk_rise (7 m) on the north, fisher_row
                                                       # (5 m) and boatwright (6 m) and tilt_yard (5 m) and the empty
                                                       # cells [-5, -6..-8] (6 m) round it; about 40 x 38 m and 2.9 m
                                                       # deep, the ring path (radius 21.6 m) under 1 m above the water
    - { name: bittern_mere, at: [1, -10], level: -1.8 }# Bittern Mere: a hollow at -2.5 m where the Lyde ends, held by
                                                       # Post Green and the church (0.5-2.5 m), Butts Field (1.5 m)
                                                       # and rim cells raised to 2 m ([2, -10], [1, -11]); about
                                                       # 30 x 42 m (backing a few metres up the Lyde's bed), 0.8 m
                                                       # deep
    - { name: hammer_pond, at: [5, -8], level: -1.6 }  # Hammer Pond: a hollow at -2.5 m where the packhorse beck
                                                       # ends, held by Fulling Mill (1.5 m) and Dovecote Farm (3.5 m)
                                                       # and the cells round it (Belfry Green at 3 m on the dam,
                                                       # Bloomery and Lost Village at 3 m, Hunting Lodge at 4 m);
                                                       # about 32 x 40 m (backing a few metres up the beck's bed), 1 m
                                                       # deep
    - { name: stew_ponds, at: [7, -9], level: -2 }     # Stew Ponds: a hollow at -3 m held by Drove Stance and Lost
                                                       # Village (3 m), Bonfire Hill (4 m), Thatcher's Yard and Silver
                                                       # Birches (2.5 m) and Lost Avenue (2 m); about 32 x 34 m, 1.1 m
                                                       # deep
    - { name: dew_pond, at: [9, -9], level: -0.2 }     # Dew Pond: a hollow at -0.6 m between Juniper Down (5 m),
                                                       # Thatcher's Yard (2.5 m), Lost Avenue (2 m) and the Deer Lawn
                                                       # (5 m, raised from 3 m to keep the pond from running into
                                                       # Temple Mere's hollow); about 26 x 28 m, 0.5 m deep
    - { name: hatch_pond, at: [3, -10], level: -1.0 }  # Hatch Pond: a hollow at -1.5 m below the almshouses, held by
                                                       # the Lych Yard (2 m), the bowling green (2.5 m), the Giant's
                                                       # Chair (7 m) and the church and almshouses on the north; about
                                                       # 28 x 26 m, 0.6 m deep
    - { name: lantern_moss, at: [2, -11], level: 0.6 } # Lantern Moss: a shallow bowl at 0.3 m (relief 0.3) between
                                                       # Cuckoo Pen (4 m), the Lych Yard (2 m) and the Giant's Chair
                                                       # (7 m), with rim cells raised to 2.5 and 3 m on the south
                                                       # ([1, -12], [2, -12]); about 22 x 34 m, 0.5 m deep, and it
                                                       # spills towards Bittern Mere above 0.7 m
    - { name: withy_pool, at: [5, -12], level: -0.6 }  # Withy Pool: a hollow at -1 m below the hamlet and the fair
                                                       # field, held by Nether Cross (3 m), Lammas Field (2.5 m) and
                                                       # rim cells raised to 2.5 m east ([6, -12]) and 2 m south
                                                       # ([5, -13]); fed by the mill brook from the south; about
                                                       # 28 x 36 m, 0.5 m deep
    - { name: ducking_pond, at: [-1, -13], level: -1.7 }# Ducking Pond: a hollow at -2.2 m below Maypole Green (1.5 m)
                                                       # and the dame school (0.6 m), held by Glow-worm Lane (1 m)
                                                       # south and the Cooper's Yard (1 m) west; level -1.7 m; about
                                                       # 34 x 30 m, 0.5 m deep
    - { name: crannog_loch, at: [6, 0], level: 6.0 }   # Crannog Loch: a hollow at 4 m in the floor of the glen east
                                                       # of the mountain, held by the Lifting Stones (12 m), Broch
                                                       # Knowe (20 m), the Smugglers' Bothy (15 m) and the Mare's Tail
                                                       # (15 m); fed by the Mare's burn and the bothy burn; about
                                                       # 36 x 30 m, 1.9 m deep
    - { name: ferry_pool, at: [0, -15], level: -1.65 } # Ferry Pool: a hollow at -2 m in the valley floor below
                                                       # Mummers' Green (2 m), held by the Washing Place (0.2 m) east;
                                                       # level -1.65 m (at -1.5 it reached the west edge); about
                                                       # 36 x 30 m, 0.5 m deep, fed by the Lode from the east
    - { name: hollin_tarn, at: [-5, 5], level: 8.6 }   # Hollin Tarn: a hollow at 7 m under the western fells
                                                       # (26-28 m, column -6), held by Cotton Moss (15 m) south,
                                                       # Windthrow Wood (18 m) east and the Hind Fell (20 m) north;
                                                       # level 8.6 m (at 8.8 it reached into Cotton Moss); about
                                                       # 24 x 36 m, 1.7 m deep, fed by the beck from Spout Gill
    - { name: hanging_tarn, at: [9, 2], level: 14 }    # Hanging Tarn: a corrie hollow at 13 m under the mountain's
                                                       # north face (48-60 m in the cells south of it, which have no
                                                       # sections), held on the north by the lip of High Force (18 m);
                                                       # level 14 m; about 32 x 28 m, 2.3 m deep, with no beck in or
                                                       # out
    - { name: beaver_mere, at: [9, 4], level: 7.0 }    # Beaver Mere: a hollow at 6 m between High Force (18 m) south,
                                                       # the Clint Scar (11 m) north, Hob Crags (10 m) west and the
                                                       # Peel Ruin (13 m) east; level 7 m (at 7.5 it reached the tile
                                                       # edges, at 8 it left the tile); about 36 x 32 m, 1.1 m deep,
                                                       # fed by the beck from High Force
    - { name: drowned_hamlet, at: [9, 9], level: 2.5 } # Drowned Hamlet: a hollow at 0 m between Alder Carr (8 m)
                                                       # south, Wildcat Wood (8 m) west, Osprey Crag (12 m) north and
                                                       # the Fallen Fold (14 m) east, with the northern rim (13 m)
                                                       # north-west; level 2.5 m (at 3 it left the tile); about
                                                       # 38 x 40 m, 2.4 m deep, fed by the beck from the Broken Bridge
    - { name: heron_tarn, at: [9, 12], level: 12.5 }   # Heron Tarn: a hollow at 10 m between Godstone Fell (24 m)
                                                       # west, the Sunken Head (18 m) south, the Arch Pass (22 m)
                                                       # north and the eastern rim (24 m); level 12.5 m; about
                                                       # 30 x 38 m, 2.5 m deep
    - { name: hand_mere, at: [10, 13], level: 15.5 }   # Hand Mere: a hollow at 13 m between the Arch Pass (22 m)
                                                       # west, the Beacon Scar (28 m) north and the eastern rim
                                                       # (24-28 m); level 15.5 m; about 36 x 34 m, 2.5 m deep
    - { name: lions_tarn, at: [9, 16], level: 28.5 }   # Lions Tarn: a high hollow at 27 m between Cairn Moor (35 m)
                                                       # west, the Star Court (34 m) south, Chapel Rigg (35 m) east
                                                       # and the world's northern edge (44 m); level 28.5 m; about
                                                       # 40 x 30 m, 1.9 m deep
    - { name: temple_mere, at: [10, -10], level: -0.7 }# Temple Mere: a hollow at -1.4 m between the Deer Lawn (5 m),
                                                       # the Old Orangery (2.5 m), the Sunken Garden (2.5 m) and the
                                                       # wooded rise on the world's edge ([11, -10], 5 m); about
                                                       # 28 x 32 m, 0.8 m deep
    - { name: kingfisher_pool, at: [7, -14], level: -1.0 }# Kingfisher Pool: a hollow at -1.5 m between Gorse Common
                                                       # (2.2 m), the Bramble Dene (1.2 m) and rim cells raised on the
                                                       # west and south ([6, -14] 1.8 m, [6, -15] 1.5 m, [7, -15]
                                                       # 1.8 m, [8, -15] 2 m) to keep it from running out of its tile;
                                                       # about 44 x 32 m, 0.7 m deep
```

- **The water fills the hollow** round the cell's centre up to `level`, found by flooding outward on a 2 m grid
  wherever the ground is lower. Shape the hollow with `heights`: a low cell with higher cells all round it.
  `ag world` refuses a lake whose cell is not under water, or that spills (finds no shore within 300 m), and
  says which.
- **In Godot** (`world.gd`) each lake is a water surface over the box it floods, at its level; the ground
  hides it wherever it is higher. Under the water and along a damp edge the ground turns to mud. A hidden floor
  0.5 m under the surface lets the walker wade in but never deeper, so stepping off the jetty is harmless.
- **Shore and water cover** (`cover.py`, `WATER_MIX`): in any section a lake reaches into, whatever its theme,
  reeds grow in clumps along the edge (from 0.15 m above the water to 0.45 m deep) and water lilies float
  where it is 0.6 to 3 m deep. Land cover stays out of the water.
- **Props over water** (a jetty, a moored boat) stand on the lake bed like any prop, so give them a `y` that
  puts them right: the jetty's deck about 0.2 m above the water, a boat's base just under it. `y` is measured
  from the ground under the prop, so re-check it if you reshape the hollow or change the level.
- **Boardwalks over marsh** (`boardwalk_01`, 4 m long, 1.2 m wide, deck 0.49 m up): lay pieces end to end
  along the walk where the ground is wet, each turned along its stretch (the piece's length runs along its
  local x, so `turn` = atan2(-dz, dx) in degrees) and overlapping a little at the bends. Give every deck the
  same height, about 0.4 m above the water, so `y` = deck height - 0.49 - the ground under the piece; keep `y`
  at or below 0 so the stakes stand on the mud, and the step on and off at the ends under 0.45 m (the walker
  steps up that far). The path's dirt surface stops where the boardwalk starts. Fen Pond does this.
- **Cost**: plain `ag bench` loads a section alone, without the lakes; `ag bench lakeside --world` includes
  them. The water is one surface per lake and reads the screen once a frame.

## Streams

```yaml
streams:
- name: brook
  width: 1.4                                # the bed, metres (the default)
  points: [[16, 8], [6, -2], [-12, -24]]   # from the source downstream
```

- **The bed** (`terrain.py`, `StreamBed`) lies `STREAM_DEPTH_M` (0.7 m) under the natural ground along the line,
  but never rises: past a bump it stays at the lowest level so far, cutting deeper. So draw a stream downhill,
  or it digs itself a ravine. The banks rise 0.7 m per metre (`STREAM_BANK_SLOPE`) until they meet the ground,
  so with 0.3 m of water a 1.4 m bed shows about 2.3 m of water across.
- **It cuts through everything**, roads included: where a path crosses a stream the path dips into it, a ford.
  Brook Fields has stepping stones there; Bridge Brook a plank footbridge.
- **A footbridge for a walk path** (`footbridge_plank`, landmarks): the bridge to use where a path crosses a
  stream. It is built for it: a dead-flat plank deck on two beams, 7 m long (along local x) and 2 m wide, its top
  0.47 m above its base, with block feet under the beams 2.4-3.1 m out from the middle and a log handrail along
  each edge (0.92 m high, 1.3 m clear between them). Its collision is the deck alone, a flat slab: the rails are
  parts with `collide: false` (docs/split-and-recompose.md), so they never lift the walkable top or block the
  path, and nothing hops or climbs. A stream's cut is about 4-5.5 m across at the top (bed 1.2-2.2 m, banks
  0.6-0.9 m high), so the deck rests about a metre on each bank.
  - **Placing it**: centre it on the crossing at scale 1, turned along the walk (`turn` = atan2(-dz, dx) of the
    path there, as for a boardwalk). Lay the deck top about 0.12 m above the higher bank, under the last 0.4 m
    of each end: `y` = bank - ground under the middle - 0.35. Then the feet and the beams' ends bed into the
    banks, the planks stand just proud of the path's dirt (which lies 5-11 cm up, so a lower deck hides under
    it), and the beams clear the water by about 0.3 m.
  - **Where**: banks within about 0.15 m of each other along the bridge, so both ends meet the path. Where they
    differ more (Brook Meadow, Post Green, Sheep Wash: about 0.35 m) one end would stand on air; move the
    crossing along the stream to level banks, or keep the stone bridge.
  - In use at Bridge Brook (`y` 0.37), Water Meadows (0.46) and Kingfisher Ford (0.42). The walker crosses
  each at its free strolling speed, both ways, with no hops, its feet within 0.2 m of the bank's height.
- **A stone bridge** (`bridge_stone`, `bridge_stone_walled`, 4 m long, its length along local x) is a humped
  arch, for a bridge seen rather than one a path must carry. Centre it on the crossing, turned along the walk,
  and give it a `y` from the bed under its middle. Its collision is a hump the walker climbs (up to about 25
  degrees). Seat it by the LOWER bank: the end on that side must stand no more than about 0.3 m above the
  ground or the walker cannot step onto it, which sinks its arch into the banks. With the bed cut 0.8 m, banks
  0.3 m apart and scale 1.3 that is `y` = lower bank - bed - 0.85. The walled one's parapets have no collision
  (`collide: false` in assets/landmarks.yaml): in its one convex hull they made a flat block at the height of their
  copings, 0.7 m over the banks at both ends, and the walker stuck at the foot of it. Archways are solid to walk into (their
  collision is a convex block), so never stand one across a path.
- **Across sections**: a stream that ends on the tile edge runs on into a stream that starts at the same point
  in the next section (within 0.5 m); `ag world` treats the two as one stream, so the bed and water meet at the
  edge. Name them the same.
- **The water** (`stream_water.gd`) is a ribbon `STREAM_WATER_M` (0.3 m) above the bed, reaching out under the
  banks, with the lake shader's ripples carried downstream. It stops where the stream runs into a lake, just
  under the lake's surface. The bed under it is a mud patch, below any road. You can wade through it: the
  collision floor is the cut ground.
- **Cover**: grass and flowers keep out of the water, and reeds grow in clumps along its edges, as at a lake
  shore (`stream_level` gives cover the water level within 1.5 m of the bed's edge). The middle of the bed
  passes for 0.55 m deep (`cover.MID_STREAM_DEPTH_M`), too deep for reeds: otherwise, at 0.3 m, they fill it.
- **The ground grid**: the bed and banks are drawn on the section's 0.5 m height grid, and the water fades out
  over its last 5 cm of depth (`feather_m`), so the shore line is soft rather than following the grid's
  triangles. A bed much narrower than 1 m is still lost between the samples. (Until 2026-11-24 the grid was
  1 m, and the water's edge zigzagged.)
- **Cost**: Brook Fields, with the brook, benches at 0.73 ms of GPU time on average (`ag bench brook_fields`). The 0.5 m grid (four
  times the ground vertices) costs nothing measurable: 1.91 ms against 1.90 ms in the dense woods.
- **Beyond the built world** the hills are not cut: a stream should rise and end inside built sections (at a
  spring, in a lake).

## Sky and light

Set up in `world.gd` (`_build_environment`), the same for every section, and changing through the day:

- **The time of day** runs on its own, an hour a minute (`HOUR_S`), twice as fast through the night
  (`NIGHT_PACE`). It starts at 14:40, early afternoon (`START_H`), or `ag world --hour H`. N hurries on to
  the next part of the day (at midsummer sunrise 5:24, morning 9:00, afternoon 14:40, sunset 19:48, night 22:30;
  the same parts of a shorter day at other times of year, see Seasons); T stops or
  starts the clock. Screenshots and benches keep the clock stopped (at 14:40 unless `--hour` says otherwise).
- **The sun** (`daylight.gd`) rises in the north-east at 5:00, stands 42 degrees up in the south half way
  through the day and sets in the north-west at 20:00: a midsummer's day (the seasons shorten it, see Seasons;
  screenshots and benches are taken at midsummer). At 14:40 it is warm
  (`light_color` 1.0, 0.93, 0.82), 38 degrees up in the south-west, so shadows are long enough to model the
  ground.
- **Light by hour**: `daylight.gd` `LIGHT_KEYS` hold keyframes for night, first light (4:24), sunrise
  (5:24), morning (7:00), day (9:00 to 17:30), golden evening (19:00), sunset (19:48) and dusk (20:36), blended
  in between. Each sets the sun's energy and colour, the sky's colours and brightness, the shade, and the
  haze's colour, light and density, and the low mist (below). Pink and orange
  horizons and warm, low sun at either end of the day; at night the sky is a dim, deep blue with stars.
- **The moon**: a second, faint, cool light from the south-south-east, 40 degrees up, from dusk to first
  light. At twilight it stands for the glow of the sky, so the land is not left black under a bright sky.
  The two lights overlap at dawn and dusk; a light that is out is hidden, so its shadows cost nothing.
- **Moon phases** (`daylight.gd` `moon_age`): the moon waxes and wanes over eight days (`MOON_DAYS`), full on
  the first night of the first walk, then waning, new on the fifth night and waxing again; it changes smoothly, not at
  midnight. Its phase changes the night (`NEW_MOON`, `FULL_MOON` multiply the night keys' moonlight, shade, haze
  light, sky and stars, blended by how much of the moon is lit; half a moon leaves them as they were). Under a
  full moon the land is pale blue and can be walked without a light; under a new moon it is near black but for
  lamps, windows and fires, and the stars are brighter. The disc in the sky (`sky.gdshader`) is drawn in its
  phase's shape, lit from the right while waxing and the left while waning, the dark part faint, with no stars
  through it. Clouds dim the sun's and moon's discs without cutting their shape. The info panel (I) names the
  phase. On the first dark night of a walk with the glow out, a note says L lights it (progress.gd).
- **Lit windows** (`night_lights.gd`): the placeholder houses' windows light up warm in the evening, each
  from its own time between 19:36 and 21:12 until its own time between 21:48 and 00:30. About a third stay dark
  all night, and a fifth light up again from 04:40 to 05:50. A tavern's ground floor (a building with
  "tavern" in its name) is lit from 19:30 until 01:00. When a window is lit depends on where it is, so it is the
  same every evening and in screenshots.
- **Street lamps** (`night_lights.gd` `LAMPS`, by asset id): a warm light (9 m reach, no shadows) and a soft
  halo where the flame is, lit from sunset to sunrise. `lamp_lantern`'s flame is 0.32 m out from the post and
  1.85 m up; another lamp asset needs its flame's place added to `LAMPS`, with its light's energy, reach and halo
  size. Lantern motes (`lantern_mote`) are in it too, with a faint light (6 m reach) and a small halo, so the
  fairy lights round Stag Summit's stag and the will-o'-wisps over the mires light what they hang round.
- **Moths** (`night_lights.gd` `MOTHS`): a dozen pale specks flutter round each lit street lamp (`lamp_lantern`)
  within 40 m of you, on a turbulent drift pulled back towards the flame. They are made for a lamp the first time
  you come near it lit, and stop when it goes out or you move off.
- **Overview shots** (`--shots`) look down from 38 m above the middle of the walk, so a section on a mountain is
  seen from over its top.
- **Low mist** (`mist.gdshader`, `world.gd` `_build_mist`): a volumetric fog that lies low over the ground. It
  forms in the night, lies thickest at sunrise and burns off by 9:00 (`daylight.gd` `lowmist`), with a little
  over the evening pond at dusk. It hugs all the ground in a thin layer and pools deeper in the hollows and
  over the water, up to 0.6 m above the ground averaged over 32 m, so it fills the pond and the brook's bed
  while fence posts and bushes stand up through it. High ground (above 3 m, none above 9 m) holds less, so
  the woods stay clear. Slow wisps drift through it. A cloudy night lets less form (half when overcast, a
  fifth in rain, more in fog), and the wind blows it away (a third gone in a breeze, two thirds when
  blustery). It is drawn in a 150 m box that goes round with the camera, on a map of the ground every 2 m
  over the loaded tiles and 120 m round them, and shows up to 96 m off. Volumetric fog is switched off while
  there is no mist; with it, a frame costs about 0.2 ms more (RTX 4090).
- **The weather** (`weather.gd`): fair, overcast, rain or fog. It changes on its own, a summer's weather:
  mostly fair, clouding over now and then and sometimes raining, and on a quarter of fair nights fog forms
  (between 23:00 and 6:00) and lifts between 8:00 and 10:00. Each lasts some hours of the day (`SPELL_H`:
  fair 4 to 9, overcast 1 to 3, rain 0.75 to 2.5, fog 1.5 to 3) before turning to another (`NEXT`); over a
  simulated month it was fair half the time, overcast a quarter, raining a tenth. `ag world --weather NAME`
  fixes the weather instead (screenshots and benches never change it). R turns it on to the next in
  `ORDER` while walking (it then drifts on from there). Each change takes 20 s (`BLEND_S`), as clouds come
  over. Each weather is a set of factors laid over the time of day: how much of the sky the clouds cover and
  how dark they are, how much of the sun, moon, sky and shade light is left, how grey the sky, clouds and
  haze turn, how thick the haze and mist are and how much they hide the sky, how wet the ground is and how
  hard it rains, and how much of the wildlife is heard.
  | weather | what changes |
  |---|---|
  | overcast | a flat grey sky, the sun's light (and its shadows) nearly gone, a little hazier; fewer birds |
  | rain | a dark grey sky, haze, wet ground, raindrops, the rain's sound; the birds nearly silent, no crickets or owls |
  | fog | thick fog (things 40 m off fade, the sky is veiled), the sun dim through it, the ground damp |
  - **Wet ground**: the `wetness` shader global (`project.godot`, set from the weather) darkens the ground
    (`ground.gdshader`), soil and stone more than grass, and makes it glossy. Puddles stand in patches on
    roads and cobbles, and catch the lamps at night. Props and buildings stay dry. The ground wets as the
    rain comes but dries slowly once it has gone, over two hours of the day from soaked (`world.gd` `DRY_H`),
    so a wet morning lingers after a shower.
  - **Water**: the lakes and streams (`water.gdshader`) follow the wind (the `wind_strength` global): a lake
    lies glassy in a still dawn or fog (`still`, a tenth of a breeze's ripples), ruffles in a breeze and is
    choppy when blustery, with gusts rolling across it in bands; a stream always ripples a little from its
    flow. In rain (the `rain_amount` global) drops ring the water near by, each ring spreading and dying away
    (fewer in lighter rain); farther off, where the rings would be finer than a pixel, the water only dulls.
    The ripples are smooth gradient noise with its slope worked out exactly (not value noise sampled three
    times, whose `sin()` hash lost precision on the GPU and showed square facets and sharp glints).
  - **Raindrops**: 9000 thin streaks (`RAIN_DROPS`) falling at about 10 m/s, with a slight slant, in a box
    16 m round the camera that moves with it (the drops themselves fall where they are). They are lit by the
    sky and the lamps (per-vertex), so they are faint at night except near a lamp.
  - **Thunderstorms** (`storm.gd`): half the rain spells are stormy (`STORM_CHANCE`; always when the weather
    is set with `--weather=rain`). While it rains hard (`STORM_FROM`, three quarters of full rain), lightning
    may strike every 12 to 45 s (`EVERY_S`), 300 m to 6 km away in any direction. A strike flickers two to
    four times in a third of a second (`FLICKERS`, each dying away in `FLICKER_S`): a shadowless directional
    light from high over the strike lights the ground (`FLASH_ENERGY`), and the clouds that way light up
    (`sky.gdshader` `flash`, in the view only, not the ambient light). Nearer strikes are brighter, and by day
    a flash is up to three times brighter again (`DAY_BOOST`) so it still shows. At night the street goes
    from lamplight to a cold glare, and the chimney smoke stands dark against the sky. The thunder arrives as
    late as the strike is far (343 m/s: a 3 km strike rumbles 9 s later), from the strike's side; within
    1.5 km (`NEAR_M`) it cracks (`thunder_near`), farther off it is a low roll (`thunder_far`), quieter with
    distance. Screenshots and benches have no storm, since it flashes at random.
- **The walker's glow** (`glow.gd`): L lights or puts out a warm, magical glow carried with you, to see by at
  night. A wide soft-edged spot on the camera (52 degrees each side, tipped 14 degrees down, 16 m, soft
  shadows) lights the way ahead and to the sides; a small aura (6.5 m) lights the ground round your feet; a
  few golden motes drift up in front of you and fade. The light breathes slowly and drifts between gold and
  amber, and fades in and out over 0.9 s. By day the sun drowns it. `ag world SECTION --hour 23 --shots
  --glow` renders screenshots with it lit (to `qa/world/SECTION_23h_glow`).
- **Relighting** happens when the time has moved 0.02 h (about once a second), not every frame: each change
  re-renders the sky's ambient light. While the weather changes, it is relit every 2% of the way. Neither
  costs anything measurable.
- **The sky** (`sky.gdshader`) is deep blue overhead and pale and hazy at the horizon, with the sun's disc and a
  glow round it, and fair-weather clouds lit on the side towards the sun. The moon has a disc and a glow too,
  and stars come out at night (behind the clouds, not in the ambient light). The sun, moon and stars stay
  bright when the whole sky is dimmed at night (`sky_energy`). `cloud_cover` (0 clear to 1
  overcast) and `cloud_scale` set the clouds. They drift downwind (`cloud_drift`, moved by `world.gd`:
  `CLOUD_SPEED`, faster the harder the wind blows), about as fast as real clouds 1.5 km up in a breeze
  (0.4 degrees a second overhead, slower towards the horizon). The sky shader does not use `TIME` (that
  re-renders the ambient light every frame): `world.gd` sets `cloud_drift` 20 times a second, which costs
  nothing measurable.
- **Shade** is lit by the sky, mixed a quarter with a neutral grey (`ambient_light_sky_contribution`) so it
  is not too blue.
- **Haze**: exponential fog the colour of the horizon (by day) fades the edge of the built world, brighter and warmer
  looking towards the sun, and a little thicker below 0 m (`FOG_HEIGHT_M`), so it lies in the low ground round
  the pond.
- **AgX tonemapping** at exposure 1.4, with contrast and saturation raised 8%. AgX needs more exposure than
  Filmic; at 1.1 the shade was near black.
- **Cost**: about 0.05 to 0.1 ms of GPU time on `ag bench` (RTX 4090).
- Shapes in the sky and on the grass come from gradient noise: value noise, stretched for contrast, shows its
  grid as blocks and streaks.

## Seasons

The year turns with the days of the walk (`seasons.gd`): spring, summer, autumn and winter, seven days each
(`SEASON_DAYS`). A player's first walk begins in early summer (`START`), and each walk goes on from the day the
last one reached (`user://calendar.json`, saved at each midnight and when Y is pressed), so the year goes on as
you play. Y steps on to a little way into the next season; `ag world --season NAME` (spring, summer, autumn,
winter: the middle of it, or the year's position 0-4) sets one for that walk without touching the calendar.
Screenshots and benches are taken at midsummer unless `--season` is given. The info panel (I) shows the season
and the day's sunrise and sunset.

- **The year's position** runs 0 to 4 (0 the first day of spring, 1 summer, 2 autumn, 3 winter). `seasons.gd`
  `KEYS` hold keyframes for how the land looks, blended in between: fresh spring green, how far the broadleaves
  have turned and how many leaves have fallen, how dry the grass is, how much snow lies, how much frost forms,
  whether rain falls as snow, and how far still water has frozen. world.gd sets them as the shader globals
  `season_spring`, `season_autumn`, `season_bare`, `season_dry`, `snow_cover`, `frost` and `ice` (`_set_season`).
- **The day's length**: 15 hours of daylight at midsummer (5:00 to 20:00), 8.5 at midwinter (8:15 to 16:45),
  always about noon at 12:30; the sun stands 42 degrees up at noon in summer and 14 in winter, and rises in
  the north-east in summer but the south-east in winter (`DAY_H`, `HIGH_DEG`, `ARC_DEG`). `daylight.gd` keeps its
  midsummer keys and lays today's day over them (`solar`: sunrise to sunrise, sunset to sunset, the night
  stretched or squeezed between), so the light, the sky, the birdsong, the lamps and the windows all follow
  the shorter days: in midwinter it is dark soon after 17:00. N stops at the same parts of today's day
  (`clock_hour`). The villagers keep the day too: they are out from a little after sunrise till a little after
  sunset (folk.gd `PEOPLE_H`, midsummer hours laid over today's), about 9:05 to 17:35 at midwinter, and greet you
  by today's dawn, day and dusk (talk.gd `_part`). Their errands come with them. The night and dawn happenings
  are set by sunset and sunrise (events.gd `rise±h` / `set±h`: the beacons light 45 minutes after sunset), the
  gathering starts an hour before sunset (19:00 at midsummer, gathering.gd), and the sounds of places
  and photo hours go by the midsummer hour laid over today's (`DAYLIGHT.solar`). The seasonal fairs by day keep
  their clock hours.
- **Leaves** (`season.gdshaderinc`, in `foliage.gdshader`): each plant's leaf cards have a kind, set on import
  (`asset_post_import.gd` `LEAF_KINDS`): broadleaf (oaks, birches, bushes, shrubs, ferns), evergreen (firs,
  the hedges), grass and reeds, or flowers. Broadleaves turn in autumn, clump by clump (about 30 cm each), to
  their own colour (`AUTUMN_HUES`: birches gold, oaks russet and red, bushes orange to red, ferns brown), each
  tree a little different, and then drop their leaves, the first clumps to turn falling first, until in winter
  only the trunk, the branches and the twigs on the cards are left; their shade thins with them
  (`foliage_shadow.gdshader`). In spring the leaves come back a fresh yellow-green. Grass and reeds freshen in
  spring, dry to straw from late summer to winter, are rimed with frost on cold mornings and are pressed down
  under snow. Flowers' petals wither brown and drop in autumn and come back in spring. Evergreens keep their
  leaves, a darker green in the cold, and hold snow on their sprays. In spring the hawthorn hedges flower white
  and the bushes and shrubs white or pink (`BLOSSOM`: how thick, and the colour), in small sprays over the
  leaves. A change to the kinds, hues or blossom needs the assets imported again (`ag import --force`, after
  deleting `godot/.godot/imported/*.glb-*`).
- **The ground** (`ground.gdshader`): meadow grass freshens in spring and dries to straw in swathes; the woods
  floor gets bright new leaves among the old in autumn. In winter frost rimes the ground (thawing as the sun
  climbs, less of it in the deep cold) and snow lies in drifts, none on steep banks, trodden thin and a little
  dirty down the middle of paths and roads and on cobbles; it smooths the small bumps. Frost and snow sparkle:
  a few tiny tilted, glossy specks catch the sun near you. Fallen leaves drift on the grass under the oaks,
  birches, bushes and shrubs (`season_life.gd` `LITTER` makes a map of them, 2 m a pixel, read through the
  `leaf_litter` globals): coming as the trees drop them, browning through the winter and gone by late spring.
  In spring daffodils come up in clumps in the meadow grass and bluebells in drifts on the woods floor.
- **Snow on things** (`season_life.gd`, `snow_pass.gdshader`): while snow lies, every opaque material of the
  sections' props, buildings and boundaries (not the rigged animals and villagers, nor the wildlife models in
  `season_life.gd` `NO_SNOW`, which the running critters and beasts share materials with) draws a second pass, a little
  proud of the surface, kept only on its upturned faces: roofs, fence rails, benches, carts, the tops of walls
  turn white. The materials are gathered the first time snow lies and the pass is taken off when it has gone, so
  it costs nothing the rest of the year (in snow it draws those props twice). Rocks, boulders and stone walls
  (`rock.gdshader`) take rime and then snow on their tops in their own shader.
- **Ice** (`water.gdshader`): in deep winter ponds and lakes freeze over, closing in patch by patch: grey-blue
  ice, cloudy, with pale cracks between plates and snow in patches. Streams keep running. You cannot walk on
  it.
- **Your breath** (`season_life.gd`): when it is cold enough (frost on the ground, or the cold of winter) a
  faint puff of mist rises from below your view every three or four seconds.
- **Snow** (`world.gd` `_rain_as_snow`): in the cold the rain falls as snow, slow, drifting white flakes, and the
  weather is called snow (info panel, villagers, field guide). It falls silently, brings no thunder, wets the
  ground a quarter as much, and adds to the snow lying. The crickets fall silent when it is cold enough to snow.
- **Falling leaves** (`world.gd` `_build_leaves`): in autumn, from when the trees have turned until they are
  bare, leaves come down round you, gold, orange, red and brown, drifting downwind and fluttering; more of them in
  a wind (up to 260 at once within 14 m), and only near broadleaves: none in open fields, all of them in a wood
  (the litter map within 12 m of you).
- **Who is about** (`seasons.gd` `LIFE_KEYS`, `life(p)`, kept as `world.season_now["life"]`): how much of each
  kind of wildlife is out at each time of year, 0-1, blended between keys like the land's. The birdsong and
  the dawn chorus are fullest in spring (1.3 times summer's), fall away through autumn and are a quarter in
  winter (ambience.gd). Swallows are here from mid-spring to early autumn; geese go over in autumn, a few in
  winter and early spring; redwings come in late autumn and stay the winter; more of the small birds are
  robins as the year goes on, most of them in winter. Butterflies and bees are out from spring to early
  autumn, fireflies in high summer; frogs from early spring till the first cold; bats and hedgehogs sleep
  through the winter. Each script multiplies its counts by its kind's figure (birds.gd, critters.gd, beasts.gd);
  kinds not listed are about all year. All the wildlife's hours are midsummer hours laid over today's day
  (`daylight.gd` `solar`), so the dawn rabbits and the dusk bats keep to the shorter days.
- **Tracks in the snow** (`tracks.gd`, `tracks.gdshader`): while snow lies (at least `SNOW_MIN`), the animals
  leave prints as they go: a rabbit's four (two long hind feet ahead of the small fore feet), a squirrel's
  smaller four, a fox's single line, a deer's cloven slots, a bird's three-toed arrows (`KINDS`; critters.gd and
  beasts.gd call `walk()` as each moves). Your boots leave a print each step (footsteps.gd calls `boot()`). Old
  trails (`TRAILS`, up to seven, more in deeper snow) cross open ground 15 to 45 m from you, mostly ahead, laid
  out of sight and a little faded, as if made before you came. Prints lie only on a section's `Floor`, level
  enough, not on a lake. Each is one instance of a MultiMesh (`CAP`, 1800, the oldest reused): a soft
  blue-grey dent of its shape, drawn half again as big as life so it can be seen. A print fades over
  `FADE_S` (15 minutes), six times as fast while snow falls, and they all go as the snow melts.
- **Seasonal happenings** (`events.gd`, each with a `season`: the span of the year's position it comes in;
  `in_season`, `days_to_season`): lambing at the sheepfold in spring (7:00 to 18:00, lambs
  skipping and running about the fold); haymaking in the hay meadow in summer (9:00 to 18:30, dry weather:
  rounded haycocks on open grass clear of the path and hedges, chaff drifting gold); the harvest supper at the tithe barn at the turn
  of summer and autumn (18:30 to 22:30, dry: a long table with benches and lanterns, a fire at one end, the villagers at it); bonfire night on
  Bonfire Hill in mid-autumn (18:30 to 23:30, dry: the bonfire lit and rockets bursting over it, seen from
  500 m; the every-third-night bonfire stands down then, `not_season`); carol singers round the lamp at the
  Clock Cross in winter (16:30 to 20:30, figures with lanterns, and the `carols` sound if a recording is
  supplied); and a frost fair on the mill pond in winter while the ice holds (`need: "ice"`, `ICE_HARD` 0.8,
  10:00 to 16:00: braziers, booths and skaters out on the ice). Also lanterns on the bowling green in summer,
  one dry evening in seven (`every` 7: the club's long table, lanterns and a fire on the green, an hour before
  sunset to two after), and All Souls in the Lych Yard for a few evenings in late autumn, just before bonfire night
  (sunset to four hours after: three dozen candles flickering on the graves). In late spring the well dressing at
  Ladywell (candles round the moon well of an evening); on clear midsummer mornings the sun rising gold through
  the Hoarstone on Hoarstone Down (kind `dawn`); and at Lammas, as the harvest begins, the Lammas fair on Lammas
  Field by day when it is dry (kind `fair`: braziers, booths and a crowd among the standing stalls). Round
  midwinter, on clear nights near midnight, the stone stag on Stag Summit glows in slow pulses (kind `pulse`), seen
  from far below. Late in spring, at Rogationtide, the parish beats the bounds at the Mark Oak of a morning when it
  is dry (kind `bounds`: nine figures, the parson leading and every other one with a willow wand, walking a loop up
  the mere stones and round the oak); at Whitsun, by day when it is dry, the cheese rolling on Cheese Hill (kind
  `cheeses`: every eleven seconds two cheeses bowled down the east face with three young men after them, one head
  over heels, a crowd at the crown and behind the hay bales at the foot); and at Candlemas, as winter wanes, candles
  in and round the old spital chapel at the Lazar House of an evening (kind `candles`). At May Day, by day when it
  is dry, the maypole is danced on Maypole Green (kind `maypole`: eight dancers circling the pole opposite ways,
  weaving in and out, their ribbons stretched to its crown); on Midsummer Eve, late at night, pale lights go in and
  out among the Seven Yews (kind `wisps`); at midsummer, by day when it is dry, the lavender below the topiary
  cottage is cut, and at summer's end the hops at Oast Farm are picked (kind `folk`, `work` mode: the cutters or
  pickers bent between the rows, straightening now and then to drop an armful in a basket). In the high glen east
  of the mountain: in spring the peats are cut at the Peat Banks (kind `folk`, `work`); at Beltane the cattle are
  driven up to the Shieling past its huts (kind `drove`); at the summer's end gathering the lads try the Lifting
  Stones (kind `folk`, `work`); on autumn evenings the drovers sup before the Kingshouse (kind `supper`); and at
  Samhain a fire is lit before the broch on Broch Knowe after dark (kind `fire`). West of Oast Farm: from spring
  to autumn the travellers light their fire among the wagons on the common of an evening (kind `fire`); in early
  summer the flocks are shorn in the pens at the Shearing Fold, and at harvest the gleaners work among the stooks
  in the Gleaners' Field (kind `folk`, `work`); and on summer nights the glow-worms are out along the banks of
  Glow-worm Lane (kind `wisps`). In the valley of the Lode: at Christmas the mummers play on Mummers' Green
  from dusk (kind `folk`, `play`); at Easter children run the Turf Maze; through the winter the hurdle makers work
  in Hurdle Copse (kind `folk`, `work`); on dark autumn nights lanterns go out along the bank to the eel traps at
  the Eel Weir (kind `procession`); and at Twelfth Night the wassailers go through the Cider Orchard with their
  lights. On the wild fells north of Eagle Crag: on autumn nights the bog lights wander over the pools of Cotton
  Moss (kind `wisps`), and at midwinter, at a clear sunrise, the sun looks into the passage of the Long Cairn (kind
  `dawn`). In the wild dale under the mountain's north face, on clear winter mornings the first sun lights the rimed
  thorns of the Frost Hollow gold (kind `dawn`). In the lost realm beyond the forsaken valley, on a clear
  midsummer morning the first sun shines down the broken colonnade on Temple Hill, and in the high fells beyond
  the plateau between the legs of the broken colossus (kind `dawn`). In the lost mansion's park on the south-east
  edge, on midsummer evenings when it is dry, a line of lanterns goes round Temple Mere past the ruined temple and
  out along the landing (kind `procession`). In the wild valley south of it, at lambing time, late winter into
  spring, the shepherds keep watch by a fire in the Shepherds' Bield of a dry night (kind `fire`). Out of season
  they do not happen, and villagers say so.
- **The journal's Year page** (`year.gd`; Tab, then Left twice): where the year is now ("early winter, the
  year's day 52"), how many days till the next season, and today's sunrise and sunset; then each season, what
  it brings (`BRINGS`), how many days of it you have walked, and what you saw in it: the wildlife first seen
  then (field guide), the happenings witnessed and the photos got. Every two seconds it looks at what the field
  guide, the events and the album hold and puts anything new down to the season it is now (what they held
  before the first time it ran is put down to none). Kept in `user://year.json`. Which year of walking it is
  (the year turns each spring) heads the page.

## Wind

Every plant built from leaf cards (trees, bushes, hedges, grass, flowers and reeds; the `*_foliage` meshes)
sways in the wind. Trunks, walls, buildings and other solid meshes stay still.

- **How**: on import (`import/asset_post_import.gd`) the leaf cards' glTF material is swapped for
  `world/foliage.gdshader`, with the same textures and settings, so the leaves look exactly as before. Their
  shadow stand-ins get `world/foliage_shadow.gdshader`, so the dappled shade under a tree moves with its crown.
  Both use `world/wind.gdshaderinc`.
- **The motion**: each plant leans downwind and rocks about that, bending more towards its top, while its
  leaves flutter. Gusts roll across the land as bands, so a field of grass shows waves. Everything is a smooth
  function of world position: neighbouring plants move nearly together, a hedge built from separate segments
  sways as one with no seams, and plants a few metres apart are out of step.
- **By size** (`sway_settings`, from the leaf cards' top above the plant's base): a 0.45 m grass tuft moves
  about 5 cm at its tip at about 1.3 sways a second; a 9 m oak about 20 cm at about 0.3 a second.
- **Strength and direction** are global shader parameters in `project.godot` (`[shader_globals]`):
  `wind_strength` (0 still, 1 a breeze, 2 blustery) and `wind_direction` (x, z on the ground; `world.gd`
  `WIND_DIR` must match it).
- **The wind in the world** (`world.gd` `wind_now`) follows the weather and the hour: the weather's `wind`
  (a breeze when fair, fresher overcast, blustery in rain, still in fog) times the hour's (`daylight.gd`: calm
  at dawn, a quarter of the day's; half at night; full by day), and in rain at least 1.3 at any hour. It
  eases to a new strength (0.4 a second at most), so the plants never jump. It sways the plants, sets the
  wind's sound, blows the low mist away, drives the clouds and bends the chimney smoke. G steps through a breeze, blustery and still,
  then back to the weather's.
- **Chimney smoke** (`smoke.gd`): a plume of soft puffs rises from each placeholder house with a chimney
  (`house_placeholder.gd` `chimney_top`; eight of the nine houses: all but one on Market Lane, and the farmhouse). The wind pushes it downwind (`WIND_PUSH`,
  times `wind_strength`, along `WIND_DIR`): straight up on a still morning, well over in a breeze, flat out
  when blustery. How much there is follows the hour (`BY_HOUR`: fires lit from 06:30 and in the evening, low
  by day and at night) and the weather (`BY_WEATHER`: a little more when grey or wet), and each chimney draws
  a little differently. The puffs are coloured like the haze (the environment's fog light, `TINT`), so they
  are pale by day, warm at sunset and dark against the night sky. GPU particles, one process material for all
  (the wind is set on it twice a second); no measurable cost.
- **Changing it**: edits to the shaders show at once, but changes to the import script (which plants sway, or
  `sway_settings`) need a re-import: delete `godot/.godot/imported/*.glb-*`, then `ag import --force`.
- **Cost**: none measurable on `ag bench` (1.90 vs 1.91 ms in the dense woods, 1.01 ms on Mill Road either way).

The walker climbs anything up to Godot's 45 degree floor limit, so keep the slopes walkable where people walk. It
steps up onto anything up to 0.45 m high (`walker.gd` `STEP_UP_M`: stepping stones, kerbs, doorsteps) and
down as far without a fall, strolling or walking by hand; the view rises smoothly over a step. Strolling,
the point on the path it walks towards waits for it while it is held up, and if it is still stuck after
0.6 s it hops. (Until 2026-11-26 it could not step up at all and stuck at Brook Fields' stepping stones.)
`ag bench` measures sections on their own (`--scene`), without the hills beyond; `--world` includes them.

## Birds and bats

The birds you hear are the Sound section's; these are the ones you see (`godot/world/birds.gd`, made by
`world.gd`, in screenshots too). Each kind is one MultiMesh of flat silhouettes whose wings beat or are held
out to glide (`birds.gdshader`), moved every frame round the camera; none has a collision shape.
- **Rooks** cross over the land by day (`FLOCK_H`, 05:30 to 20:30): a loose flock of three to eight, or one or
  two alone, 12 to 30 m up, at 9 to 13 m/s, flapping and gliding by turns. One comes every 10 to 28 s
  (`FLOCK_EVERY_S`). Three in four cross the way you are looking, 25 to 65 m ahead and within 40 degrees of
  square on (`AHEAD`, `AHEAD_M`), so you see them go over; the rest come from anywhere. Each flies 150 m
  either side of where it crosses; at most 16 are in the sky.
- **Small birds** flit round you by day (`SMALL_H`, 05:12 to 20:36): eight of them, each sitting 1.5 to 7 s
  with its wings folded, then flying in a bounding flight (bursts of wingbeats, dipping with them shut) to
  another perch 5 to 28 m from you and within 22 m of where it sat, mostly one ahead of you (`SMALL_AHEAD`).
  They perch out in the trees' crowns, on hedges, bushes, fences, walls, gates, stumps, boulders, stalls,
  benches, the fountain and wells, right on top of lamps, signs and the scarecrow, and along the houses' roof
  ridges (`PERCHES`, found from the props' ids at the start, about 1100 over the world). On solid things
  (posts, fences, walls, stalls, benches, the fountain, wells) a perch is on the surface itself: rays straight
  down onto the asset's meshes find where a bird can stand (`_asset_spots`: the first surface a ray meets,
  near-level, in the upper two thirds; the highest of them for a post). The bounds' top would leave it in the
  air above a lantern's ring or the fountain's spout. These spots are found once per asset, in its own frame,
  and kept in `user://bird_perches.json` by the asset's file and time, since making the meshes ray-testable
  takes about 10 ms each (0.4 s for the world's 47). In trees, hedges and bushes a perch is simply up among the
  leaves. A sitting bird's belly just touches what it is on (`SIT_M`). One left
  40 m behind moves to a perch 20 to 32 m ahead, too far off to be seen appearing. With nothing to perch on
  round about (open fields) there are none. Come within 4.5 m of a sitting one (`FLUSH_M`) and it flies off
  fast (10 m/s, beating hard) to a perch 10 to 26 m from you, on its side of you (`FLEE_M`).
- **Pigeons** feed on the ground by day, in two flocks of six (`GROUND_FLOCKS`, `GROUND_BIRDS`), on the
  cobbles and the dirt roads and paths (`GROUND_KINDS`; spots found from the ground patches, about one per
  40 m2, their height from a ray down when used). They hop about now and then within 1.6 m and peck at the
  ground. Walk within 7 m (`GROUND_FLUSH_M`) and they scatter, a moment apart, each to a perch away from you
  (or off and away out of sight if there is none), sit there 15 to 35 s, and then feed again somewhere 18 to
  32 m ahead of you (`GROUND_COME_M`), out of sight of where they were; a flock left 45 m behind does too.
- Every bird has a small upright body as well as its flat wings, so one sitting with its wings folded, or on
  the ground seen from eye height, still shows.
- **Swallows** skim the nearest lake in the morning (06:30 to 09:30) and evening (16:30 to 20:54): seven of
  them looping over the water and swooping from just above it to about 2.5 m, beating their wings in bursts.
- **Bats** flutter in erratic loops over the roofs (6 to 11 m up), 7 to 18 m off, at dusk (20:18 to 23:30)
  and before first light (03:30 to 04:54). They follow you slowly, so they stay round about.
- **Geese** go over in autumn (`SKEINS`): a skein of 7 to 15 in a V, 35 to 60 m up, at 13 to 16 m/s, every 45
  to 120 s, honking as they pass (`geese`, a 3D sound that follows the skein). A few in winter and early
  spring.
- **Redwings** in winter: flocks of 8 to 18, low (4 to 11 m) and fast over the fields every 14 to 36 s, with a
  thin "tseep" (`redwing`).
- **Robins**: through autumn and winter more of the small birds are robins (`life.robin`: about one in seven in summer,
  four in five in midwinter), drawn brown with an orange breast (the instance colour's alpha marks them in
  `birds.gdshader`).
- **The year** (`seasons.gd` `LIFE_KEYS`): swallows only from mid-spring to early autumn, geese in autumn,
  redwings in late autumn and winter, bats asleep in winter. The hours above are a midsummer day's, laid over
  today's (`daylight.gd` `solar`).
- Each comes and goes over 0.4 h at the ends of its hours. How many are out follows the weather's `birds`
  (`crickets` for the bats): none in rain bar a stray swallow or flock, half in fog, three quarters under a
  grey sky. With the clock stopped (screenshots, benches) they are seeded the same each time, and a flock is
  already on its way over if it is their hour.
- They cost about five draw calls. A sitting small bird is set once as it lands, so it costs nothing a frame, and
  a perch is searched for only in the 16 m cells near you (`PERCH_CELL_M`). `ag bench` Lakeside: 1.47 ms a
  frame with the small birds or without.

## Small wildlife

`godot/world/critters.gd`, with `beasts.gd` on top of it (`world.gd` makes one `beasts.gd` node after the
birds, in screenshots too; it extends `critters.gd` and uses its helpers), keeps a few animals
round the camera, as the birds are kept: they appear 15 to 30 m off, mostly ahead, and are put away when left
behind. None has a collision shape. How many are out follows the hour and the weather like the birds' (the
weather's `birds` by day, `crickets` by night: none in rain); with the clock stopped they are seeded.
- **Where**: a downward ray must land on a section's `Floor` (so never on a prop, a roof or a lake's wading
  floor), level enough (normal 0.88 up) and above any lake's water. The props each kind looks for are found by
  words in their ids: `COVER` (bush, shrub, hedge, fallen log, fern, tree), trees (`tree_`), `FLOWERS` (flowers,
  planters, foxgloves, beehives, bushes) and `MYSTIC` (glowing mushrooms and flowers, crystals, lanterns, the
  moon well, dolmens, obelisks, orb pedestals, cauldrons).
- **Rabbits** (six, `rabbit_01`): on open grass in countryside sections, all of them out at dawn and dusk
  (`RABBIT_H`, 04:48 to 10:30 and 15:30 to 21:42), a third through the middle of the day. They graze (the nose
  dipping), then hop one to four short hops (0.75 m, 0.32 s) and graze again. Within `ALERT_M` (13 m) one sits
  up side-on to you; within `FLEE_M` (7.5 m) it bolts in long hops (1.5 m, 0.27 s) for the nearest cover on its
  far side within 22 m, and is gone into it. The body squashes and stretches through each hop. A hop may climb or
  drop 0.75 m per metre of it (`HOP_RISE`, about 37 degrees); where the way it faces is steeper or blocked it
  swings out to the nearest way that is not, so on a hillside it hops along the slope, and boxed in all round it
  stops (or, bolting, slips into cover) rather than hop on the spot. None comes out where the ground is steeper
  than about 32 degrees (`RABBIT_STEEP`).
- **Placed rabbits** (a warren's, such as Coney Garth's): every `rabbit_01` placed in a section's props comes
  alive too (`_adopt_rabbit`: the prop is hidden and loses its collision). Within `WARREN_DRAW_M` (45 m) they are
  out at their places, all of them at dawn and dusk and seven in ten through the day (`WARREN_MIDDAY`), none at
  night or in rain. Each grazes and hops like the others, turning back once it is more than `WARREN_RANGE_M` (4 m)
  from its place, sits up and bolts the same, and comes back out near its place 10 to 25 s later
  (`WARREN_BACK_S`), unless you are still within 13 m of it.
- **Squirrels** (four, `squirrel_01`): by day (06:00 to 19:30) round the trees, four in five in woods sections.
  They forage in dashes (2.6 m/s) and pauses near a tree, now and then going to another tree near by; within
  `SQ_FLEE_M` (9 m) one races (5 m/s) to its trunk and spirals up it, on the bark, into the leaves and out of
  sight. Each tree model's trunk is traced once from its bark mesh (`_climb_of`): its middle and radius every
  25 cm up, following the stem it is on through forks, so the squirrel keeps to a trunk that tapers, leans or
  forks. It climbs `TRUNK_INTO_CROWN_M` (0.9 m) into the lowest leaves round the trunk (at least 2 m up), never
  above where the trunk can be traced. On a bare tree (`tree_dead_01`) it stops 0.6 m short of the top and
  keeps still, edging round to the far side from you, until you have gone.
- **Butterflies** (twelve): by day in sunshine (`BUTTERFLY_H`, 08:30 to 18:30; a quarter of them under an
  overcast sky), each round a flower prop, fluttering in loops up to 1.2 m from it, settling on it with its
  wings folded up for a few seconds, then moving to another flower near by. White, brimstone yellow, orange,
  red-brown and blue: wing cards beating in `critter_wings.gdshader`.
- **Fireflies** (48): after dusk (`FIREFLY_H`, 20:24 to 23:48), drifting 0.3 to 1.5 m over the ground within
  28 m of you, each blinking yellow-green for a moment every 2.5 to 5.5 s (`critter_glow.gdshader`).
- **Hedgehogs** (two, `hedgehog_01`, a stand-in of spheres until the model is built) from dusk until before
  dawn (`HEDGEHOG_H`, 20:12 to 04:48), appearing 12 to 28 m off by cover (the rabbits' bushes, hedges and logs),
  snuffling about and shuffling a little way at 0.22 m/s. Come within `HH_CURL_M` (3 m) and one curls into a
  ball until you are 6 m off. Asleep through the winter.
- **The year** (`seasons.gd` `LIFE_KEYS`): butterflies and bees from spring to early autumn, fireflies in high
  summer, frogs from early spring till the first cold, hedgehogs asleep in winter. Rabbits, squirrels, deer and
  the fox leave tracks in the snow as they go (see Seasons).
- **Will-o'-wisps** (five) at night (20:36 to 05:12) round mystic props within 40 m: pale blue orbs drifting
  and bobbing 1 to 1.5 m up. Walk within `WISP_DRAW_M` (10 m) of one and it comes and circles you at arm's
  length and a bit for 8 to 16 s, then floats off ahead and fades. The nearest casts a little blue light
  (one `OmniLight3D`, 5 m range).
- **Fairies** (six), dusk to dawn (19:36 to 06:00) round the same places: small glowing wings (pink, gold,
  green, violet) with a glow about them, darting about the mystic things and hovering, and now and then darting
  up in front of you.
- **Fish** jump in the lakes every 5 to 16 s by day (fewer at dusk), 7 to 38 m from you where the water is open
  (down to the wading floor): a silver fish arcs half a metre up and a metre along, with a ring of ripples
  where it leaves the water and where it goes back in (`critter_ripple.gdshader`).
- **Models**: rabbits and squirrels are the `rabbit_01` and `squirrel_01` assets, turned by `MODEL_TURN` to face
  the way they go (`MODEL_FACING` corrects a model whose nose isn't on +z: the rabbit's is on +x); with the model
  missing a stand-in made of spheres takes its place. Both are rigged (docs/rigging.md): a rabbit plays `Hop` once
  each hop and `Graze` while it grazes, a squirrel `Hop` once each bound dashing, racing and climbing
  (`SQ_BOUND_S`), and each holds its head up while it sits up or pauses; the code then only lifts and tips them. Their collision shapes are removed. Butterflies, fairies,
  fish and the lights are made in code.
- **Ducks** (six, `duck_01`) on the lakes by day (05:00 to 21:00, rain or shine), out on open water at least
  0.25 m deep, a few together: they paddle about slowly (0.3 m/s), turn idly, now and then upend to dabble, and
  leave rings on the water as they go. Within `DUCK_SHY_M` (7 m) they paddle off away from you (or to one
  side, if the shore is behind them). A duck that comes to the shore or a jetty stops.
- **Frogs** (four, `frog_01`) at the water's edge from 06:00 to 23:30, on the bank no more than 0.45 m over the
  water and within a leap of it (3.2 m), facing it and hopping a little now and then. Within `FROG_JUMP_M`
  (4.5 m) one leaps into the water with a plop (a ring) and is gone.
- **Bees** (twenty) in sunshine from 08:00 to 18:30 round the beehives and skeps within 22 m (`HIVES`), flying
  out to the flowers within 12 m of their hive, hovering at each, and back. With no hive near, five at most,
  round the flowers.
- **Deer** (three, `deer_01`) at the edge of the woods (by trees in woods sections), 35 to 65 m off ahead of
  you, a few together, at dawn and dusk (04:30 to 09:30, 16:00 to 21:30) and a quarter as many by day. They
  graze and walk a few steps; within `DEER_ALERT_M` (32 m) they stop and watch you, within `DEER_FLEE_M`
  (22 m) all of them bound off away from you (2.6 m bounds, round whatever is in the way, steeper ground than
  the others will cross) and are gone.
- **A fox** (`fox_01`) at dusk, at night and at dawn (04:00 to 08:00, 17:30 to 23:30), trotting along a hedge,
  wall or fence (`EDGES`, from the sections' `Boundaries`) 1.3 m off it on your side, or across the open where
  there is none, now and then stopping to look at you. Within `FOX_FLEE_M` (12 m) it runs off and is gone.
- **An owl** (`owl_01`) at night (20:30 to 05:30) on a stump, a post, a gate, a wall, a fence, a cairn or a
  stone (`OWL_PERCHES`; the top found by a ray down onto it), turning to watch you in jerks when you are within
  25 m. Within `OWL_FLUSH_M` (7 m) it drops off its perch and glides away low and silent, a silhouette
  (`birds.gdshader`).
- **The dragon**, very rarely: by day (07:00 to 19:00) in fair or overcast weather, every four to ten minutes
  of walking, it spirals in from far off to circle over the highest point of the far hills (the mountain in
  the east), 45 to 75 m above it, for one to two minutes, beating its wings in bursts and gliding, then
  spirals away. A dark silhouette 25 m across (`_dragon_mesh`: bat wings, a long neck and a spaded tail),
  drawn through the haze so that it can be made out at a few hundred metres. Never in screenshots.
- **More models**: ducks, frogs, deer, the fox and the owl are the `duck_01`, `frog_01`, `deer_01`, `fox_01`
  and `owl_01` assets. `FACING` in `beasts.gd` turns those whose nose isn't on +z (the frog and the deer face
  +x, the owl -x), `SIZE` shrinks the deer (built 1.6 m to its antler tips) to a roe deer's 1.15 m, and any glow
  the build gave a model is turned off (the duck's green head came out glowing).

### The field guide

`godot/world/field_guide.gd` (walking only; J shows it) lists the wildlife in five groups: rabbit, squirrel,
roe deer, fox and hedgehog on the ground; rook, small bird, robin, redwing, goose, pigeon, bat and barn owl in the air; duck, frog, jumping fish
and swallow by the water; butterfly, bee and firefly; will-o'-the-wisp, fairy and the dragon. Every 0.1 s it asks
each node `world._life` holds for `sightings()` (critters.gd, beasts.gd and birds.gd each have one: `[kind,
where]` for every creature on show, from the model nodes and the MultiMesh instances that aren't scaled away).
A kind counts as seen once it has been looked at for `LOOK_S` (0.8 s; a jumping fish 0.25 s, the dragon 2 s):
within `LOOK_DEG` (20 degrees) of the middle of the view, within its own range in `GROUPS` (8 m for a bee, 120 m
for a rook), and with no collider between the eye and it (a ray, which may stop within `CLEAR_M` of the creature,
such as on the wall an owl sits on). The first sighting notes the day, time, section and weather and brings up
a note at the foot of the screen; looking again after `AGAIN_S` (two minutes) adds one to its count. Kinds not
yet seen show a hint of where and when to look (the dragon's name too stays a "?"). What has been seen is kept
in `user://field_guide.json`; delete it to start again. A new kind needs a `sightings()` entry and a row in
`GROUPS`.

## People and livestock

`godot/world/folk.gd` (`world.gd` makes one after the critters, in screenshots too) brings the rigged assets to
life (`ag rig`, docs/rigging.md):

- **Livestock.** Every placed prop whose model has a `Graze` animation (`sheep_01`, `cow_01`, `deer_01`, and any other asset rigged as
  a quadruped but those in `NOT_HERD`: `fox_01`, `rabbit_01` and `squirrel_01`, whose live ones are beasts.gd's and
  critters.gd's) comes alive within `HERD_M` (70 m) of you: it grazes 5-16 s, then turns and walks 0.8-2.5 m to
  another spot within `WANDER_M` (3.5 m) of where the section placed it, and grazes again. A spot must be open
  floor (not steep, not under a lake) no more than 0.6 m up or down, and the way there clear of anything solid
  at 0.45 m (a fence, a wall, a trough) a little beyond it. It keeps its height above the ground from where it was
  placed (the seating). Beyond `HERD_M` animals stand still where they last stopped. Patting one
  (interactions.gd) finds it wherever it has wandered.
- **Villagers.** Up to `VILLAGERS` (5) people, one of each model in `PEOPLE` that is built (the rigged humanoids in
  `assets/people.yaml`; two alike walking together look wrong), are out from `PEOPLE_H` (6:30 till 20:30 at
  midsummer, a shorter day in winter: see Seasons), fewer in fog and overcast, none in rain or at night. Each comes into being on a walk piece 30-60 m from you, out of sight
  (screenshots: anywhere), never in a wild section (one whose theme includes `moor`, `WILD_THEME`, as Windthrow Wood's `woods, moor` does: nobody lives on the fells), and walks
  on along the walk pieces, 0.45 m right of the middle, choosing its way at
  random where pieces meet (`world._ways_from`, as the walker, but never into a wild section) and turning round at a dead end. Every 25-80 s it
  stands a few seconds; two coming towards each other within 2.4 m stop, face each other and talk (`Idle_Talking`)
  6-14 s; passing within 4.5 m of a free bench one may (2 in 5) walk to it and sit (`Sitting_Idle`) 15-45 s, then
  walk back to the path (that bench is not offered to you meanwhile: the `folk_seated` meta, which interactions.gd
  skips; nor does one sit on a bench within 3 m of you); about to walk into you, it stops and turns to you till you
  are 4 m off (after 10 s it turns round instead). Out of sight beyond 80 m it goes, and a new one comes. They have
  no collision. On a path or road their feet go on the surface as drawn, which stands 5-11 cm above the floor
  collider (surface_patch.gd lifts each layer 1 cm more), not on the collider under it.
- **Their day** (`TRADES`): each villager has a trade and works at its props by day (`WORK_H`, 8:00 to 18:00
  at midsummer, laid over today's): the shepherd with the sheep, at the shepherd's hut and the troughs; the
  farmwife behind a market stall (calling her wares), at the pump, the wells and the churn; the farmer at hay
  bales, scarecrows, pumpkins, wheelbarrows, log piles, field gates and troughs; the traveller at the inn sign,
  signposts and the stalls. Passing within `WORK_M` (10 m) of one, they often (`WORK_CHANCE`) walk off the path
  and work at it (`Interact`, `Farm_Harvest`, `Idle_Talking`) for `WORK_S` (40-120 s), on open floor by it; some
  come into being already at work (`AT_WORK_CHANCE`). Talked to, they say what they were doing (talk.gd
  `DOING_TALK`). In the last hours before they go in (`HOME_BEFORE_H`) one near a house walks to its door and
  goes in (hurrying, `Jog_Fwd`, in the rain); in the morning some come out of a door (`OUT_DOOR_H`).
- Their walking speed is read off each model's own `Walk` (how far a foot moves in the step, over the part of the
  step it is on the ground), so feet do not slide; people face +z, an animal faces from its `hips` bone to its
  `head` bone. Animations blend into each other over 0.3 s.

### Talking to villagers

Look at a villager within 3.2 m and the prompt says "Q  Talk to the shepherd" (interactions.gd, sharing finds.gd's
prompt and Q). Talked to, one stops, turns to you and talks (`Idle_Talking`) for 14 s or till you are 5 m off
(folk.gd `listen()`; one sitting stays sat, and one it was talking with walks on), and a card comes up at the
bottom of the view. `godot/world/talk.gd` says what:

- **Who.** Each model in `PEOPLE` is someone: Tom Hesketh the shepherd, Martha Pike the farmwife, Will Garrow the
  farmer and Wren Mallory the traveller, each with their own way of saying who they are, of bringing up news, and
  their own small talk. The first time, they say their name, and the prompt uses their first name after that (who
  you have met is kept in `user://talk.json`). Later they greet you for the part of the day and the weather.
- **News.** Then one piece of local talk that helps, from four topics taken in turn (each villager goes on from
  where they left off, skipping a topic with nothing left to tell):
  - a story thread (stories.gd): how to begin one not started (`THREAD_TALK`), or where its next clue is;
  - a happening not seen yet (events.gd, `EVENT_TALK`), and when: on now, tonight, at first light, in so many
    nights (the bonfire), or not in this weather;
  - the nearest section with a find of a set not looked at yet (finds.gd, `FIND_TALK`);
  - a creature not in the field guide yet (`WILDLIFE_TALK`, else the field guide's own hint);
  - the season (`_season_items`): a seasonal happening coming within ten days (`COMING_TALK`: "any day now",
    "in a few days", "in a week or so"), or a line about the season itself (`SEASON_TALK`).

  Asked about a happening out of its season, they say when it comes ("That's in the autumn, though"); about
  the frost fair before the ice is hard, that the pond's not frozen enough yet.

  A piece of talk told this walk is not told again while others are left. With nothing left at all, they make
  small talk.

Talking to someone stops the auto-walker, as resting on a bench does (walker.gd `stop()`); P strolls on.

### Errands

Every other time you talk to a villager, with no errand on, they ask a favour instead of passing on news
(`godot/world/errands.gd`, made by interactions.gd). One errand is on at a time; its giver reminds you of it, and
the journal (Tab) has a page for errands between the stories and the happenings (then the Year page and
progress): the one on now, and those done
with their gifts. Each villager has three (`ERRANDS`), asked in turn, the ones done least first:

- **Deliver**: take something to a place, a prop in another section (the shepherd's hut, the market stall, the
  post box, the anvil, the mill, the shrine, the inn sign): the nearest section with one 60-260 m off, else the
  nearest. Look at it there (within 4.5 m, more for big ones from their middle) and Q leaves it.
- **Stray**: a ewe (`sheep_01`) or a cow (`cow_01`) has wandered off to the nearest section with grazing
  (sheep, cows, hay bales, field gates or a scarecrow). Once you come within 140 m it stands grazing on open,
  level floor 3-12 m from the section's walk paths, with nothing solid within 1.6 m; Q sends it home, and it walks
  off and goes once out of sight.
- **Message**: tell another villager something; talk to them and they answer, and it is done.

The errand's place or stray comes before anything else to do in reach. Done, you are given a small gift. The
errand on (with where its stray stands) and those done are kept in `user://errands.json`.

### Fishing

`godot/world/fishing.gd` (made by interactions.gd). Facing open water within a few metres (a lake's floor at
least `DEEP_M` under its level, or a stream within its half width), "Q  Fish" casts: a rod is raised, the float
lands and sits; a bite comes after a while (sooner at dawn and dusk and in overcast, `_activity`), the float bobs
with a plop, and Q strikes in time to land it with the reel's whirr, else it gets away. Q again, or walking off,
puts the rod away. A lake half frozen or more says the ice is too thick. There are 13 fish (`FISH`: roach, perch,
pike, trout in the streams...), each with its waters, season and weights, a rare old pike (4% of pike), and junk
now and then (`JUNK_CHANCE`). The catch shows on a card in lb and oz; the journal's fishing page (Tab, then Left
four times) lists each kind caught, how many and the heaviest. Villagers' talk tells of fish not caught yet. Kept
in `user://fishing.json`.

### Shelter

`godot/world/shelter.gd` (made by world.gd with the sounds) works out what is over you: a roof (rays up, tree
hulls ignored), a house's eaves (within `EAVES_M` of its walls) or a tree's crown (`TREES`: how wide and low,
thinned by the season's bare boughs unless evergreen). The rain stops under it (a particle collision box under the
roof, eaves or crown), and the rain sounds change (see Sound). In rain, standing under cover, "Q  Shelter here"
sits you down with a line about it and hurries the clock (world.gd `wait_out_rain`) till the rain stops, up to
`WAIT_MAX_H`; moving or Q gets up. Pavilions and market awnings are solid to the walker, so their roofs do not
shelter. It also sets how open the ground is (lower in hollows and woods, higher on tops) and the wind's gusts
(`world.wind_gust`), which sway the plants and lift the wind's sound.

## Progress and the ending

The journal's last page (Tab, then Left from the first story) shows how far you have got
(`godot/world/progress.gd`, made by world.gd): the stories (and clues read), the field guide, the finds, the
happenings, the photos on the list, the errands (done, and how many of the twelve different ones) and the villagers
met. Nothing is counted twice: each number is read from the node that keeps it, once a second.

Below them are the titles (`MILESTONES`, fourteen, from Watcher, five kinds of wildlife, to Chronicler, every photo
on the list), earned and not, each with what earns it; your title is the grandest earned (the last in the list).
A title earned shows a note at the top of the view; those already earned from the saves when a walk starts are
granted quietly. A milestone's test is a short expression on the counts (`kinds * 2 >= kinds_total`), so adding
one is a line. Earned titles are kept in `user://progress.json`.

With all four stories complete, the villagers gather every evening from an hour before sunset (19:00 at the latest) to 23:30 round the roasting hearth
on Fair Green (`godot/world/gathering.gd`, made by progress.gd): a fire is lit in it (events.gd `campfire()`) and
the four stand round it, clear of the hay bales and stalls (`SPOTS`), and they are not out on the paths meanwhile
(folk.gd asks `present()`). Until you have joined them, villagers asked for story news invite you. Come within
7.5 m and look at the fire: "Q  Join them by the fire" plays the epilogue, a card for each of them on what one
story meant to them, then the end with your title. Q turns to the next card (each also turns on by itself), and
the one speaking turns to you. Afterwards "Q  Sit by the fire a while" gives a line of fireside talk. The day you
joined is kept in `user://progress.json` too.

## Photos

`godot/world/photos.gd` (walking only) is photo mode and the album. C raises the camera: a viewfinder with corner
marks and a faint rule of thirds, the zoom shown; the mouse wheel zooms from 1x to 5x (the camera's field of view,
75 degrees narrowed; the look slows to match, walker.gd `look_scale`), a left click takes the picture, C lowers
it. The picture is the frame without any overlay (every CanvasLayer is hidden for the one frame it is read from),
saved as a JPEG in `user://photos/` (`day<d>_<hhmm>_<n>.jpg`), with a shutter click (made in the script, no sound
file) and a little print of it sliding in.

The album (V; Left and Right turn its six pages: Wildlife, People and flocks, Happenings, Places, Seasons, Feasts
and fairs; O opens the photos folder) lists `SHOTS`, 50 pictures to get. A photo gets a shot when, at the moment it is taken:

- what it asks for is in the picture: a wildlife kind (`sightings()` of critters.gd, beasts.gd, birds.gd), the
  villagers (`villager`, `talking`, `sitting`) and grazing sheep (folk.gd `photo_subjects()`), a timed event
  under way (events.gd `photo_subjects()`, `event:<id>`), a landmark placed in the sections (`prop:<asset ids>`,
  aimed at `AIM_UP` metres above its base) or a lake (`lake`, five points on its water);
- inside the frame (6% in from its edges), and near enough: its distance times the zoom's narrowing (75 / field
  of view) within the shot's metres;
- not hidden: no collision in the way (but the subject's own), and no tree's leaves, which have no collision
  (each tree's crown as a box, its leaf cards or the top 65% of a tree in one piece, shrunk to 70% across);
- a landmark from its foot to its top in the frame, standing at least 12% of the picture's height, and its
  middle in clear view too;
- enough of them (some shots want 2, 3 or 4 in the picture), at the shot's hours and in its weather;
- in its season, for the Seasons page's shots (a SHOTS entry's tenth element, checked against
  `world.season_now`): an oak in full autumn colour (not yet bare), the first spring leaves, a snowy village
  (three houses in the frame, snow lying), a fox on snow, a frozen lake, geese, a robin and a hedgehog. The
  Feasts and fairs page has the seasonal happenings: lambing, haymaking, the harvest supper, fireworks, the
  carol singers and the frost fair.

One photo can get several shots; the first photo of each is kept, with the day, the time, where you were and the
weather, and is its thumbnail in the album. A shot not got shows its hint (the dragon's name stays "?").

## Sound

Sound is placed automatically: no section file lists its sounds. `godot/world/ambience.gd` works it out from
what the world already has.
- **Birds**: each section's theme picks its birdsong (`THEME_BIRDS`):
  - woods: `birds_woods` (blackbirds, a robin, a wren, a great tit, a distant wood pigeon);
  - countryside, street and market: `birds_fields` (a skylark, sparrows, a blackbird, a great tit).
  The birdsong plays at full level inside the section and fades out over 16 m beyond its edge, so
  neighbouring sections crossfade.
- **The time of day** sets how loud the birds, the dawn chorus, the crickets and the owls are
  (`daylight.gd` `SOUND_KEYS`). The birds start before first light and are full from 7:30. They are quieter
  in the early afternoon, sing again in the evening and stop by 21:12.
- **The dawn chorus** (`dawn_chorus`): from about 4:20 to 7:30, a busy, echoing chorus of many birds over
  each section's own birdsong. It is fullest in the woods (60% in the open).
- **Crickets** play from dusk to dawn, at half level in the woods.
- **Rain** (`rain`: a hiss of far drops, near drops ticking on leaves and ground, now and then a heavier
  drip) plays everywhere as hard as it rains. Under cover (shelter.gd `rain_mix`) it is muffled (the "Weather"
  bus's low-pass) and the cover's own sound comes in: drumming on a roof or eaves (`rain_roof`), patter on the
  leaves overhead (`rain_leaves`), and drips that go on a while after the rain (`drips`). The weather also quietens the wildlife: birds to an eighth in
  rain, crickets and owls silent (`weather.gd` `birds`, `crickets`).
- **Thunder** (`thunder_near`, `thunder_far`) follows lightning in a storm (`storm.gd`, see Sky and light):
  from the strike's side, as late and as loud as it is far (`THUNDER_DB` at 1.5 km, up to 0 dB close by;
  the far roll `FAR_DB` quieter again).
- **Owls** (`owl`, a tawny owl's "hoo... hu-hu-hoooo"): at night, now and then (every 20 to 60 s), one calls
  from up in a tree 18 to 45 m away, when you are in or near the woods.
- **The year** quietens the birds: the birdsong and dawn chorus follow `life.song` and `life.chorus`
  (`seasons.gd`), fullest in spring and a quarter in winter. Geese honk from their skeins (`geese`, a few
  calls together) and redwings call as their flocks pass (`redwing`), each from the flock (birds.gd). Carol
  singers sing `carols` if a recording is supplied (it is not synthesized: silent without one).
- **Wind** is as loud as the wind blows (`world.gd` `wind_now`): silent when still, -6 dB for a breeze, full
  when blustery. Under the trees it is held to 45%; it follows how open the ground is and rises and falls with
  the gusts (shelter.gd `wind_factor`).
- **Brooks**: each stream has one sound, kept at the point on the stream nearest the listener. You hear it
  from the water, louder as you come closer, and gone beyond about 45 m. A stream that crosses several
  sections still plays once.
- **Sounds of places** (`godot/world/local_sounds.gd` `SPOTS`): a sound at each prop whose asset id starts
  with a given word, or at each building whose name has one. Loops fade in and out over half an hour at
  the ends of their hours; calls play now and then. Each sound plays at one spot per section.
  | sound | where | when |
  |---|---|---|
  | `fountain` | a `fountain*` prop | always |
  | `bees` | a `beehive*` prop, heard within about 12 m | 09:00 to 19:00 |
  | `anvil` | a smith at work at an `anvil*` prop, every 10 to 30 s; carries about 70 m | 08:00 to 17:30 |
  | `market` | voices and clatter at a `stall_market*` prop | 08:00 to 18:00 |
  | `tavern` | voices and laughter at the door of a building named `*tavern*` | 18:00 to 00:30 |
  | `dog` | barking in a `*farmhouse*` building's yard, every 40 to 120 s | 07:00 to 22:00 |
  | `rooster` | crowing by a `*farmhouse*` building, every 25 to 60 s; heard across the farm (150 m) | 04:48 to 07:00 |
  `market`, `tavern`, `dog` and `rooster` have no synthesized version: they are silent until you supply
  their files.
- **The church bell** strikes the hour from 07:00 to 21:00: once at one o'clock, twelve times at noon. It
  sounds from a church beyond the village to the north-west (`BELL_AT`, about 300 m off), so it is far and a
  little dull everywhere. It does not strike when N hurries past the hour.
- **Sheep and cows** call now and then from each animal (`sounds/sheep*`, `sounds/cow*`: recordings, with no
  synthesized version). Each sheep bleats every 40 to 150 s and each cow moos every 60 to 180 s
  (`CALL_EVERY_S`), so a flock of eight bleats about every 12 s; at night (22:00 to 05:00) only a quarter of
  the calls are made.
- **Footsteps** (`godot/world/footsteps.gd`): the walker steps at the bottom of each head bob (about one
  step every 0.65 s when strolling), and lands heavily after a jump or fall. Each step checks what is
  underfoot, in this order:
  1. A prop under the feet (a short ray down), by its asset id: wood (the jetty, benches, fences, gates),
     leaves (a hedge), grass (hay), anything else stone (stepping stones, walls).
  2. Water deeper than 2 cm: a splash up to 0.35 m (the brooks carry 0.3 m), deeper wading (the lakes).
  3. The topmost ground patch: dirt roads and stream beds, cobbles, grass paths.
  4. Otherwise the section's ground: leaves in woods, grass elsewhere.
  Hurrying is louder (up to +3 dB at a run), strolling softer. While the ground is wet (after rain, until it
  dries) a soft wet squelch (`step_wet`) is laid under each step on land, louder the wetter: most on dirt,
  least on wood (`WET_BY`).
- **Levels** are set in `ambience.gd` (`LEVEL_DB`, `BROOK_DB`, `OWL_DB`) and `footsteps.gd` (`VOLUME` for all footsteps, 0.6; `LEVEL_DB` per surface). Screenshots
  and benches are silent.

**Where the sounds come from**: `ag sounds` writes them into `godot/sounds/`. `ag world` and the editor's
"Walk it" also do this, writing only what changed.
- By default each sound is synthesized in Python (`assetgarden/sounds.py`, numpy) as a seamless loop
  from a fixed seed. The brook is many small rising bubbles over a quiet rush. The wind is gusting bands of
  noise with leaves rustling in the gusts. The birds are whistled, trilled and warbled phrases with a
  touch of reverb; the dawn chorus is a dozen of them with little rest and more echo. The owl is a soft,
  low hoot and then a quavering one (one call, not a loop). The geese are nasal honks, several birds overlapping;
  the redwing a thin, high "tseep" or two. The crickets are steady chirps. The bell is
  a church bell's inharmonic partials (hum, prime, tierce, quint, nominal and above), each a pair of slightly
  detuned tones that warble as they die away. The fountain is a dense patter of tiny drops over a hiss of
  spray. The bees are a dozen buzzing tones wandering in pitch. The anvil is heavy blows (a thud and a short
  ring) each followed by light, bright taps. Thunder close by is a sharp, tearing crack (a burst of bright
  noise and a spray of clicks) over a heavy blow, then a roll of low noise swelling in a few rounded surges
  and dying away over seconds, with a long echo; far thunder is only the roll, lower and slower to rise.
  The balloon's burner (`burner`, flight.gd) is a deep, ragged roar of flame fluttering many times a second,
  with the hiss of gas, faded in and out as the burner blasts.
  The wisp (`wisp`, flight.gd) is six high glassy tones, each wandering a little in pitch and swelling and
  fading on its own, over a breath of airy whisper, with a long echo.
  Each footstep is a heel and a softer toe, made of a low
  thud with a crunch of grains (grass, grit, leaves), a hard click and ring (stone), a hollow knock (wood),
  or a splash with bubbles (water); the wet layer is a soft squelch with a few drips. A surface's file holds
  eight varied steps.
- To use a recording instead, put it in `sounds/` (in the repository) as `<id>.ogg` or `<id>.wav`; the
  file replaces the synthesized one. Deleting it brings the synthesized sound back. `sounds/README.md`
  lists the ids. Several takes are numbered (`<id>_1.ogg`, `<id>_2.wav`, ...) and copied as
  `<id>_1`, `<id>_2`, ... in order: a one-shot plays a different one each time (an AudioStreamRandomizer
  that never repeats), and each player of a loop is given one at random.
- Godot reads the files straight from `godot/sounds/` at run time (`godot/world/sounds.gd`), without
  importing them, so a new sound needs no editor step.

## Hedges, walls and fences

A section's `boundaries` are lines, like roads, along which `ag world` lays a field boundary
(`sections.py`, `BOUNDARY_KINDS`):

| kind | segment asset | segment | thick |
|---|---|---|---|
| `hedge` | `hedge_01` (earth bank and leaf cards) | 2 m | 1 m |
| `wall` | `wall_stone_01` | 2 m | 0.6 m |
| `fence` | `fence_rail_01` (post and rail) | 2.5 m | 0.2 m |

- **Laying**: each straight leg gets a whole number of segments, stretched along the line to fit, each
  overlapping the next by its kind's `join` at either end. Each stands on the ground at its middle, sunk a
  little so its ends don't float on a slope (a hedge 0.2 m, which buries most of its grass bank); a leg that
  turns sharply leaves a small notch at the corner.
  - **Fence**: its posts stand 0.25 m in from each end of the segment, which is its `join`, so one segment's
    end post lands on the next one's and they show as one post (likewise at a corner, and at the line's
    ends). Next to a gate the fence stops with its end post on the gatepost (`GATE_POST_M`, 1.4 m from the
    gate's middle). Until 2026-11-25 each joint had two posts side by side.
  - **Hedge**: segments overlap by 0.3 m at each end, every other one is turned round, and their heights
    vary by a few percent (`HEDGE_HEIGHTS`), so the leaves run on as one hedge rather than a row of bushes.
  - **Wall**: overlaps 2 cm at each end, so no light shows between the stones.
- **Cost**: Mill Road's wall and hedge (17 segments and two gates) add about 150,000 triangles and 7 draw
  calls on `ag bench`, with no change in GPU time. A wall segment is 15,000 triangles; Godot's simplified
  versions take over with distance.
- **Gates**: `gates` lists the distances along the line (from its first point) to the middle of each
  `gate_field_01`; the boundary leaves a gap for it there (a hedge or wall stops at the gate's outer edge, 1.5 m
  from its middle; a fence at its posts). `ag world` warns about a gate that does not fit on
  the line. Gates are closed and solid: the walker goes round by the roads and paths.
- **Ground cover** keeps off a boundary like a road (half its thickness plus 0.3 m) and the verge plants (cow
  parsley, foxgloves) grow along its foot.
- The segments are listed in `BOUNDARY_KINDS`, not in the section. `ag rename` updates them there too (it
  updates any asset id that the code names in quotes, such as the ground cover in `cover.py`).
- **A new segment asset**: measure where its posts are (if any) and set `join` to match. The vertices of the
  imported .glb can be read with `assetgarden/footprint.py` `points`.

## Placeholder houses

`house_placeholder.gd` builds each `buildings` entry. Its floors are fitted to the wall height (`storeys()`):
about 3 m each, as many as fit with a ground floor of at least 2.43 m and upper floors of at least 1.93 m (the
heights a window needs: over the plinth or the floor below, with 0.25 m of wall clear above its frame), the
height shared out evenly, the ground floor taking more where an even share would be too low for it. So walls of
4.5 m are a 2.43 m ground floor and a 2.07 m upper one, 5 m two of 2.5 m, 6 m two of 3 m, 7.5 m three of 2.5 m;
under 4.5 m a house has one floor. A window sits 1.55 m up its floor, or lower in a low floor so that its top
stays 0.25 m under the floor above or the eaves (`window_y()`); the door, a shop front and the timber beams follow
the floor lines too, and the stone quoins stop under the eaves.

Earlier the floors were a fixed 3 m, counted by rounding: walls of 4.5 to 5.4 m got a second row of windows whose
tops (5.28 m) ran up under or into the roof, and walls of 7.5 m a third row doing the same.

To keep it from coming back, `layout_problems()` lists anything out of place: a part of the walls reaching over
their top (only the roof, eaves, chimney and the small window up in a gable may), a window frame within 0.25 m of
its floor's top, or a sill under its floor or on the plinth. A house warns of any when it is built, and
`tests/test_houses.py` runs `godot/tests/house_windows.gd`, which builds 966 houses (each style, with and without
a shop front, walls from 2 to 10 m every 5 cm) and fails on any problem. Any wall height is safe in a section;
under 2.43 m a wall is too low for windows and gets none.

## Woods floor and ground cover

A section whose `theme` includes `woods` gets both of these when it is built, and one whose theme includes
`countryside` gets meadow cover; nothing goes in its YAML.

- **Woods floor.** The tile's base patch is drawn as dark earth under drifts of fallen leaves, with moss and
  thin grass in patches (`ground.gdshader`, kind 3) instead of lawn. Towards a neighbour that is not woods
  (East Woods' west edge, beside Mill Road) it fades to grass over about 10 m along a ragged line, so the
  edge of the wood is not ruler-straight. An edge with no neighbour stays woods floor.
- **Ground cover.** `cover.py` scatters, by theme:
  - woods: grass tufts (`grass_tuft_01`, `grass_tuft_02`), drifts of bluebells (`flowers_wild_01`), and
    foxgloves (`flowers_foxglove_01`) along the track;
  - countryside: grass tufts, drifts of buttercups (`flowers_meadow_01`), daisies (`flowers_daisy_01`), red
    clover (`flowers_clover_01`) and poppies (`flowers_poppy_01`), and cow parsley (`flowers_parsley_01`) along
    the roads and paths.
  - mystic (listed first, as `mystic, woods` or `mystic, countryside`, so the other theme still sets the
    floor and the birdsong): thin grass (`grass_tuft_02`), drifts of ferns (`fern_01`), glowing toadstools
    (`mushrooms_glow_01`) and glowing flowers (`flower_glow_01`), with foxgloves along the paths. The glowing
    cover keeps its own materials, so it glows at night like the props.
  - moor (listed first, as `moor, countryside`, for the wild fells): rough grass (`grass_tuft_02`, `grass_tuft_01`),
    drifts of heather (`heather_01`), bracken (`fern_01`) and bog cotton (`cotton_grass_01`), and no meadow
    flowers.

  Verge plants grow in loose groups within 2.5 m of a road's edge, on both sides; their density is per square
  metre of that strip, so a section with more road gets more of them.

  Cover keeps off roads (0.3 m from the edge), out of buildings (0.3 m from their walls) and out from under
  props (half the prop's size, at most 1.2 m under trees), and grass thins under the trees. It is seeded by
  the section's name, so a section always gets the same cover, and it moves when you move a road or a prop.
  East Woods gets about 1,100 plants.
  To change the mix or the densities, edit `MIXES` in `cover.py`; another theme is one more entry there.
- **Meadow grass.** The grass ground (`ground.gdshader`) mixes lush and pale grass in broad swathes, with
  patches of clover, dry straw and worn earth and a grain of blades, so open grass does not read as lawn.
  The patches come from gradient noise (`patches()`): value noise, stretched for contrast, shows its grid as
  straight-edged facets.
- **Drawn cheaply.** `ground_cover.gd` draws each cover asset as MultiMeshes, one per 12 m chunk, so a
  thousand tufts cost a few dozen draw calls and far chunks are culled. For a plant made of parts it draws only
  the leaf cards and skips the soil clump: about 180 triangles a tuft instead of 1,700. Cover casts no shadow
  and is not drawn beyond about 30 m. `ag bench` shows no measurable cost in East Woods (see the table below);
  meadow cover on Mill Road (seven kinds) adds about 75 draw calls and 0.1 ms of GPU time on average.
- Cover assets that are not imported yet are left out, so a new cover asset appears once `ag run` has
  imported it.

## Placing assets

- Assets face **+Z** (toward the viewer in the zoo). Turn each one to face where it is seen from: on the west
  side of a north-south street (x < 0) that is a 90 degree turn about y, on the east side -90.
- **Rotations in the `.tscn`** (the builder handles this; it matters only when reading a scene): Godot stores the 3 x 3 part of `Transform3D(...)` row by row.
  A turn of θ about y (as `rotation_degrees.y = θ` would give) at position (x, 0, z) is
  `Transform3D(cos θ, 0, sin θ, 0, 1, 0, -sin θ, 0, cos θ, x, 0, z)`, so +90 is
  `Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, x, 0, z)` and makes an asset face +x.
  Writing the numbers column by column turns everything the wrong way round.
- Assets stand on their base at their origin, so `y = 0` puts them on the ground.
- **On a slope** (`assetgarden/seating.py`), the builder seats every prop so none stands with feet in the air.
  It does this by asset kind, measured from the asset's contact footprint (its bottom 15 cm: a trunk, a
  bench's feet; `footprint.contact`):
  - **Pad**: benches, tables, carts, log piles, wells, troughs, pumps, sundials, fountains, stalls, and anything
    whose footprint is wider than 2.5 m that is not a tree (landmarks, huts). The ground under it is levelled to
    the height at its middle, with 0.4 m to spare, easing back over at least 1.8 m and over a wider bank where
    the pad cuts or fills more (at most 0.4 m rise per metre). It stands upright on flat ground.
  - **Tilt**: rocks, stones, fallen logs, moss and crystals lean with the ground, up to 35 degrees, then sink
    as below.
  - **Sink**: everything else (trees, shrubs, ferns, crates, animals) stays upright and is lowered until no
    part of its footprint is above the ground. It sinks at most 35% of its height, or 60% for bushes, ferns,
    grass and stumps, which are mounds of leaves.
  - **Keep**: bridges, jetties, boardwalks, boats, stepping stones and lilies, props standing in water, and
    props with `y` above 0.05 (stacked on another, or hanging in the air) keep exactly the height given.
  - **Stacks stay together**: a prop with `y` above 0.05 that rests on others comes down as far as they did.
    It rests on them when their footprints overlap and its base is between a quarter of their height and
    0.2 m above their top. Examples: crates on crates, a bale across two bales, a cairn's stones, a cauldron in
    its fire pit, an owl on a stump, a light hanging in an oak's branches. Resting on several that dropped by
    different amounts, it follows the one that dropped least, which is the one holding it up. Something in the
    air with nothing under it keeps its height.
  - A prop's own negative `y` is kept when it is already deeper than seating asks. Below -0.3 it counts as sunk
    on purpose (an arch set into a hill, a cart sunk in peat, the stag on Stag Summit): it gets no pad.
- **Crag slabs**: `crag_face_01` is a wide, low granite outcrop (8 x 5 m, 2.7 m high at scale 1) to crown a crag
  of boulders. The crag sections (22 of them, from `grey_crags` to `ridge_track`) have one in the middle of each
  tight cluster of big boulders, scale 1.0-1.6, its long side to the nearest walk, sunk 0.35 m per unit of scale
  (`y` below -0.3, so it gets no pad: sink it further where `ag world --check` finds an edge in the air on a
  slope). Keep its footprint off walks and other props, and out of chalk (`chalk_pit` has none).
  - Whatever is still more than 15 cm in the air after seating, `ag world` lists as a warning, per section with
    the worst four. The last build writes it to `godot/world/sections/.hovering.json`. After seating, about 10
    of the world's 31,000 props were more than 20 cm in the air (it was 2,400 before).
- Use the ids from `assets/*.yaml`; `ag world` stops if a section uses an asset that is unknown or not imported.
  `ag rename` updates the section files that place the renamed asset, and code that names it in quotes.
- For things placed many times, prefer the `_NN` families (`crate_01`, `shrub_01`), so variants can be swapped in.

## Dense sections and render cost

A wood of a few hundred trees is fine, because each asset is made cheaper to draw when it is imported into
Godot (`godot/import/asset_post_import.gd`). Sections and the editor don't change:

- **Shadows come from stand-ins.** Each visible mesh stops casting shadows and gets a hidden shadow-only
  copy instead. For solid meshes the copy has its texture seams welded shut, so Godot can simplify it (the
  visible image-to-3D meshes get few or no simplified versions, because of their many seams), and it is
  biased to its coarse versions. For leaf cards it is a third of the cards, each enlarged, so the crown
  throws about the same shade. Before this, shadows were about 70% of the triangles drawn in a dense wood.
- **Small props cast no shadow** (longest side under 0.6 m: stones, mushrooms) and are not drawn beyond
  30 m; props under 1.6 m are not drawn beyond 60 m. Bigger ones stay until the fog hides them.
- **Leaf cards keep their leaves at a distance.** Mipmapping averages a card's alpha, so thin needles fade
  below the cut-off far away and a fir thins to speckles against the sky. Leaf cards (meshes named
  `*_foliage`) cut at 0.3 instead of 0.5 and use alpha to coverage, so their edges stay soft with MSAA.
  Changing the import script does not re-import assets: delete `godot/.godot/imported/*.glb-*` and run
  `ag import --force`.
- The sun's shadows reach 50 m (`world.gd`); the fog hides what is further.

Godot already draws identical props in batches by itself, so there is no need to merge them by hand.

**Measure with `ag bench`.** A camera walks the section's path in Godot with vsync off, and the command reports
frame time, render CPU and GPU time, draw calls, triangles and objects (average, 95th percentile and worst).
Without a section name it benches `bench_woods`, a generated dense woods tile (about 480 props, seeded so
every run is the same). The tile is full at that density, so `--scale` below 1 thins it; above 1 it adds little. It is never added to `world.yaml`. A fast GPU flatters the
frame times, so watch the triangles and draw calls too. Numbers on an RTX 4090 at 1280x720:

| | triangles (avg / p95) | draw calls (avg) | GPU ms (avg / p95) |
|---|---|---|---|
| `bench_woods` before | 5.1 M / 14.1 M | 213 | 1.59 / 2.62 |
| `bench_woods` after | 2.7 M / 6.0 M | 256 | 1.54 / 2.24 |
| `mill_road` before | 2.3 M / 8.7 M | 143 | 0.91 / 1.82 |
| `mill_road` after | 2.1 M / 6.8 M | 146 | 0.88 / 1.68 |
| `bench_woods` with ground cover (about 950 plants) | 2.7 M / 6.0 M | 270 | 1.53 / 2.23 |
| `east_woods` with ground cover (about 1,100 plants) | 2.1 M / 4.6 M | 232 | 1.21 / 1.76 |

**The whole world: `ag bench SECTION --world`** loads every section with the hills and lakes, walks that
section's path in it, and also reports startup: how long the world took to build and when the first frame
came. On 2026-11-25, walking Brook Fields in the five-section world: the world was built in 2.0 s, the first
frame came 4.0 s after launch, GPU time averaged 0.74 ms, and video memory was 1.6 GB. Building the
sections takes about 0.4 s of that, including the 0.5 m ground grid, and the hills about 0.2 s; the rest is
loading assets.
On 2026-11-27, with eleven sections: the world was built in 2.9 s and the first frame came 5.0 s after launch.
Walking the dense new woods (`deep_woods`, `west_wood`, about 500 props each) GPU time averaged 1.85 ms (p95
2.9 ms); draw calls averaged 450 to 600 but peaked near 2,300 looking along West Wood's paths, which an
ordinary GPU will feel more than the 4090 does. Lakeside, with more world round it, went from 1.45 to 1.65 ms.
With seventeen sections: the world was built in 3.6 to 3.9 s and the first frame came about 6 s after launch.
The densest woods (`fern_gully`, about 590 props, and `foxglove_glade`) averaged 2.9 ms of GPU time (p95 3.8
to 4.0 ms), with 9 M triangles on average and up to 15 M, and draw calls peaking near 1,600; the open
`stone_circle` 1.65 ms. Video memory stayed at 1.66 GB.
With twenty-three sections: the world was built in about 4.3 s and the first frame came about 6.5 s after
launch; video memory 1.71 GB. `idol_grove` (550 props and the 60,000-triangle monument) averaged 2.4 ms of
GPU time (p95 4.0 ms), `coppice_wood` 1.6 ms, `pine_moor` 1.9 ms. The rocky top of `raven_crag` sees most
of the world: 1.6 ms on average but up to 36 M triangles, 4,000 draw calls and 7.9 ms at the summit, the
worst view so far.
With twenty-nine sections: the world was built in about 5.1 s and the first frame came about 7.4 s after
launch; video memory 1.70 GB. `tarn_hollow`, `oak_road` and `willow_carr` averaged 1.6 to 1.7 ms of GPU time.
`cloud_peak`, the highest top, now has the worst view: 1.35 ms on average but up to 38 M triangles, 3,500
draw calls and 8.4 ms at the summit. Build time grows by about 0.15 s a section.
With thirty-five sections: the world was built in about 5.9 s and the first frame came about 8.1 s after
launch; video memory 1.74 to 1.76 GB. The new sections averaged 0.75 ms (`hay_meadow`) to 1.5 ms
(`crystal_scar`, p95 2.4 ms, up to 10 M triangles) of GPU time; `fen_pond` 1.24 ms (p95 1.9 ms) with one
9.3 ms frame as the boardwalk first came into view.
With forty-one sections: the world was built in about 7.0 s and the first frame came about 9.6 s after
launch; video memory 2.05 GB. That jump (1.1 s and 290 MB for six sections, against about 0.15 s a section
before) is the eleven assets this round brought into the world for the first time (both archways, the bell
tower, the capped windmill, the robed statue, the stone bridge, the gabled well, the sundial and the mystic
props), each with its own textures, the landmarks' up to 4K: a new asset costs far more than another copy
of one already placed. `witch_hollow` (dense woods round the moon well) averaged 3.2 ms of GPU time (p95
4.0 ms, up to 16 M triangles), as heavy as `fern_gully`; the other new sections 0.8 to 1.3 ms.
Landmark textures were the biggest single maps in the world: the ancient oak's trunk, both windmills' towers and
the god monument each baked 4096 px albedo, normal and orm maps, about 170 MB of the roughly 1.15 GB of
textures the world loads (normal maps are the largest part, twice the size of the others once compressed).
Since 2026-11-27 the `landmark` category in `config.yaml` has `import_maps: { normal: 2048, orm: 2048 }`:
`ag import` sets `process/size_limit` in those maps' `.import` files, so Godot imports them at 2048 px. The
albedo, which carries most of the detail you see up close, stays 4K, and so does the baked file (QA and
texel density still measure it). The windmills keep about 72 px of normal map per metre, above the
landmark bar of 64. Close-ups at eye height, 1.5 to 2 m from each of the four, look the same side by side,
even zoomed 2x (mean pixel difference under 1/255, 1.1 to 1.8/255 on the oak). Benched on
`thorn_green --world`, 41 sections, three runs each: video memory went from
2,044 to 1,852 MB; the build from 6.97 to 7.03 s down to 6.89 to 6.98 s; the first frame from 9.44 to 9.49 s
down to 9.33 to 9.48 s. GPU time stayed at 0.87 to 0.89 ms. The memory cut is clear, the load time only
about 0.08 s (about 1%): load time is mostly the number of distinct assets, not their texture size. New
landmarks (`watermill`, `dolmen`) get the cap when they are imported. To undo it, remove `import_maps`
and run `ag import --force`.
With forty-seven sections (`thorn_green --world`, three runs, the cap in place): the world was built in 7.8
to 8.0 s and the first frame came 10.3 to 10.8 s after launch; video memory 1,927 MB, GPU time 0.89 to 0.93
ms (p95 1.42 ms). Against forty-one capped sections that is about 0.9 s more to build, 1.1 s more to the first
frame and 75 MB more memory for six sections and four new assets (`watermill`, `dolmen`, `wayside_shrine`,
`shepherds_hut`). The cap on the two new landmarks keeps the memory rise well under the 290 MB the previous
six sections cost.
With fifty-three sections (`thorn_green --world`, three runs): built in 8.3 to 8.4 s, first frame 11.0 to
11.1 s, video memory 1,972 MB (45 MB more, for one new asset, the `chapel`). GPU time rose from about 0.9 to
1.6 ms (p95 1.9 ms), triangles from about 1.4 M to 4.3 M a frame and draw calls from about 1,040 to 1,640:
the road north out of Thorn Green used to look out over empty land, and now looks up at the chapel hill
with the brook meadow and the farm either side, so the bench sees three more sections. Still a small cost.

**Textures are imported VRAM-compressed** (S3TC/BPTC on desktop; normal maps as two-channel normal maps).
Godot imports the textures it pulls out of a GLB as lossless, which is decoded on the CPU at every load and
held uncompressed on the GPU. Until 2026-11-25 every texture was imported that way, and the world took 23 s
to build and used 5.4 GB of video memory. Two things keep it compressed:
- The `texture` entry under `[importer_defaults]` in `project.godot`.
- `ag import`, which sets `compress/mode=2` in every `godot/assets/*.png.import` and imports again if
  anything changed.
Side-by-side renders show no visible difference.

Changing the import script does not re-import assets that are already imported. To apply it to all of them,
delete `godot/.godot/imported/*.glb-*` and run `ag import --force`.

## Adding a section

1. Pick a name (lowercase, underscores) and the section it joins.
2. `ag new <name> --next-to <section> --side east` (or west, north, south; `-d` for a description, `--theme`
   for its main asset group). This adds it to `world.yaml` on the grid cell on that side, and writes its YAML
   with a connector facing each of the neighbour's connectors on the shared edge (same offset, width and
   kind), so the roads meet.
3. `ag edit <name>`: lay the roads from those connectors, add connectors where it leaves on other edges,
   draw the walk path from connector to connector, then buildings and props (the scatter brush for woods).
   Save.
4. `ag world --check`, then `ag world <name>`.
5. `ag world <name> --shots` renders an overview and views along the walk path to `<data_root>/qa/world/<name>/`.
   It loads the whole world, so the neighbours, the seams between tiles and the views beyond show too.

## Sections

| name | grid | what it is | connectors |
|---|---|---|---|
| `market_lane` | 0, 0 | village street, fountain square on the west side, market stalls and a tavern on the east; the south end turns to a dirt road into the countryside | north (road, 6 m, to north_common), south (road, 6 m), east (path, 2 m, to hazel_dell), west (path, 2 m, to stone_circle) |
| `mill_road` | 0, -1 | the dirt road from Market Lane bends east through farmland: farmhouse and barn with their yard behind a dry-stone wall and a hedge (each with a field gate), a windmill, a fire pit with stump seats, a hay field with a scarecrow, an ancient oak; a footpath branches south at a signpost | north (road, 6 m, to market_lane), east (road, 6 m, to east_woods), south (path, 2 m, to lakeside), west (path, 2 m, to west_wood) |
| `east_woods` | 1, -1 | mixed woods (oak, birch, fir, a few dead snags) with bushes, ferns, rocks and fallen logs; the dirt road from Mill Road carries straight on through as a rutted track, the same 6 m width; a small clearing north of the track with a log and a boulder | west (road, 6 m, to mill_road), east (road, 6 m, to deep_woods), north (path, 2 m, to hazel_dell), south (path, 2 m, to foxglove_glade) |
| `lakeside` | 0, -2 | the mill pond: the footpath from Mill Road winds down the east bank past a bench and a picnic table; a short path leads to a wooden jetty with a rowing boat moored alongside; reeds in clumps along the shore, water lilies on the pond, birches and oaks on the bank, a post-and-rail paddock fence with a gate east of the path; the brook from Brook Fields runs into the pond in the south-west | north (path, 2 m, to mill_road), south (path, 2 m, to brook_fields), east (path, 2 m, to foxglove_glade) |
| `brook_fields` | 0, -3 | farmland south of the pond: the footpath crosses a brook at a ford with stepping stones; the brook rises at a spring among boulders in the south-east and runs north-west into the mill pond; a sheep pasture behind a dry-stone wall, a cow field behind a post-and-rail fence and a hedge (each with a gate), with a trough; a hay meadow with bales | north (path, 2 m, to lakeside), south (path, 2 m, to south_tor) |
| `north_common` | 0, 1 | the road leaves the village north across an open common; a footpath crosses it east to west at a signpost; an ancient oak with a bench, a pump, a copse in the north-east, sheep in a walled field with a gate and trough, a hedge in the north-west | south (road, 6 m, to market_lane), north (road, 6 m, to north_heath), west (path, 2 m, to old_quarry), east (path, 2 m, to sheepfold) |
| `hazel_dell` | 1, 0 | a wooded dell east of the village, climbing towards the crag: a path from Market Lane meets one from East Woods at a signpost, with a bench, a fallen log and an ancient oak, then climbs on east | west (path, 2 m, to market_lane), south (path, 2 m, to east_woods), east (path, 2 m, to crag_knoll), north (path, 2 m, to sheepfold) |
| `crag_knoll` | 2, 0 | a rocky knoll about 24 m up: a stony path climbs from the dell past outcrops of great boulders to a summit cairn, a runestone and a bench looking west over the village, then down to the deep woods; wind-bent firs and dead trees, gorse and bracken | west (path, 2 m, to hazel_dell), south (path, 2 m, to deep_woods) |
| `deep_woods` | 2, -1 | dense forest, mostly fir, on the hill east of East Woods: the track runs on east, and a footpath from the crag crosses it at a signpost, with log piles beside the track | west (road, 6 m, to east_woods), east (road, 6 m, to ridge_track), north (path, 2 m, to crag_knoll), south (path, 2 m, to fern_gully) |
| `west_wood` | -1, -1 | dense woods of birch and oak west of the mill: a footpath from Mill Road winds north, and another branches off west by a fallen log | east (path, 2 m, to mill_road), north (path, 2 m, to stone_circle), west (path, 2 m, to coppice_wood) |
| `south_tor` | 0, -4 | moorland south of Brook Fields: a stony path climbs through a gap in a dry-stone wall past heather, bracken and sheep to a bench below a tor of great stacked rocks, and on south | north (path, 2 m, to brook_fields), south (path, 2 m, to pine_moor) |
| `stone_circle` | -1, 0 | a flowery meadow west of the village with a ring of standing stones, an ancient oak, a bench and a hedge; paths from Market Lane, West Wood and the quarry meet among them | east (path, 2 m, to market_lane), south (path, 2 m, to west_wood), north (path, 2 m, to old_quarry) |
| `old_quarry` | -1, 1 | a disused quarry on a hill, about 7 m up: great boulders and loose stone round its floor, ferns, birches and a few dead trees; the path comes down from North Common to the stone circle | east (path, 2 m, to north_common), south (path, 2 m, to stone_circle) |
| `sheepfold` | 1, 1 | rough upland pasture with a round stone sheepfold, a dry-stone wall, scrub, boulders and sheep; a path from North Common forks at a signpost, down to Hazel Dell and on east | west (path, 2 m, to north_common), south (path, 2 m, to hazel_dell), east (path, 2 m, to raven_crag) |
| `foxglove_glade` | 1, -2 | open birch wood with sunny glades of foxgloves, a picnic table and a fallen log; paths from Lakeside, East Woods and the gully meet in it | west (path, 2 m, to lakeside), north (path, 2 m, to east_woods), east (path, 2 m, to fern_gully) |
| `fern_gully` | 2, -2 | a deep wooded gully below the deep woods, thick with ferns, moss, mushrooms and mossy boulders; a path comes down from the track and turns west to the glade, and another runs on east | north (path, 2 m, to deep_woods), west (path, 2 m, to foxglove_glade), east (path, 2 m, to idol_grove) |
| `ridge_track` | 3, -1 | the forest thins to open upland about 18 m up: the track climbs on east past great outcrops, a log pile and a bench, towards the mountain, and a path drops south | west (road, 6 m, to deep_woods), east (road, 6 m, to mountain_foot), south (path, 2 m, to idol_grove) |
| `idol_grove` | 3, -2 | deep, dark woods, mostly fir with dead snags: four paths meet at a small clearing where `god_monument`, a 7 m stone god on a throne, glares west over two standing stones and an old fire ring | north (path, 2 m, to ridge_track), west (path, 2 m, to fern_gully), south (path, 2 m, to wren_green), east (path, 2 m, to bee_meadow) |
| `north_heath` | 0, 2 | the road runs on north from North Common across open heath (heather, gorse, bracken, birches, a pine clump, low outcrops); a footpath crosses it at a signpost, with a bench; sheep behind an old wall | south (road, 6 m, to north_common), north (road, 6 m, to oak_road), west (path, 2 m, to shepherds_common), east (path, 2 m, to bracken_hill) |
| `raven_crag` | 2, 1 | a craggy path climbs from the sheepfold among great outcrops to a rocky top about 18 m up, with a cairn and a bench, then on east; a path branches north from the climb and winds down the gentler west side of the hill to the tarn | west (path, 2 m, to sheepfold), north (path, 2 m, to tarn_hollow), east (path, 2 m, to cloud_peak) |
| `mountain_foot` | 4, -1 | the ridge track ends at a stone shepherd's hut with a log pile, a trough and sheep; a craggy path climbs over the shoulder of the hill past a cairn and on east, and another goes north | west (road, 6 m, to ridge_track), east (path, 2 m, to kingshouse), north (path, 2 m, to corrie_lake) |
| `coppice_wood` | -2, -1 | hazel coppice under oaks west of West Wood: a charcoal burners' clearing with a fire pit, stump seats, log piles and a wheelbarrow where the path forks west and south | east (path, 2 m, to west_wood), west (path, 2 m, to willow_carr), south (path, 2 m, to witch_hollow) |
| `pine_moor` | 0, -5 | the moor falls south from the tor (heather, bracken, outcrops, a bench) into a dense pine wood; a path branches west along the wood's edge | north (path, 2 m, to south_tor), south (path, 2 m, to beck_glen), west (path, 2 m, to moot_hill) |
| `bracken_hill` | 1, 2 | open hillside of bracken and birch, about 9 m up, east of the heath: the path climbs over its shoulder past a cairn, a signpost and a bench looking down on the tarn; a path forks north; outcrops and sheep | west (path, 2 m, to north_heath), east (path, 2 m, to tarn_hollow), north (path, 2 m, to gorse_bank) |
| `tarn_hollow` | 2, 2 | a tarn (`terrain.lakes` `tarn`) about 34 m across in a hollow under Raven Crag, with reeds, lilies and a marshy shore: the path comes down from the crag and runs along the east shore past a bench and a rowing boat pulled up on the bank, a branch goes round the south to Bracken Hill; birches, firs and outcrops | south (path, 2 m, to raven_crag), north (path, 2 m, to curlew_moor), west (path, 2 m, to bracken_hill) |
| `cloud_peak` | 3, 1 | the highest top, about 28 m up: a craggy path zigzags up from Raven Crag among great outcrops to a tall summit cairn, a runestone and a bench, then down east; a path drops north | west (path, 2 m, to raven_crag), east (path, 2 m, to high_saddle), north (path, 2 m, to crystal_scar) |
| `oak_road` | 0, 3 | the road runs on north from the heath into old oak forest, with two ancient oaks and log piles; a footpath crosses it at a signpost, with a bench | south (road, 6 m, to north_heath), north (road, 6 m, to thorn_green), west (path, 2 m, to woodcutters_clearing), east (path, 2 m, to gorse_bank) |
| `willow_carr` | -3, -1 | low wet woodland west of the coppice (birches and oaks standing in for willow and alder): a brook (`carr_brook`) winds south through it, and the path crosses it on stepping stones, with a fallen log by the ford; a path forks north | east (path, 2 m, to coppice_wood), west (path, 2 m, to hay_meadow), north (path, 2 m, to duck_mere) |
| `beck_glen` | 0, -6 | a wooded glen below the pine moor: a beck (`glen_beck`) runs down it among boulders, the path fords it on stepping stones and forks south and west; outcrops on the slopes and a bench | north (path, 2 m, to pine_moor), south (path, 2 m, to fen_pond), west (path, 2 m, to hill_fort) |
| `fen_pond` | 0, -7 | a small pond (`terrain.lakes` `fen_pond`, about 16 m across) in a shallow bowl below the glen, ringed with reedy shallows and marsh: the beck (`fen_beck`, on from `glen_beck`) runs into it from the north and `mill_beck` from the west, and a raised boardwalk (`boardwalk_01`) carries the path over the swamp along the east side; dead trees stand in the shallows, logs lie half sunk, birches crowd the marsh; a bench at the south end looks over the water, and a path goes round the west | north (path, 2 m, to beck_glen), south (path, 2 m, to plough_inn), west (path, 2 m, to mill_leat) |
| `gorse_bank` | 1, 3 | a bank of gorse and heather north of Bracken Hill: paths from the hill, the oak road and the east meet at a spring with a stone well-head, a trough, a signpost and a bench, and one goes on north; sheep, birches, outcrops | south (path, 2 m, to bracken_hill), west (path, 2 m, to oak_road), east (path, 2 m, to curlew_moor), north (path, 2 m, to abbey_ruins) |
| `curlew_moor` | 2, 3 | high open moor about 10 m up north of the tarn: heather (70 shrubs), gorse (20 bushes), bracken (40), boulders (31) and outcrops, loose stones; the path crosses it past an old waymark (`obelisk`) at the fork, a peat stack (`peat_stack`) and two log piles by the west way, a cairn (`cairn_01`) by the way north, a few birches and dead trees and a lone pine (a fir) | south (path, 2 m, to tarn_hollow), north (path, 2 m, to dolmen_moor), west (path, 2 m, to gorse_bank) |
| `crystal_scar` | 3, 2 | a rocky scar north of Cloud Peak: crystals break out of great outcrops, glowing mushrooms grow in the clefts, a runestone stands by the path as it picks its way up and over; a branch goes east | south (path, 2 m, to cloud_peak), north (path, 2 m, to fairy_ring), east (path, 2 m, to scree_beck) |
| `bee_meadow` | 4, -2 | an upland flower meadow about 18 m up east of the idol's wood: a row of skep hives, a picnic table, a wheelbarrow, an ancient oak and a bench among poppies, daisies, clover and foxgloves, with woods round the edge | west (path, 2 m, to idol_grove), east (path, 2 m, to windy_knoll), south (path, 2 m, to mill_hill) |
| `hay_meadow` | -4, -1 | hedged hay meadows west of the willow carr: hay bales and a scarecrow in the south field (a field gate in its hedge), cows in the north field, a hand cart, a pump and trough by the path; a path forks north | east (path, 2 m, to willow_carr), west (path, 2 m, to bridge_brook), north (path, 2 m, to forge_lane) |
| `thorn_green` | 0, 4 | a hamlet where the road runs north out of the oak forest: stone, plaster and timber cottages and an inn (`sign_tavern` reaching over the road edge, barrels at its door) either side of the road, lantern posts (`lamp_lantern`, four), a hand cart; on the green east of the road a pavilion bell tower, a gabled well, a sundial, a market stall, benches and an oak | south (road, 6 m, to oak_road), north (road, 6 m, to chapel_hill), east (path, 2 m, to abbey_ruins), west (path, 2 m, to shrine_crossroads) |
| `abbey_ruins` | 1, 4 | the roofless ruins of an abbey in a grassy hollow: two arcades of pillared arches stand in the nave between broken dry-stone walls, a lone arch for the west door, a robed saint on a plinth at the east end, fallen masonry, grave markers in the grass, an old yew and an ancient oak | south (path, 2 m, to gorse_bank), north (path, 2 m, to orchard_farm), west (path, 2 m, to thorn_green) |
| `witch_hollow` | -2, -2 | a dark hollow in fir and oak woods south of the coppice (the mill pond's edge reaches its east side): a moon well inside a fairy ring of glowing mushrooms, spirit lanterns, a cauldron by a fire with a log seat, an orb on a pedestal, glowing flowers; a path branches west | north (path, 2 m, to coppice_wood), south (path, 2 m, to tower_mill), west (path, 2 m, to wisewife_croft) |
| `bridge_brook` | -5, -1 | a brook (`bridge_beck`) rises at a spring among boulders under the hills and runs north through birch and oak; the path from the hay meadows crosses it on a plank footbridge with log rails (`footbridge_plank`), with a bench by it; flower meadow either side; a path branches north | east (path, 2 m, to hay_meadow), west (path, 2 m, to badger_wood), north (path, 2 m, to clock_cross) |
| `windy_knoll` | 5, -2 | a bare, windy knoll about 20 m up under the mountain: a capped windmill on the slope above the path with a hand cart, barrels, a crate and hay by it, sheep, outcrops and a bench | west (path, 2 m, to bee_meadow), east (path, 2 m, to hermits_rock) |
| `hill_fort` | -1, -6 | an old hill fort on the hill west of the glen, about 15 m up: the path climbs through gaps in a ring of tumbled dry-stone walls (11.5 m across the middle, a gap wherever a path passes) to a beacon hearth, a runestone, a cairn and a bench; heather and bracken outside | east (path, 2 m, to beck_glen), west (path, 2 m, to long_barrow), south (path, 2 m, to mill_leat) |
| `shepherds_common` | -1, 2 | a rough common west of the heath, about 6 m up: gorse, bramble and birches among two outcrops; a shepherd's wheeled hut (`shepherds_hut`) with a ladder and a trough beside a fenced fold of sheep, a signpost where a path forks west, a bench; the path goes on north into the woods | east (path, 2 m, to north_heath), north (path, 2 m, to woodcutters_clearing), west (path, 2 m, to hollow_lane) |
| `woodcutters_clearing` | -1, 3 | a clearing in thick oak and fir woods: a woodcutter's timber cottage (a `Building`, with a chimney), log piles, a chopping stump, a hand cart, a wheelbarrow and a barrel; the path runs through north to south and a branch goes east to the oak road | south (path, 2 m, to shepherds_common), north (path, 2 m, to shrine_crossroads), east (path, 2 m, to oak_road) |
| `shrine_crossroads` | -1, 4 | two field paths cross between four hedged pastures at an old wayside shrine (`wayside_shrine`), with an oak and a bench; cows in the north-west field, hay bales in the south-east, poppies in the north-east, field gates in two hedges (never across a path); hedgerow oaks | south (path, 2 m, to woodcutters_clearing), east (path, 2 m, to thorn_green), north (path, 2 m, to brook_meadow), west (path, 2 m, to moonwell_dell) |
| `mill_leat` | -1, -7 | a beck (`mill_beck`) rises at a spring among boulders under the hill fort and runs east into Fen Pond past an old watermill (`watermill`, turned 90 so its wheel stands over the water), with barrels, a crate and a cart by it; the path from the fort fords the beck on stepping stones below the mill, passes a bench looking back at it and goes east to the fen; a path goes west; birches and bushes along the water, meadow flowers | north (path, 2 m, to hill_fort), east (path, 2 m, to fen_pond), west (path, 2 m, to fox_covert) |
| `dolmen_moor` | 2, 4 | high heather moor about 9 m up north of Curlew Moor: an ancient dolmen (`dolmen`, scale 1.3) stands in a ring of nine small stones west of the path, with a bench looking at it; a cairn, four outcrops, boulders, dead trees; a branch goes east | south (path, 2 m, to curlew_moor), north (path, 2 m, to manor_garden), east (path, 2 m, to tinkers_common) |
| `duck_mere` | -3, 0 | a small shallow mere (`terrain.lakes` `duck_mere`) in a hollow north of the willow carr, with reeds and grass tufts in the wet ground, dead trees in the shallows and birches on the rise: a jetty (`jetty_01`) on the west shore with a rowing boat moored at its end, a bench; the path goes round the west shore and a branch along the north; woods in the south-east | south (path, 2 m, to willow_carr), north (path, 2 m, to windmill_rise), east (path, 2 m, to fair_green) |
| `corrie_lake` | 4, 0 | a lake (`terrain.lakes` `corrie_lake`, about 28 x 24 m) in a bowl under the mountain, scree, outcrops and firs on its slopes: the path from the mountain foot runs along the rim, down past a bench by the west shore and climbs to a stone bothy (a `Building`, with a chimney, log pile and barrel) before switching back up to the saddle | south (path, 2 m, to mountain_foot), north (path, 2 m, to high_saddle) |
| `high_saddle` | 4, 1 | the windswept saddle between Cloud Peak and the mountain, about 20 m up: the path zigzags up from the corrie (never steeper than about 17 degrees) to an old waymark stone (`obelisk`) and a cairn where paths go west to the peak and east, and zigzags down to the beck; a walled sheepfold with sheep, outcrops, wind-bent firs | south (path, 2 m, to corrie_lake), north (path, 2 m, to scree_beck), west (path, 2 m, to cloud_peak), east (path, 2 m, to shieling) |
| `scree_beck` | 4, 2 | a beck (`scree_beck`) rises at a spring under the saddle and runs north-east down a valley of scree and firs below Crystal Scar: the path comes down in zigzags, fords the beck on stepping stones and climbs west to the scar; a branch goes north along the valley; boulders along the water, a fallen log, a few stray crystals | south (path, 2 m, to high_saddle), west (path, 2 m, to crystal_scar), north (path, 2 m, to reed_lough) |
| `brook_meadow` | -1, 5 | low damp meadow north of the shrine: a brook (`meadow_brook`) runs west from a spring under an old stone bridge (`bridge_stone`, seated by its lower bank, see Streams) with reeds along it; cows, a picnic table, birches by the water and oaks in the meadow; paths go east to the chapel, west, and north over the bridge | south (path, 2 m, to shrine_crossroads), east (path, 2 m, to chapel_hill), north (path, 2 m, to lion_gate), west (path, 2 m, to old_mill) |
| `chapel_hill` | 0, 5 | the road from Thorn Green climbs a round hill (about 11 m) to a stone chapel (`chapel`: bell-cote, porch, slate roof; door to the south, nave east-west) in a walled churchyard with yews and old grave slabs in the grass; a gap in the wall where the path goes up to the porch; a lantern post and a bench at the fork where footpaths go west and east; an ancient oak and sheep on the slopes | south (road, 6 m, to thorn_green), west (path, 2 m, to brook_meadow), east (path, 2 m, to orchard_farm) |
| `orchard_farm` | 1, 5 | a farm on low ground north of the abbey: a plaster farmhouse and a timber barn (both `Building`s) round a yard (hand cart, churns, pump and trough, barrels, crates, hay, pumpkins, a wheelbarrow), an orchard of small trees with three skep hives, cows in a fenced paddock and a scarecrow in the field; the path comes up from the abbey and goes west to the chapel | west (path, 2 m, to chapel_hill), south (path, 2 m, to abbey_ruins) |
| `fairy_ring` | 3, 3 | a slope of heather and birches below Crystal Scar: a ring of fifteen glowing mushrooms round an old thorn (`tree_dead_01`), with lantern motes hanging over it and glowing flowers near by; spirit lanterns along the path, a bench facing the ring, a runestone at the fork where a path goes east down to the lough | south (path, 2 m, to crystal_scar), north (path, 2 m, to tinkers_common), east (path, 2 m, to reed_lough) |
| `reed_lough` | 4, 3 | a reedy lough (`terrain.lakes` `reed_lough`) in a hollow where `scree_beck` ends and `alder_brook` runs in from the north: the path runs up the east shore past a stone fisherman's hut (a `Building`, with a chimney, log pile, barrel, crates, a cart and a boat pulled up), a jetty (`jetty_01`) with a rowing boat moored alongside; a path goes round the north shore over a walled footbridge (`bridge_stone_walled`, seated by its lower bank, see Streams) to a bench; dead trees in the shallows, birches round the rim | south (path, 2 m, to scree_beck), north (path, 2 m, to alder_wood), west (path, 2 m, to fairy_ring) |
| `tinkers_common` | 3, 4 | an open common of gorse, bramble and birch where four paths cross at a signpost and a bench: tinkers camp south-east of the crossing with two wheeled huts (`shepherds_hut`), a fire with a cauldron, log seats, an anvil, a chest of wares, crates, barrels, a hand cart and a lantern; sheep, outcrops and an ancient oak | west (path, 2 m, to dolmen_moor), south (path, 2 m, to fairy_ring), east (path, 2 m, to alder_wood), north (path, 2 m, to folly_park) |
| `alder_wood` | 4, 4 | low wet woodland (birches standing in for alders, oaks, a few firs and snags): a brook (`alder_brook`) rises at a spring among mossy boulders and runs south under a fallen log to the lough; the path winds through from the lough to the north, and a branch goes west to the common | south (path, 2 m, to reed_lough), west (path, 2 m, to tinkers_common), north (path, 2 m, to keepers_wood) |
| `manor_garden` | 2, 5 | an old stone manor (a `Building`, 15 m wide, slate roof, chimney) with lions either side of its door and planters, urns and lanterns along a cobbled terrace; a formal garden below it: a fountain on the walk, ornate benches facing it, a robed statue, a sundial, a birdbath, clipped yews in pairs, a great oak, a hedge on the west and iron railings (`fence_iron_01`) along the foot with a gap where the walk leaves; a walled kitchen garden with a gate east of the drive (pumpkins, skeps, a gnome); the drive leaves north | north (road, 4 m, to yew_maze), south (path, 2 m, to dolmen_moor), east (path, 2 m, to folly_park) |
| `folly_park` | 3, 5 | parkland east of the manor: an avenue of oaks from the manor's garden, a folly tower (`bell_tower`, scale 1.3) on the rise with a bench looking up at it, a sham ruin (`archway_pillared` between two broken walls, fallen masonry), three ancient oaks standing alone, clumps of trees round the edge and sheep | west (path, 2 m, to manor_garden), south (path, 2 m, to tinkers_common), east (path, 2 m, to keepers_wood) |
| `fair_green` | -2, 0 | a fair on a level green east of Duck Mere: five market stalls (`stall_market`, `stall_market_awning`) in a ring round a roasting hearth (`fire_pit_hearth`), scales (`scale_balance`) on stacked crates, hay bales to sit on, wine racks (`rack_wine`, `rack_wine_split`), barrels, urns, crates, a chest and pumpkins; a walk loops round the stalls; post-and-rail pens of sheep and cows with troughs, lanterns, benches, a picnic table, oaks round the green | west (path, 2 m, to duck_mere), north (path, 2 m, to ladys_well) |
| `ladys_well` | -2, 1 | a holy well in a quiet dell: a gabled well-head (`well_stone_gabled`) in a clearing east of the path with the Lady (`statue_robed`, scale 0.9) standing behind it, urns, a planter and spirit lanterns as offerings, wild flowers and moss, benches either side; dark yews (`tree_fir_02`) close round it, oaks and birches in the dell, an ancient oak by the path | south (path, 2 m, to fair_green), west (path, 2 m, to windmill_rise), north (path, 2 m, to hollow_lane) |
| `hollow_lane` | -2, 2 | an old cart lane (3 m, rutted) between hedgebanks 2.9 m either side of it, with hedgerow oaks just outside; the west bank has a field gate into a sheep field, the east bank opens where a path turns east to the shepherds' common past a cart, with hay bales in the field beyond; ferns, foxgloves and cow parsley | south (path, 2 m, to ladys_well), east (path, 2 m, to shepherds_common), north (path, 2 m, to vine_terrace) |
| `windmill_rise` | -3, 1 | a post windmill (`windmill`, scale 1.4) on a gentle rise north of Duck Mere, its yard with stacked hay, crates, a barrel, a cart, a wheelbarrow and old millstones; a bench looks up at it and a signpost stands at the fork; a hedged hay field with a gate, bales and a scarecrow; sheep, gorse and a few trees | south (path, 2 m, to duck_mere), east (path, 2 m, to ladys_well), west (path, 2 m, to beech_hanger) |
| `forge_lane` | -4, 0 | a rutted lane north from the hay meadows past a stone smithy (a `Building`, chimney) with a cobbled yard: anvil, hearth, horse trough, barrels, crates, a cart; the smith's plaster cottage beyond with a pump, a bench and pumpkins; a walled pound (gate on the lane side) holding cows and sheep with a trough and hay; an ancient oak and hedgerow trees | south (path, 2 m, to hay_meadow), north (path, 2 m, to beech_hanger) |
| `beech_hanger` | -4, 1 | a wood hanging on the hillside under the western hills (tall oaks standing in for beech, a few birches, firs and snags, the floor mostly bare: ferns, moss, mushrooms, fallen logs, stumps, boulders up the slope); a sawyers' clearing below the upper path with log piles, stump blocks, a ladder, a cart, a wheelbarrow and a fire pit | south (path, 2 m, to forge_lane), east (path, 2 m, to windmill_rise), west (path, 2 m, to bell_knoll) |
| `vine_terrace` | -2, 3 | a vineyard on a slope rising west from about 5 to 9 m above the hollow lane: two blocks of vine rows on rail trellises (fence `boundaries`, every 4 m across the slope), the path climbing between them; a stone press house (a `Building`) with a cobbled yard of wine racks (`rack_wine`, `rack_wine_split`), barrels, crates, a cart and a wheelbarrow; an ancient oak and hedgerow trees round the edge, wild flowers along the path | south (path, 2 m, to hollow_lane), north (path, 2 m, to moonwell_dell) |
| `moonwell_dell` | -2, 4 | a wooded dell about 2 m up, opening north to the mill: a moon well (`well_moon`) in a cobbled ring west of the junction with a carved obelisk (`obelisk`) behind it, two orbs on pedestals (`pedestal_orb`), hovering lantern motes, a bench, crystal outcrops (`crystals_01`, `rock_crystal_01`), glowing mushrooms and flowers; dark firs close round it, birches, oaks and snags beyond, ferns, moss, fallen logs and boulders on the woods floor | south (path, 2 m, to vine_terrace), east (path, 2 m, to shrine_crossroads), north (path, 2 m, to old_mill) |
| `old_mill` | -2, 5 | the meadow brook (continuing Brook Meadow's, 1.8 m) drops into the tile at its north-east corner, cutting a short gorge, and runs south-west and out west into the valley beyond; a timber watermill (`watermill`) on its north bank with the wheel to the water, its cobbled yard with millstones, barrels, crates, a cart, a wheelbarrow and a balance (`scale_balance`); a stone footbridge (`bridge_stone`) where the path crosses; birches along the brook, cows on the meadow, a bench; the path climbs north to Monument Hill | south (path, 2 m, to moonwell_dell), east (path, 2 m, to brook_meadow), north (path, 2 m, to monument_hill) |
| `monument_hill` | -2, 6 | a bare grassy hill rising west to the western hills (12 m in the middle, 17 m at the west edge): a great carved monument (`god_monument`) in a cobbled ring on its shoulder with urns and two ornate benches looking out east and south; a shepherd's hut, sheep, gorse, a few wind-bent trees and stones | south (path, 2 m, to old_mill), east (path, 2 m, to lion_gate) |
| `lion_gate` | -1, 6 | the broken park wall of a vanished estate across the tile (four stretches of `wall_stone_01` with gaps), two stone lions (`statue_lion`, scale 1.6) guarding the gap where the drive (2.4 m) comes up from Brook Meadow; inside, the last great oaks of the avenue, a dry tiered fountain (`fountain_tiered`) in a cobbled ring with a robed statue and a bench, a lone pillared arch (`archway_pillared`) standing in the grass, tumbled urns; brambles along the wall, rough meadow outside | south (path, 2 m, to brook_meadow), west (path, 2 m, to monument_hill), east (path, 2 m, to primrose_row) |
| `primrose_row` | 0, 6 | a rutted lane (2.8 m) along the hill north of Chapel Hill past three cottages facing it (plaster, timber and stone `Building`s), each with a hedged front garden, a field gate and a cobbled path to the door: gnomes (`gnome`), birdbaths (`birdbath`), a sundial, beehives, planters, benches, mailboxes (`mailbox`) at the gates; over the lane a green falling north with a pump, an ancient oak with a bench under it and young trees; kitchen gardens behind | west (path, 2 m, to lion_gate), east (path, 2 m, to drovers_inn) |
| `drovers_inn` | 1, 6 | a coaching inn where the rutted lane (2.8 m) from Primrose Row meets a drove road (2.4 m) running north onto the down: a big timbered inn (`Building`, 7.5 m walls) facing a cobbled yard with picnic tables and a cafe table, a hanging inn sign (`sign_tavern`), street lamps (`lamp_street`) and a pump; barrels and stacked crates at its end; a stone stable with a trough, milk churn, hay, a hand cart and barrow; a fenced paddock (`fence` boundary with a gate) with drovers' cattle; a fingerpost at the junction, hedgerow oaks and wild flowers up the drove | west (path, 2 m, to primrose_row), east (path, 2 m, to yew_maze), north (path, 2 m, to barrow_down) |
| `yew_maze` | 2, 6 | a hedge maze on the lawns north of the manor: three square rings of hedge (`hedge` boundaries) with their openings on alternate sides and two blind ends, round a little garden room where a robed statue (`statue_robed`) stands between two ornate benches and urns; stone lions and lanterns at the maze's cobbled gate; the avenue (4 m) up from the manor's drive with clipped yews in pairs; on the east lawn a tiered fountain (`fountain_tiered`) ringed by benches, a sundial and a statue on a plinth; yews (small firs) and oaks round the edges | south (road, 4 m, to manor_garden), west (path, 2 m, to drovers_inn), north (path, 2 m, to kitchen_garden), east (path, 2 m, to lily_mere) |
| `lily_mere` | 3, 6 | a shallow mere (`terrain.lakes` `lily_mere`) in a hollow under Beacon Hill, thick with water lilies (`water_lily_01`) and ringed with reeds: a raised boardwalk (`boardwalk_01`) carries the path over the marshy west end; a timbered boathouse on the north shore with a jetty out into the water, a boat moored alongside and another drawn up on the bank; a bench on the north bank looking over the water; birches round the shore, oaks and firs up the steep east side | west (path, 2 m, to yew_maze), north (path, 2 m, to castle_motte), east (path, 2 m, to beacon_hill) |
| `beacon_hill` | 4, 6 | a bare round hilltop (13 m): an iron fire basket (`fire_pit_hearth`) on a cairn of stones at the crown with a woodpile beside it, a carved trig stone (`runestone`) by the path, a bench looking west; a shepherd's hut below the crest with a trough and hurdles; sheep, gorse, wind-bent thorns and dead trees, stones breaking the turf | west (path, 2 m, to lily_mere), south (path, 2 m, to keepers_wood), east (path, 2 m, to black_tarn) |
| `keepers_wood` | 4, 5 | woods on the slope between the beacon and the alder wood, where three rides (2.2 m) cross: a gamekeeper's stone cottage in a clearing with woodpiles, a chopping block, a bench and lantern by the door, a barrow and a butt; a fenced kennel yard beside it and a pheasant pen (`fence` boundaries with gates) south of the east ride with feed crates, straw and a trough; oaks, birches and firs, ferns, moss, foxgloves, fallen logs and stumps | north (path, 2 m, to beacon_hill), south (path, 2 m, to alder_wood), west (path, 2 m, to folly_park), east (path, 2 m, to gloam_wood) |
| `barrow_down` | 1, 7 | open down rising to a crest (10.5 m) with a long barrow along it: a kerb of great stones in a long oval round a mound of scattered stones and wild flowers, the dolmen (`dolmen`) as its door at the east end and an avenue of four standing stones (`runestone`) leading to it; motes of light (`lantern_mote`) by the door, glowing flowers and toadstools in the grass; a wayside shrine (`wayside_shrine`) where the north path drops off the down; sheep, an ancient thorn, hawthorn bushes and meadow flowers | south (path, 2 m, to drovers_inn), east (path, 2 m, to kitchen_garden), north (path, 2 m, to raven_tor) |
| `kitchen_garden` | 2, 7 | the manor's old walled kitchen garden in a hollow: a square dry-stone wall (`wall` boundaries, 26 m across) open where the walks come through, with a field gate in the north wall at the end of a cobbled cross walk; inside, a pumpkin bed with a scarecrow, rows of herbs (`flowers_parsley_01`, clover), planters and a sundial, fruit trees along the north wall, hives (`beehive_skep`), and the gardener's stone bothy with a barrow, butt, trough, bench and gnome; hay in the field outside, hedgerow trees round the rim | south (path, 2 m, to yew_maze), west (path, 2 m, to barrow_down), east (path, 2 m, to castle_motte) |
| `castle_motte` | 3, 7 | the ruin of a castle on its mound (11 m): a broken ring of curtain wall (`wall` boundaries, 20 m across) breached where the paths come in and fallen to the north-east, the gateway arch (`archway`) still standing in the north wall, the stump of the keep (`bell_tower`) mossy in the bailey, a well (`well_stone`), tumbled wall blocks and rubble below the breaches, a bench looking south; a dead tree in the bailey, oaks, birches, bushes and ferns on the slopes | west (path, 2 m, to kitchen_garden), south (path, 2 m, to lily_mere), east (path, 2 m, to crone_oak) |
| `crone_oak` | 4, 7 | a dark rise east of the castle (`mystic, woods`): a vast hollow oak (`tree_oak_ancient`, scale 1.7) with a cauldron (`cauldron`) on a fire beneath it and a woodpile, a chest half hidden in its roots (`chest_treasure`), a ring of glowing toadstools round them and motes of light drifting in its branches; an offering stone (`runestone`), a wayside shrine with a spirit lantern by the path; dead trees, dark firs, thorn thickets | west (path, 2 m, to castle_motte), east (path, 2 m, to wolfs_gill), north (path, 2 m, to wildwood) |
| `wolfs_gill` | 5, 7 | a dark fir wood on high ground (`mystic, woods`) where a beck (`gill_beck`) rises among mossy boulders veined with crystals (`rock_crystal_01`, `crystals_01`) and runs south in its cut towards the tarn, a fallen fir across it; dead snags, rocks, stumps and fallen logs, glowing toadstools in the moss | west (path, 2 m, to crone_oak), east (path, 2 m, to hollow_hill), south (path, 2 m, to black_tarn), north (path, 2 m, to grey_crags) |
| `hollow_hill` | 6, 7 | a green knoll under the crags (`mystic, countryside`): a ring of nine standing stones (`runestone`) round its crown, and in the middle a door into the hill, an arch (`archway`) sunk to its shoulders in the turf with lights in its mouth; glowing flowers close round it, a fairy ring of glowing toadstools further out, a small orb on its pedestal and a crooked thorn; birches, thorn bushes and rocks where the ground rises east | west (path, 2 m, to wolfs_gill), south (path, 2 m, to wisp_mire), north (path, 2 m, to blackfir_wood) |
| `black_tarn` | 5, 6 | a deep tarn (`terrain.lakes` `black_tarn`, 1.5 m deep so it shows dark) in the hollow between the beacon and the bog (`mystic, woods`): crystals growing among the shore stones, an obelisk (`obelisk`) on the west point, dead trees standing in the shallows, a boat sunk to its gunwales, motes of light over the water; the gill beck comes in from the north under a stone bridge and the mire beck from the east; dark firs and dead pines round the hollow | west (path, 2 m, to beacon_hill), north (path, 2 m, to wolfs_gill), east (path, 2 m, to wisp_mire), south (path, 2 m, to gloam_wood) |
| `wisp_mire` | 6, 6 | a bog on the slope under the crags (`mystic, woods`), the mire beck (`mire_beck`) winding through it down to the tarn with reeds along it: a boardwalk (`boardwalk_01`) over the wettest stretch of the path and a stone bridge over the beck, will-o'-wisps (`lantern_mote`) hanging over the bog, dead trees standing in it, a hand cart sunk in the peat, a glowing crystal, moss and dark stones; boulders where it rises to the crags | north (path, 2 m, to hollow_hill), west (path, 2 m, to black_tarn), south (path, 2 m, to elder_grove) |
| `gloam_wood` | 5, 5 | a dark wood of crowding firs (`mystic, woods`) where spirit lanterns (`lantern_spirit`) line the paths: two rings of glowing toadstools in the moss, a robed statue (`statue_robed`) forgotten in a clearing with glowing flowers and a mote round its head, a wayside shrine near where the paths meet; dead snags, two great old oaks, fallen logs and stumps | west (path, 2 m, to keepers_wood), north (path, 2 m, to black_tarn), east (path, 2 m, to elder_grove), south (path, 2 m, to ghost_chapel) |
| `elder_grove` | 6, 5 | a wooded hill (`mystic, woods`) crowned by a ring of ancient oaks (`tree_oak_ancient`), open where a little path comes in, round an altar: a glowing orb on its pedestal (`pedestal_orb`) with crystals at its foot, a circle of carved stones (`runestone`), motes of light above and a ring of glowing flowers; moss under the oaks, oaks, firs and birches outside the ring, ferns and fallen logs | west (path, 2 m, to gloam_wood), north (path, 2 m, to wisp_mire), east (path, 2 m, to fox_hanger), south (path, 2 m, to corpse_road) |
| `ghost_chapel` | 5, 4 | a lonely chapel (`chapel`) in the dark wood on the lough's rim (`mystic, woods`), inside a walled churchyard (`wall` boundary with a gate and a cobbled path to the lane): spirit lanterns either side of its door, rows of old gravestones south of it (the churchyard set: headstones, slate stones and wooden crosses, two chest tombs `gravestone_04`, and one old `runestone`) with lights drifting among them and glowing toadstools in the grass, two yews (`tree_yew_01`) and an urn; outside the west wall, in the trees, a half-sunken vault (`crypt_02`); firs and dead snags all round | north (path, 2 m, to gloam_wood), south (path, 2 m, to stone_row), east (path, 2 m, to corpse_road) |
| `bluebell_wood` | 1, -3 | a bright old wood (`woods`) of tall oaks and birches (scale 1.0-1.35) carpeted with bluebells (`flowers_wild_01`), a path looping round a glade where a great oak stands with a bench facing it; fallen logs, ferns and stumps | east (path, 2 m, to dairy_farm), south (path, 2 m, to heron_springs) |
| `dairy_farm` | 2, -3 | a stone farmhouse and a byre round a cobbled yard on the rutted farm track (2.6 m): churns (`churn_milk`) at the byre door, a pump and trough, a cart and barrow, hay stacked by the byre; cows in a walled pasture and a hedged one (`wall` and `hedge` boundaries with gates) falling south to the valley, an old oak in the field | west (path, 2 m, to bluebell_wood), east (path, 2 m, to wren_green), south (path, 2 m, to kingfisher_ford) |
| `wren_green` | 3, -3 | a hamlet (`street, countryside`) on a cobbled street (4 m) round a green sloping south: three cottages, a smith's house and a village shop with a green awning (`Building`s, one `shop_front`); on the green a bandstand (`bell_tower_pavilion`) with benches, a gabled well, an old oak; along the street a phone box (`phone_booth`), a post box, a street clock (`clock_street`), street lamps, bollards (`bollard`), a bin, a hydrant, a street sign and an anvil outside the smith's | west (path, 2 m, to dairy_farm), east (path, 2 m, to mill_hill), north (path, 2 m, to idol_grove), south (path, 2 m, to osier_beds) |
| `mill_hill` | 4, -3 | a windmill (`windmill_capped`, scale 1.6) on the crown of the hill above the hamlet, sacks (crates) at its door, the miller's scales (`scale_balance`), a ladder (`ladder_step`), a cart and barrow, a bench looking north; the miller's house below on the east slope with hay, a barrel and a trough; sheep, poppies, oaks and bushes on the lower slopes | north (path, 2 m, to bee_meadow), west (path, 2 m, to wren_green), south (path, 2 m, to water_meadows), east (path, 2 m, to cider_orchard) |
| `heron_springs` | 1, -4 | a hollow under South Tor where the river Wend (`wend`) rises among mossy boulders, a gabled stone well-head (`well_stone_gabled`) over the main spring and a short path down to it; a bench looking at the springs, reeds along the young river, birches and alders by the water, oaks up the tor's flank, foxgloves and bluebells | north (path, 2 m, to bluebell_wood), east (path, 2 m, to kingfisher_ford) |
| `kingfisher_ford` | 2, -4 | where the path south fords the Wend on stepping stones (`stepping_stone_01`), with a plank footbridge (`footbridge_plank`) downstream on a loop path; on the south bank a picnic table, a fisherman's bench and creel, a boat pulled up; reeds, willows (birches) on the banks, oaks on the slopes | west (path, 2 m, to heron_springs), east (path, 2 m, to osier_beds), north (path, 2 m, to dairy_farm), south (path, 2 m, to gorse_warren) |
| `osier_beds` | 3, -4 | willow beds along the Wend cut for baskets: rows of cut-back willows (small birches) on the wet ground either side of the river, a timbered basket-maker's cottage with bundles of withies (hay bales), a log pile, crates of baskets and a bench, a boat drawn up on the bank, cut stools (stumps); reeds and oaks | west (path, 2 m, to kingfisher_ford), east (path, 2 m, to water_meadows), north (path, 2 m, to wren_green) |
| `water_meadows` | 4, -4 | wet pasture where the Wend meanders east, fed by a ditch (`meadow_ditch`) with a sluice of stones at its head: pollard willows (small birches) along the banks, a plank footbridge (`footbridge_plank`) on the path south, cattle, hay drying, a fenced field with a gate, a little timbered fishing hut with a bench and barrel; buttercups and clover | west (path, 2 m, to osier_beds), north (path, 2 m, to mill_hill), east (path, 2 m, to otter_mill), south (path, 2 m, to charcoal_wood) |
| `cider_orchard` | 5, -3 | an apple orchard on the slope below Windy Knoll: rows of apple trees (`tree_apple`, new, 33 at scale 0.8-0.95) north-east of the rutted track and below it, a timbered cider house with a cobbled press yard and a cider press (`cider_press`, new), casks on racks (`rack_wine`, `rack_wine_split`), barrels, a cart and a bench; ladders (`ladder_step`) and crates of apples under the trees, a barrow, beehives (`beehive_skep`) at the edge, sheep grazing among the trees, daisies and clover. Q at a tree reaches for an apple, at the press looks at the pressing. At Twelfth Night, after dark, the wassailers go through the rows with lights (events.gd `wassail`, kind `procession`) | west (path, 2 m, to mill_hill), east (path, 2 m, to tea_garden), south (path, 2 m, to otter_mill) |
| `hermits_rock` | 6, -2 | a rocky hillside east of Windy Knoll falling steeply east: a path loops up to a hermit's little stone cell with a lantern at the door, a wayside shrine (`wayside_shrine`), a stone well, three skeps and a herb plot (`flowers_parsley_01`), a bench looking east over the mere; great boulders (scale 2.4-3.6) tumbling down the crag, firs, a dead tree, shrubs, ferns and foxgloves | west (path, 2 m, to windy_knoll), south (path, 2 m, to tea_garden) |
| `tea_garden` | 6, -3 | a timbered tea room with a shop front and a green awning above the lane, its garden below: a cobbled walk round a fountain (`fountain`), cafe tables (`table_cafe`, `table_cafe_solid`) round it and on the lawn, a sundial, a birdbath, ornate benches, lanterns and planters, an iron fence (`fence_iron_01`) along the bottom and east side, roses (flowers); oaks and meadow on the slope to the west | west (path, 2 m, to cider_orchard), north (path, 2 m, to hermits_rock), south (path, 2 m, to swan_mere), east (path, 2 m, to cricket_green) |
| `otter_mill` | 5, -4 | a watermill (`watermill`) on the north bank of the Wend (`wend`, 2.4 m) with a cobbled yard of sacks (crates), barrels, a cart and the miller's scales; the miller's stone house up the lane with a bench and a log pile; a weir of stones across the river below the mill, reeds, alders (birches) on the banks, cattle in the pasture across the river; the mere's west edge reaches in at the east end | west (path, 2 m, to water_meadows), north (path, 2 m, to cider_orchard), east (path, 2 m, to swan_mere) |
| `swan_mere` | 6, -4 | the mere (`swan_mere`) where the Wend ends: a timbered boathouse on the north shore with a jetty (`jetty_01`) and a boat alongside, two more drawn up, barrels and a lantern; a shore path round the east side past benches to a bird hide (a small dark `Building`); willows (birches) at the water's edge, oaks up the slopes, a signpost where the paths part | west (path, 2 m, to otter_mill), north (path, 2 m, to tea_garden), east (path, 2 m, to ashby_market) |
| `gorse_warren` | 2, -5 | gorse heath on the hills south of the ford, thick with gorse (shrubs and bushes) and boulders: the warrener's stone lodge with a log pile, barrel, crate and cart, a signpost (`signpost_crossroads`) where the path from the ford meets the loop round the warren, a bench on the loop looking south; a few birches and dead thorns, grass tufts, foxgloves | north (path, 2 m, to kingfisher_ford), east (path, 2 m, to pilgrims_way) |
| `pilgrims_way` | 3, -5 | the old pilgrims' path along the hillside: a little chantry chapel (`chapel`) above it among dark yews (`tree_fir_02`, scale 1.05-1.3), a robed saint (`statue_robed`) at the chapel path, a stone well and a lantern, stones of old graves; a wayside shrine and benches further along; the down rising steeply south with sheep, thorns, poppies and wild flowers | west (path, 2 m, to gorse_warren), east (path, 2 m, to charcoal_wood) |
| `charcoal_wood` | 4, -5 | a dense wood (`woods`, 75 trees at scale 1.05-1.45: oaks, birches and firs) round a charcoal burners' clearing: a turf-covered charcoal clamp (`charcoal_clamp`, new, scale 0.75) ringed with log piles, a second fire, stacked logs, sacks (crates), a barrel, a cart and barrow, cut stumps, and the burners' small dark timbered hut; ferns, fallen logs, toadstools and moss under the trees. Q at the clamp looks at the burn. Every third night the clamp smoulders, smoke seeping from it (events.gd `charcoal_burning`, kind `forge`) | north (path, 2 m, to water_meadows), west (path, 2 m, to pilgrims_way), east (path, 2 m, to packhorse_bridge) |
| `packhorse_bridge` | 5, -5 | a dark wood (`woods`) east of the charcoal burners: a beck (`packhorse_beck`, 2.2 m) runs down from the west edge to the south-east corner and on into Cress Beds, crossed by a narrow walled packhorse bridge (`bridge_stone_walled`) on the path south; many tall oaks and ancient oaks (scale 1.15-1.5), firs on the north bank, birches by the water, ferns and moss along the beck, mossy boulders, a fallen log over the water upstream, stumps, toadstools and foxgloves, a bench looking at the bridge | west (path, 2 m, to charcoal_wood), east (path, 2 m, to rope_walk), south (path, 2 m, to cress_beds) |
| `rope_walk` | 6, -5 | a ropewalk on the crest of the bank: a long, low timber shed (`Building`, 38 x 4 m) where rope is spun, its open side on a beaten yard with hemp in bales (`hay_bale_01`, one stacked), coils of rope (barrels), crates, a hand cart, a barrow and a ladder; the roper's plastered cottage on the north slope with a log pile, a trough and a bench; gorse and oaks on the slopes, poppies, daisies and meadow flowers on the south face | west (path, 2 m, to packhorse_bridge), east (path, 2 m, to wyrms_hollow) |
| `wyrms_hollow` | 7, -5 | a scorched hollow: dead trees (26), charred stumps, fallen logs and fire pits all over; on its south side a ring of great boulders (scale 1.3-1.8) round a dragon's hoard of three treasure chests (`chest_treasure`), crystals (`crystals_01`, `rock_crystal_01`) and clay urns; a runestone by the path, loose stones and a few bushes | west (path, 2 m, to rope_walk), north (path, 2 m, to ashby_market), east (path, 2 m, to decoy_pond) |
| `ashby_market` | 7, -4 | Ashby's market square (`street, market`) on the slope east of Swan Mere: a cobbled square (13 m wide) with a tiered fountain (`fountain_tiered`), a street clock (`clock_street`), market stalls (`stall_market`, `stall_market_awning`) along its north and south sides with crates, a barrel, scales and pumpkins; the Crown inn (timbered) with its sign (`sign_tavern`) and cafe tables, a baker's and a draper's with awnings on the north side, a grocer's and a stone town house on the south, a cottage by the lane; street lamps (`lamp_street`), bollards, a phone box (`phone_booth`), a post box, a hydrant, a bin, planters and an ornate bench; the rutted road leaves east for the toll house | west (path, 2 m, to swan_mere), north (path, 2 m, to cricket_green), east (road, 4 m, to toll_house), south (path, 2 m, to wyrms_hollow) |
| `cricket_green` | 7, -3 | a village cricket green: a round outfield (a `grass` surface 26 m wide, so it lies level across the slope) with the pitch (dirt) and its stumps (small bollards) in the middle; a white timbered pavilion with a green roof on the east side, benches in front of it and round the boundary, lanterns, a roller (barrel), a picnic table and a street sign; big oaks and ancient oaks round the edge, bushes on the slope, daisies and clover at the boundary | west (path, 2 m, to tea_garden), east (path, 2 m, to watch_tower), south (path, 2 m, to ashby_market) |
| `watch_tower` | 8, -3 | a ridge where the land rises to the eastern mountains: a lone lookout tower (`bell_tower`, scale 1.8) on a cobbled yard laid level into the slope, its beacon brazier (`fire_pit`) on a cairn of stones, the watchman's stone hut with a log pile and a barrel; bare and windswept: gorse (60), boulders and loose stone, a few small firs and dead trees, grass tufts, foxgloves, a bench facing east | west (path, 2 m, to cricket_green), south (path, 2 m, to toll_house), east (path, 2 m, to lead_mine) |
| `toll_house` | 8, -4 | the rutted market road climbing east past a little stone toll house with its board (a street sign), a lamp, a post box and a bench at the door, a milestone (a small runestone) and a signpost at the fork; a timber stable with a trough, a cart and hay; a fenced paddock (`fence`, with a field gate) with two cows and a trough; hedgerow bushes and oaks along the road, meadow flowers | west (road, 4 m, to ashby_market), east (road, 4 m, to lime_kilns), north (path, 2 m, to watch_tower), south (path, 2 m, to decoy_pond) |
| `decoy_pond` | 8, -5 | a duck decoy pond (`decoy_pond`) in a hollow below the toll road: the decoyman's timbered hut on the north-west bank with a boat drawn up, a crate and a barrel; a jetty from the north shore with a punt (a small `boat_row`) alongside, a lantern; water lilies (`water_lily_01`) on the open water, thick reed beds round the shore, willows (birches) at the edge, oaks and bushes up the banks; a path round the east shore past a bench | north (path, 2 m, to toll_house), west (path, 2 m, to wyrms_hollow), south (path, 2 m, to villa_ruins) |
| `cress_beds` | 5, -6 | watercress beds in the valley under the steep wooded flank of the hill to the west: the packhorse beck (`packhorse_beck`, 2.2 m, running on from Packhorse Bridge) winds down the valley, crossed by stepping stones on the path; east of it three spring channels (`cress_channel_1`-`3`, 0.9 m) run down into it between rows of cress (`flowers_parsley_01`), a trough at the springs; a timbered packing shed with baskets (crates) and a barrow; reeds and alders (birches) along the beck, oaks and firs on the flank, meadow flowers | north (path, 2 m, to packhorse_bridge), east (path, 2 m, to potters_yard), south (path, 2 m, to fulling_mill) |
| `potters_yard` | 6, -6 | a potter's yard on the slope: the timbered pottery and a squat stone kiln with chimneys on a cobbled yard, rows of clay pots (`urn_clay`, 20) drying on the yard and more by the kiln, the potter's bench (a picnic table), fuel stacked by the kiln, a cart, a trough, crates and a barrel; the clay pit (dirt) below the path with a barrow, a bench; bushes, oaks, poppies and meadow flowers | west (path, 2 m, to cress_beds), east (path, 2 m, to pumpkin_patch) |
| `pumpkin_patch` | 7, -6 | a pumpkin field (`fence`, with a field gate) below the path: rows of pumpkins (`pumpkin_pile_01`), two scarecrows, a barrow and a basket by the gate; a farm stall with an awning by the path with pumpkins and scales; a red timber barn with hay stacked (three bales), a cart and a barrel; oaks, bushes, poppies and daisies round the fence | west (path, 2 m, to potters_yard), east (path, 2 m, to villa_ruins) |
| `villa_ruins` | 8, -6 | the ruins of an old villa on a level shoulder south of the path: cobbled floors of the atrium and the baths, broken stretches of low wall (`wall`, six pieces) round them, a lone portico (`archway_pillared`) at the old door, a robed statue on its plinth in the atrium and another fallen in a corner, stone lions (`statue_lion`) at the baths with a basin (birdbath), urns, fallen stone; brambles and grass growing through, oaks round about, a notice (street sign) and a bench | north (path, 2 m, to decoy_pond), west (path, 2 m, to pumpkin_patch), east (path, 2 m, to rookery) |
| `rookery` | 9, -6 | a dark wood (`woods`) of many tall old oaks and ancient oaks (56, scale 1.2-1.6) where the rooks nest, a few firs and dead trees, great fallen trunks, ferns (46), moss, toadstools and stumps; a keeper's bench and log pile where the paths meet | west (path, 2 m, to villa_ruins), north (path, 2 m, to troy_town), east (path, 2 m, to bandits_hold) |
| `troy_town` | 9, -5 | a turf labyrinth (a spiral `dirt` path 0.7 m wide, four and a half turns) cut into a round green laid level into the slope (a `grass` surface 18 m wide), a stone at its mouth and a small runestone at its heart, two benches facing it; sheep grazing, gorse, a few oaks and a thorn, clover and daisies | north (path, 2 m, to lime_kilns), south (path, 2 m, to rookery) |
| `lime_kilns` | 9, -4 | the rutted road east climbing past two stone lime kilns built into the slope, smoking, on a yard with heaps of burnt lime (pale stones), carts, a barrow, a ladder and stacked fuel; the burner's stone cottage with a lantern, crates and a barrel; boulders where the face above was quarried, scrub, oaks below the road, a signpost at the fork | west (road, 4 m, to toll_house), east (road, 4 m), north (path, 2 m, to lead_mine), south (path, 2 m, to troy_town) |
| `lead_mine` | 9, -3 | a lead mine on the mountainside: the adit (a low dark stone `Building`) in the slope above an ore yard reached by a steep track, ore carts, crates, barrels and a ladder; spoil heaps of loose stone and boulders tipped down the slope, the miners' timbered hut with a smith's anvil and forge fire (`fire_pit`), a log pile; scree, wind-bent firs and gorse. The stag path (a footpath, in one surface per leg) leaves the mine track by a signpost and climbs north out of the yard in long slants and three hairpins to Miners' Brow | west (path, 2 m, to watch_tower), south (path, 2 m, to lime_kilns), north (path, 2 m, to miners_brow) |
| `raven_tor` | 1, 8 | a granite tor high above the barrow (`woods`, 20 m): two great piles of crags on the crown and a lesser one on the west shoulder, built of boulders at scale 2.5-6 crowded together, a skirt of fallen boulders and stones round them, two dead trees in the rocks; wind-bent firs (scale 1.1-1.5) and snags on the slopes, dark bushes, ferns, moss and tufts | south (path, 2 m, to barrow_down), east (path, 2 m, to fern_cleft) |
| `fern_cleft` | 2, 8 | a narrow cleft falling east between walls of crags: the beck (`cleft_beck`, 1 m) rises at a spring under a rock wall with a light over it and runs down the cleft into Mirk Pool, boulders along it; the path keeps to the south side under a second line of crags; tall firs (27) and a birch over it all, ferns everywhere (90), moss, toadstools and a few glowing ones | west (path, 2 m, to raven_tor), east (path, 2 m, to mirk_pool) |
| `mirk_pool` | 3, 8 | a still black pool (`mirk_pool`) in a hollow (`mystic, woods`), the cleft beck running in from the west: six drowned dead trees standing in the water, lights (`lantern_mote`) hanging over it, reeds in the south-west shallows; crags rising from the north and east shores with fallen stones below; dark firs, a few ancient oaks and snags close round, ferns, moss, glowing toadstools and flowers; the path follows the south shore | west (path, 2 m, to fern_cleft), east (path, 2 m, to wildwood) |
| `wildwood` | 4, 8 | the old wildwood (`woods`): a close wood of vast oaks and ancient oaks (58, scale 1.2-1.7) round the eldest tree (scale 2) where the paths meet, three great fallen trunks, mossy boulders and an outcrop on the rising north-east, a few firs and snags, ferns (70), moss, toadstools, stumps and bushes | west (path, 2 m, to mirk_pool), east (path, 2 m, to grey_crags), north (path, 2 m, to giants_scree), south (path, 2 m, to crone_oak) |
| `grey_crags` | 5, 8 | a broken scarp of grey crags above the gill (`woods`, 20 m): seven crags of great boulders (scale up to 6) all round, the paths threading the gaps between them, fallen stones below, a light where the paths meet; firs (scale 1.1-1.5) and snags clinging in the clefts, bushes, ferns, moss and stones | west (path, 2 m, to wildwood), east (path, 2 m, to blackfir_wood), south (path, 2 m, to wolfs_gill), north (path, 2 m, to stag_glade) |
| `blackfir_wood` | 6, 8 | the darkest wood (`mystic, woods`): close-set tall firs (110, scale 1.2-1.6) and dead snags; a forgotten wayside shrine off the path with a spirit lantern before it and a ring of glowing toadstools, an owl on a stump watching the path, two black outcrops of boulders, ferns, moss, toadstools and many glowing ones | west (path, 2 m, to grey_crags), south (path, 2 m, to hollow_hill), east (path, 2 m, to linn_pool) |
| `giants_scree` | 4, 9 | the high boulder field (`woods`, 24 m): a crown of three crags (boulders up to scale 6.5) above slopes strewn with stones of every size (120), a lone ancient oak below the crags, a few stunted firs and snags, bracken, tufts and moss | south (path, 2 m, to wildwood), east (path, 2 m, to stag_glade) |
| `stag_glade` | 5, 9 | a small glade deep in a tall wood (`woods`): a mossy standing stone (`runestone`, scale 1.6) at its heart with three deer grazing round it, foxgloves, clover and grass; a ring of ancient oaks (scale 1.4-1.8) round the glade and a close wood of oaks and firs (70, scale 1.2-1.6) beyond, boulders, ferns, moss and stumps | west (path, 2 m, to giants_scree), south (path, 2 m, to grey_crags) |
| `linn_pool` | 7, 8 | a dark pool (`linn_pool`) in a hollow under the falls (`woods`): the force beck (`force_beck`, 1.2 m, running on from Force Crag) comes down past two clusters of boulders into its south side, crossed by stepping stones on the shore path; four rocks stand in the water where the otters come out, lights (`lantern_mote`) hang low over it, reeds in the east shallows and alders (birches) on the shore; a dark wood of firs, oaks and an ancient oak up the banks (40, scale 1.1-1.5), ferns (50), moss, stones and glowing toadstools | west (path, 2 m, to blackfir_wood), south (path, 2 m, to force_crag), east (path, 2 m, to owl_wood) |
| `force_crag` | 7, 7 | a crag top (`woods`, 16-18 m) where the force beck (`force_beck`, 1.2 m) rises in a ring of rocks with moss and ferns, and drops north off the top between two crags of great boulders (`crag`, scale up to 6) with boulders in its fall, a third crag beside it; the path climbs the west side away from the water; firs and birches (for rowans) clinging round the falls (42, scale 1.1-1.5), a dead snag on the top, boulders, ferns (56) and moss | north (path, 2 m, to linn_pool), south (path, 2 m, to cairn_ridge) |
| `cairn_ridge` | 7, 6 | a bare windswept ridge east of the mire (`countryside`, 13-17 m): a tall old cairn on the crest (a heap of stones round a standing stone, `runestone` at scale 2.2) with a ring of lesser stones about it; bare rock (two small crags) and scattered boulders and stones, the east side falling away to oaks and firs; wind-bent thorns (bushes), a few stunted firs and snags, rough grass (60 tufts), wild flowers and moss | north (path, 2 m, to force_crag), south (path, 2 m, to fox_hanger) |
| `fox_hanger` | 7, 5 | a steep hanging wood on the ridge's flank (`woods`), falling south-east: the fox earth under an ancient oak (scale 1.7) with boulders between its roots, two foxes (`fox_01`) out in front and a fallen trunk beside it; tall oaks and birches (60, scale 1.2-1.6) and a few firs, three fallen trees, mossy boulders, bracken (70), moss, toadstools and stumps, two rabbits; the south path runs along the hanger to the gentle south-east corner | west (path, 2 m, to elder_grove), north (path, 2 m, to cairn_ridge), south (path, 2 m, to drowned_wood) |
| `owl_wood` | 8, 8 | a dark old wood on the rim east of Linn Pool (`woods`): the owl oak, an ancient hollow oak (scale 1.9) in a small clearing, owls (`owl_01`) on two stumps and a fallen trunk round it, squirrels (`squirrel_01`) in its roots and glowing caps; tall oaks, firs and ancient oaks close together all round (100, scale 1.2-1.7), dead snags, fallen trunks, boulders, ferns (55), moss, toadstools and stumps | west (path, 2 m, to linn_pool), north (path, 2 m, to wildcat_wood), south (path, 2 m, to raven_gill) |
| `raven_gill` | 8, 7 | a narrow gill falling south between crags (`woods`, 8-14 m): the raven beck (`raven_beck`, 1.1 m) rises under a small crag in a nest of moss and ferns and tumbles down a bed of boulders, a crag wall on its west side (two crags of great boulders, `crag`, scale up to 6) and a rib of rock between it and the path on the east; firs and birches (for rowans) up the sides, kept off the rock (35, scale 1.1-1.6), fallen stones under the crags, ferns (67) and moss | north (path, 2 m, to owl_wood), south (path, 2 m, to blind_tarn) |
| `blind_tarn` | 8, 6 | a still black tarn with no outflow in a hollow under the gill (`mystic, woods`): the raven beck (`raven_beck`) runs in from the north and stops there; water lilies (`water_lily_01`) and frogs (`frog_01`) in the margins, two ducks (`duck_01`) on the water, lights (`lantern_mote`) low over it, reeds and dead trees drowned at the edge; a crag on the west shore under the ridge, the path round the east shore; dark firs and birches on the slopes all round (70, scale 1.2-1.6), boulders, ferns (50), moss and glowing caps | north (path, 2 m, to raven_gill), east (path, 2 m, to deer_fell), south (path, 2 m, to moss_oaks) |
| `deer_fell` | 9, 6 | high open fell east of the tarn (`countryside`, 6-14 m): a crag of grey boulders on the summit (`crag`, 12 stones, scale up to 6) with fallen stones round it and three lesser crags on its shoulders; red deer (`deer_01`, four) grazing below it; boulders strewn over the fell (50, scale 0.8-2.4), wind-bent snags, a few stunted firs (scale 0.8-1.1), heather (45 bushes), rough grass (60 tufts), stones and moss; the path climbs round the south side | west (path, 2 m, to blind_tarn), east (path, 2 m, to raven_rigg) |
| `moss_oaks` | 8, 5 | a strange wood of stunted oaks growing out of a field of mossy boulders (`woods`, 3-10 m): oaks small and twisted (60, scale 0.7-1.05) with seven ancient ones among them, the rocks crowding every gap between the trunks (100 boulders, scale 0.8-3.2), moss (70) and ferns (60) in every crack, toadstools and a few glowing caps, two squirrels (`squirrel_01`); the path winds up through it from the tarn | north (path, 2 m, to blind_tarn), south (path, 2 m, to hob_crags) |
| `hob_crags` | 8, 4 | a wild tumble of crags round the hob's house (`mystic, woods`, 3-11 m): an old dolmen (`dolmen`, scale 1.2) in a hollow in the middle, two spirit lanterns (`lantern_spirit`) and glowing caps at its door; five crags of great boulders all round (`crag`, scale up to 6) with fallen stones about them and crystals (`rock_crystal_01`) in the clefts; dark firs and oaks between the rocks, kept off the crags (48, scale 1.2-1.6), snags, ferns (55), moss and stones; the west path leaves by the gentle north-west corner | north (path, 2 m, to moss_oaks), west (path, 2 m, to drowned_wood), south (path, 2 m, to logan_tor) |
| `drowned_wood` | 7, 4 | a flooded hollow under the fox wood (`mystic, woods`): the drowned trees, sixteen dead trunks (`tree_dead_01`) standing out of the black water, lights (`lantern_mote`) drifting between them, a sunken rowing boat and the end of an old boardwalk running out into the water, lilies, reeds and frogs in the margins; the holy beck (`holy_beck`, on from Devil's Bridge) runs into it from the south; the path keeps to the north shore; alders (birches, 18) on the shore and a dark wood of firs and oaks up the banks (60, scale 1.2-1.6), fallen trunks, ferns (45), moss, stumps and glowing caps | north (path, 2 m, to fox_hanger), west (path, 2 m, to corpse_road), east (path, 2 m, to hob_crags) |
| `corpse_road` | 6, 4 | the old coffin way (`woods`, 0-9 m), a 2 m road from Ghost Chapel down to the drowned wood: a wayside shrine where the path from Elder Grove joins it, the resting stones (`runestone`) along it where the bearers set the coffin down, a robed stone figure (`statue_robed`) in a clearing off the road and spirit lanterns (`lantern_spirit`) along the way; dark firs (for yews) crowding it (105, scale 1.3-1.7) with a few ancient oaks, dead snags, boulders, ferns (50), moss and glowing caps | west (path, 2 m, to ghost_chapel), north (path, 2 m, to elder_grove), east (path, 2 m, to drowned_wood) |
| `stone_row` | 5, 3 | a heather moor south of the chapel (`mystic, countryside`, 4-10 m), crossed by a stone row: fourteen standing stones (`runestone`, scale 1.1-1.6) every 3 m along a 50 m line, a taller stone (scale 2) at each end and a ring of small stones by the west end, a gap where the path goes through; bare moor round it: heather (60 bushes), rough grass (70 tufts), boulders, a few wind-bent thorns and snags | north (path, 2 m, to ghost_chapel), east (path, 2 m, to blasted_heath), south (path, 2 m, to old_pines) |
| `blasted_heath` | 6, 3 | a dark heath of lightning-blasted trees (`mystic, woods`, 6-9 m): the burnt oak, a great ancient oak (scale 2) ringed by six dead snags, two fallen limbs, a spirit lantern and glowing caps; dead trees everywhere (46, scale 1.0-1.6), the old trunks lying where they fell (9) and stumps (14), a few dark firs and oaks still standing (28), boulders, heather, ferns, toadstools and moss | west (path, 2 m, to stone_row), east (path, 2 m, to devils_bridge) |
| `devils_bridge` | 7, 3 | a gorge between crags (`woods`, 0-11 m) where the holy beck (`holy_beck`, 1.2 m, on from Holy Spring) runs north to the drowned wood, crossed by an old walled bridge (`bridge_stone_walled`); six crags of great boulders crowd both sides above and below the bridge (`crag`, scale up to 6), boulders in the bed and reeds at its edges; dark firs, oaks and birches up the sides kept off the rock (44, scale 1.2-1.6), ferns (60) and moss | west (path, 2 m, to blasted_heath), south (path, 2 m, to holy_spring), east (path, 2 m, to logan_tor) |
| `logan_tor` | 8, 3 | a granite tor on the rising ground under Black Scar (`countryside`, 6-17 m): a great slab (`boulder_02`, scale 5) with the logan stone, a rounded boulder (`boulder_03`, scale 2), balanced on top, two crags crowding round it and fallen stones about; three lesser tors down the slope and clitter strewn between them (about 90 boulders in all, scale 0.7-6); bare: heather (50 bushes), rough grass (60 tufts), two rowans (birches), stones and moss | north (path, 2 m, to hob_crags), west (path, 2 m, to devils_bridge), south (path, 2 m, to black_scar) |
| `old_pines` | 5, 2 | a remnant of the old pine forest (`woods`, 10-15 m): the granny pine, a huge old pine (`tree_fir_02`, scale 2.4) where the path turns, with fallen trunks and a snag round it, an owl and a squirrel; tall pines close together (firs, 67, scale 1.3-1.8) with birches in the gaps, stumps, blaeberry (50 bushes), ferns (40), boulders, moss and toadstools | north (path, 2 m, to stone_row), east (path, 2 m, to peat_hags) |
| `peat_hags` | 6, 2 | a shelf of black peat bog under the mountain (`mystic, countryside`, 8-18 m): the path crosses the wettest part on an old boardwalk (`boardwalk_01`, seven pieces); dead bog oaks (14) and half-sunk trunks, lights (`lantern_mote`) low over the wet, clumps of rushes (reeds) in the pools, moss (60) and bog cotton and rushes (80 tufts); the south side rises to heather and boulders | west (path, 2 m, to old_pines), east (path, 2 m, to holy_spring) |
| `holy_spring` | 7, 2 | a spring in a dark grove at the mountain foot (`mystic, woods`, 8-16 m): the holy beck (`holy_beck`, 1.1 m) rises in a ring of mossy rocks, offerings left on the stones (three pots, `urn_clay`), two spirit lanterns and a wayside shrine by it; the path crosses the beck on stepping stones; five ancient oaks and a close dark wood of firs and oaks (70, scale 1.2-1.7), ferns (68), moss, toadstools and glowing caps | west (path, 2 m, to peat_hags), north (path, 2 m, to devils_bridge), east (path, 2 m, to black_scar) |
| `black_scar` | 8, 2 | a dark scarp at the foot of the mountains (`woods`, 14-24 m): a wall of great crags along the south side (five crags, `crag`, scale up to 7) over a fan of scree (60 slabs and stones); dead pines clinging on (12), dark firs on the slope below (31), boulders, ferns, blaeberry and moss; the path comes in under the scree and leaves to the west | north (path, 2 m, to logan_tor), west (path, 2 m, to holy_spring) |
| `bell_knoll` | -5, 1 | a grassy knoll under the western hills (`countryside`, 2-15 m), the turf rising north: a lonely belfry (`bell_tower`, scale 1.7) on its shoulder with a short flagged spur to the door, a lantern by it and a bench looking out over the vale; a signpost where the north path leaves; sheep (14) on the open turf, a trough by a dry-stone wall that runs down the west side, gorse (26), thorns, a few birches and oaks beyond the wall, stones, clover and daisies | south (path, 2 m, to clock_cross), east (path, 2 m, to beech_hanger), north (path, 2 m, to eagle_crag) |
| `clock_cross` | -5, 0 | a hamlet where the lanes cross in the vale (`countryside`): an old street clock (`clock_street`, scale 1.2) at the corner of the green and a fountain (`fountain`) in the middle of it with three benches round it, an ancient oak and lanterns; a timbered alehouse (a `Building`, chimney) west of the lane with its sign (`sign_tavern`), barrels, a trough and a picnic table; three cottages (stone and plaster `Building`s) with a pump, planters, a well, a cart, a wheelbarrow, pumpkins and a hedged garden; the beck from Bridge Brook (`bridge_beck`) bends west through the meadow below to Teal Water, with reeds and wild flowers along it | north (path, 2 m, to bell_knoll), south (path, 2 m, to bridge_brook), west (path, 2 m, to teal_water) |
| `teal_water` | -6, 0 | a reedy lake (`terrain.lakes` `teal_water`, about 36 x 34 m) in a hollow west of the hamlet (`countryside`): the beck (`bridge_beck`, on from Clock Cross) runs into it from the east; a jetty (`jetty_01`) off the west shore with a rowing boat moored alongside, ducks (`duck_01`) on the water, reeds (48) round the margins and water lilies in the shallows, two dead trees standing in the water; the path keeps to the north and west shores past a bench and a fallen log; birches and oaks (24), bushes, ferns and foxgloves on the banks | east (path, 2 m, to clock_cross), south (path, 2 m, to badger_wood) |
| `badger_wood` | -6, -1 | an open oak and birch wood on the slope south of the lake (`woods`, 0-12 m): a forester's hut (a timber `Building`, chimney) in a clearing with log piles, a ladder, a cart, a wheelbarrow, stump seats and a fire pit; two badger setts under ancient oaks (`tree_oak_ancient`, scale 1.1) on the bank with spoil of stones; oaks and birches (46, scale 1.0-1.4), hollies (bushes), bracken (50 ferns), fallen logs, mushrooms, moss and wild flowers; the path forks east to Bridge Brook and south up to the edge | north (path, 2 m, to teal_water), east (path, 2 m, to bridge_brook), south (path, 2 m, to kestrel_edge) |
| `kestrel_edge` | -6, -2 | a gritstone edge high over the vale (`countryside`, 8-19 m), the ground falling away west: a wall of crags along the brow (five `crag`s, scale up to 6.5) with fallen boulders under them; the path climbs from the wood along the contour to a cairn on the top (a boulder heaped with stones) and on east to the temple, with a signpost; heather (60 gorse bushes), rough grass and moss on the tops, a few dead thorns and firs in the lee, stones | north (path, 2 m, to badger_wood), east (path, 2 m, to sky_temple) |
| `sky_temple` | -5, -2 | an old temple to a sky god on a rounded summit (`mystic`, 6-18 m): the god (`god_monument`) on a cobbled terrace looking east over the vale, two robed attendants on plinths (`statue_robed_plinth`, scale 1.3), obelisks at the ends of the terrace, urns, two braziers (`fire_pit_hearth`) and a flagged way up from the path; two pillared arches (`archway_pillared`, scale 1.2) stand either side of the path below as a gateway; an orb on a pedestal and a spirit lantern by the west way in; short turf, gorse, clover, a few stunted firs, oaks and thorns down the east slope, stones | west (path, 2 m, to kestrel_edge), east (path, 2 m, to goblin_glen) |
| `goblin_glen` | -4, -2 | a deep dark dene of firs and oaks falling east (`mystic, woods`, 2-10 m), said to be goblin haunted: a dell with a crystal outcrop (`rock_crystal_01` and `crystals_01`) in a ring of glowing toadstools, a treasure chest beside it and lights (`lantern_mote`) drifting through the wood; a mossy crag where the dene steepens; tall firs and oaks close together (95, scale 1.2-1.7) and four ancient oaks, ferns (60), moss, fallen logs, stumps, glowing caps and flowers (`flower_glow_01`), crystals among the roots; a path branches south | west (path, 2 m, to sky_temple), east (path, 2 m, to wisewife_croft), south (path, 2 m, to hart_park) |
| `wisewife_croft` | -3, -2 | a wise woman's croft at the wood's edge (`countryside`): her timbered cottage (a `Building`, chimney) with a herb garden before the door (parsley, foxgloves, wild flowers), a gabled well (`well_stone_gabled`), three bee skeps (`beehive_skep`), a cauldron on a hearth with a stump seat, an urn and a spirit lantern; the brook from the willow carr (`carr_brook`) runs south past it under a stone bridge (`bridge_stone`) with reeds along it; a bench by the path; oaks, firs and birches (28) on the west, a meadow of flowers on the east, thorns behind the cottage; a path branches south | west (path, 2 m, to goblin_glen), east (path, 2 m, to witch_hollow), south (path, 2 m, to tithe_barn) |
| `hart_park` | -4, -3 | an old deer park below the goblin glen (`countryside`, 2-7 m): a timbered hunting lodge (a `Building`, chimney) with a bench, a horse trough, a cart, a lantern and a log pile; five great oaks (`tree_oak_ancient`, scale 1.0-1.3) standing alone in the glades with fallow deer (`deer_01`) grazing in three small herds; clumps of parkland oaks and birches (18), thorn bushes, bracken, stumps and fallen limbs; a paling (`fence`) along the south side with a gap where the south path leaves | north (path, 2 m, to goblin_glen), east (path, 2 m, to tithe_barn), south (path, 2 m, to coney_garth) |
| `tithe_barn` | -3, -3 | a farmstead with a great stone tithe barn (a `Building`, 16 x 8 m, high roof) in the vale (`countryside`, about 0.5 m): a cobbled threshing yard before its doors with a hay rick, carts, a wheelbarrow, milk churns (`churn_milk`) and a weighing scale by the dairy door, crates and a barrel; the stone farmhouse (a `Building`, chimney) by the east track with a pump, trough, bench, pumpkins and a scarecrow; the brook from the croft (`carr_brook`, on from Wisewife Croft) runs south through the steading under a stone bridge (`bridge_stone`) on the west track, with reeds along it; cows in a walled pasture (gate on its east side) over the brook; hedgerow oaks and birches, bushes and wild flowers | west (path, 2 m, to hart_park), north (path, 2 m, to wisewife_croft), east (path, 2 m, to tower_mill) |
| `tower_mill` | -2, -3 | a capped tower mill (`windmill_capped`, scale 1.8) on a rise south of the witch's hollow (`countryside`, 2-4 m), turned to face the junction: its cobbled yard with a cart, crates (sacks), a barrel and old millstones (`stepping_stone_01`), the miller's plaster house (a `Building`, chimney) with a pump and a wheelbarrow; a signpost where the west path joins, a bench looking up at the mill; a stubble field of hay bales east of it, hedges, a few oaks, poppies and meadow flowers | north (path, 2 m, to witch_hollow), west (path, 2 m, to tithe_barn), south (path, 2 m, to sheep_wash) |
| `sheep_wash` | -2, -4 | a beck valley where the sheep are washed before shearing (`countryside`, 2-7 m): the beck (`wash_beck`) rises at a spring in the south-east and runs west, held between stone walls (`wall_stone_01`) into the wash pool below a stone footbridge (`bridge_stone`) on the south path; railed pens (`fence`) by the pool with sheep waiting in them and more on the slope (17 in all), a trough; a shepherd's hut (`shepherds_hut`) with a bench, a ladder and a cart up the bank; reeds along the beck, alders (birches, 10), gorse up the slope, stones, clover and wild flowers | north (path, 2 m, to tower_mill), east (path, 2 m, to adder_heath), south (path, 2 m, to prospect_pavilion) |
| `adder_heath` | -1, -4 | a dry heath of gorse and heather on the slope under the tor (`countryside`, 5-14 m): an old waymark stone (`runestone`, scale 1.3) where the paths part, a lightning-struck snag and a lone fir on the slope above; three sandy hollows ringed with stones and boulders; gorse and heather everywhere (90 bushes), birch scrub creeping up from the west (16), snags, a fallen log and stumps, foxgloves and rough grass | west (path, 2 m, to sheep_wash), south (path, 2 m, to moot_hill), north (path, 2 m) |
| `moot_hill` | -1, -5 | the hundred's moot on a hill at the edge of the pine wood (`mystic, countryside`, 8-12 m): a ring of eleven old stones (`runestone`, scale 1.1-1.5) round a great speaking stone (`boulder_03`, scale 1.6), four log seats, a hearth and a spirit lantern, a grass way up to it from the path; a wayside shrine by the path, an ancient thorn (`tree_oak_ancient`) by the ring; the pine wood on the east (36 firs and snags, scale 1.0-1.5) with ferns and moss; gorse, short turf, clover and daisies | west (path, 2 m, to prospect_pavilion), north (path, 2 m, to adder_heath), east (path, 2 m, to pine_moor) |
| `prospect_pavilion` | -2, -5 | a summer pavilion built on a hill for the view (`countryside`, 4-15 m): the pavilion (`bell_tower_pavilion`, scale 1.3) on the brow facing north over the vale, on a cobbled terrace with two ornate benches and urns, clipped yews (shrubs) round it; a grass walk climbs to it between an avenue of paired oaks (standing in for limes); a robed statue on a plinth where the walk leaves the path; rough grass, gorse, a few firs, birches and oaks on the slopes | north (path, 2 m, to sheep_wash), east (path, 2 m, to moot_hill), south (path, 2 m, to long_barrow) |
| `long_barrow` | -2, -6 | a long barrow on the high down west of the hill fort (`mystic, countryside`, 5-17 m): a 20 m mound grown over with gorse, edged by a kerb of stones and boulders, with a stone chamber (`dolmen`) at its east end behind an open forecourt, an offering urn and a spirit lantern at its mouth; three runestones (`runestone`, scale 1.3) along its north side; open down round it: short turf, gorse (34), a few thorns and snags, a lone oak on the skyline, stones, clover and wild flowers | north (path, 2 m, to prospect_pavilion), east (path, 2 m, to hill_fort) |
| `coney_garth` | -4, -4 | a medieval rabbit warren on the meadow below the deer park (`countryside`, 0-3 m): four pillow mounds (long banks of gorse, `shrub_01`, and rough grass, stones at their ends) with rabbits (`rabbit_01`, 8) out on them; the warrener's lodge (a tall stone `Building`, chimney) with a cart, nets on a rack (`rack_wine_split`), a log pile, a ladder, a barrel and a bench; a hedge (`hedge`) down the west side, a few oaks, thorn bushes, rough grass, clover and daisies | north (path, 2 m, to hart_park), east (path, 2 m, to rush_mere), south (path, 2 m, to holly_hagg) |
| `rush_mere` | -3, -4 | a reedy mere where the brook from the croft ends (`countryside`, the water at -2.2 m): the brook (`carr_brook`, on from Tithe Barn) runs into it from the north, crossed by stepping stones on the shore path; a jetty (`jetty_01`) off the east shore with a punt (`boat_row`) alongside, a timber boat shed (a `Building`) on the west shore with another boat drawn up, a log pile and a ladder; dead trees standing in the shallows, water lilies (`water_lily_01`) out on the water, reeds (`reeds_01`, 70) round the margin and up the brook; birches and oaks on the rim, thorns and meadow flowers | west (path, 2 m, to coney_garth), south (path, 2 m, to pinfold) |
| `holly_hagg` | -4, -5 | a dark wood of hollies and yews (`woods`, 1-3 m): yews (`tree_fir_01`/`_02`, 48, scale 1.2-1.7), hollies (`bush_01`/`_02`, 40, scale 1.1-1.6), old oaks and an ancient one; the woodward's clearing with his hut (`shepherds_hut`), a hearth (`fire_pit_hearth`) and a spirit lantern, a log pile, a chopping stump and a bench; moss, ferns, fallen logs and toadstools on the floor, glowing mushrooms and flowers and three hovering motes (`lantern_mote`) in the deepest shade | north (path, 2 m, to coney_garth), east (path, 2 m, to pinfold) |
| `fox_covert` | -2, -7 | a thorn and gorse covert on the slope under the down where the hunt meets (`countryside`, 1.5-10 m): a dense block of thorn bushes (116), gorse (70) and bracken (30), a hedge (`hedge`) along its foot with a field gate and a fox (`fox_01`) slipping out along it; the meet where the lanes part: a signpost, a horse trough, a mounting block (`boulder_02`) and a bench; a lone oak, foxgloves, clover and wild flowers on the open ground below | east (path, 2 m, to mill_leat), south (path, 2 m, to poppy_leys), west (path, 2 m, to fisher_row) |
| `poppy_leys` | -2, -8 | hedged fields on the gentle slope south of the covert (`countryside`, 0-5 m): a hay ley (a `hedge` with a field gate, `gate_field_01`) with bales, a cart, a ladder and a timber field barn (a `Building`); a poppy ley (a `hedge` with a gate) red with poppies (`flowers_poppy_01`, 110) and a scarecrow; a hedge along the lane, hedgerow oaks, bushes and flowery verges | north (path, 2 m, to fox_covert), east (path, 2 m, to physic_garden), west (path, 2 m, to tilt_yard) |
| `physic_garden` | -1, -8 | a hedged herb garden on a sunny knoll (`countryside`, 3-5 m): a square of hedge (`hedge`) with a gate off the lane, two grass walks crossing at a sundial, herb beds in the four quarters in rows (`flowers_parsley_01`, wild and meadow flowers, daisies), planters at the crossing, a well (`well_stone`), a birdbath, an ornate bench and three bee skeps (`beehive_skep`) along the south hedge; the gardener's plaster cottage (a `Building`, chimney) across the lane with a pump, a wheelbarrow, a log pile and pots (`urn_clay`); oaks and birches, thorns and flowers on the knoll | west (path, 2 m, to poppy_leys), east (path, 2 m, to plough_inn) |
| `plough_inn` | 0, -8 | a wayside inn at a crossroads south of the fen (`countryside`, 0-4 m): the road (4 m, rutted) runs north to south with lanes off west and east; the inn (a plaster `Building`, 12 x 8 m, chimney) with its sign (`sign_tavern`), tables out front (`table_cafe_solid`, `table_picnic`), barrels and a rack of them (`rack_wine`) and a lantern by the cobbled yard; the timber stable (a `Building`) with a trough, hay bales, a cart and a mounting block; a signpost, a wayside shrine and a bench at the crossroads; oaks and birches, bushes and flowery verges | north (path, 2 m, to fen_pond), west (path, 2 m, to physic_garden), south (path, 2 m, to sheep_fair), east (path, 2 m, to lyde_bridge) |
| `eagle_crag` | -5, 2 | the windswept summit above the bell knoll (`countryside`, 9-22 m): three crags (`crag`, great boulders scale 2.6-4.4) on the west brow and the north-east, fallen stones round them; a summit cairn (boulders ringed with stones) and a bench looking west over the vale, a signpost where the path comes up; stunted wind-bent pines (`tree_fir_01`/`_02`, scale 0.55-0.8) and snags, gorse (34), stones, short turf and clover | south (path, 2 m, to bell_knoll), north (path, 2 m, to buzzard_scar) |
| `broad_water` | -4, -7 | a broad lake filling the hollow west of the down (`countryside`, the water at -1.2 m, about 40 x 38 m): a squarish path runs all the way round it (three walks between the north, east, south and west connectors), two jetties (`jetty_01`) off the south and north-west shores, each with a punt (`boat_row`) alongside and a street lamp (`lamp_street`) at its landward end; a timber boathouse (a `Building`) in the north-west corner with a boat drawn up, a barrel and a crate; three benches round the ring facing the water; dead trees standing in the shallows, water lilies (`water_lily_01`, 40) and ducks (`duck_01`, 6) out on the water, reeds (`reeds_01`, 80) round the margin; birches and oaks in the corners outside the ring, bushes, grass and meadow flowers | north (path, 2 m, to lake_hanger), east (path, 2 m, to fisher_row), south (path, 2 m, to boatwright), west (path, 2 m) |
| `pinfold` | -3, -5 | a stone pound for stray beasts where the lanes meet below Rush Mere (`countryside`, 0-6 m): a square stone wall (`wall`, 8 x 8 m) with a field gate (`gate_field_01`) holding a stray cow (`cow_01`) and two sheep, a trough and hay; a signpost, a wayside shrine and a bench at the junction; the pinder's stone cottage (a `Building`, chimney) with a pump, a log pile, a barrel, a wheelbarrow and flowers; a hedge (`hedge`) along the south lane, oaks and birches, thorns, clover, daisies and meadow flowers | north (path, 2 m, to rush_mere), west (path, 2 m, to holly_hagg), south (path, 2 m, to obelisk_rise) |
| `lake_hanger` | -4, -6 | a steep hanging wood above Broad Water's north shore (`woods`, 1-7 m): tall oaks, birches and firs (75, scale 1.2-1.7) crowding the slope; the woodman's clearing with his shelter (`shepherds_hut`), a fire, log piles, a chopping stump and a fallen log; a lookout bench where the trees open above the water under an ancient oak with an owl (`owl_01`), a squirrel (`squirrel_01`); ferns, moss, fallen logs, mushrooms and foxgloves on the floor | south (path, 2 m, to broad_water), east (path, 2 m, to obelisk_rise) |
| `obelisk_rise` | -3, -6 | a folly on the slope under the long barrow (`countryside`, 5-12 m): a cobbled terrace walk loops off the path to an obelisk (`obelisk`, scale 1.2) flanked by two lions (`statue_lion`), urns, a planter and an ornate bench looking west over Broad Water; a pillared arch (`archway_pillared`) stands alone on the slope; sheep (`sheep_01`/`_02`, 5) grazing under the barrow, a few oaks and thorns, stones, short turf, clover and daisies | north (path, 2 m, to pinfold), west (path, 2 m, to lake_hanger), south (path, 2 m, to fisher_row) |
| `fisher_row` | -3, -7 | a row of fishermen's cottages on Broad Water's east shore (`countryside`, 0-6 m): three cottages (stone and plaster `Building`s, chimneys) facing the lake along the lane, each with a bench by the door and flowers, a well (`well_moon`), a pump, a churn and a cart; boats (`boat_row`) drawn up on the shore, nets drying on racks (`rack_wine_split`), crates and barrels; a stone smokehouse (a `Building`) with a log pile, a stump and barrels; pumpkins in the gardens behind, oaks and bushes up the slope, reeds at the water's edge, meadow flowers | north (path, 2 m, to obelisk_rise), west (path, 2 m, to broad_water), east (path, 2 m, to fox_covert), south (path, 2 m, to tilt_yard) |
| `tilt_yard` | -3, -8 | an old tilt yard on level ground south-east of Broad Water (`countryside`, 1-5 m): the lists, a post-and-rail fence (`fence`, 30 x 11 m) with a gate, the tilt (a rail) down the middle; benches along the north rail, the judges' booth (`stall_market`) with an ornate bench and a table, a prize chest (`chest_treasure`) and a balance (`scale_balance`); the knights' tents (`stall_market_awning`, striped) at either end with racks of lances, troughs, hay bales and barrels, lanterns, a cart; a hedge along the south edge, oaks and bushes, daisies and clover in the verges | west (path, 2 m, to boatwright), east (path, 2 m, to poppy_leys), north (path, 2 m, to fisher_row) |
| `boatwright` | -4, -8 | a boatbuilder's yard on the slope south of Broad Water (`countryside`, 1-7 m): a long timber boat shed (a `Building`, 13 m) and a cobbled yard with two boats on the stocks (`boat_row` on `crate_01`), timber stacks and logs, a ladder, a pitch pot (`cauldron`) on a fire, an anvil, barrels and a cart; an old boat by the lane; the wright's plaster cottage (a `Building`, chimney) with a bench and a lantern; oaks and birches, bushes, meadow flowers | north (path, 2 m, to broad_water), east (path, 2 m, to tilt_yard) |
| `sheep_fair` | 0, -9 | a fair field on the lane south of the inn (`countryside`, 0-3 m): sheep pens (a `fence` split in two, with a gate) full of sheep (`sheep_01`/`_02`, 10) and a cattle pen (`fence`, gate) with three cows (`cow_01`), troughs and hay; market stalls (`stall_market`, `stall_market_awning`, 2 each) along the lane and the east path, a weighing balance, a table, barrels, churns, pumpkins and a crate; a signpost and a bench at the junction; oaks round the field, bushes, clover and daisies | north (path, 2 m, to plough_inn), south (path, 2 m, to butts_field), east (path, 2 m, to post_green) |
| `lyde_spring` | 1, -7 | a dark hollow under the hill east of Fen Pond where the Lyde rises (`mystic, woods`, 0-6 m): the path climbs from the south past an old moon well (`well_moon`) over the spring, ringed by mossy stones, with a runestone and a spirit lantern (`lantern_spirit`) beside it and motes of light (`lantern_mote`, 3) hovering down the young stream; frogs (`frog_01`, 4) on its banks and reeds along it; close tall alders and oaks (`tree_birch_01`/`_02`, `tree_oak_01`/`_02`, 69, scale 1.2-1.65) with a few firs under the hill, glowing toadstools (`mushrooms_glow_01`, 18) and flowers (`flower_glow_01`, 10), ferns (40), moss, fallen logs and stumps | south (path, 2 m, to lyde_bridge), east (path, 2 m, to ice_house) |
| `lyde_bridge` | 1, -8 | the Lyde's valley east of the inn (`countryside`, 1-5 m): the lane from the Plough Inn crosses the river on a walled stone bridge (`bridge_stone_walled`, scale 1.3) and climbs east onto the down, footpaths leaving it north up to the spring and south down to the green; the bridge keeper's stone cottage (a `Building`, chimney) with planters, a gnome, a bench, a pump, a barrel and a log pile; a signpost where the south path leaves, a horse trough and mounting stone east of the bridge; ducks (`duck_01`, 4) on the river, reeds along it; willows (birches and oaks) along the banks, oaks on the slope east, bushes and grass | west (path, 2 m, to plough_inn), east (path, 2 m, to hare_down), north (path, 2 m, to lyde_spring), south (path, 2 m, to post_green) |
| `post_green` | 1, -9 | a hamlet round a green on the valley floor (`countryside`, -1-2 m): the lane from the fair crosses the Lyde on a footbridge (`bridge_stone`) to a triangle of lanes round the green, where a great oak (`tree_oak_ancient`) stands with an ornate bench, a pump and trough, a robed statue and six street lamps (`lamp_street`); the post office (a plaster `Building` with a shop front) with a phone box (`phone_booth`), a post box (`mailbox`), a hydrant, a street sign and bollards; three cottages (timber, stone and plaster `Building`s, chimneys) with planters, a gnome, a wheelbarrow and a barrel; ducks on the river and the bank, reeds; willows along the Lyde, oaks behind the cottages, bushes | west (path, 2 m, to sheep_fair), north (path, 2 m, to lyde_bridge), east (path, 2 m, to parish_church), south (path, 2 m, to bittern_mere) |
| `bittern_mere` | 1, -10 | a reedy mere where the Lyde ends (`countryside`, the water at -1.8 m, about 30 x 42 m): the path from the green runs west along the north shore on a boardwalk (`boardwalk_01`) over the stream mouth, and a second path round the east shore to the open south edge, with two benches looking over the water and a signpost where they part; a timber bird hide (a `Building`) on the west shore reached by its own boardwalk off the west path; reed beds (`reeds_01`, 54) thickest round the stream mouth and west shore, ducks (`duck_01`, 5) out on the water, frogs (4) on the shore, lilies; alders and willows (birches, oaks) round the rim, bushes and grass | north (path, 2 m, to post_green), west (path, 2 m, to butts_field), south (path, 2 m, to cuckoo_pen) |
| `butts_field` | 0, -10 | an archery ground on level grass south of the fair (`countryside`, 0-2 m): a mown range inside a post-and-rail fence (`fence`, gate) with three straw butts at its south end (`hay_bale_01`, five to a butt, stacked three high), stakes marking the shooting line, benches and barrels behind it and a picnic table; the fletcher's timber hut (a `Building`, chimney) with crates, a log pile, an anvil and a cart; a signpost where the paths part, a scarecrow, rabbits (`rabbit_01`, 3) on the far grass; oaks and birches round the edges outside the fence, bushes | north (path, 2 m, to sheep_fair), east (path, 2 m, to bittern_mere), south (path, 2 m, to beggars_bush) |
| `hare_down` | 2, -8 | open chalk down above the valley (`countryside`, 3-7 m): paths from the bridge, the ice house and the church meet at a waymark stone (`runestone`) with a bench on the brow; hares (`rabbit_01`, 12) out on the turf and two foxes (`fox_01`) watching from the scrub, a few sheep; an old thorn, a dead tree, chalky stones (16) and small boulders breaking the turf, junipers (`shrub_01`, `bush_01`/`_02`) in five clumps, meadow and wild flowers | west (path, 2 m, to lyde_bridge), north (path, 2 m, to ice_house), south (path, 2 m, to parish_church), east (path, 2 m, to timber_yard) |
| `parish_church` | 2, -9 | the parish church on the valley side above the green (`countryside`, 1-5 m): the lane passes the churchyard gate, from which a cobbled path leads up to the church door (`chapel`) with a bell tower (`bell_tower`) at its west end; the churchyard inside a dry-stone wall (`wall`, two runs) with rows of headstones (30: `gravestone_01`, `_02` Celtic crosses, `_03` slate, `_05` wooden crosses, and one old `runestone`), dark yews (`tree_yew_01`, 5), a robed statue on a plinth, urns, a bench, a lantern and a noticeboard; an old oak (`tree_oak_ancient`) and a bench by the lane outside, oaks and birches, bushes, daisies in the churchyard grass | west (path, 2 m, to post_green), north (path, 2 m, to hare_down), east (path, 2 m, to almshouses) |
| `ice_house` | 2, -7 | a beech hanger on the slope under the high hill (`woods`, 3-7 m): the woodman's track runs from the spring south to the down, a branch east; the manor's old ice house (a low stone `Building`) sunk into the slope with stones heaped round its back, moss, a lantern and a crate by its door; log piles, a cart, a wheelbarrow, a chopping stump and fallen trunks along the track; tall close oaks for beeches (`tree_oak_01`/`_02`, 60, scale 1.2-1.6) and a few birches, an owl and a squirrel, ferns, moss, toadstools and stumps | west (path, 2 m, to lyde_spring), south (path, 2 m, to hare_down), east (path, 2 m, to chalk_pit) |
| `chalk_pit` | 3, -7 | an old chalk pit cut into the foot of the high hill east of the ice house (`countryside`, 7-20 m): the track runs along the slope below the worked face, a long wall of great pale boulders in four crags (`crag()`, `boulder_03`/`_01`/`_02`, scale 2.4-4) with fallen blocks and spoil (`stones_01`, 29) on the pit floor (a dirt patch); a ladder against the face, a cart, a barrow, crates and a barrel, a fire and a log pile left by the quarrymen; a bench looking south; thin turf with scrub, a few birches and oaks below the track, dead thorns up the hill, wild flowers | west (path, 2 m, to ice_house), east (path, 2 m, to beech_ring), south (path, 2 m, to timber_yard) |
| `beech_ring` | 4, -7 | an old earthwork ring on the shoulder of the high hill (`mystic, countryside`, 2-20 m): the path from the chalk pit passes below a broken circle of low mossy stones (`stones_01`, 26) and scrub (radius 10 m) round a clump of tall old trees (oaks for beeches, 22 in three rings, scale 1.45-1.8) with a lone runestone and a spirit lantern at its heart, motes of light (`lantern_mote`, 4) among the trunks and glowing toadstools (`mushrooms_glow_01`, 14); a bench where the path drops east to the mill; open hillside of scrub, a thorn or two, stones and glowing cover | west (path, 2 m, to chalk_pit), east (path, 2 m, to fulling_mill), south (path, 2 m, to dovecote_farm) |
| `fulling_mill` | 5, -7 | the packhorse beck's valley below the cress beds (`countryside`, 0-10 m): the beck (`packhorse_beck`, running on from Cress Beds) turns a fulling mill (`watermill`, its wheel in the water) on the east bank; the path keeps the west bank under the wooded hillside, then crosses on a stone bridge (`bridge_stone`) to the fuller's timber cottage (a `Building`, chimney) and on south to the pond; three tenter frames (`fence`, 9 m) on the east flat with bales (crates) at their ends, barrels, a cart, a trough, a lantern by the cobbled mill yard, a bench; ducks and reeds on the beck; birches by the water, oaks and firs (22) on the hillside, ferns | north (path, 2 m, to cress_beds), west (path, 2 m, to beech_ring), south (path, 2 m, to hammer_pond) |
| `hammer_pond` | 5, -8 | an old hammer pond where the packhorse beck ends (`countryside`, the water at -1.6 m, about 30 x 40 m): the path comes down the east shore and back along the old dam, a dry-stone wall (`wall`) on its outer side, to the west; the ruined forge east of the path, two broken walls round a hearth (`fire_pit_hearth`), an anvil, a pot (`cauldron`), a log pile and slag (stones); a lantern at the sluice, two benches on the dam and a signpost where the east path leaves; dead trees (`tree_dead_01`, 4) standing in the water, ducks, reeds (30) round the margin, lilies; birches and oaks round the pond, darker oaks and firs on the west | north (path, 2 m, to fulling_mill), west (path, 2 m, to dovecote_farm), east (path, 2 m, to bloomery) |
| `timber_yard` | 3, -8 | a timber yard on the slope east of the down (`countryside`, 3-7 m): four paths meet at a signpost; south-east of it the trampled yard (dirt) with stacked trunks (`log_fallen`, a pile of five), sawn planks (`crate_01`, stacked), the saw pit (a dirt strip) with a ladder, log piles, a cart, a barrow, an anvil and a barrel, and the sawyers' long timber shed (a `Building`); trunks dragged in along the west track and stumps (`stump_01`, 12) where trees came down; oaks and birches left standing round the edges, scrub | west (path, 2 m, to hare_down), east (path, 2 m, to dovecote_farm), north (path, 2 m, to chalk_pit), south (path, 2 m, to almshouses) |
| `dovecote_farm` | 4, -8 | a farm west of the hammer pond (`countryside`, 0-7 m): the lane passes a cobbled yard with a round stone dovecote (`dovecote`, new, scale 0.75) in its middle, the stone farmhouse (a `Building`, chimney) behind with a pump, trough, bench and planters, the timber barn (a `Building`) on the east with milk churns and a cart, hay ricks (`hay_bale_01`, stacked) by the barn; a fenced pasture (`fence`, gate) with five cows (`cow_01`) and a trough west of the south path; a scarecrow on the field north; hedgerow oaks and bushes. Q at the dovecote watches the doves | west (path, 2 m, to timber_yard), north (path, 2 m, to beech_ring), east (path, 2 m, to hammer_pond), south (path, 2 m, to grotto_garden) |
| `almshouses` | 3, -9 | a walled court of almshouses east of the church (`countryside`, 1-4 m): the lane passes the court's open south side, where two lanterns stand at a cobbled path into a garden ringed by three timber ranges (`Building`s, chimneys) inside a dry-stone wall (`wall`); a pump where the cobbled walks cross, four flower planters, a sundial, a birdbath, two benches, a gnome, a barrow and beds of daisies, poppies and wild flowers; outside, an old oak (`tree_oak_ancient`) and a bench by the lane, a post box, oaks and birches, bushes | west (path, 2 m, to parish_church), north (path, 2 m, to timber_yard), east (path, 2 m, to grotto_garden) |
| `grotto_garden` | 4, -9 | a little pleasure garden south-west of the hammer pond (`countryside`, 1-3 m): cobbled walks meet round a tiered fountain (`fountain_tiered`) with three robed statues on plinths facing it; east of it the rock grotto, a heap of great boulders (`crag()`) with a robed statue in its mouth, an orb on a pedestal (`pedestal_orb`), moss and glowing flowers; stone lions (`statue_lion`) at the west gate between rows of clipped bushes, urns (`urn_clay`, 6) along the walks, two ornate benches, a sundial, flower planters; hedges (`hedge`) on the north and south, birches and oaks round the edges, beds of poppies, daisies and wild flowers | west (path, 2 m, to almshouses), north (path, 2 m, to dovecote_farm), east (path, 2 m, to belfry_green) |
| `stag_summit` | 10, -1 | the bare crown of the mountain north of the lead mine (`countryside`, 100-121 m): the stag path comes up from the Stag Stair on the west in two more zigzags and runs on as a stroll along the stag's flank to its tail; a colossal stone stag (`statue_stag`, scale 1.4, about 17 m to the antler tips) lying with its legs folded under it, spiral carvings on its neck and chest (rebuilt from another concept image when the first mesh came out with its antlers floating off the head); fairy lights round it, an uneven ring of 30 lantern motes (`lantern_mote`) hanging 1-2.6 m up and six more high over its antlers and back, which light faintly at night so the stag shows as a lit ring on the summit; three standing stones (`runestone`) at its feet and tail, glowing flowers and toadstools and loose stones inside the ring; outside it boulders, loose stone, wind-bent scrub, three dead thorns, grass tufts and wild flowers. Q by the stag lays a hand on it; on clear midwinter nights it glows (events.gd `stag_light`) | west (path, 2 m, to stag_stair) |
| `hunting_lodge` | 6, -7 | an old hunting lodge in a dark oak wood on the north-east rim above the hammer pond (`woods`, 1-6 m, rising east): the ride comes up from the bloomery to a cobbled yard before the stone lodge (a `Building`, chimney, lanterns at the door) and on east to the gallows; a small stag (`statue_stag`, scale 0.26) on the lawn with a bench, a mounting stone and a trough; the kennel yard behind a rail fence (`fence`) with straw bales, a trough and a barrow; a log pile and cart; deer (`deer_01`, 5) and a fox among the trees; an ancient oak; tall oaks and firs (53, scale 1.15-1.55), fallen logs and stumps, ferns (40), moss and mushrooms | south (path, 2 m, to bloomery), east (path, 2 m, to gallows_hill) |
| `gallows_hill` | 7, -7 | a bare windy shoulder of hill below the pumpkin field where the ways meet (`countryside`, 3-8 m): the fingerpost and a weathered cross (`wayside_shrine`) at the crossing; up on the crown a big dead oak (`tree_dead_01`, scale 1.45) that served as the gallows, a heap of stones at its foot and two cold spirit lights (`lantern_spirit`) by it at night; leaning boundary stones (`runestone`, 4) where the parishes meet; a few dead thorns and wind-bent birches, gorse (`shrub_01`, 30), stones and long grass (60); the east way is open towards the empty land beyond | west (path, 2 m, to hunting_lodge), south (path, 2 m, to drove_stance), east (path, 2 m, to holy_thorn) |
| `bloomery` | 6, -8 | an iron bloomery on the east rim of the hammer pond (`countryside`, 0-5 m): the rutted bloomery track runs from the pond's east path to the drovers' stance, with paths north to the lodge and south to the lost village; north of it the furnace floor, two clay furnaces (`fire_pit_hearth`, scale 1.25) with crucibles (`cauldron`), an anvil, a quench trough, a barrel and a balance; charcoal stacks (`log_pile_01`, 3) and ore heaps, a hand cart, a barrow and crates; the smelters' timber shed (a `Building`); slag (`stones_01`, `boulder_02`, 30) strewn down the bank towards the pond; scrubby birches and oaks, a dead tree or two, bushes and grass | west (path, 2 m, to hammer_pond), north (path, 2 m, to hunting_lodge), east (path, 2 m, to drove_stance), south (path, 2 m, to lost_village) |
| `drove_stance` | 7, -8 | a drovers' stance east of the bloomery (`countryside`, 0-5 m, sloping down south to the stew pond): a broad grazed green where the rutted drove road (4 m) meets ways from the gallows and the stew pond; two rail pens (`fence`, with gates), cattle (`cow_01`, 9) in the north one and sheep (14) in the south, troughs and hay; the drovers' camp, a fire with a pot, a bench, two hand carts, a barrel, a crate and a log pile; a fingerpost, two field gates (`gate_field_01`); an ancient oak, a few oaks and birches and thorn bushes round the edges, daisies and clover | west (path, 2 m, to bloomery), north (path, 2 m, to gallows_hill), east (path, 2 m, to star_knoll), south (path, 2 m, to stew_ponds) |
| `star_knoll` | 8, -8 | the stargazers' knoll (`mystic, countryside`, 1-6 m), a round hill with the path over its top: an obelisk on the crown, a sundial by the path and two orbs on pedestals (`pedestal_orb`) marking the solstice line, inside a ring of standing stones (`runestone`, 11, radius 11 m, gaps where the path runs); glowing flowers (`flower_glow_01`, 15) inside the ring, motes of light (`lantern_mote`, 3) over the top and glowing toadstools round it at night; a bench; short turf and flowers, birches and a few oaks (16), bushes and stones on the lower slopes; open south and east towards the empty land | west (path, 2 m, to drove_stance), south (path, 2 m, to thatchers_yard), east (path, 2 m, to juniper_down) |
| `belfry_green` | 5, -9 | a little green below the hammer pond's dam (`countryside`, 0-4 m): the lane from the grotto garden crosses it east to the lost village, with a path south; a lone belfry (`bell_tower`) north of the lane with the ringers' bench and a lantern; a pavilion (`bell_tower_pavilion`) with two benches; a clock post (`clock_street`) where the paths meet, a street lamp, flower planters; an old well with a trough and a gnome; a mailbox; oaks and birches (16) and bushes round the edges, meadow flowers, daisies and clover | west (path, 2 m, to grotto_garden), east (path, 2 m, to lost_village), south (path, 2 m, to allotments) |
| `lost_village` | 6, -9 | a deserted village on the south-east rim of the hammer pond (`countryside`, 0-4 m): the grassy old street (2.4 m) runs down from the west towards the stew pond, a path north to the bloomery; the chapel (`chapel`) still standing at the top of the street with an ancient oak and two old stones by it; the broken walls (`wall_stone_01`, 51, many gone) of seven lost cottages along the street, nettles and brambles grown up inside; the old well and an abandoned cart; gone-wild oaks and birches (13), a dead tree, thickets of elder and thorn (41), ferns, foxgloves and poppies in long grass | west (path, 2 m, to belfry_green), north (path, 2 m, to bloomery), east (path, 2 m, to stew_ponds) |
| `stew_ponds` | 7, -9 | the monks' old stew pond in a hollow below the stance (`countryside`, the water at -2 m, about 32 x 34 m): the path keeps the west shore from the stance to the lost village, with a way round the south end; a jetty (`jetty_01`) off the west shore with the keeper's punt (`boat_row`) alongside and a lantern; the keeper's bench and fire, eel traps (a barrel, a crate); a little shrine left by the monks; lilies (8) on the water, ducks, reeds (40) round the margin; birches, oaks and alders (32) round the hollow, bushes and flowers on the banks | north (path, 2 m, to drove_stance), west (path, 2 m, to lost_village), south (path, 2 m, to bonfire_hill) |
| `holy_thorn` | 8, -7 | an open saddle between the villa ruins, the gallows and the knoll (`mystic, countryside`, 4-8 m): the pilgrims' path crosses it east to west; just north of the path an ancient thorn grows alone (`tree_oak_ancient`, scale 0.75) hung with six lights in its branches (`lantern_mote`) and glowing flowers round its foot (`flower_glow_01`, 8); a little shrine (`wayside_shrine`) and a pilgrims' bench beneath it, offerings of clay urns (3) and a heap of stones; a signpost by the west way; a few oaks and birches at the edges, gorse and thorn bushes (26), stones, clover, daisies and long grass | west (path, 2 m, to gallows_hill), east (path, 2 m, to wheelwrights) |
| `wheelwrights` | 9, -7 | the wheelwright's yard on a shelf below the rookery (`countryside`, 3-8 m, falling south-east): the rutted yard lane (3 m) comes in from the west and turns south, a path runs east; the timbered workshop (a `Building`, chimney) and a timber shed; four hand carts (`cart_hand`) waiting to be mended on the dirt yard; the tyring fire, an anvil and a quench trough; stacked log piles (one on another) and a fallen trunk for felloes and spokes, crates, barrels of pitch, a ladder, a lantern; oaks (22, scale 1.0-1.4) and birches round the yard, bushes, nettles and grass; the east way is open | west (path, 2 m, to holy_thorn), south (path, 2 m, to juniper_down), east (path, 2 m, to tan_yard) |
| `juniper_down` | 9, -8 | open chalk down east of the knoll (`countryside`, 1-6 m, falling south-east): paths from the wheelwright's and the knoll meet and run on east and south, both open; dark junipers (small firs, `tree_fir_01`/`tree_fir_02`, 55, scale 0.32-0.55) dotted over the short turf, a couple of wind-bent thorns; sheep (22) grazing; a lone shepherd's hut (`shepherds_hut`) with a trough, a fire pit and a log pile; chalky stones and a few boulders, bushes, poppies, clover, daisies and wild flowers (36) | north (path, 2 m, to wheelwrights), west (path, 2 m, to star_knoll), east (path, 2 m, to starfall), south (path, 2 m, to dew_pond) |
| `thatchers_yard` | 8, -9 | a thatcher's yard south of the knoll on the stew pond's east rim (`countryside`, 0-4 m): the path runs north to south past the cottage with a way east (open); the plastered cottage (a `Building`, chimney) half re-thatched with two ladders against it; bundles of reed and straw (`hay_bale_01`, stacked) and a cart loaded with one, a stand of cut reeds, a barrow, a log pile and a barrel; the cottage garden behind a rail fence (`fence`) with foxgloves, poppies, planters and two bee skeps (`beehive_skep`); a bench and a lantern; reeds down by the stew pond on the west, oaks and birches (12) in the hedgerows, bushes and flowers | north (path, 2 m, to star_knoll), south (path, 2 m, to lost_avenue), east (path, 2 m, to dew_pond) |
| `lost_avenue` | 8, -10 | an avenue of great trees that leads to nothing, on level ground south of the stew ponds (`countryside`, 1-3 m): the old drive crosses east to west, with paths north and south (the east and south ways open); north-east of the crossing two rows of great oaks (10, scale 1.45-1.7) line a grass ride; at its west end the gate piers (`pedestal_orb`, scale 1.3) by the north path with lengths of iron railing (`fence_iron_01`, one fallen) either side, an ornate bench; clay urns along the ride, one tipped over, and at the far end a robed statue on its plinth where the house stood, its stones in the turf; gone-wild parkland south of the drive with ancient oaks, dead trees, bushes, flowers (34), long grass and rabbits | west (path, 2 m, to bonfire_hill), north (path, 2 m, to thatchers_yard), east (path, 2 m, to sunken_garden), south (path, 2 m, to harvest_field) |
| `bonfire_hill` | 7, -10 | a low hill on the stew ponds' south rim where the villages build their bonfire (`countryside`, 0-4 m): the hill path crosses west to east with paths north to the stew ponds and south (open); on the summit the great stack (`log_pile_01` three high on a `fire_pit`, nine trunks leant round it) with a guy on top (`scarecrow`); a ring of five benches round it and lanterns on posts (6); spare log piles and a barrow; a signpost at the north fork; hedgerow oaks and birches (16) round the foot of the hill, the summit kept open; bushes, wild flowers, daisies and grass | west (path, 2 m, to silver_birches), north (path, 2 m, to stew_ponds), east (path, 2 m, to lost_avenue), south (path, 2 m, to cow_common) |
| `silver_birches` | 6, -10 | a bright wood of silver birches south of the lost village (`countryside`, 1-3 m): the birch path runs west to east with a path south (open); silver birches (`tree_birch_01`/`tree_birch_02`, 68, scale 0.9-1.35) and a few oaks (10), the ground left green and light; a sunny clearing north of the path with a picnic table, a stump and a fallen log; ferns (`fern_01`, 46) and foxgloves (30) under the trees, fallen logs and stumps, mushrooms and moss, a deer | west (path, 2 m, to allotments), east (path, 2 m, to bonfire_hill), south (path, 2 m, to owl_barn) |
| `allotments` | 5, -10 | allotments on level ground below the belfry green (`countryside`, 1-3 m): the path comes down from the green and turns east, a way west (open); sixteen dug beds (dirt surfaces) either side of the path, planted in rows with greens (`flowers_parsley_01`), cut flowers (poppies) and pumpkins (`pumpkin_pile_01`); a potting shed and a tool shed (`Building`s) with water butts (barrels), a crate stack; the standpipe (`pump_water`) and a trough; two scarecrows, two barrows, two bee skeps, a bench and a lantern; oaks and birches (7) and bushes round the edge, daisies and clover in the grass | north (path, 2 m, to belfry_green), east (path, 2 m, to silver_birches), west (path, 2 m, to bowling_green) |
| `bandits_hold` | 10, -6 | an outlaws' hideout on a rocky shoulder below the mountainside (`woods`, 4-14 m, falling east): the hidden track winds from the rookery down to the tan yard; three crags (`crag`, 9, 7 and 5 great boulders) with fallen stones round them screen a hollow where the camp is: a fire with a pot (`cauldron`), logs to sit on, a spirit light; the takings stacked by the rocks, three treasure chests (`chest_treasure`), barrels and crates, a hand cart and a log pile; a ladder up the west crag for the lookout and a lantern; thick wood all round, oaks and firs (64, scale 1.15-1.55), bushes (30), ferns (36), fallen logs, moss and mushrooms, a fox | west (path, 2 m, to rookery), south (path, 2 m, to tan_yard) |
| `tan_yard` | 10, -7 | a tannery on the slope below the crags, well away from the villages (`countryside`, 3-11 m, falling south-east): the tanners' path runs north to south with a way west to the wheelwright's; the tanner's timbered shed (a `Building`, chimney); the tan pits on a dirt yard, six sunk troughs (`trough_water`) in two rows with barrels of liquor, a pot on a fire; stacks of oak bark (`log_pile_01`, one stacked) and drying racks (`rack_wine`); a cart, a barrow, a lantern and a board (street sign) by the path; a screen of oaks and birches (34) round the yard, elder and nettles, wild flowers | north (path, 2 m, to bandits_hold), west (path, 2 m, to wheelwrights), south (path, 2 m, to starfall) |
| `starfall` | 10, -8 | where a star fell on the open field east of the down (`mystic, countryside`, 3-7 m): the star path runs north to south (the south way open) with a way west to the down; the crater ring of scorched rocks (`boulder_02`, 15, scale 2.2-3.0, and `boulder_03`, 9) with a gap facing the path; in the middle the fallen star, a great glowing crystal (`rock_crystal_01`, scale 3.2) with crystals (`crystals_01`) round it and shards flung out in a ring, glowing flowers and mushrooms, two hovering lights; trees killed by the blast, fallen logs pointing away from it, dead trees and charred stumps; a runestone and a bench by the path, oaks and birches beyond, poppies and grass | north (path, 2 m, to tan_yard), west (path, 2 m, to juniper_down), south (path, 2 m, to deer_lawn) |
| `dew_pond` | 9, -9 | a round dew pond in a dip of the down (`countryside`, the water at -0.2 m, about 26 x 28 m, 0.5 m deep): the pond path keeps the north and west banks from the down to the thatcher's yard, and a path goes round the east bank south to the sunken garden; reeds (22) in clumps round the margin, two ducks and a frog; the shepherd's bench and a stone trough on the north bank where the flock comes down; sheep (16) on the down round about; a few oaks and birches, junipers (small firs, 10), bushes and downland flowers | north (path, 2 m, to juniper_down), west (path, 2 m, to thatchers_yard), south (path, 2 m, to sunken_garden) |
| `sunken_garden` | 9, -10 | the walled garden of the lost mansion east of its avenue (`countryside`, 1-3 m): the old drive skirts it from the avenue round to the north, and a path leaves it south down outside the west wall to God's Acre; a low stone wall (`wall`) with gates on the north and west sides round a cross of cobbled walks (`cobbles`); the dry fountain (`fountain_tiered`) at the crossing, a sundial and a birdbath, robed statues on their plinths at the four corners and a fifth fallen in the roses, stone lions (`statue_lion`) at the north gate; two ornate benches, urns; roses (poppies, 18), planters (11) and foxgloves (11) run wild, bushes and moss; outside, old yews (firs), ancient and great oaks, bushes and long grass | west (path, 2 m, to lost_avenue), north (path, 2 m, to dew_pond), south (path, 2 m, to gods_acre) |
| `harvest_field` | 8, -11 | a cornfield at harvest south of the avenue (`countryside`, 1-3 m): the field path comes down from the avenue and runs west to the common; the field behind a hedge (`hedge`, three sides, a field gate on the west) with stooks of sheaves in rows across the stubble (`hay_bale_01` in pairs, 90); the wagon half loaded with a bale on it, a barrow, a scarecrow; the reapers' lunch under an ancient oak by the gate, a picnic table, a barrel and a crate; a signpost; hedgerow oaks and bushes, poppies and wild flowers at the field edge, rabbits | north (path, 2 m, to lost_avenue), west (path, 2 m, to cow_common) |
| `cow_common` | 7, -11 | a grazing common below the bonfire hill (`countryside`, 1-3 m): the common path crosses west to east with a path north to the bonfire hill; a rail pen (`fence`, with a gate) holding four cows with a trough and hay, seven more cows (`cow_01`) out grazing; a lone ancient oak with a bench under it, a pump and a trough on the common, two field gates (`gate_field_01`) and a signpost; thorn bushes and a few oaks round the edges, clover, daisies and wild flowers in the short grass | west (path, 2 m, to owl_barn), north (path, 2 m, to bonfire_hill), east (path, 2 m, to harvest_field) |
| `owl_barn` | 6, -11 | a ruined stone barn in the wood south of the birches (`woods`, 2-3 m): the barn path comes down from the birch wood and runs east to the common; the roofless barn, its stone walls (`wall_stone_01`, 39 pieces) one to three courses high and broken down in places, with a cart door gap in the south side; barn owls (`owl_01`) perched on the highest stretches and another in an ancient oak beside it; fallen stones, nettles and elder grown up inside, an old cart at the door and a ladder; the wood round it, oaks and birches (62, scale 1.1-1.5), elder and holly bushes, ferns (34), fallen logs, mushrooms and foxgloves | north (path, 2 m, to silver_birches), east (path, 2 m, to cow_common) |
| `beggars_bush` | 0, -11 | a heathy crossroads south of the butts (`countryside`, 1 m): the way down from Butts Field meets the lane from the knoll and a track west, at one great old oak (`tree_oak_ancient`, scale 1.25) in the fork with a bench under it, a `signpost_crossroads`, a `wayside_shrine`, a lantern, a drover's cart and a trough; about 70 gorse bushes (`shrub_01`), birches, dead thorns, ferns and stones over the heath, and rabbits | north (path, 2 m, to butts_field), south (path, 2 m, to ladywell), west (path, 2 m, to windle_hill), east (path, 2 m, to cuckoo_pen) |
| `cuckoo_pen` | 1, -11 | a round knoll (`countryside`, 4 m, raised from 2 m and still a rim of Bittern Mere) with a ring of hedge (`hedge` boundaries in arcs, radius 9.5 m) about its crown, planted to keep the cuckoo in; the pen path goes in through two gaps and round a clump of six tall beeches (oaks, scale 1.25-1.5) with a bench, an old marker `runestone` and an owl; sheep on the slopes outside, a trough and a field gate, thorns, gorse and cowslips | west (path, 2 m, to beggars_bush), north (path, 2 m, to bittern_mere), east (path, 2 m, to lantern_moss) |
| `lych_yard` | 2, -10 | the burial ground below the church (`countryside`, 2 m), inside a dry-stone wall: the mortuary `chapel`, an `obelisk`, an iron-railed tomb (four `fence_iron_01` round a `statue_robed`), three angels (`statue_robed_plinth`), one over the old family vault, the `lych_gate` at the end of the south wall by the lane, a `wayside_shrine`, a gothic mausoleum (`crypt_01`) against the west wall, its gate to the grave walk, two chest tombs (`gravestone_04`), about 25 old headstones (the churchyard set `gravestone_01`-`05`, and one `runestone`) in rows facing east, urns, lanterns and a bench along a cobbled grave walk, dark yews (`tree_yew_01`, scale 0.55-0.75) inside the wall and oaks beyond it. All Souls (events.gd `all_souls`) lights candles on the graves for a few evenings in late autumn | south (path, 2 m, to lantern_moss), east (path, 2 m, to hatch_pond) |
| `hatch_pond` | 3, -10 | a still pond below the almshouses (`countryside`, lake `hatch_pond`): the shore path round its west and south sides, the eel-catcher's timber hut with his traps (stacked crates), barrels and a log pile, a `jetty_01` straight out from the path with a punt (`boat_row`) moored beside it and a second pulled up, ducks and a frog on the shore, two dead alders in the shallows, seven weeping willows (`tree_willow_01`) on the low shore and about 12 alders and birches (oaks, birches) behind them, benches and a lantern | west (path, 2 m, to lych_yard), east (path, 2 m, to bowling_green), south (path, 2 m, to giants_chair) |
| `bowling_green` | 4, -10 | a level bowling green (`countryside`, 2.5 m): a grass surface 21 x 15 m inside a low post-and-rail fence (`fence` boundary), five ornate benches round it facing in, the jack and woods left out on it (small stones), the club's timber pavilion and a cobbled walk round, street lamps, the `clock_street` where the walk meets the lane, tea tables (`table_cafe`, `table_cafe_solid`) under the limes (oaks), urns, planters and a birdbath. One dry summer evening in seven the club sits out with lanterns and a fire (events.gd `green_lanterns`) | west (path, 2 m, to hatch_pond), east (path, 2 m, to allotments), south (path, 2 m, to rectory_glebe) |
| `lantern_moss` | 2, -11 | a quaking bog in the hollow between the knolls (`mystic, countryside`, lake `lantern_moss`): the way over it is a plank walk of nine `boardwalk_01` (deck 1 m), with dead birches and drowned stumps standing in the water, corpse candles (`lantern_mote`) hanging low over it, `lantern_spirit` at either end of the planks and a marker `runestone`; glowing toadstools and flowers on the tussocks, a wet birch carr of about 26 birches, firs on the rising ground east, moss, ferns and frogs. At night the lantern men (events.gd `lantern_men`) wander over the moss | west (path, 2 m, to cuckoo_pen), north (path, 2 m, to lych_yard), east (path, 2 m, to giants_chair) |
| `giants_chair` | 3, -11 | a high knap (`countryside`, 7 m): on the crown the Giant's Chair, six great boulders (scale 2.4-5.4) set as a high back, arms and a seat, with fallen stones round it; the flank path from the pond to the rectory and a path over the top from the moss, a bench on the brow looking north over the pond to the church, a wind-bent dead thorn, a small cairn, a `shepherds_hut` in the lee with a trough, ten sheep, about 50 gorse bushes, thorns, a few rowans (birches) and rabbits | north (path, 2 m, to hatch_pond), west (path, 2 m, to lantern_moss), east (path, 2 m, to rectory_glebe) |
| `rectory_glebe` | 4, -11 | the old rectory in its glebe (`countryside`, 3.5 m): the stone Rectory in a walled garden with a `sundial`, a `well_stone_gabled`, three beehives, a bench, planters and a birdbath, the pump, churn, log pile and wheelbarrow by the back door, a lantern and a mailbox by the lane; the glebe field behind a post-and-rail fence with a gate, five hay bales (one stacked), a scarecrow, four cows, a cart and a trough; an ancient oak, cedars (firs), limes and hedgerow trees | west (path, 2 m, to giants_chair), north (path, 2 m, to bowling_green), east (path, 2 m, to lammas_field) |
| `windle_hill` | -1, -11 | a bare hill west of the crossroads (`countryside`, 4.5 m): the rutted mill lane over the brow passes a `windmill` on the crown with the miller's cart, crates, barrels and a `scale_balance` at its door; the miller's house in a fenced garden with beehives, a log pile and a wheelbarrow; a bench and a signpost on the brow, a track down south; ten sheep and a trough, about 30 gorse bushes (`shrub_01`), a few wind-bent thorns and oaks, poppies and rabbits. Q at the windmill watches the sails | west (path, 2 m, to oast_farm), east (path, 2 m, to beggars_bush), south (path, 2 m, to maypole_green) |
| `ladywell` | 0, -12 | a quiet dell round a holy spring (`countryside, mystic`, 1 m): a `well_moon` at the spring head with a `wayside_shrine`, urns and a planter of flowers and a ring of stones, cobbled steps down from the path, a bench and a lantern; the spring runs off south-west as a brook (`lady_spring`) under three willows (`tree_willow_01`), glowing flowers (`flower_glow_01`) where the water rises, ferns, moss, frogs, birches and oaks up the sides. Q at the well makes a wish. In early summer the well is dressed with candles of an evening (events.gd `well_dressing`) | north (path, 2 m, to beggars_bush), east (path, 2 m, to hoarstone_down), west (path, 2 m, to maypole_green) |
| `hoarstone_down` | 1, -12 | open down south of the moss (`countryside`, 3.5 m, still a rim of Lantern Moss and Cuckoo Pen): the drove runs below the brow, where the Hoarstone (`dolmen`, scale 1.1) stands with two outlying sarsens (`boulder_02`) lined up on the sunrise and an old `runestone`; a bench looking up at the stones, a `shepherds_hut` and trough, twelve sheep, thorns, gorse, about 40 cowslips and daisies, rabbits. On clear midsummer mornings the sun comes up gold through the stones (events.gd `midsummer_dawn`) | west (path, 2 m, to ladywell), east (path, 2 m, to deer_park) |
| `deer_park` | 2, -12 | old parkland (`countryside`, 3 m): the park pale (`fence` boundary, a closed ring with the keeper's gate on the ride) round about 40 x 20 m of great oaks (`tree_oak_ancient` and seven `tree_oak_01`, scale 1.15-1.4), nine fallow deer (`deer_01`), bracken, a trough and a hay bale; the ride along the south side with the stone stag (`statue_stag`, scale 0.3) by the gate, the keeper's stone lodge with its log pile, a bench and a lantern, and a track south; oaks, birches and flowers outside. Q watches the deer | west (path, 2 m, to hoarstone_down), east (path, 2 m, to reynard_gorse), south (path, 2 m, to rogues_hollow) |
| `reynard_gorse` | 3, -12 | a gorse covert below the Giant's Chair (`countryside`, 4 m): a winding path through about 95 gorse bushes (`shrub_01`); north of it the foxes' bank of boulders, a fallen trunk and stumps with three foxes (`fox_01`) about the earths; a rabbit warren on the open turf by the path, the keeper's hut (`shepherds_hut`) at the covert's edge by a rail fence and field gate, birches and dead thorns, bracken and foxgloves | west (path, 2 m, to deer_park), east (path, 2 m, to nether_cross) |
| `nether_cross` | 4, -12 | a small hamlet where two lanes cross (`countryside, village`, 3 m, falling east): the rutted lane west to east and the lane south meet at a signpost and the parish pump with a trough, a bench and a street lamp; the alehouse (`tavern`, timber) with its `sign_tavern`, picnic tables and barrels; the stone smithy with an `anvil` out front, a cart and a log pile; three cottages with gardens, beehives and a mailbox; a walled village pound with a strayed cow; a well; hedgerow oaks and birches, poppies and cow parsley | west (path, 2 m, to reynard_gorse), east (path, 2 m, to withy_mill), south (path, 2 m, to cheese_hill) |
| `withy_mill` | 5, -12 | a mill pond among willows (`countryside`, lake `withy_pool`): the shore path round the west and north sides, a path east round the north shore and down past the `watermill` on the `mill_brook` that feeds the pond, crates and a cart at its door; the angler's `jetty_01` off the west shore with a punt (`boat_row`) and a barrel, ducks and lilies on the water, about 26 reeds, eleven willows (`tree_willow_01`) round the water and in the withy beds by the brook, benches, a lantern, alders and birches behind | west (path, 2 m, to nether_cross), north (path, 2 m, to lammas_field), east (path, 2 m, to topiary_cottage), south (path, 2 m, to lazar_house) |
| `lammas_field` | 5, -11 | a level fair ground south of the allotments (`countryside`, 2.5 m, hedged on the north and west): a row of eight market stalls (`stall_market`, `stall_market_awning`) facing the ground, with a `scale_balance`, barrels, a `rack_wine` and pumpkins; sheep pens of rails at the west end with four sheep; hay bales for seats round a fire pit, two carts, tables, lanterns and a signpost; an ancient oak and a great oak at the corners. Q looks over a stall. At Lammas, as the harvest begins, the fair is held here by day (events.gd `lammas_fair`) | west (path, 2 m, to rectory_glebe), south (path, 2 m, to withy_mill) |
| `miners_brow` | 9, -2 | the steep brow above the lead mine (`countryside`, 40-56 m): the stag path climbs it in two long slants, one turn marked by a cairn (stacked `stones_01`); three crags of great boulders on the steep east side with fallen stones round them, about 40 loose stones of scree, wind-bent firs (`tree_fir_01`, `tree_fir_02`) and dead trees, gorse, bracken and foxgloves, a fallen trunk to sit on, rabbits | south (path, 2 m, to lead_mine), north (path, 2 m, to stag_stair) |
| `stag_stair` | 9, -1 | the Stag Stair, the mountainside under the summit (`countryside`, 55-98 m): the stag path zigzags up it in six legs, a cairn (stacked `stones_01`) on the outside of every hairpin and at the middle one a `wayside_shrine` with a lantern, where pilgrims to the stag stopped; outcrops and about 45 loose stones, a few stunted firs and dead trees, gorse, moss and grass, a fallen trunk to rest on at the first turn. The route was found by a search over the ground for the gentlest way (legs about 15 degrees), and each leg is its own surface so the levelling blends at the hairpins instead of leaving a crease | south (path, 2 m, to miners_brow), east (path, 2 m, to stag_summit) |
| `rogues_hollow` | 2, -13 | a dark hollow where the old coach road dips (`woods`, 1.5 m, falling west): the rutted coach road runs west to east through tall firs, yews and old oaks (about 65 trees at scale 1.2-1.6: `tree_fir_01`, `tree_fir_02`, seventeen `tree_yew_01`, oaks), and a path comes down from the deer park through a side dell; the highwayman's lonely grave on the road bank (a headstone, posies and an unlit `lamp_lantern`), the lookout rock above the bend (`boulder_01` 2.6, `boulder_02`) where he watched for the coach, a signpost and a `wayside_shrine`; up the dell a great `tree_oak_ancient` with his `chest_treasure` sunk among its roots (a hoard find), a stump and a fallen trunk; ferns, foxgloves, mushrooms and moss. Every third night in the small hours his lantern rides the coach road, one pale light going hard (events.gd `highwayman`, a `procession` of one) | west (path, 2 m, to brickfield), east (path, 2 m, to mark_oak), north (path, 2 m, to deer_park) |
| `mark_oak` | 3, -13 | a low rise where three parishes meet (`countryside`, 4.5 m, rising east to Cheese Hill): a vast `tree_oak_ancient` (scale 2) on the crown with a parish stone (`runestone`) on each of its three sides; a hedge runs north from it and a dry-stone wall east (two of the bounds), and the third runs off south-west across the pasture as a line of four mere stones; the path passes below the oak, with a bench under it looking down the bounds, a signpost, a trough by the wall, eight sheep, hedgerow oaks and birches, gorse, daisies and clover. At Rogationtide, late in spring, the parish walks the bounds of a morning, wands in hand, up the mere stones and round the oak (events.gd `beating_bounds`, kind `bounds`) | west (path, 2 m, to rogues_hollow), east (path, 2 m, to cheese_hill) |
| `cheese_hill` | 4, -13 | a high round knoll south of Nether Cross (`countryside`, 9.5 m, about 15 degrees on its faces): the path from the Mark Oak runs round the south flank to the Lazar House, and the lane south from the hamlet climbs over the crown (about 17 degrees) to join it; on the crown a starter's stone (`runestone`), a bench looking back over the hamlet and a signpost; the run down the east face is kept open, with four hay bales (one stacked) at its foot to catch the tumblers, a handcart and a wheelbarrow; gorse and thorn on the flanks (`shrub_01`, `bush_01`, four `tree_dead_01`), six sheep, clover and wild flowers. At Whitsun, by day when it is dry, cheeses are bowled down the east face and three young men pelt after them, one head over heels, a crowd at the top and the foot (events.gd `cheese_rolling`, kind `cheeses`) | west (path, 2 m, to mark_oak), north (path, 2 m, to nether_cross), east (path, 2 m, to lazar_house) |
| `lazar_house` | 5, -13 | the old spital chapel where the lepers were kept, out by the spring where the mill brook rises (`countryside`, 2 m, still the mill pond's south rim): the `chapel` on the slope with its graveyard west and south of it (ten gravestones of all five kinds, `crypt_01`, `crypt_02`, four `tree_yew_01`); the `mill_brook` rises at a spring ringed with mossy stones and a stone trough and runs north to Withy Mill under five willows (`tree_willow_01`) and reeds; the path from Cheese Hill passes a `wayside_shrine`, a lantern and a bench looking at the spring, and a path runs north beside the brook to the mill; birches and oaks to the east, nettles and elder (`shrub_01`, bushes), cow parsley, ferns and foxgloves. At Candlemas, as winter wanes, candles are lit in and round the chapel of an evening (events.gd `candlemas`, kind `candles`) | west (path, 2 m, to cheese_hill), east (path, 2 m, to lavender_still), north (path, 2 m, to withy_mill) |
| `oast_farm` | -2, -11 | a hop farm on the slope below the windmill hill (`countryside`, 1.5 m): the farm lane runs in from the windmill past the timber farmhouse and on south to the Seven Yews, and a path comes down from the open north beside the hop garden; an `oast_house` (round brick kiln, cone roof and white cowl, joined to a weatherboarded barn) above a cobbled yard with a handcart, crates, barrels, a pump and a log pile; the hop garden on the west half, 88 `hop_pole`s hung with bines in seven rows 2.5 m apart; hedgerow oaks, elder and thorn, meadow flowers. Q looks in at the oast. At summer's end, by day when it is dry, the pickers work between the rows with their baskets (events.gd `hop_picking`, kind `folk`) | east (path, 2 m, to windle_hill), south (path, 2 m, to seven_yews), north (path, 2 m, to travellers_camp) |
| `seven_yews` | -2, -12 | a round knoll crowned by a ring of seven ancient yews (`countryside`, 4.5 m): the path from the oast farm climbs into the ring between two of them, crosses its dark floor past a fallen altar stone (`boulder_02`) with moss, toadstools and ferns, and goes out east down to the maypole green; seven `tree_yew_01` at scale 2.3-2.5 on a 7.5 m circle, left open where the path comes in and goes out; on the slopes gorse and thorn (`shrub_01`, `bush_01`), three dead trees, oaks and birches below, six sheep, loose stones, cowslips and clover, a bench looking back at the ring. On Midsummer Eve, late at night, pale lights go in and out among the yews (events.gd `yew_lights`, kind `wisps`) | north (path, 2 m, to oast_farm), east (path, 2 m, to maypole_green) |
| `maypole_green` | -1, -12 | a hamlet green below the windmill hill (`countryside`, 1.5 m, falling south to the pond): the lane from the windmill crosses it north to south, with paths in from the Seven Yews and Ladywell; a `maypole` (white pole, flower garland, long ribbons) on open turf kept clear in a 4.5 m ring for the dancers; three cottages round the green (two plaster, one timber) with flower tubs, a mailbox, a wheelbarrow and a log pile; a `well_stone_gabled` by the crossing, a great oak (scale 1.35) with an ornate bench and a plain one facing the pole, a lamp and a signpost; hawthorn, elder and birches round the edges, daisies and clover. Q at the maypole walks round it. At May Day, by day when it is dry, eight dancers weave their ribbons round the pole (events.gd `maypole_dance`, kind `maypole`) | north (path, 2 m, to windle_hill), west (path, 2 m, to seven_yews), east (path, 2 m, to ladywell), south (path, 2 m, to ducking_pond) |
| `ducking_pond` | -1, -13 | the village pond in its hollow below the green (`countryside`, lake `ducking_pond`): the lane from the green comes down past the north-east shore and on east to the school, and a shore path runs in from the open west along the north side; the old `ducking_stool` on the east bank, its beam on a post and the chair swung out over the water; two benches on the north shore for the gossips, a lantern by the lane; willows (`tree_willow_01`) on the banks, about a dozen reeds, five water lilies and four ducks on the water, oaks on the rim, hawthorn and elder, buttercups and clover. Q at the ducking stool looks it over | north (path, 2 m, to maypole_green), east (path, 2 m, to dame_school), west (path, 2 m, to coopers_yard) |
| `dame_school` | 0, -13 | a little dame school on the old coach road above the pond (`countryside`, 0.6 m): the rutted coach road runs west from the brickfield to the pond; north of it a stone schoolroom (`Building`, slate roof, chimney) behind a fenced yard with a gate and a cobbled path down to the road, a pump and trough, a bench, flower tubs, a lamp and a mailbox, the conker tree (an oak, scale 1.15) behind the yard; a signpost on the road; south of it a meadow with four sheep, oaks and birches, bushes and wild flowers. Of a dry morning, for half an hour, the children are let out to run about the yard (events.gd `school_break`, kind `folk`) | east (path, 2 m, to brickfield), west (path, 2 m, to ducking_pond) |
| `brickfield` | 1, -13 | the brickfield on the clay flats (`countryside`, 0.6 m): the rutted coach road runs through west to east; north of it a `kiln_bottle` (a brick bottle kiln 9 m high, its door to the yard), the dirt kiln yard with wheelbarrows, a handcart, barrels, two log piles and a spare stack of bricks, the brickmaker's brick-red cottage with a pump, a lamp; south of it the hacks, four long low rows of green bricks drying, 59 `bricks_stack` laid end to end, and beyond them the clay pit (a wide dirt patch) with a barrow and a trough, a lone willow, loose stones; oaks and birches to the north, elder and thorn. Q at the kiln looks in. Every third night the kiln is fired, its mouth glowing and smoke going up from the neck (events.gd `kiln_firing`, a `forge` with its smoke at the neck) | west (path, 2 m, to dame_school), east (path, 2 m, to rogues_hollow) |
| `topiary_cottage` | 6, -12 | a timber cottage east of the mill pond whose garden is all clipped yew (`countryside`, 2.5 m, the pond's east rim): the path from the mill comes in from the west and goes on south to the lavender, with a branch to the open east; the garden inside a `hedge_01` boundary, a cobbled walk from the gap up to the door between six `topiary_peacock`s (three a side, facing the walk), a clipped yew (`tree_yew_01`, 0.75) at each corner, a sundial on the lawn, a row of four beehive skeps along the east hedge, a birdbath, an ornate bench, flower tubs; outside a meadow with oaks and birches, elder and thorn, clover and meadow flowers. Q at a peacock admires the topiary | west (path, 2 m, to withy_mill), south (path, 2 m, to lavender_still), east (path, 2 m, to park_lodge) |
| `lavender_still` | 6, -13 | rows of lavender on a gentle slope below the topiary cottage (`countryside`, 2 m): the path from the cottage comes down from the north and bends west to the Lazar House, and a branch goes on east between the two lavender blocks to the open east; 374 `lavender_bush` in rows 1.6 m apart across the slope, a bush every 1.2 m, in a block north-east and one south; the stone still house in the north-west corner with a copper (`cauldron`) and log pile by it, barrels of oil, crates of bottles, a handcart, a bench and a lamp; three beehive skeps along the field's west edge; oaks west and south, elder and thorn, wild flowers. Q at a bush picks a sprig. At midsummer, by day when it is dry, the cutters work bent along the rows (events.gd `lavender_harvest`, kind `folk`) | north (path, 2 m, to topiary_cottage), west (path, 2 m, to lazar_house), east (path, 2 m, to gorse_common) |
| `shieling` | 5, 1 | the summer shieling on the high pasture above the loch (`countryside`, 17-18 m): the path from High Saddle crosses the pasture past five little stone huts with turf roofs (placeholder houses, `stone`, walls 2.1 m, green-brown roofs) and on east to the broch, and a branch drops south to the Lifting Stones; a milk churn (`churn_milk`) and a `peat_stack` at every hut door, a fire ring between the huts with a bench and a log to sit on, a pump and a trough; nine cows (`cow_01`) on the pasture and two calves in a walled calf fold with a hay bale; three rowans (birches), stones and boulders breaking the turf, rough grass, clover and meadow flowers. Q takes a peat. At Beltane, by day when it is dry, the cattle are driven up along the path past the huts by two drovers (events.gd `flitting`, new kind `drove`) | west (path, 2 m, to high_saddle), east (path, 2 m, to broch_knowe), south (path, 2 m, to lifting_stones) |
| `kingshouse` | 5, -1 | a lonely inn on the drove road over the high moor (`countryside`, 18-24 m): the drove road (2.4 m, rutted) comes over from Mountain Foot and goes on east to the Smugglers' Bothy; the Kingshouse (a whitewashed two-storey stone inn, slate roof, chimney) stands north of it behind a dirt yard with its `sign_tavern`, a bench, a picnic table, barrels and a lantern, a byre behind with two `peat_stack`s, a log pile and a handcart; south of the road the walled cattle stance with six cows, hay and a trough; a track drops north to the Lifting Stones past a signpost; bare moor: gorse and heather (34 `shrub_01`/`bush_01`), four wind-bent firs and a dead one, stones and boulders, foxgloves. The ground at (-12, 0) is kept clear for the drovers' supper in autumn, of an evening (events.gd `drovers_tryst`, kind `supper`) | west (path, 2 m, to mountain_foot), east (path, 2 m, to smugglers_bothy), north (path, 2 m, to lifting_stones) |
| `lifting_stones` | 5, 0 | the rocky pass between Corrie Lake and the loch (`countryside`, about 11 m): the path from the shieling crosses the saddle south to the Kingshouse, and a branch goes down east to the loch past a signpost; west of the path on a flat of turf above the corrie, five `lifting_stone`s in a curved row from small to huge (scale 1-2, 0.7-1.4 m across) and the plinth they are heaved onto (`boulder_02`, scale 1.5), a carved stone (`runestone`), a cairn of stacked `stones_01` and a bench watching them; three crags of great boulders on the saddle's shoulders with fallen stones round them, five stunted firs, gorse and heather, about 30 loose stones, five sheep. Q tries a stone: the small ones go up, the biggest not at all (interactions.gd `_lift_line`, by its scale). At the summer's end gathering, by day when it is dry, the lads heave at the stones (events.gd `stone_lifting`, kind `folk`) | north (path, 2 m, to shieling), south (path, 2 m, to kingshouse), east (path, 2 m, to crannog_loch) |
| `crannog_loch` | 6, 0 | a loch in the floor of the glen (`countryside`, water at 6 m, about 36 x 30 m): out in the water west of the middle the `crannog` (a thatched roundhouse on a platform of piles, its deck about 0.7 m over the water), ten stepping stones running out to it from the west shore, a rowing boat moored alongside and another pulled up on the shore; a path goes right round the loch, over the Mare's burn and the bothy burn (both coming in here and ending in the water) by stepping stones, with branches north up to the broch and south to the bothy; a bench looking out at the crannog, a fire ring on the west shore, four ducks; 16 birches (for rowans), three alders (`tree_oak_01`), firs on the higher ground, ferns, gorse, boulders and stones, rough grass and foxgloves. Q looks out at the crannog (reach 10 m) | west (path, 2 m, to lifting_stones), north (path, 2 m, to broch_knowe), east (path, 2 m, to mares_tail), south (path, 2 m, to smugglers_bothy) |
| `broch_knowe` | 6, 1 | a knoll above the loch crowned by a broch (`countryside`, 17-20 m): the `broch` (a tall round dry-stone tower, its top broken, 12 m high) on the crown with tumbled stones round its foot, more on the east; the path from the shieling passes below its door and drops south-west to the loch; a loop goes right round the broch over the crown; a fire ring before the door, a carved stone, a bench on the brow looking down over the loch; two outcrops of great boulders on the east and south-east shoulders; heather (100 `shrub_01`), gorse (12 bushes) and bracken (30 `fern_01`), stones, a birch, a fir and a dead tree, six sheep. Q looks into the broch. At Samhain, after dark when it is dry, the fire is lit before the broch, seen right down the glen (events.gd `samhain_fire`, kind `fire`) | west (path, 2 m, to shieling), south (path, 2 m, to crannog_loch) |
| `smugglers_bothy` | 6, -1 | a hidden fold in the hill above the loch (`woods`, 9-18 m): the drove road from the Kingshouse runs along the top of the fold and on east to the Peat Banks, and a path goes down north to the loch; the bothy burn (1.2 m) rises in the fold and runs north to the loch; west of it a low stone bothy (dark roof, chimney) and, by the burn out of sight of the road, the `pot_still` with four casks (`barrel_01`), crates, a `peat_stack`, a log pile, a lantern and a handcart; a track turns off the road down to the bothy and over the burn by stepping stones to the loch path; a thick screen of 24 birches, 14 firs and four oaks (scale 0.9-1.4), juniper (34 bushes), 50 ferns, moss and toadstools, stumps and fallen trunks. Q looks over the still. Every other night after dark a fire burns at the still (events.gd `still_running`, kind `forge`) | west (path, 2 m, to kingshouse), east (path, 2 m, to peat_banks), north (path, 2 m, to crannog_loch) |
| `mares_tail` | 7, 0 | the Grey Mare's Tail, the mountainside falling west into the glen (`countryside`, 8-26 m): the Mare's burn (`mares_burn`, 1.4 m) rises high in the north-east and drops between two crags of great boulders (`crag`, scale up to 6) with boulders lying in its fall, to run west into the loch; lesser crags down its ravine and above the falls, another on the steep east, fallen stones round them; the path from the loch climbs south along the slope to the Peat Banks, and a loop goes up to a bench at the foot of the falls looking up them; 18 birches (for rowans) and seven firs clinging round the falls, 50 ferns and 30 moss in the spray, reeds along the lower burn, gorse and heather (68) on the open slope, foxgloves, a fallen trunk to sit on | west (path, 2 m, to crannog_loch), south (path, 2 m, to peat_banks) |
| `peat_banks` | 7, -1 | a moss under the mountain where the peats are cut (`countryside`, 14-28 m, rising east): three long peat banks along the contour (dirt bands 2-2.4 m wide, levelled into the slope as cut terraces), 23 `peat_stack`s drying in rows beside them, two barrows on the banks, a cart and two more stacks by the loop path; the path from the falls comes down the west side to the bothy road, and a loop climbs out across the moss between the banks and back; rough grass, bog cotton (24 `flowers_daisy_01`), heather (110 `shrub_01`), 16 gorse bushes, 40 moss, ten boulders, three dead pines, stones, a fallen trunk and a stump, two rabbits. Q takes a peat. In spring, by day when it is dry, the cutters work along the banks (events.gd `peat_cutting`, kind `folk`) | north (path, 2 m, to mares_tail), west (path, 2 m, to smugglers_bothy) |
| `travellers_camp` | -2, -10 | a travellers' camp on the common north of the hop garden (`countryside`, about 1 m): the path from Oast Farm crosses the common north to west to the Tenter Field, a branch going on east; north of the paths three painted wagons (`vardo`, new) stand side-on round a fire pit with a cauldron over it, logs and a stump to sit on; hay bales and a trough for the horses, a handcart, crates, a barrel, a lantern and a wheelbarrow; six birches and two oaks, gorse and broom (44 `bush_01`/`bush_02`/`shrub_01`, kept 11 m off the fire), stones, rough grass, clover and wild flowers. Q at a wagon admires it. From spring to autumn, of an evening when it is dry, the travellers' fire is lit among the wagons (events.gd `travellers_fire`, kind `fire`) | south (path, 2 m, to oast_farm), west (path, 2 m, to tenter_field), east (path, 2 m) |
| `tenter_field` | -3, -10 | the fuller's tenter field (`countryside`, about 0.5 m): the path from the camp runs west then south to the Shearing Fold, and a loop goes out round the west half between the frames; eleven tenter frames (`tenter_frame`, new: two posts and rails with lengths of cloth hooked on to dry) in rows east-west in two columns; the fuller's cottage (`Building`, timber, chimney) in the north-east with a bench at the door, a handcart, crates of cloth, barrels of fuller's earth and a pump; two willows, four oaks and birches, bushes, meadow flowers, daisies and clover. Q at a frame looks at the cloth | east (path, 2 m, to travellers_camp), south (path, 2 m, to shearing_fold) |
| `shearing_fold` | -3, -11 | pasture west of the oast farm with the shearing pens (`countryside`, 1-3 m): the path from the Tenter Field runs north to south to the Bakehouse; east of it a fenced pen (14 x 18 m) with a gate on the path side and a fence dividing it, six sheep in each half; west of it the open shearing shed (`Building`, timber), the fleeces packed in bales beside it, the wool scale, a wheelbarrow, a bench and a trough, a `shepherds_hut` with a log pile; eight more sheep on the grass, four oaks, hawthorns, clover and daisies. In early summer, by day when it is dry, six shearers are at work in the pens (events.gd `shearing`, kind `folk`) | north (path, 2 m, to tenter_field), south (path, 2 m, to bakehouse) |
| `bakehouse` | -3, -12 | the common bakehouse at the lane end west of the yews (`countryside`, 2-4 m): a cobbled lane (3 m) runs north to south; east of it the low stone bakehouse (`Building`, `stone`, chimney) and before it, on a cobbled yard, the great domed `bread_oven` (new), log piles for the firing, a table for the loaves, a bench, a barrel, a crate, a lantern and a handcart; across the lane two cottages (`Building`, plaster, chimneys) behind a hedge with flower tubs, two skeps, a pump and a bench, foxgloves, poppies and wild flowers; five oaks, three birches, bushes, grass. Q at the oven warms your hands. Once a week, of a morning, the oven is fired and smoke goes up from it (events.gd `baking_day`, kind `forge`) | north (path, 2 m, to shearing_fold), south (path, 2 m, to hag_stone) |
| `hag_stone` | -3, -13 | a little knoll with a holed stone (`countryside`, 3-5 m): the path from the Bakehouse climbs north to south over the crown and drops east to the Cooper's Yard; on the crown the `holed_stone` (new: a standing stone pierced through, scale 1.25) inside a ring of eleven thorns (`bush_02`, scale 1.4-1.8, left open to the path) and a dead thorn, six small stones round its foot, glowing toadstools and flowers in the ring; a bench facing it, a small runestone on the north slope; six sheep, four oaks and birches, 30 gorse and bushes, stones, grass and flowers. Q looks through the hag stone; by night it shows more than it should | north (path, 2 m, to bakehouse), east (path, 2 m, to coopers_yard) |
| `coopers_yard` | -2, -13 | the cooper's yard on the ducking pond's west rim (`countryside`, about 1-4 m, falling east to the water): the path from the Hag Stone runs east past the yard to the pond, a branch going south to the Gleaners' Field; the cooper's workshop (`Building`, timber, chimney) behind a cobbled yard of casks in rows, many stacked two high (thirteen `barrel_01`), staves seasoning in three log piles, the hoop fire (`fire_pit_hearth`) and an anvil, a handcart loaded with a cask for the brewery, a crate, a lantern and a bench looking over the pond; four willows on the shore, five oaks and birches, bushes, grass and wild flowers | west (path, 2 m, to hag_stone), east (path, 2 m, to ducking_pond), south (path, 2 m, to gleaners_field) |
| `gleaners_field` | -2, -14 | a cut cornfield sloping gently south (`countryside`, 1-2 m): the path from the Cooper's Yard runs down the field's east side and turns east to Glow-worm Lane; 136 `corn_stook` (new, sheaves leaned together to dry) in rows across the stubble, every 2.5 m along rows 3.5 m apart; the harvest cart, two bales and a scarecrow, a bench by the path; hedges on the west and south with four oaks in them, three more oaks in the north-east, poppies at the margins. Q at a stook pulls an ear of corn. At harvest, by day when it is dry, seven gleaners work among the stooks (events.gd `gleaning`, kind `folk`) | north (path, 2 m, to coopers_yard), east (path, 2 m, to glowworm_lane) |
| `glowworm_lane` | -1, -14 | a sunken lane under the ducking pond's south rim (`woods`, about 1 m): the rutted lane (2.2 m) runs west to east between high banks crowded with 46 hazels (`bush_01`/`bush_02`, scale 0.9-1.4) and leaning oaks and birches (scale 1.0-1.5), more woods behind (oaks, birches and firs, 83 trees in all); 60 ferns, moss (30) and toadstools (12) on the banks, stumps (5) and fallen logs (3) in the wood behind; and low along the banks the glow-worms (14 small `flower_glow_01` and 8 `mushrooms_glow_01`). On summer nights the glow-worms are out all along the lane (events.gd `glow_worms`, kind `wisps`) | west (path, 2 m, to gleaners_field), east (path, 2 m, to mummers_green) |
| `mummers_green` | 0, -14 | a hamlet green above the valley of the Lode (`countryside`, about 2 m): the lane from Glow-worm Lane crosses it west to east to the Dyers' Yard and a path drops south to the Ferry Pool; north of the lane the Plough alehouse (`Building`, timber, chimney) with its hanging sign (`sign_tavern`), benches, a picnic table, barrels and planters, and two cottages with a beehive and a barrow; south of it the green itself, open turf round a great oak (`tree_oak_ancient`) with lanterns at its corners and a pump; oaks and bushes round the edges, daisies, clover and wild flowers. At Christmas, from dusk into the evening, the mummers play on the green (events.gd `mummers`, kind `folk`, `play`) | west (path, 2 m, to glowworm_lane), east (path, 2 m, to dyers_yard), south (path, 2 m, to ferry_pool) |
| `dyers_yard` | 1, -14 | the dye works on the valley side (`countryside`, about 1.5 m): the lane from Mummers' Green runs east to the Turf Maze; north of it the dye house (`Building`, timber, chimney) and before it a cobbled yard of four vats in a row (each a `cauldron` over a `fire_pit`), crocks of mordant (`urn_clay`), barrels of woad and madder, crates, a barrow and a cart; south of the lane the dyed cloth on four tenter frames and the fenced woad plot (`fence`, gate) planted in rows of wild flowers (58) and meadow flowers (30) for the yellow woad, a scarecrow among them; oaks, birches and bushes round the edges, grass, daisies and poppies. Every third day the vats are fired, smoke rising from two of them (events.gd `dyeing_day`, kind `forge`) | west (path, 2 m, to mummers_green), east (path, 2 m, to turf_maze) |
| `turf_maze` | 2, -14 | a low rise above the valley (`countryside`, 2-3.5 m) with an old maze cut in its turf: five rings of narrow bare path (radius 2-8.4 m, 0.7 m wide, surfaces without walks) round a little centre, each ring broken once, the breaks turning from north to south and back so the way in winds, and a short track from the lane to its mouth; the lane from the Dyers' Yard passes north of it and on east to Hurdle Copse; a runestone and a bench at the mouth, thorns and gorse about the rise, seven sheep, stones, daisies and clover. At Easter, by day, children run the maze (events.gd `maze_running`, kind `folk`, `play`) | west (path, 2 m, to dyers_yard), east (path, 2 m, to hurdle_copse) |
| `hurdle_copse` | 3, -14 | a hazel copse on a wooded rise above the tannery (`woods`, 1-4 m), cut in rotation under oak standards: the path from the Turf Maze comes in on the west and turns down south to the Tannery; west of the turn the hurdle makers' clearing with their hut (`shepherds_hut`), a fire, the cleaving post and stumps, hurdles leaning in stacks (short `fence` runs), bundles of rods (log piles) and a cart; 22 oaks and 14 birches over 70 hazel stools (bushes), ferns, foxgloves, moss and toadstools. Through the winter, by day, four men make hurdles in the clearing (events.gd `hurdle_making`, kind `folk`, `work`) | west (path, 2 m, to turf_maze), south (path, 2 m, to tannery) |
| `tannery` | 3, -15 | the tan yard by the spring where the Lode rises (`countryside`, 1-2 m): the path from Hurdle Copse comes down from the north and goes off west along the valley to the Eel Weir; the Lode (`lode`, 2 m) rises in a ring of stones under a willow east of the yard and runs west out of the tile; north of it the tan house (`Building`, timber, chimney) and before it on a cobbled yard the pits (eight `trough_water` in two rows), barrels of liquor, stacks of oak bark (log piles), the bark scale, a handcart and barrow; hides on two tenter frames across the river; reeds along the water, willows; south of the river oaks and willows, scrub and four cows (`cow_01`), grass, cow parsley and wild flowers | north (path, 2 m, to hurdle_copse), west (path, 2 m, to eel_weir) |
| `eel_weir` | 2, -15 | the eel weir on the Lode (`countryside`, about 0.6 m): the path from the Tannery runs west along the north bank to the Washing Place; a wattle weir (`fence`) slants across the river with eel traps (`eel_trap`, new: long wicker baskets) set in its gaps and more drying on the bank; the eel man's hut (`shepherds_hut`) and his boat (`boat_row`) drawn up on the bank, a fire, a lantern and a bench; reeds along the river (24), oaks and birches, three cows in the meadow, meadow flowers and cow parsley. On dark autumn nights three lanterns go along the bank to the traps (events.gd `eel_lanterns`, kind `procession`). Q at a trap looks for eels | east (path, 2 m, to tannery), west (path, 2 m, to washing_place) |
| `washing_place` | 1, -15 | the Lode's lower reach (`countryside`, 0-1 m, falling west to the Ferry Pool): the path from the Eel Weir runs west along the north bank to the pool, a short track going down to the water; along the bank six flat washing stones (`stepping_stone_01`), the copper (`cauldron`) on its fire, baskets (crates) and a tub, a bench; north of the path four drying frames (`tenter_frame`), a pump, logs and the little stone copper house (`Building`, chimney); reeds and willows along the river; south of it oaks and willows, scrub and four sheep; grass, daisies, parsley and clover. One morning a week the village washes linen here (events.gd `washing_day`, kind `folk`, `work`) | east (path, 2 m, to eel_weir), west (path, 2 m, to ferry_pool) |
| `ferry_pool` | 0, -15 | the broad pool the Lode spreads into (`countryside`, lake `ferry_pool`, water at -1.65 m): the path from the Washing Place runs along the north shore and up north to Mummers' Green; another goes round the west shore to the south side and out south (open); the ferryman's jetty (`jetty_01`) on the north shore with his punt moored, a second jetty facing it on the south shore, lanterns at both, a signpost; the ferryman's cottage (`Building`, chimney) above the north shore; reeds round the margin (34), lilies, ducks, seven willows and a birch on the banks | east (path, 2 m, to washing_place), north (path, 2 m, to mummers_green), south (path, 2 m) |
| `buzzard_scar` | -5, 3 | the north brow of Eagle Crag on the wild fells (`moor, countryside`, 17-26 m), where no one lives: the path comes up from the summit and goes on north to Cotton Moss, a branch going east over the moor; west of it the scar, a line of four crags (`crag()`, 60 boulders, scale 1.8-4.6) under the western fells with a `crag_face_01` slab on the biggest and their scree (`skirt()`) spilling east; on the open brow a walkers' cairn (`cairn_01`, new) where the paths part, two wind-bent birches and dead snags, bilberry and gorse (12 bushes), stones, moss and rough grass; heather in the moor's ground cover | south (path, 2 m, to eagle_crag), north (path, 2 m, to cotton_moss), east (path, 2 m, to grouse_moor) |
| `grouse_moor` | -4, 3 | open heather moor (`moor, countryside`, 12-19 m), falling gently east: the path from Buzzard Scar crosses it from the west and turns north up to Spout Gill, and a fainter track goes off east to the moor's edge (open); a big walkers' cairn on the crown (`cairn_01`, scale 1.25) and two lesser ones marking the way, a lone rowan (birch), grey stones and a few boulders lying in the heather, bilberry and gorse (16 bushes), heather in big clumps (`heather_01`, new, 22) and in the cover, rough grass | west (path, 2 m, to buzzard_scar), north (path, 2 m, to spout_gill), east (path, 2 m) |
| `cotton_moss` | -5, 4 | a blanket bog under the western fells (`moor, countryside`, about 14-16 m in the middle): the beck from Spout Gill (`spout`, 1.6 m) comes in at the east and winds west and north across the moss to Hollin Tarn; the path from Buzzard Scar crosses north to the tarn on old planks (`boardwalk_01`, 6) over the wettest stretch and stepping stones over the beck, a branch going east to the gill; five black peat pools ringed with low stones and moss, a bog oak (`log_fallen`) half out of the peat, dead birches standing in the wet (5), bog cotton (`cotton_grass_01`, new, 80) and heather. On autumn nights the bog lights wander over the pools (events.gd `moss_lights`, kind `wisps`) | south (path, 2 m, to buzzard_scar), north (path, 2 m, to hollin_tarn), east (path, 2 m, to spout_gill) |
| `spout_gill` | -4, 4 | a rocky ridge cut by a gill (`moor, countryside`, 13-18 m): the beck (`spout`, 1.4 m) rises at a spring among boulders under the pinewood and falls west in spouts between mossy boulders (two set beside each reach) to Cotton Moss; the path from Grouse Moor climbs north up the ridge to Windthrow Wood, crossing the beck on stepping stones, with a branch west along the beck to the moss; two more crags on the ridge, birches (8) for rowans and an oak on the gill sides, a fallen trunk over the beck upstream, ferns (30) and moss in the wet, bushes, heather | south (path, 2 m, to grouse_moor), north (path, 2 m, to windthrow_wood), west (path, 2 m, to cotton_moss) |
| `hollin_tarn` | -5, 5 | a cold tarn under the western fells (`moor, countryside`, lake `hollin_tarn`, water at 8.6 m, about 24 x 36 m): the beck from Cotton Moss comes in at the south; the only path is a deer trod along the east shore from the moss up to the Hind Fell; two crags of boulders fallen from the fell on the west shore with their scree, three boulders out in the water, hollies (`tree_yew_01`, 4) on the east and north shores kept back from the trod, the dead holly wood (`tree_dead_01`, 6) grey on the west, reeds round the margin, bog cotton at the inflow, bushes | south (path, 2 m, to cotton_moss), north (path, 2 m, to hind_fell) |
| `windthrow_wood` | -4, 5 | a wild pinewood on the slope above the tarn (`woods, moor`: the woods floor and cover, and wild like the fells, 12-20 m): old Scots pines (`tree_pine_scots`, new, 34 at scale 0.75-1.05) and a few firs, many blown down by the gales and left to lie (8 `log_fallen`, all one way, each with its root plate as a `boulder_03`), young birches (12) in the gaps, dead snags and stumps, ferns (40), moss, toadstools and heather; two deer among the trees; the path from Spout Gill climbs north through it to the Long Cairn, and the tarn below to the west has no way down. Q at a pine lays a hand on it | south (path, 2 m, to spout_gill), north (path, 2 m, to long_cairn) |
| `hind_fell` | -5, 6 | high open fell rising north and west to the world's edge (`moor, countryside`, 15-24 m): the deer trod from Hollin Tarn zigzags up the slope and goes east along the fell to the Long Cairn; a clitter of boulders strewn everywhere (50, scale 0.6-1.7) and two crags on the skyline, junipers (small firs, scale 0.25-0.4) and gorse crouched in their lee, a lone rowan, heather; five red hinds (`deer_01`) grazing in a loose herd west of the trod. On a clear night now and then, near midnight, the white hind shows as a pale light among the boulders (events.gd `white_hind`, kind `pulse`) | south (path, 2 m, to hollin_tarn), east (path, 2 m, to long_cairn) |
| `long_cairn` | -4, 6 | the ridge north of the pinewood (`moor, countryside`, 15-28 m): along its crown lies a great chambered cairn, a tapering mound of boulders some 20 m long (42, scale 1.0-2.4) from a low tail in the north-west to its high end in the south-east, where the passage stones (`dolmen`) open towards the midwinter sunrise between three kerb stones (`runestone`); fallen stones round it, a walkers' cairn further west on the ridge, stunted thorns, two dead snags, heather; the trod from the Hind Fell comes along the ridge from the west and goes down south to Windthrow Wood past the cairn's mouth. At midwinter, at a clear sunrise, the sun looks into the passage (events.gd `cairn_dawn`, kind `dawn`) | west (path, 2 m, to hind_fell), south (path, 2 m, to windthrow_wood) |
| `hanging_tarn` | 9, 2 | a cold tarn in a corrie under the mountain's north face, where nobody lives (`moor, countryside`, lake `hanging_tarn`, water at 14 m, about 32 x 28 m; the face rising to 38 m behind): three crags of great boulders on the corrie wall (`crag()`, scale up to 6), a `crag_face_01` slab on the biggest, their scree (`skirt()`) and fallen stones running down to the water and four boulders rolled out into it (83 boulders, 24 stones in all); the path comes up from High Force and goes on east, open, to the mountain's foot, past rocks and heather; bog cotton (24) on the north shore, heather (22), moss, a juniper; no beck out: the tarn drains through the scree to the head of the force | north (path, 2 m, to high_force), east (path, 2 m) |
| `high_force` | 9, 3 | the rock step below the corrie (`moor, countryside`, 12-19 m): the beck (`force_beck`, 1.4 m) rises at a spring ringed with mossy stones at the top of the step and falls north over it in a force between two crags (a `crag_face_01` slab on the step), boulders in the falling water, to Beaver Mere; the path from Hanging Tarn crosses the beck on stepping stones just above the fall and goes down north-west to the mere, a branch going east to the Frost Hollow; rowans and birches (6) on the rocks, ferns (34) and moss in the spray, scree, bilberry and heather. On a clear night now and then, round midnight, the moon makes a bow in the spray (events.gd `moonbow`, kind `pulse`) | south (path, 2 m, to hanging_tarn), north (path, 2 m, to beaver_mere), east (path, 2 m, to frost_hollow) |
| `beaver_mere` | 9, 4 | the beck from High Force held back by a beavers' dam into a still mere (`moor, countryside`, lake `beaver_mere`, water at 7 m, about 36 x 32 m): the dam of logs and brushwood (`log_fallen`, `log_pile_01`, five each) in a curve across the north shore, the beavers' lodge (`beaver_lodge`, new) in the shallows off the south-east shore, drowned birches standing grey in the water (`tree_dead_01`, 6), lilies and two ducks on the water, reeds (26) round the margin, gnawed stumps (10) and a felled birch on the shore, alders (willows) and birches standing; the path from High Force comes down the west shore and goes on north to the Clint Scar, a branch going along the south shore and over the inflowing beck on stepping stones east to the Peel Ruin. Q at the lodge watches for the beavers | south (path, 2 m, to high_force), north (path, 2 m, to clint_scar), east (path, 2 m, to peel_ruin) |
| `clint_scar` | 9, 5 | a pale limestone pavement north of the mere (`moor, countryside`, 8-13 m): clints laid edge to edge over the open middle and north (`limestone_pavement`, new, 71 at scale 1.0-1.15, sunk 0.4 m), split by grikes with ferns (36) in them, four great erratic boulders left perched on it; the beck out of the mere (`mere_out`, seeping out under the dam) and the beck down the Hazel Ghyll (`hazel_beck`, coming in from the east) both run onto it and go down a swallow hole ringed with rocks; the path from the mere crosses it east to the Hazel Ghyll; hawthorns (8), grass and stones. Q at a slab looks down into the grikes | south (path, 2 m, to beaver_mere), east (path, 2 m, to hazel_ghyll) |
| `hazel_ghyll` | 10, 5 | a steep ghyll of old hazels and ash trees (`woods, moor`, 9-22 m, rising east to the fells; wild, so no villagers): ash trees (oaks, 25) and birches (9) over a thick understorey of hazels (`shrub_01`, 24 at scale 1.2-1.8), bluebells, ferns (40), moss and toadstools; a little beck (`hazel_beck`, 1 m) rising among mossy rocks in the east and running down west to the Clint Scar, boulders down its course, a fallen trunk; the path from Raven Rigg goes down through it and over the beck on stepping stones south to the Peel Ruin, a branch going west to the clints | north (path, 2 m, to raven_rigg), west (path, 2 m, to clint_scar), south (path, 2 m, to peel_ruin) |
| `peel_ruin` | 10, 4 | a ruined pele tower on the slope east of the mere (`moor, countryside`, 8-22 m): the roofless square keep (`peel_ruin`, new, 11 m) with its doorway looking west down to the path, fallen stones at its foot, the lines of its barmkin wall as stones in the grass and two stubs of it (`wall_stone_01`), nettles and elders where the hall stood (`shrub_01`, bushes), an old ash (`tree_oak_ancient`) and two rowans, gorse and heather up the slope; the path from the Hazel Ghyll passes below it south to the Frost Hollow, a branch going west to Beaver Mere. Q at the tower looks up at it. Now and then near midnight one pale light goes slowly round its broken top (events.gd `grey_lady`, a `procession` of one with `lift` 11, round a closed loop with no `pause`) | north (path, 2 m, to hazel_ghyll), west (path, 2 m, to beaver_mere), south (path, 2 m, to frost_hollow) |
| `frost_hollow` | 10, 3 | a hollow at the mountain's foot where the cold air pools (`moor, countryside`, 11-31 m): frost-killed birches (`tree_dead_01`, 16) and thorns (bushes and `shrub_01`, 28) standing in its bottom with a few stumps and fallen trunks, stunted birches (5) a little higher, a crag of boulders come down off the mountain with its scree, heather (22) and bilberry up the sides; the path from the Peel Ruin crosses the bottom of the hollow and climbs west to High Force. On clear winter mornings the first sun lights the rimed thorns gold (events.gd `frost_dawn`, kind `dawn`) | north (path, 2 m, to peel_ruin), west (path, 2 m, to high_force) |
| `raven_rigg` | 10, 6 | a rocky ridge east of Deer Fell (`moor, countryside`, 13-25 m, rising east to the fells at the world's edge): three crags along its crest where the ravens nest (`crag()`, scale up to 6), a `crag_face_01` slab on the biggest, fallen stones below them (50 boulders, 15 stones in all), a walkers' cairn (`cairn_01`) where the track parts, a stunted rowan or two and dead snags, bilberry and gorse (14 bushes), heather (22); the path from Deer Fell crosses it and goes down south into the Hazel Ghyll, and a track goes north (open) | west (path, 2 m, to deer_fell), south (path, 2 m, to hazel_ghyll), north (path, 2 m, to engine_house) |
| `engine_house` | 10, 7 | the fellside north of Raven Rigg where a mine was worked out long ago (`moor, countryside`, 11-23 m, rising east; nobody lives in this valley): the roofless engine house (`engine_house_ruin`, new, 14 m, its chimney broken at the top) over the fallen-in shaft, a ring of stones and four low stubs of walling (`wall_stone_01`) round it; three grey spoil heaps tipped down the slope south-east of it (`crag()` of small boulders and stones with scree), an ore cart (`cart_hand`) left where it stopped, a rotten ladder and a fallen trunk; birches taking it back (32), heather (80), bracken (50), gorse and bilberry (28 bushes), foxgloves and stones; the track from Raven Rigg goes on north to the Broken Bridge, a branch going west to Nettle Garth. Q at the engine house looks into it. Every third night after dark small lights move round the shaft (events.gd `knockers`, kind `wisps`) | south (path, 2 m, to raven_rigg), north (path, 2 m, to broken_bridge), west (path, 2 m, to nettle_garth) |
| `nettle_garth` | 9, 7 | a sheltered shelf north of Blind Tarn's rim where a cottage was left empty (`moor, countryside`, 7-13 m, rising east): the roofless cottage (`cottage_ruin`, new) with its door to the path, a choked well (`well_stone`), an old wheelbarrow and a log pile; the garden wall down to six stubs (`wall_stone_01`) and fallen stones; the orchard gone wild east of it (five `tree_apple` out of line and a dead one); nettles and briar (`shrub_01`, bushes, 42 in all), foxgloves and wild flowers over the garden, birches and oaks seeded round about, bracken (40); the path from the Engine House passes the door and goes on north into the Alder Carr. Q at the cottage looks in | east (path, 2 m, to engine_house), north (path, 2 m, to alder_carr) |
| `broken_bridge` | 10, 8 | the beck coming down off the eastern fells through a rocky gorge (`moor, countryside`, 10-21 m, rising east): the beck (`broken_beck`, 1.6 m) rising at the top of the tile and running west, under the two broken ends of an old packhorse bridge (`bridge_broken`, new, the middle of its arch fallen into the water); three crags of great boulders either side of the gorge (`crag()`) with a `crag_face_01` slab, boulders in the water; the path from the Engine House fords the beck on stepping stones west of the gorge and climbs north to the Fallen Fold, a branch going west into the Alder Carr; rowans, birches and oaks on the rocks (23), ferns (80) and moss down the beck, heather (90), gorse and bilberry, boulders and stones on the open fell. Q at the bridge looks at it | south (path, 2 m, to engine_house), north (path, 2 m, to fallen_fold), west (path, 2 m, to alder_carr) |
| `alder_carr` | 9, 8 | a wet wood where the beck spreads out on its way to the mere (`woods, moor`, 3-12 m, falling north-west; wild, so no villagers): alders (willows, 40, scale 1.0-1.45) and birches (30) close together, the beck (`broken_beck`, on from the Broken Bridge) running north into the Drowned Hamlet with reeds along it and in the wet hollows (31), fallen trunks rotting (9) and stumps, ferns (50), moss (40), toadstools and two frogs; the path from Nettle Garth goes north through it to the mere, a branch climbing east to the Broken Bridge | south (path, 2 m, to nettle_garth), north (path, 2 m, to drowned_hamlet), east (path, 2 m, to broken_bridge) |
| `drowned_hamlet` | 9, 9 | a still mere that rose over a hamlet (`moor, countryside`, lake `drowned_hamlet`, water at 2.5 m, about 38 x 40 m): the church tower (`church_tower_ruin`, new, 14 m) standing alone out in the water, the stubs of cottage and churchyard walls (`wall_stone_01`, 9) along the shallows, two roofless cottages (`cottage_ruin`) at the water's edge on the west and north-east shores, drowned trees standing grey in the water (`tree_dead_01`, 4) and the old churchyard yew, a rotting boat pulled up on the shore, lilies and two ducks, reeds (30) round the margin; the beck from the Alder Carr comes in on the south; alders and birches on the shores, gorse, heather (50) and bracken up the slopes, a Scots pine; the path comes up from the Alder Carr over the beck by a plank footbridge (`footbridge_plank`) and round the east shore to the Fallen Fold and Osprey Crag, a branch going along the north-west shore to Wildcat Wood. Q from the shore listens for the bell. Now and then on a dry night near midnight a light swings round the belfry (events.gd `drowned_bell`, a `procession` of one with `lift` 11, round a closed loop just outside the tower's walls, no `pause`) | south (path, 2 m, to alder_carr), north (path, 2 m, to osprey_crag), east (path, 2 m, to fallen_fold), west (path, 2 m, to wildcat_wood) |
| `osprey_crag` | 9, 10 | the steep north shore of the drowned mere (`moor, countryside`, 5-19 m, rising north): a crag of great boulders over the water (`crag()`, 15 stones, scale up to 6.7) with a `crag_face_01` slab and a dead pine on its top where the ospreys nest, scree round it, two lesser crags; Scots pines (16) and junipers (small firs, 16) on the slope, heather (90), bracken (40), bilberry and gorse, boulders and stones; the path climbs from the mere round the west side and goes on north (open) over the rim | south (path, 2 m, to drowned_hamlet), north (path, 2 m, to sunken_head) |
| `wildcat_wood` | 8, 9 | a deep old wood north of Owl Wood, never felled (`woods, moor`, 3-11 m, rising north-west; wild, so no villagers): tall oaks close together (67, scale 1.2-1.65) and birches, four ancient hollow oaks (`tree_oak_ancient`, scale 1.4-1.7), five great fallen trunks (`log_fallen`, scale 1.4-1.8) rotting where they lay, a holly (yew), ferns (60), moss (40), toadstools and glowing caps; in a small clearing the ruined cell of a hermit: four broken low walls (`wall_stone_01`), his stone cross (`gravestone_03`) and his spring (`well_stone`); the path from Owl Wood goes on north (open), a branch going east down to the Drowned Hamlet. Some dry evenings a fire glows in the cell (events.gd `hermit_fire`, kind `fire`) | south (path, 2 m, to owl_wood), north (path, 2 m, to fallen_king), east (path, 2 m, to drowned_hamlet) |
| `fallen_fold` | 10, 9 | the high fellside east of the drowned mere (`moor, countryside`, 6-21 m, rising east to the fells at the world's edge): a shepherd's bothy fallen in (`cottage_ruin` at scale 0.75) with its doorway looking west to the mere and stones round it; its sheepfold a broken ring of walling (`wall_stone_01`, 8, four gaps where it is down) with tumbled stones round it and a rowan (birch) grown up in the middle; a crag of boulders up the slope, boulders and stones over the fell, bracken (110), heather (70), gorse and bilberry; the path from the mere slants up south to the Broken Bridge | west (path, 2 m, to drowned_hamlet), south (path, 2 m, to broken_bridge) |
| `fallen_king` | 8, 10 | a glade of bracken north of Wildcat Wood, the first of the lost realm (`moor, countryside`, 8-18 m, rising north; nobody lives here): a colossal stone king (`statue_fallen_king`, new, 9 m long) lying on his back where he toppled, crowned, his sword on his chest; his empty plinth (`crag_face_01`) a few steps off with fallen stones round it; bracken (110), foxgloves (16), oaks (18) and birches (16) round the glade with the wood closing in on the west, gorse and bilberry (20); the path from Wildcat Wood climbs past him north to Temple Hill, a branch going west to the Weeping Garden. Q at the king looks at him. On a clear night now and then a slow light wakes on his brow (events.gd `kings_watch`, kind `pulse`) | south (path, 2 m, to wildcat_wood), north (path, 2 m, to temple_hill), west (path, 2 m, to weeping_garden) |
| `weeping_garden` | 7, 10 | a sheltered hollow where a great house's walled garden was left to the wild (`moor, countryside`, 8-13 m): the house gone, its garden walls down to ten broken stretches (`wall_stone_01`); five weathered stone angels (`statue_angel_weathered`, new) bowed among brambles and long grass, a robed figure on a plinth (`statue_robed_plinth`), the dry fountain (`fountain_tiered`) choked with leaves, four broken urns (`urn_clay`) and a rotten bench (`bench_park`); yews (5) grown out of their shapes, briars and nettles (`shrub_01`, bushes, 34), foxgloves, poppies and wild flowers over the beds, ferns (50); birches and oaks (22) seeded round it; the path from the Fallen King comes in at the old gateway and goes north into Saints Ghyll. Q at an angel looks at her. Every third dry night small pale lights drift among the angels (events.gd `angel_lights`, kind `wisps`) | east (path, 2 m, to fallen_king), north (path, 2 m, to saints_ghyll) |
| `saints_ghyll` | 7, 11 | a wooded ravine (`woods, moor`, 10-17 m; wild, so no villagers): a little beck (`saints_beck`, 1.2 m) rising at a spring ringed with mossy stones and running down the west side between two crags of boulders (`crag()`, a `crag_face_01` slab), to sink in a swallow hole ringed with boulders; on a ledge of the west crag a forgotten saint (`statue_robed`, scale 0.8) looking out over the water; oaks (54) and birches (16) close overhead, ferns (70), moss (40), toadstools, fallen trunks and stumps, a lesser crag by the path; the path from the Weeping Garden goes up the ghyll north to Yew Hollow, a branch climbing east to Temple Hill | south (path, 2 m, to weeping_garden), north (path, 2 m, to yew_hollow), east (path, 2 m, to temple_hill) |
| `temple_hill` | 8, 11 | a round knoll crowned by the ruins of a temple (`moor, countryside`, 14-23 m): two rows of fluted columns (`column_broken`, new, 11, scale 0.75-1.0) either side of the old aisle, which the path now runs up, gaps where they have fallen and their drums lying in the grass (`boulder_02`, three lines of three); a god still on his plinth at the east end (`statue_robed_plinth`) and an obelisk at the west; fallen stones round the top, birches (8) where the floor was, heather (70), bracken (40), gorse and bilberry (24) down the slopes, old oaks, wild flowers and daisies; paths come up to it from all four sides, from the Fallen King, Saints Ghyll, the Sunken Head and Godstone Fell. Q at a column looks at it. On a clear midsummer morning the first sun shines down the colonnade (events.gd `temple_dawn`, kind `dawn`) | south (path, 2 m, to fallen_king), north (path, 2 m, to godstone_fell), west (path, 2 m, to saints_ghyll), east (path, 2 m, to sunken_head) |
| `sunken_head` | 9, 11 | a high bog on the shelf north of Osprey Crag (`moor, countryside`, 13-19 m, falling north to the tarn): a giant stone head (`statue_head_giant`, new, 3.5 m) sinking into the moss up to its chin, eyes closed, stones round it; cotton grass (170), sphagnum (moss, 90), rushes (`reeds_01`, 60) in the wet, heather (110) on the drier rises, bilberry and gorse (30), stunted birches (22) and dead snags (6); the path from Osprey Crag crosses the bog north to Heron Tarn, a branch going west to Temple Hill. Q at the head looks at it | south (path, 2 m, to osprey_crag), north (path, 2 m, to heron_tarn), west (path, 2 m, to temple_hill) |
| `yew_hollow` | 7, 12 | a dim hollow of ancient yews (`woods, moor`, 11-27 m, rising north and east; wild, so no villagers): yews close together (47, scale 1.1-1.7) and three ancient oaks (`tree_oak_ancient`, scale 1.15-1.3), little growing under them but moss (40), ferns, toadstools and glowing caps; among them a forgotten tomb (`crypt_02`) with two stone lions (`statue_lion`) worn faceless either side of its door, broken urns before it and gravestones (5) leaning in the needles; the open slope at the east end heather (70), bilberry and junipers; the path from Saints Ghyll climbs through the yews east to Godstone Fell, a branch going north up out of the hollow to the Warden Gate. Q at the tomb peers into it | south (path, 2 m, to saints_ghyll), east (path, 2 m, to godstone_fell), north (path, 2 m, to warden_gate) |
| `godstone_fell` | 8, 12 | the bare high summit of the lost realm (`moor, countryside`, 16-29 m): a forgotten horned god on his stone throne (`god_monument`, scale 0.8) looking south over the realm, two worn obelisks either side and a ring of offering stones at his feet, fallen stones round him; two crags of boulders, a cairn (`cairn_01`) by the path; nothing tall but a few wind-bent junipers (small firs), heather (150), bilberry and gorse (34), boulders and stones; the path from Yew Hollow climbs past him and down east to Heron Tarn, a branch going south to Temple Hill | west (path, 2 m, to yew_hollow), east (path, 2 m, to heron_tarn), south (path, 2 m, to temple_hill) |
| `heron_tarn` | 9, 12 | a still tarn under the northern fells (`moor, countryside`, lake `heron_tarn`, water at 12.5 m, about 30 x 38 m): a lone obelisk standing in the shallows on the east side and a robed statue (`statue_robed`) up to its waist in the water on the west, lilies (11) and reeds (36) round the margins, boulders along the shore; Scots pines (14) and birches (13) round the shore, two crags under the fells, heather (170) up the steep slopes, bilberry and gorse, cotton grass and stones; the path from the Sunken Head comes along the south-west shore and climbs west to Godstone Fell, a branch climbing north to the Arch Pass | south (path, 2 m, to sunken_head), west (path, 2 m, to godstone_fell), north (path, 2 m, to arch_pass) |
| `warden_gate` | 7, 13 | a saddle above Yew Hollow where the lost realm's northern wall crossed (`moor, countryside`, 17-24 m, rising north and west; wild, so no villagers): two tall stone guardians (`statue_guardian`, new, 6 m) either side of the gap, spears upright, looking south over the realm, broken gate columns (`column_broken`, 2) and fallen drums beside them; the wall down to four broken stretches (`wall_stone_01`) running east and west with tumbled stones; a crag of boulders on the south-west; birches (14) in the lee of the wall, junipers (small firs, 10), heather (120), bracken (40), bilberry and gorse (30), cotton grass; the path from Yew Hollow goes up through the gap north to the Delvers' Camp, a branch going east along the ridge to the Watchers. Q at a guardian looks up at him | south (path, 2 m, to yew_hollow), north (path, 2 m, to delvers_camp), east (path, 2 m, to watchers_ridge) |
| `watchers_ridge` | 8, 13 | a high windswept ridge (`moor, countryside`, 21-28 m, highest along the south; wild): four tall stone guardians (`statue_guardian`, scale 0.95-1.05) standing in a line along the crest, spears upright, looking south over the lost realm, stones round their feet; a cairn (`cairn_01`) on the top, two crags of boulders on the north slope; nothing tall but a few junipers (8) in the lee, heather (160), bilberry and gorse (30), cotton grass, moss, boulders and stones (58); the ridge path from the Warden Gate runs along the crest behind the guardians east to the Arch Pass, a branch going down north into Aqueduct Glen. Every fourth night, in the small hours, three lights go slowly along the line of guardians and back (events.gd `night_watch`, kind `procession`) | west (path, 2 m, to warden_gate), east (path, 2 m, to arch_pass), north (path, 2 m, to aqueduct_glen) |
| `arch_pass` | 9, 13 | the pass north of Heron Tarn where the realm's old road came over (`moor, countryside`, 15-25 m, rising west and north; wild): a ruined triumphal arch (`arch_ruin`, new, 9 m) beside the way, square to it, its top half fallen, a skirt of fallen blocks round its foot; three worn milestones (`obelisk`, scale 0.45) along the old road; two crags of boulders; birches (16) in the gullies, junipers (8), heather (110), bracken (60), bilberry and gorse (28), daisies and wild flowers in the turf; the path from Heron Tarn climbs over the pass west to the Watchers Ridge, branches going north to Sentinel Wood and east down to Hand Mere. Q at the arch looks at it | south (path, 2 m, to heron_tarn), west (path, 2 m, to watchers_ridge), north (path, 2 m, to sentinel_wood), east (path, 2 m, to hand_mere) |
| `hand_mere` | 10, 13 | a cold mere under the Beacon Scar (`moor, countryside`, lake `hand_mere`, water at 15.5 m, about 36 x 34 m): out in the water a colossal stone hand (`statue_hand_giant`, new, 5 m) reaching up from the deep, all that shows of a drowned colossus; lilies (8) and reeds (44) round the margins, boulders along the shore, two crags under the fells; Scots pines (9) and birches (14) on the shore, heather (150) up the slopes, cotton grass and stones; the path from the Arch Pass runs along the south shore east to the open rim, a branch climbing north to the Beacon Scar. Q at the hand looks out at it. On a clear night now and then a pale light wakes in its palm (events.gd `drowned_hand`, kind `pulse`, lifted 2.6 m) | west (path, 2 m, to arch_pass), north (path, 2 m, to beacon_scar) |
| `delvers_camp` | 7, 14 | a sheltered dell under the northern fells (`moor, countryside`, 19-31 m, rising steeply west) where a few delvers into the old realm have pitched their camp: three patched canvas tents (`tent_canvas`, new) round a fire ring (`fire_pit`), their doors to it, a log pile, three crates (one stacked), a hand cart (`cart_hand`), a table (`table_picnic`) under a lantern (`lamp_lantern`) and a cauldron; up the slope west their dig: a ring of stones round the trench, a robed statue (`statue_robed`) half dug out of it, column drums and two urns (`urn_clay`) lifted out beside it, a ladder (`ladder_step`) and a barrow; a crag of boulders; birches (16) and an oak round the dell, junipers (6), bracken (70), heather (100), bilberry and gorse (24), foxgloves and wild flowers; the path from the Warden Gate passes the camp and goes east into Aqueduct Glen, a branch climbing north up Rime Gill. Q at a tent looks in. By day when it is dry four delvers work at the dig (events.gd `delvers_dig`, kind `folk`); of an evening their fire is lit (`delvers_fire`) | south (path, 2 m, to warden_gate), east (path, 2 m, to aqueduct_glen), north (path, 2 m, to rime_gill) |
| `aqueduct_glen` | 8, 14 | a green glen under the northern fells (`moor, countryside`, 18-27 m, its floor running east-west; wild): a broken stretch of the realm's aqueduct (`aqueduct_ruin`, new, 16 m, four tall arches) striding down from the north slope across the glen, broken off at the floor with its fallen end round it; a little beck (`glen_beck`, 1.2 m) rising at a spring ringed with mossy stones, running east under the arches to sink in a swallow hole ringed with boulders; a willow, birches (10) and oaks (4) kept off the arches, reeds along the beck, a meadow of long grass and flowers (110) on the floor, bracken (60) and heather (90) up the sides, a crag of boulders on the south-west; the path from the Delvers' Camp runs down the glen east to Sentinel Wood, a branch climbing south to the Watchers Ridge and another north over the beck on stepping stones (`stepping_stone_01`, 5) to the Kings' Rest. Q at the aqueduct looks up at it | west (path, 2 m, to delvers_camp), east (path, 2 m, to sentinel_wood), south (path, 2 m, to watchers_ridge), north (path, 2 m, to kings_rest) |
| `sentinel_wood` | 9, 14 | a shelf of old Scots pines under the northern fells (`woods, moor`, 22-31 m, rising north and east; wild): tall pines (`tree_pine_scots`, 70, scale 1.0-1.5) close and dim, birches and firs (6), moss (60), bilberry (30), bracken (30), toadstools and glowing caps (12), a fallen trunk and a stump; among them a weathered wayside shrine (`wayside_shrine`) with a half ring of stones where the old road came through, and a lone stone guardian (`statue_guardian`, scale 0.9) green with moss, still watching the way; a crag of boulders; the path from Aqueduct Glen goes through the pines east to the Beacon Scar, a branch going down south to the Arch Pass | west (path, 2 m, to aqueduct_glen), east (path, 2 m, to beacon_scar), south (path, 2 m, to arch_pass) |
| `beacon_scar` | 10, 14 | a rocky scar above Hand Mere (`moor, countryside`, 20-33 m, rising north; wild): the old realm's beacon tower (`peel_ruin`, scale 0.8) broken against the sky, its top fallen, stones tumbled round its foot; three crags of boulders along the scar's edge, a cairn (`cairn_01`), boulders and scree (82 boulders and stones) over the east of the scar; nothing tall but wind-bent junipers (small firs, 22) and a few birches (5) down by the mere, heather (210), bilberry and gorse (29), cotton grass and moss; the path from Sentinel Wood climbs over the scar past the tower and goes down south to Hand Mere, a branch climbing north to the Mourners' Fell | west (path, 2 m, to sentinel_wood), south (path, 2 m, to hand_mere), north (path, 2 m, to mourners_fell) |
| `rime_gill` | 7, 15 | a steep wooded gill under the high fells (`woods, moor`, 24-33 m, falling south-west; wild): a cold beck (`rime_beck`, 1.2 m) rising at a spring ringed with mossy stones beside a lone runestone, running down the gill to sink in a swallow hole among boulders, boulders strewn along its bed; two crags of boulders on the west side; birches (25), oaks (9) and junipers (6) close in the gill, bracken (80), moss (46), heather (90), bilberry and gorse (24), foxgloves and mushrooms; the path from the Delvers' Camp climbs the gill north to the Broken Colossus, a branch going east to the Kings' Rest | south (path, 2 m, to delvers_camp), north (path, 2 m, to broken_colossus), east (path, 2 m, to kings_rest) |
| `kings_rest` | 8, 15 | a shelf of the fells above Aqueduct Glen (`moor, countryside`, 23-33 m, rising north and east; wild) where the realm's kings were laid: eight carved stone tombs (`sarcophagus_stone`, new, 2.6 m) in two rows in a burial ground whose walls are down to four broken stretches (`wall_stone_01`) and tumbled stones, lids cracked and askew; a crypt (`crypt_01`) at its head with a stone lion (`statue_lion`, scale 0.8) before its door; old yews (7) among and round the tombs, birches (13) below the shelf, junipers (6), bracken (70), heather (110), bilberry and gorse (22), a crag of boulders; the path from Aqueduct Glen climbs past the burial ground north to Cairn Moor, branches going west to Rime Gill and east to the Star Court. Q at a tomb looks at it. Every third night near midnight a pale light goes slowly along the rows (events.gd `kings_vigil`, kind `procession`) | south (path, 2 m, to aqueduct_glen), north (path, 2 m, to cairn_moor), west (path, 2 m, to rime_gill), east (path, 2 m, to star_court) |
| `star_court` | 9, 15 | the flat top of a high fell (`moor, countryside`, 27-34 m, falling south; wild) where the old realm watched the stars: a broken bronze armillary sphere (`armillary_ruin`, new, 3.5 m) on its pedestal in the middle, a ring of standing stones (`runestone`, 9, scale 1.1-1.4) round it, three cracked paving slabs (`limestone_pavement`), two obelisks at the court's gates; two crags of boulders; nothing tall but a few junipers (8), heather (150), bilberry and gorse (24), cotton grass (27), moss, boulders and stones (39); the path from the Kings' Rest crosses the court east to the Mourners' Fell. Q at the sphere looks at it. On clear nights small green lights drift among the stones (events.gd `star_motes`, kind `wisps`) | west (path, 2 m, to kings_rest), east (path, 2 m, to mourners_fell) |
| `mourners_fell` | 10, 15 | a bare fell top above the Beacon Scar (`moor, countryside`, 28-36 m; wild): an old dolmen (`dolmen`) with seven stone mourners (`statue_mourner`, new, 2 m) kneeling round it in a ring, hooded heads bowed toward it; a dead tree, two crags of boulders, boulders and stones over the east (58); junipers (small firs, 20), heather (170), bilberry and gorse (26), cotton grass (39); the path from the Beacon Scar climbs past the mourners west to the Star Court, a branch going north to Chapel Rigg. Q at a mourner looks at her. Every seventh evening candles burn at the mourners' knees (events.gd `mourners_candles`, kind `candles`) | south (path, 2 m, to beacon_scar), west (path, 2 m, to star_court), north (path, 2 m, to chapel_rigg) |
| `broken_colossus` | 7, 16 | a shoulder of the fell above Rime Gill (`moor, countryside`, 29-42 m, rising steeply north and west; wild) where a colossus of a forgotten king stood: only his legs (`statue_legs_colossal`, new, 8 m) still stand on their plinth, broken off above the knee, a skirt of fallen stones round them; his head (`statue_head_giant`) lies face up in the heather below and six great blocks of his body (`boulder_02`) lie strewn down the slope; two crags of boulders; junipers (12), birches (9) in the lee, heather (160), bracken (30), bilberry and gorse (26), cotton grass; the path from Rime Gill passes below him east to Cairn Moor. Q at the legs looks up at him. At midsummer the first sun shines between his legs (events.gd `colossus_dawn`, kind `dawn`) | south (path, 2 m, to rime_gill), east (path, 2 m, to cairn_moor) |
| `cairn_moor` | 8, 16 | an open moor on the fell tops (`moor`, 30-40 m; wild, no trees at all): a great cairn (`cairn_01`, scale 1.8) on the north and eight smaller cairns scattered over the moor, a holed stone (`holed_stone`) and a runestone by the way, a crag of boulders in the south-east; heather (200), cotton grass (35), moss (24), bilberry and gorse (20), boulders and stones (55); the path from the Broken Colossus crosses the moor east to Lions Tarn, a branch coming up south from the Kings' Rest | west (path, 2 m, to broken_colossus), east (path, 2 m, to lions_tarn), south (path, 2 m, to kings_rest) |
| `lions_tarn` | 9, 16 | a cold tarn in a high hollow of the fells (`moor, countryside`, lake `lions_tarn`, water at 28.5 m, about 40 x 30 m): two worn stone lions (`statue_lion`, scale 1.8) keeping the north shore where the old road came down to the water, its paving (`limestone_pavement`, 4) going into the shallows, and out in the water before them a pillared archway (`archway_pillared`) standing alone, a water gate to nowhere; reeds (40) and water lilies (15) in the margins, boulders on the shore, two crags of boulders, birches (11), Scots pines (2) and junipers (3) on the slopes, heather (150), cotton grass; the path from Cairn Moor runs along the north shore between the lions and the slope east to Chapel Rigg. Now and then on a clear night the lions' eyes glow (events.gd `lions_eyes`, kind `pulse`) | west (path, 2 m, to cairn_moor), east (path, 2 m, to chapel_rigg) |
| `chapel_rigg` | 10, 16 | a wooded rigg on the fell tops (`woods, moor`, 30-40 m; wild): a lost chapel, its tower (`church_tower_ruin`, scale 0.7) still standing, its nave down to three broken stretches of wall (`wall_stone_01`); a robed statue on its plinth (`statue_robed_plinth`, scale 0.8) and seven gravestones (`gravestone_03/04/05`) in the old graveyard; birches (35), oaks (9) and firs (10) close round it, glowing mushrooms under the trees, bracken (90), heather (70), foxgloves (24), shrubs, a crag of boulders; the path from Lions Tarn passes the chapel and goes down south to the Mourners' Fell | west (path, 2 m, to lions_tarn), south (path, 2 m, to mourners_fell) |
| `park_lodge` | 7, -12 | where the old drive from the Topiary Cottage enters the lost mansion's park (`countryside`, 1.5-2.6 m, level): two broken gate piers (`column_broken`, scale 0.75) either side of the drive with stubs of wall (`wall_stone_01`) and a fallen iron railing in the grass, the gates gone; inside them the lodge (a stone `Building` with a chimney) where an old keeper still lives, his garden fenced off the drive (`fence`, a gate to the lodge path) with a bench by the door, three skeps (`beehive_skep`), a water butt, a log pile and rows of greens; the lime walk, two lines of old oaks (`tree_oak_02`, 9, scale 1.05-1.3) along the drive going east; rough parkland round about, oaks (9), ancient oaks (4) and birches, thorn scrub (40), long grass and clover, seven sheep come over from the common, a fallen trunk; a lantern on its post by the drive | west (path, 2 m, to topiary_cottage), east (path, 2 m, to masons_yard) |
| `masons_yard` | 8, -12 | a monumental masons' yard on level ground by the old drive (`countryside`, 2-3 m), where the headstones for God's Acre are cut: the drive runs west to east past it; the yard (a dirt patch) on the south side with the masons' timber shed (a `Building`) and a ladder against it; finished headstones (`gravestone_01`, `_02`, `_03`, seven) leaning in a row waiting to go up to the acre, a chest tomb being carved (`gravestone_04`), the bench (`table_picnic`) and an anvil, stacked stone (`bricks_stack`, three, two piled), column drums (`column_broken`) for a plinth, a robed statue on its plinth and an angel finished, a hand cart with a stone on it, a barrow, crates (one stacked), a barrel and a trough, chips of stone (16 `stones_01`); oaks (25) shading it and in a copse on the empty ground south and west, birches (6), thorn scrub (43), long grass, poppies and meadow flowers, two fallen trunks; a fingerpost where the drive comes in. In daylight when it is dry the masons are at work (events.gd `masons_work`, kind `folk`) | west (path, 2 m, to park_lodge), east (path, 2 m, to owlet_wood) |
| `gods_acre` | 9, -11 | the great graveyard on its knoll below the lost mansion (`countryside`, 3-4.5 m, the crown in the middle), inside a dry-stone wall (`wall`, three runs) round nearly the whole tile, with open gaps where the paths come through, north (from the sunken garden), east (to the orangery) and south (to the owlet wood): rows of old headstones across the whole yard on a jittered 2 x 2.5 m grid, leaning a little (86: `gravestone_01` 36, `_03` slate 31, `_02` Celtic crosses 15, wooden crosses `_05` at the poor south end), chest tombs (`gravestone_04`, six), three railed plots (`fence_iron_01` round a robed statue, a mourner and a chest tomb), weeping angels (`statue_angel_weathered`, six, two at the mausoleum steps) and kneeling mourners (`statue_mourner`, three); on the crown the domed mausoleum of the mansion's lords (`mausoleum_domed`, new, 7 m, facing the path down a cobbled walk) with urns and an `obelisk` before it, a carved king's tomb (`sarcophagus_stone`) by it; the old families' vaults against the walls (`crypt_01` and `crypt_02`, two each); the watchman's stone hut (a `Building` with a chimney) by the north gate with his lantern post, bench, barrow and barrel; dark yews (10) and oaks inside and round the wall, moss (30), ferns, long grass, cow parsley and wild flowers among the graves, toadstools. Q at the mausoleum looks at it. Every other night, late, the watchman's lantern goes slowly round the paths among the graves (events.gd `watchmans_round`, a `procession` of one) | north (path, 2 m, to sunken_garden), south (path, 2 m, to owlet_wood), east (path, 2 m, to old_orangery) |
| `owlet_wood` | 9, -12 | a dark wood below the graveyard (`woods`, 2.5-7 m, rising south-east): close tall yews (30), oaks (37) and firs (25), scale 1.2-1.7; the path from the Masons' Yard goes through it east to Gallows Heath, and a branch climbs north to God's Acre's south gate; halfway along a small clearing round the owl oak (`tree_oak_ancient`, scale 1.5) with owls (`owl_01`) on a fallen trunk and the stumps round it, foxgloves in the light; two spirit lanterns, glowing toadstools (26) and pale ones (18) in the dark under the yews, fallen trunks (7), stumps (10), ferns (70), moss (40), a dead tree and bushes | west (path, 2 m, to masons_yard), east (path, 2 m, to gallows_heath), north (path, 2 m, to gods_acre) |
| `gallows_heath` | 10, -12 | a bleak heathy rise in the south-east corner of the park (`moor, countryside`, 4-12 m, rising south-east): the path from the Owlet Wood climbs to a crossways with a leaning fingerpost (`signpost_crossroads`) and a wayside shrine on the way up; one way goes north down to the Old Orangery, and two go on east and south out over the empty heath (open); on a hummock above the crossways the old gibbet (`gibbet`, new, 4.5 m) in its cairn, the chain hanging empty, stones heaped round its foot; heather everywhere (170), gorse (60), a wind-bent copse of Scots pines (13) and birches (12) on the rise to the south-east, dead thorns (6), boulders (13) and loose stones, bog cotton. Q at the gibbet looks at it. Now and then in the small hours pale lights drift round it (events.gd `gibbet_light`, kind `wisps`) | west (path, 2 m, to owlet_wood), east (path, 2 m, to shepherds_bield), north (path, 2 m, to old_orangery), south (path, 2 m, to springhead) |
| `old_orangery` | 10, -11 | the slope above the mere (`countryside`, 0-8 m, falling north) where the lost mansion's orangery stands empty (`orangery_ruin`, new, 12 m long: stone walls with tall arched windows, its glass roof still on but clouded and cracked), its long side to the water: before it the old terrace, a cobbled walk from the path to its front, a dry fountain (`fountain`), two robed statues on plinths, an ornate bench, urns (three) and overgrown box (shrubs); the orangery spring (`orangery_spring`, 1 m) rises in a ring of mossy stones below the path and runs north down a little dell into Temple Mere; five gone-wild apple trees (`tree_apple`) below the terrace, birches and oaks (25) and a few firs thickening into a wood along the world's edge on the east, brambles (34), ferns, foxgloves and long grass; the path from God's Acre comes in on the west and goes on north-east down to the mere, a branch climbing south to Gallows Heath. Q at the orangery looks into it | west (path, 2 m, to gods_acre), north (path, 2 m, to temple_mere), south (path, 2 m, to gallows_heath) |
| `temple_mere` | 10, -10 | the lost mansion's ornamental mere in its hollow (`countryside`, `terrain.lakes` `temple_mere`, the water at -0.7 m, about 28 x 32 m, 0.8 m deep), gone to reeds (37 clumps round the margin) and lilies (8): the path from the Old Orangery comes up the east shore past the temple, a ruined round rotunda (`rotunda_ruin`, new, 7 m, half its dome fallen) standing at the water's edge with a cobbled way to its steps and two column drums fallen on the shore, and climbs north-west to the Deer Lawn; a short way goes down to the old landing, a jetty (`jetty_01`) with the estate's rowing boat tied alongside, a bench and a lantern by the path; the orangery spring runs in from the south; willows (6) leaning over the west and south shores, birches (14) and oaks (6) to the wooded edge on the east, bushes, three ducks and a frog. Q at the temple looks at it. On midsummer evenings when it is dry a line of lanterns goes round the east shore past the temple and out along the landing (events.gd `temple_lanterns`, a `procession`) | south (path, 2 m, to old_orangery), north (path, 2 m, to deer_lawn) |
| `deer_lawn` | 10, -9 | an open lawn of the old deer park east of the Dew Pond (`countryside`, 0.6-7 m, rising north-east), under the field of the fallen star: the path from Starfall comes down across it to the mere; five ancient oaks (`tree_oak_ancient`, scale 1.2-1.5) standing apart, a bench under one looking down to the mere; a herd of deer (`deer_01`, ten) grazing in the open and under the trees, hay put out for them and a stone trough; the old park pale (a rail `fence`) along the east side with oaks and firs beyond it; birches and oaks, bracken (40) and thorn at the edges, the lawn kept short with clover and daisies (93) and toadstools | north (path, 2 m, to starfall), south (path, 2 m, to temple_mere) |
| `springhead` | 10, -13 | the hillside south of Gallows Heath where the beck rises (`moor, countryside`, 6-11 m, rising east; wild, so no villagers): the spring wells up in a ring of mossy stones (`stones_01`, 8) under a rowan (a small birch) with moss and a boulder by it, and the beck (`springhead_beck`, 1 m) runs west down the hill to the Hazel Gill; the path down from the heath passes above the spring and crosses the young beck on stepping stones (`stepping_stone_01`), going on south-west to the gill, a branch climbing east to the Corbie Crags; mossy boulders (12), ferns (30), moss and foxgloves along the water, a few reeds; birches (13) and oaks on the slope, Scots pines (4) and dead thorns higher up, gorse and bracken (bushes, 24), heather (90), cotton grass | north (path, 2 m, to gallows_heath), west (path, 2 m, to hazel_gill), east (path, 2 m, to corbie_crags) |
| `hazel_gill` | 9, -13 | the beck's little ravine below the Springhead (`woods`, 3-7 m, falling west; wild, so no villagers): a close wood of hazel coppice (bushes and shrubs, 70, scale 1.0-1.6) under oaks (23, scale 1.0-1.4) and birches; the beck (`springhead_beck`, on from the Springhead, 1.2 m) runs west through it to Sawyers' Dell, and the path from the Springhead crosses it by a plank footbridge (`footbridge_plank`) in the middle of the wood; mossy boulders (12) and stones in and by the water, ferns (50) and moss (30) on the banks, bluebells (wild flowers, 34) and foxgloves under the hazels, toadstools (10), two fallen trunks | east (path, 2 m, to springhead), west (path, 2 m, to sawyers_dell) |
| `sawyers_dell` | 8, -13 | a dell in the oakwood south of the Masons' Yard (`woods, countryside`, 1-3.5 m, falling south-west) where a pair of sawyers work: north of the path a clearing with the saw pit trestle (`saw_trestle`, new) and its trunk half sawn, two more felled trunks (`log_fallen`) waiting by it, a barrow, log piles (3) and stumps all round (15); the sawyers' timber hut (a `Building` with a chimney) with a barrel and crates at the door, a hand cart, a fire pit with stump seats; the beck (`springhead_beck`, on from the Hazel Gill) crosses the south of the dell and the path south crosses it by a plank footbridge (`footbridge_plank`); oaks close round (35, scale 1.0-1.45), birches, a holly (yew), hazel and holly (bushes and shrubs, 34), ferns (40), foxgloves. Q at the trestle looks at the saw pit. By day when it is dry the sawyers are at the pit (events.gd `sawyers_work`, kind `folk`) | west (path, 2 m, to gorse_common), east (path, 2 m, to hazel_gill), south (path, 2 m, to bramble_dene) |
| `bramble_dene` | 8, -14 | the beck's lower valley below Sawyers' Dell (`woods, countryside`, -0.5-2.8 m, falling west; wild, so no villagers), thick with bramble (bushes, 110, scale 0.8-1.4) and thorn: the beck (`springhead_beck`, 1.3 m) comes in on the north and runs south-west to the Kingfisher Pool, alders (willows, 7) and reeds along it, an old oak fallen right across it (`log_fallen`, scale 1.5) with its stump on the bank; the path from the dell comes down from the north and turns west, crossing the beck on stepping stones (`stepping_stone_01`) to the pool, a branch going east (open); hawthorns (small oaks, 12), oaks (6), dead thorns (5), shrubs, ferns (24), cow parsley, a fox | north (path, 2 m, to sawyers_dell), west (path, 2 m, to kingfisher_pool), east (path, 2 m) |
| `kingfisher_pool` | 7, -14 | a still pool in a hollow below Gorse Common (`countryside`, lake `kingfisher_pool`, water at -1.0 m, about 44 x 32 m; wild, so no villagers), where the beck (`springhead_beck`) from the Bramble Dene comes in on the east and ends: at its mouth the kingfisher's bank, a low bank of stones and roots (`boulder_02`, 4, and a stump); willows (7) leaning over the water, kept back off the path, one fallen out into the pool off the west shore (`log_fallen`) by its stump; reeds round the margin (124), lilies (9) and three ducks on the water, a frog, cotton grass on the wet edge; the path from the common comes down on the north and goes on east to the dene, and a path goes all the way round the pool, crossing the beck on stepping stones (`stepping_stone_01`), with a way out west (open); birches, oaks, bushes and meadow round about | north (path, 2 m, to gorse_common), east (path, 2 m, to bramble_dene), west (path, 2 m) |
| `gorse_common` | 7, -13 | a gentle open common below the Park Lodge (`moor, countryside`, 0.3-2.6 m, falling south to the pool; wild, so no villagers): gorse (`bush_02`, 55) and broom (shrubs, 35) in clumps with heather (110) between and short grass, daisies and clover the rabbits keep cropped; the path from the Lavender Still crosses it east to Sawyers' Dell, a branch going south down to the Kingfisher Pool; a lone old hawthorn (a small gnarled oak) at the fork, the warren on a bank to the north-east with stones turned up round the burrows (9) and five rabbits about, two dead thorns, a few birches (6) | west (path, 2 m, to lavender_still), east (path, 2 m, to sawyers_dell), south (path, 2 m, to kingfisher_pool) |
| `corbie_crags` | 11, -13 | the high corner of the world (`moor`, 10-14 m, rising to a crown in the east; wild, so no villagers): five crags of great grey boulders (`crag()`, 60 stones in all) where the ravens nest, a granite slab (`crag_face_01`, scale 1.3) crowning the biggest, scree and fallen stones round the three biggest, stunted thorns (dead trees, 4), rowans (birches, 6) and Scots pines in the clefts; the path from the Springhead climbs in on the west and goes on north to the Shepherds' Bield, and a loop climbs east over the crown past a cairn (`cairn_01`) with the long view over the valley; heather (140), bilberry (bushes, 26), cotton grass, moss and stones. Q at the cairn adds a stone | west (path, 2 m, to springhead), north (path, 2 m, to shepherds_bield) |
| `shepherds_bield` | 11, -12 | the high pasture east of Gallows Heath (`moor, countryside`, 6-13 m, rising south-east) where the shepherds keep their flock: the bield, a curved dry-stone wall (`wall`) the sheep shelter behind out of the west wind, a hearth (`fire_pit_hearth`) and a bale in its lee; south of it the lambing pens, two squares of wattle hurdles (`hurdle_wattle`, new, 16 at scale 1.5) with ewes and lambs (small sheep) in them, three spare hurdles stacked by them, a trough and hay; the shepherds' wheeled hut (`shepherds_hut`) by the path with a lantern on its step, a ladder and a barrel; the path from the heath comes in on the west and goes south to the Corbie Crags; the flock (25 sheep) on the short turf, a few thorns, oaks and rowans, gorse, heather (60) on the higher ground, daisies and clover. Q at a hurdle looks at the lambing pens. At lambing time, late winter into spring, the shepherds keep watch by a fire in the bield of a dry night (events.gd `shepherds_watch`, kind `fire`) | west (path, 2 m, to gallows_heath), south (path, 2 m, to corbie_crags) |
