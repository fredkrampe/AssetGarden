extends CanvasLayer
## Photo mode and the album (world.gd adds this when walking). C raises the camera: a viewfinder, the mouse wheel
## zooms (up to ZOOM_MAX times, the look slowing to match), a left click takes the picture, C lowers it again. A
## photo is saved as a JPEG in user://photos/ (without the viewfinder or any note on the screen), and a little
## print of it slides in.
##
## The album (V) is a list of shots to get (SHOTS): a fox at dusk, sheep in the fog, the beacons lit, the
## windmill at sunset. A photo gets a shot when what it asks for is in the frame (inside its edges),
## near enough (the zoom counts: at 3x a thing 60 m off counts as 20 m), not hidden behind anything, at the right
## hour and in the right weather (and for some, at the right time of year: an oak in full autumn colour, the
## village under snow, a fox on snow); some want several in the frame. One photo can get several shots. The album
## shows each shot got as its photo, with when and where, and a hint for the rest; Left and Right turn its
## pages, O opens the photos folder.
##
## What it can see: the wildlife on show (sightings() of critters.gd, beasts.gd, birds.gd), the villagers and
## sheep and the timed events (photo_subjects() of folk.gd and events.gd), landmarks placed in the sections
## (by asset id), the houses (the sections' Buildings) and the lakes (world.json). What has been got is kept in
## user://photos.json.

const SAVE := "user://photos.json"
const DIR := "user://photos"
const ZOOM_MAX := 5.0
const ZOOM_STEP := 1.15
const BASE_FOV := 75.0
const EDGE_IN := 0.06  # a subject must be this share of the frame in from its edges
const CLEAR_M := 0.6  # a ray stopping this near the subject is not blocked (its own perch)
const CROWN_SHRINK := 0.7  # a tree's leaves block the view inside this share of their bounding box
const CROWN_CELL_M := 24.0
const CROWN_FROM := 0.35  # a tree in one piece has its leaves from this share of its height up
const MIN_SPAN := 0.12  # a landmark must be in the frame from its foot to its top, at least this share of its height
const MAX_RAYS := 120
const PRINT_S := 3.5
const FADE_S := 0.18
const BG := Color(0.05, 0.07, 0.06, 0.74)
const EDGE := Color(1.0, 1.0, 1.0, 0.10)
const TITLE := Color(0.97, 0.94, 0.86)
const SUBTLE := Color(0.72, 0.74, 0.70)
const GOT := Color(0.86, 0.74, 0.48)
const NOT_GOT := Color(0.6, 0.62, 0.58)
const HEAD := Color(0.55, 0.70, 0.58)
const THUMB := Vector2(144, 81)

const SEASONS := preload("res://world/seasons.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const PAGES := ["Wildlife", "People and flocks", "Happenings", "Places", "Seasons", "Feasts and fairs"]
## id, page, name, what (a sightings kind; "prop:<asset ids>"; "event:<id>"; "lake"; "village": the houses), how
## near (m, after the zoom), how many in the frame, hours (from, to, a midsummer's: today's sunrise and sunset laid
## over them, daylight.gd solar; Vector2.ZERO any), weather ("" any), hint;
## and optionally the time of year it wants (_season_ok): {"season": name, a seasons.gd at() key (with world.gd's
## "snow_now"): at least this much, "-" and a key: at most this much}.
const SHOTS := [
	["deer_dawn", 0, "Deer at dawn", "deer", 60.0, 1, Vector2(4.8, 8.5), "", "At the edge of the woods as the sun comes up."],
	["fox_dusk", 0, "A fox at dusk", "fox", 30.0, 1, Vector2(18.5, 23.5), "", "Along the hedges and walls as the light goes."],
	["owl", 0, "The barn owl", "owl", 25.0, 1, Vector2.ZERO, "", "On a post or a stone at night. Zoom in before it flies."],
	["ducks", 0, "Ducks on the water", "duck", 40.0, 2, Vector2.ZERO, "", "Two or more in one picture."],
	["fish", 0, "A fish leaping", "fish", 30.0, 1, Vector2.ZERO, "", "Watch a lake by day and be quick."],
	["bats", 0, "Bats at dusk", "bat", 40.0, 1, Vector2.ZERO, "", "Over the roofs as night falls."],
	["butterfly", 0, "A butterfly, close up", "butterfly", 4.0, 1, Vector2.ZERO, "", "Get near the flowers in sunshine, or zoom right in."],
	["fireflies", 0, "Fireflies over the grass", "firefly", 25.0, 3, Vector2.ZERO, "", "Three or more, after dusk."],
	["rabbit", 0, "A rabbit before it bolts", "rabbit", 12.0, 1, Vector2.ZERO, "", "Near enough to see its whiskers."],
	["squirrel", 0, "A squirrel", "squirrel", 15.0, 1, Vector2.ZERO, "", "Round the trees by day."],
	["wisp", 0, "A will-o'-the-wisp", "wisp", 25.0, 1, Vector2.ZERO, "", "At the mystic places at night."],
	["dragon", 0, "The dragon", "dragon", 5000.0, 1, Vector2.ZERO, "", "Over the mountain in the east, very rarely. Zoom all the way."],
	["sheep_fog", 1, "Sheep in the fog", "sheep", 30.0, 1, Vector2.ZERO, "fog", "On a foggy day in the fields."],
	["flock", 1, "A flock grazing", "sheep", 40.0, 4, Vector2.ZERO, "", "Four or more sheep in one picture."],
	["talking", 1, "Neighbours talking", "talking", 20.0, 2, Vector2.ZERO, "", "Two villagers who have stopped to talk."],
	["resting", 1, "A rest on a bench", "sitting", 20.0, 1, Vector2.ZERO, "", "Someone sitting a while on a bench."],
	["evening_walk", 1, "Walking home at evening", "villager", 30.0, 1, Vector2(18.5, 20.6), "", "Villagers on the paths as the sun sets."],
	["bonfire", 2, "The bonfire", "event:bonfire", 120.0, 1, Vector2.ZERO, "", "On Bonfire Hill, every third night."],
	["beacons", 2, "The beacons lit", "event:beacons", 400.0, 1, Vector2.ZERO, "", "On the high places, nine to eleven on dry nights."],
	["bloomery", 2, "The bloomery at work", "event:bloomery", 50.0, 1, Vector2.ZERO, "", "By day, when it is dry."],
	["star", 2, "The star wakes", "event:star", 90.0, 1, Vector2.ZERO, "", "Where the star fell, on clear nights round midnight."],
	["fairy_dance", 2, "The fairy dance", "event:fairy_dance", 40.0, 1, Vector2.ZERO, "", "In the ring of toadstools near midnight."],
	["procession", 2, "The procession", "event:procession", 45.0, 1, Vector2.ZERO, "", "Past midnight, on the Corpse Road."],
	["dawn_circle", 2, "Dawn at the Stone Circle", "event:dawn", 60.0, 1, Vector2.ZERO, "", "At sunrise, on a clear morning."],
	["lantern_men", 2, "The lantern men", "event:lantern_men", 50.0, 1, Vector2.ZERO, "", "Over Lantern Moss, at night."],
	["windmill_sunset", 3, "The windmill at sunset", "prop:windmill,windmill_capped", 120.0, 1, Vector2(19.0, 20.8), "", "As the sun goes down behind it."],
	["chapel_fog", 3, "The chapel in the fog", "prop:chapel", 60.0, 1, Vector2.ZERO, "fog", "On a foggy day."],
	["oak_night", 3, "The ancient oak at night", "prop:tree_oak_ancient", 60.0, 1, Vector2(21.0, 4.5), "", "By moonlight."],
	["watermill", 3, "The watermill", "prop:watermill", 60.0, 1, Vector2.ZERO, "", "Its wheel by the stream."],
	["rain_lake", 3, "Rain on the water", "lake", 50.0, 1, Vector2.ZERO, "rain", "A lake, in the rain."],
	["oak_autumn", 4, "An oak in autumn colour", "prop:tree_oak_01,tree_oak_02,tree_oak_ancient", 50.0, 1, Vector2.ZERO, "",
		"In autumn, when an oak has turned russet and gold, before its leaves fall.", {"autumn": 0.85, "-bare": 0.4}],
	["spring_leaves", 4, "The first spring leaves", "prop:tree_birch_01,tree_birch_02,tree_oak_01,tree_oak_02", 25.0, 1,
		Vector2.ZERO, "", "In spring, near a birch or an oak coming into fresh green leaf.", {"spring": 0.7}],
	["snowy_village", 4, "The village under snow", "village", 80.0, 3, Vector2.ZERO, "",
		"Three or more houses in one picture, with snow lying on the roofs.", {"snow_now": 0.5}],
	["fox_snow", 4, "A fox on snow", "fox", 30.0, 1, Vector2.ZERO, "", "When snow lies, along the hedges from dusk.",
		{"snow_now": 0.4}],
	["frozen_lake", 4, "The frozen lake", "lake", 50.0, 1, Vector2.ZERO, "", "In deep winter, when the water has frozen over.",
		{"ice": 0.8}],
	["geese", 4, "Geese going over", "goose", 220.0, 3, Vector2.ZERO, "", "Three or more of a skein, in autumn. Zoom in."],
	["robin", 4, "A robin, close up", "robin", 6.0, 1, Vector2.ZERO, "", "In winter, on a hedge or a fence post."],
	["hedgehog", 4, "A hedgehog", "hedgehog", 6.0, 1, Vector2.ZERO, "", "Along the hedges at night, spring to autumn."],
	["lambing", 5, "Lambing time", "event:lambing", 45.0, 1, Vector2.ZERO, "", "At the sheepfold, in spring."],
	["haymaking", 5, "Haymaking", "event:haymaking", 70.0, 1, Vector2.ZERO, "", "In the hay meadows, in high summer."],
	["harvest_supper", 5, "The harvest supper", "event:harvest_supper", 40.0, 1, Vector2.ZERO, "", "Before the tithe barn, at summer's end."],
	["fireworks", 5, "Bonfire night", "event:bonfire_night", 200.0, 1, Vector2.ZERO, "", "On Bonfire Hill, one week in autumn."],
	["carols", 5, "The carol singers", "event:carols", 25.0, 1, Vector2.ZERO, "", "At Clock Cross, on winter evenings."],
	["frost_fair", 5, "The frost fair", "event:frost_fair", 80.0, 1, Vector2.ZERO, "", "On the mill pond, when it freezes hard."],
	["green_lanterns", 5, "Lanterns on the green", "event:green_lanterns", 50.0, 1, Vector2.ZERO, "", "At the bowling green, one summer evening a week."],
	["all_souls", 5, "Candles at All Souls", "event:all_souls", 35.0, 1, Vector2.ZERO, "", "In the lych yard, late in autumn."],
	["well_dressing", 5, "The well dressed", "event:well_dressing", 30.0, 1, Vector2.ZERO, "", "At Ladywell, as spring turns to summer."],
	["midsummer_dawn", 5, "Midsummer sunrise", "event:midsummer_dawn", 50.0, 1, Vector2.ZERO, "", "At the Hoarstone, on a clear midsummer morning."],
	["lammas_fair", 5, "The Lammas fair", "event:lammas_fair", 70.0, 1, Vector2.ZERO, "", "On Lammas Field, at the start of harvest."],
	["stag_light", 5, "The stag's midwinter light", "event:stag_light", 120.0, 1, Vector2.ZERO, "", "On Stag Summit, on a clear midwinter night."],
	["beating_bounds", 5, "Beating the bounds", "event:beating_bounds", 45.0, 1, Vector2.ZERO, "", "At the Mark Oak, at Rogationtide in late spring."],
	["cheese_rolling", 5, "The cheese rolling", "event:cheese_rolling", 70.0, 1, Vector2.ZERO, "", "On Cheese Hill, at Whitsun."],
	["candlemas", 5, "Candlemas candles", "event:candlemas", 35.0, 1, Vector2.ZERO, "", "In the Lazar House, as winter wanes."],
	["maypole_dance", 5, "Dancing the maypole", "event:maypole_dance", 45.0, 1, Vector2.ZERO, "", "On Maypole Green, on May Day."],
	["lavender_harvest", 5, "The lavender harvest", "event:lavender_harvest", 50.0, 1, Vector2.ZERO, "", "At the Lavender Still, at midsummer."],
	["yew_lights", 5, "Lights in the yews", "event:yew_lights", 40.0, 1, Vector2.ZERO, "", "At the Seven Yews, on Midsummer Eve."],
	["hop_picking", 5, "Hop picking", "event:hop_picking", 50.0, 1, Vector2.ZERO, "", "At Oast Farm, at summer's end."],
	["kiln_firing", 2, "The kiln fired", "event:kiln_firing", 80.0, 1, Vector2.ZERO, "", "At the Brickfield, every third night."],
	["flitting", 5, "The flitting to the shieling", "event:flitting", 60.0, 1, Vector2.ZERO, "", "At the Shieling, at Beltane."],
	["peat_cutting", 5, "Cutting the peats", "event:peat_cutting", 50.0, 1, Vector2.ZERO, "", "At the Peat Banks, in spring."],
	["stone_lifting", 5, "The lifting stones tried", "event:stone_lifting", 40.0, 1, Vector2.ZERO, "", "At the Lifting Stones, at the summer's end gathering."],
	["drovers_tryst", 5, "Drovers at the inn", "event:drovers_tryst", 45.0, 1, Vector2.ZERO, "", "Before the Kingshouse, on autumn evenings."],
	["samhain_fire", 5, "The Samhain fire", "event:samhain_fire", 200.0, 1, Vector2.ZERO, "", "At the broch above the loch, at Samhain."],
	["still_running", 2, "The still running", "event:still_running", 40.0, 1, Vector2.ZERO, "", "In the Smugglers' Bothy, every other night."],
	["crannog_mist", 3, "The crannog in the mist", "prop:crannog", 60.0, 1, Vector2.ZERO, "fog", "Out on the loch, on a foggy day."],
	["broch_dusk", 3, "The broch against the evening", "prop:broch", 80.0, 1, Vector2(19.0, 21.0), "", "On its knoll above the loch, as the light goes."],
	["travellers_fire", 5, "The travellers' fire", "event:travellers_fire", 45.0, 1, Vector2.ZERO, "", "At the Travellers' Camp, on evenings from spring to autumn."],
	["shearing", 5, "Shearing at the fold", "event:shearing", 45.0, 1, Vector2.ZERO, "", "At the Shearing Fold, in early summer."],
	["baking_day", 2, "Baking day", "event:baking_day", 40.0, 1, Vector2.ZERO, "", "At the Bakehouse, one morning a week."],
	["gleaning", 5, "The gleaners", "event:gleaning", 50.0, 1, Vector2.ZERO, "", "In the Gleaners' Field, at harvest."],
	["glow_worms", 5, "Glow-worms in the lane", "event:glow_worms", 30.0, 1, Vector2.ZERO, "", "In Glow-worm Lane, on summer nights."],
	["painted_wagons", 3, "The painted wagons", "prop:vardo", 30.0, 1, Vector2.ZERO, "", "On the common above the hop garden."],
	["hag_stone_moon", 3, "The hag stone by night", "prop:holed_stone", 25.0, 1, Vector2(22.0, 3.0), "", "On its knoll west of the cooper's yard, at night."],
	["mummers", 5, "The mummers' play", "event:mummers", 35.0, 1, Vector2.ZERO, "", "On Mummers' Green, at Christmas."],
	["maze_running", 5, "Running the maze", "event:maze_running", 40.0, 1, Vector2.ZERO, "", "At the Turf Maze, at Easter."],
	["hurdle_making", 5, "The hurdle makers", "event:hurdle_making", 35.0, 1, Vector2.ZERO, "", "In Hurdle Copse, through the winter."],
	["eel_lanterns", 5, "Lanterns on the Lode", "event:eel_lanterns", 40.0, 1, Vector2.ZERO, "", "At the Eel Weir, on dark autumn nights."],
	["wassail", 5, "Wassailing the orchard", "event:wassail", 40.0, 1, Vector2.ZERO, "", "In the Cider Orchard, at Twelfth Night."],
	["washing_day", 2, "Washing day", "event:washing_day", 35.0, 1, Vector2.ZERO, "", "At the Washing Place, one morning a week."],
	["dyeing_day", 2, "The vats fired", "event:dyeing_day", 40.0, 1, Vector2.ZERO, "", "At the Dyers' Yard, every third day."],
	["charcoal_burning", 2, "The clamp burning", "event:charcoal_burning", 40.0, 1, Vector2.ZERO, "", "In Charcoal Wood, every third night."],
	["dovecote_doves", 3, "The dovecote", "prop:dovecote", 35.0, 1, Vector2.ZERO, "", "In the yard at Dovecote Farm."],
	["cairn_dawn", 5, "Midwinter dawn at the cairn", "event:cairn_dawn", 50.0, 1, Vector2.ZERO, "", "At the Long Cairn, at sunrise on midwinter's day."],
	["moss_lights", 5, "Bog lights", "event:moss_lights", 50.0, 1, Vector2.ZERO, "", "Over Cotton Moss, on autumn nights."],
	["white_hind", 5, "The white hind", "event:white_hind", 60.0, 1, Vector2.ZERO, "", "On the Hind Fell, on a clear night now and then."],
	["fell_cairn", 3, "A cairn on the fell", "prop:cairn_01", 30.0, 1, Vector2.ZERO, "", "On the moors north of Eagle Crag."],
	["old_pine", 3, "An old Scots pine", "prop:tree_pine_scots", 40.0, 1, Vector2.ZERO, "", "In Windthrow Wood, above the tarn."],
	["moonbow", 5, "The moonbow", "event:moonbow", 60.0, 1, Vector2.ZERO, "", "At High Force, on a clear night round midnight."],
	["grey_lady", 5, "The grey lady", "event:grey_lady", 70.0, 1, Vector2.ZERO, "", "On the Peel Ruin, near midnight, some nights."],
	["frost_dawn", 5, "Hoar frost at sunrise", "event:frost_dawn", 50.0, 1, Vector2.ZERO, "", "In the Frost Hollow, on a clear winter morning."],
	["peel_tower", 3, "The pele tower", "prop:peel_ruin", 60.0, 1, Vector2.ZERO, "", "On the slope east of Beaver Mere."],
	["beaver_lodge", 3, "The beavers' lodge", "prop:beaver_lodge", 30.0, 1, Vector2.ZERO, "", "On Beaver Mere, below High Force."],
	["clints", 3, "Limestone pavement", "prop:limestone_pavement", 25.0, 1, Vector2.ZERO, "", "On the Clint Scar, north of the mere."],
	["knockers", 5, "The knockers", "event:knockers", 50.0, 1, Vector2.ZERO, "", "By the old engine house, after dark, every few nights."],
	["drowned_bell", 5, "The drowned bell", "event:drowned_bell", 90.0, 1, Vector2.ZERO, "", "On the drowned mere, a still night near midnight."],
	["hermit_fire", 5, "The hermit's fire", "event:hermit_fire", 40.0, 1, Vector2.ZERO, "", "In Wildcat Wood, some dry evenings."],
	["engine_house", 3, "The old engine house", "prop:engine_house_ruin", 60.0, 1, Vector2.ZERO, "", "On the fellside north of Raven Rigg."],
	["empty_cottage", 3, "An empty cottage", "prop:cottage_ruin", 30.0, 1, Vector2.ZERO, "", "In the forsaken valley: at Nettle Garth, or by the drowned mere."],
	["broken_bridge", 3, "The broken bridge", "prop:bridge_broken", 35.0, 1, Vector2.ZERO, "", "In the gorge below the eastern fells."],
	["drowned_church", 3, "The drowned church", "prop:church_tower_ruin", 70.0, 1, Vector2.ZERO, "", "Standing out in the mere north of the alder carr."],
	["kings_watch", 5, "The king's watch", "event:kings_watch", 90.0, 1, Vector2.ZERO, "", "On the fallen king, a clear night now and then."],
	["angel_lights", 5, "The angel lights", "event:angel_lights", 50.0, 1, Vector2.ZERO, "", "In the Weeping Garden, some dry nights."],
	["temple_dawn", 5, "Midsummer dawn at the temple", "event:temple_dawn", 70.0, 1, Vector2.ZERO, "", "On Temple Hill, a clear midsummer sunrise."],
	["fallen_king", 3, "The fallen king", "prop:statue_fallen_king", 50.0, 1, Vector2.ZERO, "", "Lying in the bracken north of Wildcat Wood."],
	["sunken_head", 3, "The sunken head", "prop:statue_head_giant", 35.0, 1, Vector2.ZERO, "", "Sinking into the bog north of Osprey Crag."],
	["broken_column", 3, "A broken column", "prop:column_broken", 35.0, 1, Vector2.ZERO, "", "Among the ruins on Temple Hill."],
	["stone_angel", 3, "A weathered angel", "prop:statue_angel_weathered", 25.0, 1, Vector2.ZERO, "", "In the Weeping Garden."],
	["delvers_dig", 5, "The delvers at their dig", "event:delvers_dig", 50.0, 1, Vector2.ZERO, "", "Up the slope from the delvers' camp, by day."],
	["delvers_fire", 5, "The delvers' fire", "event:delvers_fire", 50.0, 1, Vector2.ZERO, "", "In the delvers' camp, of an evening."],
	["night_watch", 5, "The night watch", "event:night_watch", 90.0, 1, Vector2.ZERO, "", "On the Watchers Ridge, some nights in the small hours."],
	["drowned_hand", 5, "The drowned hand", "event:drowned_hand", 90.0, 1, Vector2.ZERO, "", "On Hand Mere, a clear night now and then."],
	["delvers_tent", 3, "A delver's tent", "prop:tent_canvas", 25.0, 1, Vector2.ZERO, "", "In the delvers' camp under the northern fells."],
	["guardian", 3, "A stone guardian", "prop:statue_guardian", 35.0, 1, Vector2.ZERO, "", "At the Warden Gate, on the Watchers Ridge, or alone in the pines."],
	["ruined_arch", 3, "The ruined arch", "prop:arch_ruin", 50.0, 1, Vector2.ZERO, "", "On the pass north of Heron Tarn."],
	["aqueduct", 3, "The aqueduct", "prop:aqueduct_ruin", 60.0, 1, Vector2.ZERO, "", "Striding across the glen beyond the delvers' camp."],
	["drowned_colossus", 3, "The drowned hand", "prop:statue_hand_giant", 50.0, 1, Vector2.ZERO, "", "Rising from Hand Mere."],
	["kings_vigil", 5, "The kings' vigil", "event:kings_vigil", 60.0, 1, Vector2.ZERO, "", "Among the tombs at the Kings' Rest, near midnight."],
	["star_motes", 5, "The star motes", "event:star_motes", 60.0, 1, Vector2.ZERO, "", "On the Star Court, a clear night."],
	["mourners_candles", 5, "The mourners' candles", "event:mourners_candles", 50.0, 1, Vector2.ZERO, "", "On the Mourners' Fell, one evening in seven."],
	["colossus_dawn", 5, "Midsummer dawn at the colossus", "event:colossus_dawn", 60.0, 1, Vector2.ZERO, "", "At the broken colossus, a clear midsummer sunrise."],
	["lions_eyes", 5, "The lions' eyes", "event:lions_eyes", 60.0, 1, Vector2.ZERO, "", "At Lions Tarn, a clear night now and then."],
	["kings_tomb", 3, "A king's tomb", "prop:sarcophagus_stone", 25.0, 1, Vector2.ZERO, "", "At the Kings' Rest in the high fells."],
	["armillary", 3, "The bronze sphere", "prop:armillary_ruin", 30.0, 1, Vector2.ZERO, "", "On the Star Court."],
	["stone_mourner", 3, "A stone mourner", "prop:statue_mourner", 25.0, 1, Vector2.ZERO, "", "Kneeling on the Mourners' Fell."],
	["broken_colossus", 3, "The broken colossus", "prop:statue_legs_colossal", 50.0, 1, Vector2.ZERO, "", "Above Rime Gill."],
	["watchmans_round", 5, "The watchman's round", "event:watchmans_round", 60.0, 1, Vector2.ZERO, "", "In God's Acre, late, every other night."],
	["masons_work", 5, "The masons at work", "event:masons_work", 50.0, 1, Vector2.ZERO, "", "In the Masons' Yard, by day."],
	["temple_lanterns", 5, "The temple lanterns", "event:temple_lanterns", 70.0, 1, Vector2.ZERO, "", "On Temple Mere, a midsummer evening."],
	["gibbet_light", 5, "The gibbet light", "event:gibbet_light", 50.0, 1, Vector2.ZERO, "", "On Gallows Heath, in the small hours."],
	["sawyers_work", 5, "The sawyers at the pit", "event:sawyers_work", 50.0, 1, Vector2.ZERO, "", "In Sawyers' Dell, by day."],
	["shepherds_watch", 5, "The shepherds' watch", "event:shepherds_watch", 80.0, 1, Vector2.ZERO, "", "At the Shepherds' Bield, a night at lambing time."],
	["mausoleum", 3, "The mausoleum", "prop:mausoleum_domed", 40.0, 1, Vector2.ZERO, "", "On the crown of God's Acre."],
	["rotunda", 3, "The temple on the mere", "prop:rotunda_ruin", 50.0, 1, Vector2.ZERO, "", "On the shore of Temple Mere."],
	["orangery", 3, "The old orangery", "prop:orangery_ruin", 50.0, 1, Vector2.ZERO, "", "Above Temple Mere."],
	["gibbet", 3, "The gibbet", "prop:gibbet", 35.0, 1, Vector2.ZERO, "", "At the crossways on Gallows Heath."],
	["saw_pit", 3, "The saw pit", "prop:saw_trestle", 30.0, 1, Vector2.ZERO, "", "In Sawyers' Dell."],
	["lambing_pens", 3, "The lambing pens", "prop:hurdle_wattle", 25.0, 4, Vector2.ZERO, "", "At the Shepherds' Bield: get four hurdles in."],
	["glassmaking", 5, "The glass furnace", "event:glassmaking", 50.0, 1, Vector2.ZERO, "", "In Glasshouse Wood, by day."],
	["cherry_fair", 5, "The cherry fair", "event:cherry_fair", 50.0, 1, Vector2.ZERO, "", "In the Cherry Garth, at midsummer."],
	["hedge_laying", 5, "Hedge laying", "event:hedge_laying", 40.0, 1, Vector2.ZERO, "", "In the Hedgers' Closes, early winter."],
	["bath_lights", 5, "The bath house lights", "event:bath_lights", 50.0, 1, Vector2.ZERO, "", "At the Roman Baths, near midnight."],
	["mithras_candles", 5, "The unconquered sun", "event:mithras_candles", 40.0, 1, Vector2.ZERO, "", "In the Mithraeum, at Christmas."],
	["bell_casting", 5, "Casting the bell", "event:bell_casting", 70.0, 1, Vector2.ZERO, "", "In the Bellfounders' Field, after dark."],
	["legion_march", 5, "The legion's march", "event:legion_march", 80.0, 1, Vector2.ZERO, "", "On the Legion Road, in the small hours."],
	["bark_peeling", 5, "Bark peeling", "event:bark_peeling", 40.0, 1, Vector2.ZERO, "", "In the Bark Peelers' oakwood, late spring."],
	["glass_furnace", 3, "The glassmakers' furnace", "prop:glass_furnace", 30.0, 1, Vector2.ZERO, "", "In Glasshouse Wood."],
	["hypocaust", 3, "The hypocaust", "prop:bath_hypocaust", 30.0, 1, Vector2.ZERO, "", "At the Roman Baths."],
	["roman_altars", 3, "The altars of Mithras", "prop:altar_roman", 20.0, 3, Vector2.ZERO, "", "In the Mithraeum: get all three in."],
	["new_bell", 3, "The new bell", "prop:bell_mould", 25.0, 1, Vector2.ZERO, "", "In the Bellfounders' Field."],
	["bodgers_turning", 5, "The bodgers at their lathes", "event:bodgers_turning", 40.0, 1, Vector2.ZERO, "", "In the Bodgers' Wood, by day."],
	["cave_lamps", 5, "Lamps in the Bone Cave", "event:cave_lamps", 50.0, 1, Vector2.ZERO, "", "At the Bone Cave, of an evening."],
	["fort_watch", 5, "The watch fire", "event:fort_watch", 80.0, 1, Vector2.ZERO, "", "In the Legion Fort, after dark."],
	["arena_ghosts", 5, "The ghosts of the games", "event:arena_ghosts", 50.0, 1, Vector2.ZERO, "", "In the Amphitheatre, near midnight."],
	["michaelmas_drove", 5, "The Michaelmas drove", "event:michaelmas_drove", 60.0, 1, Vector2.ZERO, "", "At Stane Ford, at Michaelmas."],
	["coracle_lanterns", 5, "The coracle men's lanterns", "event:coracle_lanterns", 60.0, 1, Vector2.ZERO, "", "On the Coracle Mere, autumn nights."],
	["clootie_may", 5, "Tying the rags", "event:clootie_may", 40.0, 1, Vector2.ZERO, "", "At the Clootie Well, May mornings."],
	["flax_pulling", 5, "Pulling the flax", "event:flax_pulling", 50.0, 1, Vector2.ZERO, "", "In the Flax Garth, high summer."],
	["pole_lathe", 3, "The pole lathe", "prop:pole_lathe", 20.0, 1, Vector2.ZERO, "", "In the Bodgers' Wood."],
	["bone_cave", 3, "The Bone Cave", "prop:cave_mouth", 40.0, 1, Vector2.ZERO, "", "Under the crag north-east of the fort."],
	["coracles", 3, "The coracles", "prop:coracle", 25.0, 3, Vector2.ZERO, "", "On the Coracle Mere: get three in."],
	["clootie_thorn", 3, "The rag thorn", "prop:clootie_thorn", 25.0, 1, Vector2.ZERO, "", "At the Clootie Well."],
	["post_rider", 5, "The post rider", "event:post_rider", 80.0, 1, Vector2.ZERO, "", "On the road past the Mansio, small hours."],
	["parentalia", 5, "The Parentalia", "event:parentalia", 50.0, 1, Vector2.ZERO, "", "On Tomb Street, late winter evenings."],
	["cranberry_picking", 5, "Cranberry picking", "event:cranberry_picking", 40.0, 1, Vector2.ZERO, "", "On the Cranberry Moss, autumn mornings."],
	["besom_making", 5, "Making besoms", "event:besom_making", 40.0, 1, Vector2.ZERO, "", "On Besom Heath, in winter."],
	["saffron_picking", 5, "Picking the saffron", "event:saffron_picking", 40.0, 1, Vector2.ZERO, "", "In the Saffron Close, autumn dawns."],
	["mosaic_dig", 5, "The dig at the mosaic", "event:mosaic_dig", 40.0, 1, Vector2.ZERO, "", "In the Mosaic Field, in summer."],
	["hawking", 5, "Flying the hawks", "event:hawking", 50.0, 1, Vector2.ZERO, "", "On the Hawking Mews, of a morning."],
	["linen_laying", 5, "Laying the linen", "event:linen_laying", 40.0, 1, Vector2.ZERO, "", "On the Bleach Green, spring mornings."],
	["tombstones", 3, "The tombstones", "prop:stele_roman", 25.0, 3, Vector2.ZERO, "", "On Tomb Street: get three in."],
	["mosaic", 3, "The dolphin floor", "prop:mosaic_floor", 25.0, 1, Vector2.ZERO, "", "In the Mosaic Field."],
	["hawk", 3, "A hawk on its block", "prop:hawk_block", 15.0, 1, Vector2.ZERO, "", "At the Hawking Mews."],
	["linen", 3, "Linen on the green", "prop:linen_bleach", 25.0, 3, Vector2.ZERO, "", "On the Bleach Green: get three in."],
	["compline", 5, "Compline", "event:compline", 40.0, 1, Vector2.ZERO, "", "In the priory cloister, after sunset."],
	["chantry_lights", 5, "Lights in the chantry wood", "event:chantry_lights", 50.0, 1, Vector2.ZERO, "", "In the Chantry Wood, after dark."],
	["alms_dole", 5, "The dole at the almonry", "event:alms_dole", 40.0, 1, Vector2.ZERO, "", "At the Priory Gate, of a morning."],
	["malting", 5, "The malt kiln fired", "event:malting", 60.0, 1, Vector2.ZERO, "", "At the Malt House, every other day."],
	["grange_harvest", 5, "Harvest at the grange", "event:grange_harvest", 40.0, 1, Vector2.ZERO, "", "At the Priory Grange, late summer."],
	["herb_gathering", 5, "Gathering the herbs", "event:herb_gathering", 40.0, 1, Vector2.ZERO, "", "In the Infirmary Garth, summer dawns."],
	["milling", 5, "The miller at work", "event:milling", 40.0, 1, Vector2.ZERO, "", "At the Priory Mill, by day."],
	["wildfowler_fire", 5, "The wildfowler's fire", "event:wildfowler_fire", 60.0, 1, Vector2.ZERO, "", "On the Crane Marsh, dry evenings."],
	["priory_church", 3, "The priory church", "prop:priory_church", 60.0, 1, Vector2.ZERO, "", "At the priory south of the baths."],
	["cloister", 3, "The cloister", "prop:cloister_walk", 20.0, 2, Vector2.ZERO, "", "In the priory: get two runs in."],
	["corpus_play", 5, "The Corpus Christi play", "event:corpus_play", 40.0, 1, Vector2.ZERO, "", "On Pageant Green, early summer."],
	["camp_ball", 5, "Camp-ball", "event:camp_ball", 60.0, 1, Vector2.ZERO, "", "On the Camping Close, Shrovetide."],
	["anchoress_candle", 5, "Candles at the anchorhold", "event:anchoress_candle", 30.0, 1, Vector2.ZERO, "", "At the Anchorhold, of an evening."],
	["clogging", 5, "The cloggers at work", "event:clogging", 40.0, 1, Vector2.ZERO, "", "In the Cloggers' Carr, spring to autumn."],
	["strip_sowing", 5, "Sowing the strips", "event:strip_sowing", 50.0, 1, Vector2.ZERO, "", "In the Strip Field, spring."],
	["pike_lamping", 5, "Lamping on the Pike Pool", "event:pike_lamping", 50.0, 1, Vector2.ZERO, "", "At the Pike Pool, some dry nights."],
	["reed_fire", 5, "The reedcutters' fire", "event:reed_fire", 60.0, 1, Vector2.ZERO, "", "In the Reedcutters' Fen, winter evenings."],
	["millstone_dressing", 5, "Dressing the millstones", "event:millstone_dressing", 40.0, 1, Vector2.ZERO, "", "In the Millstone Delph, by day."],
	["pageant_wagon", 3, "The pageant wagon", "prop:pageant_wagon", 25.0, 1, Vector2.ZERO, "", "On Pageant Green."],
	["well_dressing", 3, "The dressed well", "prop:well_dressing", 15.0, 1, Vector2.ZERO, "", "At Ladywell."],
	["millstones", 3, "The millstones", "prop:millstone", 15.0, 3, Vector2.ZERO, "", "In the Millstone Delph: get three in."],
	["reed_stooks", 3, "Reed stooks", "prop:reed_stook", 20.0, 3, Vector2.ZERO, "", "In the Reedcutters' Fen: get three in."],
	["stocks_day", 5, "A day in the stocks", "event:stocks_day", 30.0, 1, Vector2.ZERO, "", "At Stocks Cross, one day a week."],
	["woad_milling", 5, "Crushing the woad", "event:woad_milling", 40.0, 1, Vector2.ZERO, "", "On the Woad Ground, summer."],
	["rick_building", 5, "Building the ricks", "event:rick_building", 50.0, 1, Vector2.ZERO, "", "In the Rick Yard, late summer."],
	["barghest", 5, "The barghest", "event:barghest", 30.0, 1, Vector2.ZERO, "", "In Barghest Wood, some nights at midnight."],
	["flax_lifting", 5, "Lifting the flax", "event:flax_lifting", 40.0, 1, Vector2.ZERO, "", "At the Retting Pond, late summer."],
	["pannage", 5, "Pannage", "event:pannage", 30.0, 1, Vector2.ZERO, "", "In the Pannage Wood, autumn."],
	["mistletoe_cutting", 5, "Cutting the mistletoe", "event:mistletoe_cutting", 40.0, 1, Vector2.ZERO, "", "In the Mistletoe Orchard, before Christmas."],
	["green_man_garland", 5, "Garlanding the green man", "event:green_man_garland", 40.0, 1, Vector2.ZERO, "", "In Green Man Grove, Whitsun."],
	["pigs", 1, "Pigs in the wood", "prop:pig_01", 20.0, 3, Vector2.ZERO, "", "In the Pannage Wood: get three in."],
	["village_stocks", 3, "The village stocks", "prop:village_stocks", 15.0, 1, Vector2.ZERO, "", "At Stocks Cross."],
	["woad_mill", 3, "The woad mill", "prop:woad_mill", 20.0, 1, Vector2.ZERO, "", "On the Woad Ground."],
	["staddle_granary", 3, "The granary on its staddles", "prop:staddle_granary", 25.0, 1, Vector2.ZERO, "", "In the Rick Yard."],
	["mistletoe", 3, "Mistletoe in the apple trees", "prop:mistletoe_ball", 15.0, 3, Vector2.ZERO, "", "In the Mistletoe Orchard: get three in."],
	["green_man", 3, "The green man", "prop:statue_head_giant", 20.0, 1, Vector2.ZERO, "", "In Green Man Grove, or on the high fells."],
	["hob_light", 5, "Hob at his threshing", "event:hob_light", 30.0, 1, Vector2.ZERO, "", "At Hob's Hole, some nights in the small hours."],
	["may_garlands", 5, "The May garlands", "event:may_garlands", 40.0, 1, Vector2.ZERO, "", "At Cottars' End, May morning."],
	["honey_taking", 5, "Taking the honey", "event:honey_taking", 30.0, 1, Vector2.ZERO, "", "At the Bee Boles, summer's end."],
	["stave_cutting", 5, "Cutting the bow staves", "event:stave_cutting", 30.0, 1, Vector2.ZERO, "", "In the Bowyers' Wood, winter."],
	["nix_lights", 5, "Lights on the Nix Mere", "event:nix_lights", 50.0, 1, Vector2.ZERO, "", "At the Nix Mere, some still nights."],
	["fiddlers_dance", 5, "Dancing on Fiddlers' Green", "event:fiddlers_dance", 40.0, 1, Vector2.ZERO, "", "On Fiddlers' Green, summer evenings."],
	["bog_oak_digging", 5, "Digging the bog oaks", "event:bog_oak_digging", 40.0, 1, Vector2.ZERO, "", "In the Bog Oaks, by day."],
	["dyke_lamp", 5, "The dyke-reeve's lamp", "event:dyke_lamp", 50.0, 1, Vector2.ZERO, "", "At the Windpump, winter evenings."],
	["bee_bole_wall", 3, "The bee-bole wall", "prop:bee_bole_wall", 15.0, 1, Vector2.ZERO, "", "At the Bee Boles."],
	["bog_oak", 3, "A bog oak", "prop:bog_oak", 20.0, 1, Vector2.ZERO, "", "In the Bog Oaks."],
	["lynchet_reaping", 5, "Reaping the lynchets", "event:lynchet_reaping", 50.0, 1, Vector2.ZERO, "", "On the Lynchets, at harvest."],
	["butter_market", 5, "Market day at the Butter Cross", "event:butter_market", 40.0, 1, Vector2.ZERO, "", "At the Butter Cross, one morning a week."],
	["fairy_rade", 5, "The fairy rade", "event:fairy_rade", 35.0, 1, Vector2.ZERO, "", "At Fairy Bridge, summer nights."],
	["withy_cutting", 5, "Cutting the withies", "event:withy_cutting", 35.0, 1, Vector2.ZERO, "", "In the Willow Holt, in winter."],
	["lady_day_candles", 5, "Lady Day at the Fen Chapel", "event:lady_day_candles", 45.0, 1, Vector2.ZERO, "", "At the Fen Chapel, early spring evenings."],
	["ore_winding", 5, "Winding at the bell pit", "event:ore_winding", 35.0, 1, Vector2.ZERO, "", "At the Bell Pits, by day."],
	["nymph_light", 5, "The nymph's light", "event:nymph_light", 50.0, 1, Vector2.ZERO, "", "At the Nymphaeum, some clear nights."],
	["wake_fair", 5, "The parish wake", "event:wake_fair", 80.0, 1, Vector2.ZERO, "", "On Wake Green, in high summer."],
	["market_cross", 3, "The butter cross", "prop:market_cross", 18.0, 1, Vector2.ZERO, "", "At the Butter Cross."],
	["bell_pit_windlass", 3, "The bell-pit windlass", "prop:bell_pit_windlass", 15.0, 1, Vector2.ZERO, "", "At the Bell Pits."],
	["pest_lamp", 5, "The lamp at the pest house", "event:pest_lamp", 60.0, 1, Vector2.ZERO, "", "At the Pest House, some evenings."],
	["teasel_cutting", 5, "Cutting the teasels", "event:teasel_cutting", 45.0, 1, Vector2.ZERO, "", "In the Teasel Field, summer's end."],
	["plough_monday", 5, "Plough Monday", "event:plough_monday", 45.0, 1, Vector2.ZERO, "", "At the Ox Pasture, after Twelfth Night."],
	["lighter_lanterns", 5, "The lightermen's lanterns", "event:lighter_lanterns", 50.0, 1, Vector2.ZERO, "", "At the Staithe, some evenings."],
	["maidens_dance", 5, "The maidens dancing", "event:maidens_dance", 45.0, 1, Vector2.ZERO, "", "At the Nine Maidens, a clear night."],
	["walnut_beating", 5, "Beating the walnuts", "event:walnut_beating", 45.0, 1, Vector2.ZERO, "", "On the Walnut Walk, at Michaelmas."],
	["danes_gold", 5, "The Danes' gold", "event:danes_gold", 45.0, 1, Vector2.ZERO, "", "At the Dene Holes, some nights."],
	["watchman_round", 5, "The watchman's round", "event:watchman_round", 40.0, 1, Vector2.ZERO, "", "At the Blind House, by night."],
	["plague_stone", 3, "The plague stone", "prop:plague_stone", 10.0, 1, Vector2.ZERO, "", "At the Pest House."],
	["teasel_rack", 3, "A teasel rack", "prop:teasel_rack", 14.0, 1, Vector2.ZERO, "", "In the Teasel Field."],
	["blind_house", 3, "The blind house", "prop:blind_house", 20.0, 1, Vector2.ZERO, "", "At the Blind House."],
	["fen_lantern", 5, "The fen lantern", "event:fen_lantern", 120.0, 1, Vector2.ZERO, "", "At the Lantern Tower, by night."],
	["guthlac_pilgrims", 5, "Saint Guthlac's pilgrims", "event:guthlac_pilgrims", 60.0, 1, Vector2.ZERO, "", "On the Fen Causeway, a spring evening."],
	["crow_scaring", 5, "The crow boys", "event:crow_scaring", 50.0, 1, Vector2.ZERO, "", "In the Crow Field, a spring dawn."],
	["popinjay_shoot", 5, "Shooting the popinjay", "event:popinjay_shoot", 50.0, 1, Vector2.ZERO, "", "On the Popinjay ground, at Whitsun."],
	["coin_glint", 5, "The coin tree's glint", "event:coin_glint", 40.0, 1, Vector2.ZERO, "", "At the Coin Tree, a clear night."],
	["truffle_hunt", 5, "Hunting the truffles", "event:truffle_hunt", 45.0, 1, Vector2.ZERO, "", "In the Truffle Wood, in autumn."],
	["knappers_work", 5, "The knappers at work", "event:knappers_work", 40.0, 1, Vector2.ZERO, "", "At the Knappers' Yard, by day."],
	["mop_fair", 5, "The mop fair", "event:mop_fair", 80.0, 1, Vector2.ZERO, "", "Below the Guildhall, at Michaelmas."],
	["popinjay_pole", 3, "The popinjay", "prop:popinjay_pole", 25.0, 1, Vector2.ZERO, "", "On the Popinjay ground."],
	["coin_log", 3, "The coin tree", "prop:coin_log", 10.0, 1, Vector2.ZERO, "", "In the glade of the Coin Tree."],
	["quintain_tilt", 5, "Tilting at the quintain", "event:quintain_tilt", 50.0, 1, Vector2.ZERO, "", "On the Quintain Green, at Shrovetide."],
	["night_anglers", 5, "The night anglers", "event:night_anglers", 60.0, 1, Vector2.ZERO, "", "At the Sallow Mere, a summer night."],
	["salt_boiling", 5, "The salt boilers' fires", "event:salt_boiling", 50.0, 1, Vector2.ZERO, "", "At the Salt Springs, by day."],
	["holloway_carrier", 5, "The carrier in the holloway", "event:holloway_carrier", 50.0, 1, Vector2.ZERO, "", "In the Holloway, at dusk."],
	["george_fire", 5, "Saint George's fire", "event:george_fire", 80.0, 1, Vector2.ZERO, "", "On Dragon Hill, Saint George's eve."],
	["wise_lamp", 5, "The wise woman's lamp", "event:wise_lamp", 35.0, 1, Vector2.ZERO, "", "At the Wise Woman's, of an evening."],
	["boxing_day_meet", 5, "The Boxing Day meet", "event:boxing_day_meet", 50.0, 1, Vector2.ZERO, "", "At the Hunt Kennels, Boxing Day."],
	["elf_music", 5, "The music in the hill", "event:elf_music", 50.0, 1, Vector2.ZERO, "", "On the Elf Hill, midsummer night."],
	["quintain", 3, "The quintain", "prop:quintain", 20.0, 1, Vector2.ZERO, "", "On the Quintain Green."],
	["lighter_lamps", 5, "The lighters' lamps", "event:lighter_lamps", 50.0, 1, Vector2.ZERO, "", "At the Hythe, of an evening."],
	["sedge_mowing", 5, "Mowing the sedge", "event:sedge_mowing", 50.0, 1, Vector2.ZERO, "", "In the Sedge Fen, early summer."],
	["goose_drive", 5, "The goose drive", "event:goose_drive", 50.0, 1, Vector2.ZERO, "", "On Goose Green, before Michaelmas."],
	["eel_fair", 5, "The eel fair", "event:eel_fair", 70.0, 1, Vector2.ZERO, "", "At the Eel Market, Saint Etheldreda's."],
	["sluice_round", 5, "The sluice keeper's round", "event:sluice_round", 60.0, 1, Vector2.ZERO, "", "At the Fen Sluice, by night."],
	["stilt_race", 5, "The stilt race", "event:stilt_race", 50.0, 1, Vector2.ZERO, "", "At the Stilt Drove, the summer feast."],
	["wildfowlers", 5, "The wildfowlers", "event:wildfowlers", 60.0, 1, Vector2.ZERO, "", "At the Washland, a winter dawn."],
	["samphire", 5, "Gathering samphire", "event:samphire", 50.0, 1, Vector2.ZERO, "", "Beyond the Sea Bank, late summer."],
	["sluice_gate", 3, "The sluice gate", "prop:sluice_gate", 25.0, 1, Vector2.ZERO, "", "In the Sea Bank."],
	["dune_games", 5, "Games on the dunes", "event:dune_games", 45.0, 1, Vector2.ZERO, "", "On the Dune Links, in summer."],
	["cocklers", 5, "The cocklers on the sands", "event:cocklers", 50.0, 1, Vector2.ZERO, "", "On the Cockle Sands, of a morning."],
	["herring_smoke", 5, "The herring smoking", "event:herring_smoke", 40.0, 1, Vector2.ZERO, "", "At the Net Lofts, in autumn."],
	["saltern_pans", 5, "Boiling the salt", "event:saltern_pans", 40.0, 1, Vector2.ZERO, "", "At the Saltern, in summer."],
	["oyster_dredgers", 5, "The oyster dredgers going out", "event:oyster_dredgers", 45.0, 1, Vector2.ZERO, "", "At Oyster Creek, before dawn."],
	["corpse_lights", 5, "The corpse lights on the strand", "event:corpse_lights", 45.0, 1, Vector2.ZERO, "", "On the Wreck Strand, a winter night."],
	["holm_lamp", 5, "The lamp at the holm chapel", "event:holm_lamp", 45.0, 1, Vector2.ZERO, "", "At Chapel Holm, by night."],
	["sheep_wash", 5, "Washing the marsh sheep", "event:sheep_wash", 45.0, 1, Vector2.ZERO, "", "At the Looker's Hut, early summer."],
	["ship_wreck", 3, "The wreck on the strand", "prop:ship_wreck", 26.0, 1, Vector2.ZERO, "", "On the Wreck Strand."],
	["net_rack", 3, "A net rack", "prop:net_rack", 14.0, 1, Vector2.ZERO, "", "At the Net Lofts."],
	["bourne_lights", 5, "Candles on the bourne", "event:bourne_lights", 40.0, 1, Vector2.ZERO, "", "At Winterbourne, at Candlemas."],
	["smugglers_run", 5, "The smugglers' run", "event:smugglers_run", 40.0, 1, Vector2.ZERO, "", "In Smugglers' Lane, late at night."],
	["orchard_wassail", 5, "Wassailing the orchard", "event:orchard_wassail", 40.0, 1, Vector2.ZERO, "", "In the Perry Orchard, at Twelfth Night."],
	["belt_wrestling", 5, "Wrestling for the belt", "event:belt_wrestling", 45.0, 1, Vector2.ZERO, "", "On the Wrestling Green, at midsummer."],
	["corn_carting", 5, "Carting the corn to the mill", "event:corn_carting", 45.0, 1, Vector2.ZERO, "", "At the Post Mill, after harvest."],
	["ebb_milling", 5, "The miller going down at the ebb", "event:ebb_milling", 40.0, 1, Vector2.ZERO, "", "At the Tide Mill, some evenings."],
	["cave_lamp", 5, "The lamp in the cave", "event:cave_lamp", 45.0, 1, Vector2.ZERO, "", "At Kettle Cove, after midnight."],
	["huers_cry", 5, "The huer watching for the shoals", "event:huers_cry", 45.0, 1, Vector2.ZERO, "", "On Gull Ness, late summer."],
	["tolmen_passing", 5, "Passing through the holed stone", "event:tolmen_passing", 40.0, 1, Vector2.ZERO, "", "At the Tolmen, at sunrise in May."],
	["furze_swaling", 5, "Swaling the furze", "event:furze_swaling", 45.0, 1, Vector2.ZERO, "", "On the Furze Down, at winter's end."],
	["sheep_shearing", 5, "Shearing on the down", "event:sheep_shearing", 45.0, 1, Vector2.ZERO, "", "On the Skylark Down, in early summer."],
	["barrow_lights", 5, "Lights over the barrows", "event:barrow_lights", 45.0, 1, Vector2.ZERO, "", "At the Tumulus, on a winter night."],
	["coastguard_patrol", 5, "The coastguard on his rounds", "event:coastguard_patrol", 40.0, 1, Vector2.ZERO, "", "At Coastguard Row, late at night."],
	["fossil_hunting", 5, "Hunting for snakestones", "event:fossil_hunting", 40.0, 1, Vector2.ZERO, "", "On the Fossil Beach, by day."],
	["lighthouse_lamp", 5, "The light on the point", "event:lighthouse_lamp", 60.0, 1, Vector2.ZERO, "", "At the Lighthouse, by night."],
	["samphire_gathering", 5, "Gathering the samphire", "event:samphire_gathering", 45.0, 1, Vector2.ZERO, "", "Under the Samphire Cliffs, at midsummer."],
	["lighthouse", 3, "The lighthouse", "prop:lighthouse", 60.0, 1, Vector2.ZERO, "", "On the point below Coastguard Row."],
	["kite_flying", 5, "Flying the kites", "event:kite_flying", 50.0, 1, Vector2.ZERO, "", "On the Kite Field, in spring."],
	["well_lamp", 5, "The lamp at the wishing well", "event:well_lamp", 40.0, 1, Vector2.ZERO, "", "At the Wishing Well, some evenings."],
	["swallet_lights", 5, "The lights at the swallet", "event:swallet_lights", 40.0, 1, Vector2.ZERO, "", "At the Swallet, autumn nights."],
	["wethers_drinking", 5, "The grey wethers going down to drink", "event:wethers_drinking", 45.0, 1, Vector2.ZERO, "", "At the Grey Wethers, Christmas Eve."],
	["sand_digging", 5, "Digging the sand", "event:sand_digging", 45.0, 1, Vector2.ZERO, "", "In the Sand Pit, spring to autumn."],
	["orchid_hunting", 5, "Looking for the orchids", "event:orchid_hunting", 45.0, 1, Vector2.ZERO, "", "On the Orchid Bank, early summer."],
	["pool_skating", 5, "Skating on the Blind Pool", "event:pool_skating", 50.0, 1, Vector2.ZERO, "", "On the Blind Pool, when it freezes."],
	["horse_scouring", 5, "Scouring the white horse", "event:horse_scouring", 60.0, 1, Vector2.ZERO, "", "At the White Horse, summer's end."],
	["down_evensong", 5, "Evensong at the down chapel", "event:down_evensong", 50.0, 1, Vector2.ZERO, "", "At the Down Chapel, one evening in seven."],
	["telegraph_signalling", 5, "Signalling from the telegraph", "event:telegraph_signalling", 50.0, 1, Vector2.ZERO, "", "On Telegraph Hill, by day."],
	["barn_threshing", 5, "Threshing in the barn", "event:barn_threshing", 45.0, 1, Vector2.ZERO, "", "At the Coombe Farm, in autumn."],
	["wheatear_catching", 5, "The shepherd boys at the wheatear traps", "event:wheatear_catching", 45.0, 1, Vector2.ZERO, "", "On the Wheatear Down, late summer."],
	["lambing_lantern", 5, "The shepherd's lantern at the lambing fold", "event:lambing_lantern", 50.0, 1, Vector2.ZERO, "", "At the Lambing Fold, lambing nights."],
	["hangman_ghost", 5, "The sheep stealer at the stone", "event:hangman_ghost", 40.0, 1, Vector2.ZERO, "", "At the Hangman's Stone, late at night."],
	["ridgeway_drove", 5, "The drove on the Ridgeway", "event:ridgeway_drove", 50.0, 1, Vector2.ZERO, "", "On the Ridgeway, in autumn."],
	["bostal_carter", 5, "The carter on the bostal", "event:bostal_carter", 50.0, 1, Vector2.ZERO, "", "On the Bostal, some evenings."],
	["shutter_telegraph", 3, "The shutter telegraph", "prop:shutter_telegraph", 22.0, 1, Vector2.ZERO, "", "On Telegraph Hill."],
	["kelp_burning", 5, "Burning the kelp", "event:kelp_burning", 60.0, 1, Vector2.ZERO, "", "On the Kelp Shore, summer days."],
	["rock_pooling", 5, "Children at the rock pools", "event:rock_pooling", 45.0, 1, Vector2.ZERO, "", "At the Rock Pools, summer days."],
	["lifeboat_practice", 5, "The lifeboat crew at practice", "event:lifeboat_practice", 50.0, 1, Vector2.ZERO, "", "At the Lifeboat Slip, some mornings."],
	["boats_coming_in", 5, "Hauling up the boats", "event:boats_coming_in", 50.0, 1, Vector2.ZERO, "", "On the Capstan Beach, of an evening."],
	["shrimping", 5, "Shrimping between the groynes", "event:shrimping", 45.0, 1, Vector2.ZERO, "", "On the Groyne Sands, early mornings."],
	["point_fire", 5, "The fire on the point", "event:point_fire", 60.0, 1, Vector2.ZERO, "", "On the Skerry Point, some nights."],
	["sea_bathing", 5, "Bathing from the machines", "event:sea_bathing", 50.0, 1, Vector2.ZERO, "", "On the Bathing Sands, high summer."],
	["pier_lamps", 5, "The anglers' lamps on the pier", "event:pier_lamps", 50.0, 1, Vector2.ZERO, "", "At the Fishing Pier, some evenings."],
	["lifeboat_carriage", 3, "The lifeboat", "prop:lifeboat_carriage", 22.0, 1, Vector2.ZERO, "", "At the Lifeboat Slip."],
	["bathing_machine", 3, "A bathing machine", "prop:bathing_machine", 16.0, 1, Vector2.ZERO, "", "On the Bathing Sands."],
	["fishing_boat_beached", 3, "A fishing boat drawn up", "prop:fishing_boat_beached", 20.0, 1, Vector2.ZERO, "", "On the Capstan Beach."],
	["ship_crew", 5, "The sea-king's crew", "event:ship_crew", 50.0, 1, Vector2.ZERO, "", "At the Ship Stones, a clear night."],
	["hob_forge_glow", 5, "The hob at his forge", "event:hob_forge_glow", 40.0, 1, Vector2.ZERO, "", "At Hob's Forge, some nights."],
	["wreckers_lantern", 5, "The wreckers' lantern", "event:wreckers_lantern", 60.0, 1, Vector2.ZERO, "", "At the Cliff Church, some nights."],
	["arch_sunrise", 5, "Sunrise through the arch", "event:arch_sunrise", 70.0, 1, Vector2.ZERO, "", "At the Sea Arch, midsummer sunrise."],
	["band_plays", 5, "The band on the bandstand", "event:band_plays", 45.0, 1, Vector2.ZERO, "", "On the Promenade, a summer evening."],
	["mermaid_song", 5, "The mermaid on her rock", "event:mermaid_song", 60.0, 1, Vector2.ZERO, "", "At Mermaid's Rock, a clear night."],
	["gun_drill", 5, "The gunners at drill", "event:gun_drill", 40.0, 1, Vector2.ZERO, "", "At the Martello Tower, some days."],
	["camp_fires", 5, "The militia's cook fires", "event:camp_fires", 60.0, 1, Vector2.ZERO, "", "At the Militia Camp, a summer evening."],
	["militia_drill", 5, "The militia drilling", "event:militia_drill", 45.0, 1, Vector2.ZERO, "", "At the Militia Camp, a summer morning."],
	["martello_tower", 3, "The Martello tower", "prop:martello_tower", 30.0, 1, Vector2.ZERO, "", "On the headland at the sea's east end."],
	["bandstand", 3, "The bandstand", "prop:bandstand", 22.0, 1, Vector2.ZERO, "", "On the Promenade."],
	["chalk_arch", 3, "The sea arch", "prop:chalk_arch", 45.0, 1, Vector2.ZERO, "", "Off the Sea Arch beach."],
	["seal_grey", 3, "A grey seal", "prop:seal_grey", 12.0, 1, Vector2.ZERO, "", "At Mermaid's Rock."],
	["drowned_crew", 5, "The drowned at the whale", "event:drowned_crew", 50.0, 1, Vector2.ZERO, "", "At Whale Bones, some nights."],
	["hurrying_lights", 5, "The hurrying lights", "event:hurrying_lights", 50.0, 1, Vector2.ZERO, "", "At Crooked Thorns, after midnight."],
	["punchbowl_light", 5, "The light in the Punchbowl", "event:punchbowl_light", 45.0, 1, Vector2.ZERO, "", "At the Punchbowl, in the small hours."],
	["foxfire", 5, "The foxfire", "event:foxfire", 30.0, 1, Vector2.ZERO, "", "In the Foxfire Wood, any night."],
	["stone_frost", 5, "The stone forest wakes", "event:stone_frost", 60.0, 1, Vector2.ZERO, "", "At the Stone Forest, midwinter."],
	["carr_wisps", 5, "Will-o'-the-wisps", "event:carr_wisps", 40.0, 1, Vector2.ZERO, "", "In the Pale Carr, any night."],
	["white_lady", 5, "The white lady", "event:white_lady", 50.0, 1, Vector2.ZERO, "", "At Mist Mere, an autumn dusk."],
	["willow_follower", 5, "The follower in the willows", "event:willow_follower", 40.0, 1, Vector2.ZERO, "", "In the Walking Willows, late at night."],
	["whale_skeleton", 3, "The whale's bones", "prop:whale_skeleton", 30.0, 1, Vector2.ZERO, "", "On the shingle at the sea's west end."],
	["thorn_windswept", 3, "A crooked thorn", "prop:thorn_windswept", 15.0, 1, Vector2.ZERO, "", "On the slope above the whale."],
	["birch_dead", 3, "A dead birch", "prop:birch_dead", 15.0, 1, Vector2.ZERO, "", "In the bog of the Pale Carr."],
	["stone_stump", 3, "A stone stump", "prop:stone_stump", 12.0, 1, Vector2.ZERO, "", "On the chalk shelf of the Stone Forest."],
	["hush_let_go", 5, "Letting the hush go", "event:hush_let_go", 45.0, 1, Vector2.ZERO, "", "At the head of the Hush, some mornings."],
	["gold_panning", 5, "Panning for gold", "event:gold_panning", 45.0, 1, Vector2.ZERO, "", "In Gold Beck, spring to autumn."],
	["prospectors_fire", 5, "The prospectors' fire", "event:prospectors_fire", 40.0, 1, Vector2.ZERO, "", "At Gold Beck, of an evening."],
	["cup_marks_dawn", 5, "The equinox sunrise on the cup marks", "event:cup_marks_dawn", 40.0, 1, Vector2.ZERO, "", "At the Cup Marks, at the spring equinox."],
	["lochan_ice", 5, "Cutting ice on the lochan", "event:lochan_ice", 50.0, 1, Vector2.ZERO, "", "On Mirror Lochan, when it freezes."],
	["bilberry_picking", 5, "Picking the bilberries", "event:bilberry_picking", 45.0, 1, Vector2.ZERO, "", "On Bilberry Brow, late summer."],
	["echo_hunt", 5, "The hunt along Echo Crag", "event:echo_hunt", 50.0, 1, Vector2.ZERO, "", "At Echo Crag, a winter night."],
	["refuge_lamp", 5, "The lamp at the refuge", "event:refuge_lamp", 40.0, 1, Vector2.ZERO, "", "At the Refuge Hut, of an evening."],
	["goat_feral", 3, "A wild goat", "prop:goat_feral", 14.0, 1, Vector2.ZERO, "", "On the Goat Crags."],
	["cup_ring_rock", 3, "The cup-and-ring rock", "prop:cup_ring_rock", 12.0, 1, Vector2.ZERO, "", "At the Cup Marks."],
]
## How far above a landmark's base to aim at it (m).
const AIM_UP := {"windmill": 6.0, "windmill_capped": 6.0, "chapel": 4.0, "tree_oak_ancient": 5.0, "watermill": 2.5,
		"tree_oak_01": 4.0, "tree_oak_02": 4.0, "tree_birch_01": 3.5, "tree_birch_02": 3.5, "crannog": 3.0, "broch": 5.0,
		"vardo": 2.0, "holed_stone": 1.2, "dovecote": 3.5,
		"cairn_01": 0.8, "tree_pine_scots": 8.0,
		"peel_ruin": 5.0, "beaver_lodge": 0.6, "engine_house_ruin": 6.0, "cottage_ruin": 2.5, "bridge_broken": 1.5,
		"church_tower_ruin": 7.0, "statue_fallen_king": 1.2, "statue_head_giant": 1.5, "column_broken": 2.2,
		"statue_angel_weathered": 1.4, "tent_canvas": 1.0, "statue_guardian": 3.0, "arch_ruin": 4.0, "aqueduct_ruin": 4.0,
		"statue_hand_giant": 1.5, "sarcophagus_stone": 0.5, "armillary_ruin": 1.6, "statue_mourner": 0.8,
		"statue_legs_colossal": 3.5, "mausoleum_domed": 3.0, "rotunda_ruin": 3.0, "orangery_ruin": 2.5, "gibbet": 2.2,
		"saw_trestle": 0.8, "hurdle_wattle": 0.5, "glass_furnace": 1.0, "bath_hypocaust": 0.4, "altar_roman": 0.6,
		"bell_mould": 0.9, "pole_lathe": 0.8, "cave_mouth": 2.0, "coracle": 0.2, "clootie_thorn": 1.5,
		"stele_roman": 1.0, "mosaic_floor": 0.0, "hawk_block": 0.6, "linen_bleach": 0.0,
		"priory_church": 8.0, "cloister_walk": 1.6, "pageant_wagon": 2.2, "well_dressing": 1.1, "millstone": 0.1,
		"reed_stook": 1.0, "village_stocks": 0.5, "woad_mill": 0.8, "pig_01": 0.4, "staddle_granary": 2.0,
		"mistletoe_ball": 0.3, "bee_bole_wall": 0.9, "bog_oak": 0.4, "market_cross": 2.0,
		"bell_pit_windlass": 1.0, "plague_stone": 0.3, "teasel_rack": 1.0, "blind_house": 1.6, "popinjay_pole": 6.0,
		"coin_log": 0.4, "quintain": 1.8, "sluice_gate": 2.0, "ship_wreck": 2.0, "net_rack": 1.2, "lighthouse": 7.0,
		"shutter_telegraph": 4.0, "lifeboat_carriage": 1.2, "bathing_machine": 1.4, "fishing_boat_beached": 1.0,
		"martello_tower": 3.5, "bandstand": 2.5, "chalk_arch": 4.0, "seal_grey": 0.3, "whale_skeleton": 2.0,
		"thorn_windswept": 1.5, "birch_dead": 3.0, "stone_stump": 0.4, "goat_feral": 0.5, "cup_ring_rock": 0.3}
const HOUSE_UP := 3.0  # aim this far above a house's base

var world: Node3D  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd

var raised := false  # the camera is up (others may ask)
var _zoom := 1.0
var _got := {}  # shot id -> {"file", "day", "time", "where", "weather"}
var _taken := 0  # photos taken, all told
var _props := {}  # asset id -> [[node, aim point, foot]]
var _crowns := {}  # cells (CROWN_CELL_M) -> [AABB of a tree's leaves, world frame] (leaves have no collision)
var _frame: Control
var _print: PanelContainer
var _print_pic: TextureRect
var _print_text: Label
var _print_tween: Tween
var _album: PanelContainer
var _album_title: Label
var _album_count: Label
var _album_grid: GridContainer
var _page := 0
var _shown := false
var _tween: Tween
var _click: AudioStreamPlayer
var _busy := false


func _ready() -> void:
	layer = 12
	DirAccess.make_dir_recursive_absolute(DIR)
	_load()
	_find_props()
	_frame = Viewfinder.new()
	_frame.photos = self
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.visible = false
	add_child(_frame)
	_build_print()
	_build_album()
	_click = AudioStreamPlayer.new()
	_click.stream = _shutter()
	_click.volume_db = -6.0
	add_child(_click)


func _unhandled_input(event: InputEvent) -> void:
	if world != null and world.get("picking"):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_C:
				_raise(not raised)
			KEY_V:
				_toggle_album()
			KEY_O:
				if _shown:
					OS.shell_open(ProjectSettings.globalize_path(DIR))
			KEY_LEFT, KEY_RIGHT:
				if _shown:
					_page = posmod(_page + (1 if event.physical_keycode == KEY_RIGHT else -1), PAGES.size())
					_refresh()
					get_viewport().set_input_as_handled()
	elif raised and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom * ZOOM_STEP)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom / ZOOM_STEP)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			take()
			get_viewport().set_input_as_handled()


func _raise(up: bool) -> void:
	raised = up
	_frame.visible = up
	_set_zoom(1.0 if not up else _zoom)
	if not up:
		_zoom = 1.0


func _set_zoom(z: float) -> void:
	_zoom = clampf(z, 1.0, ZOOM_MAX)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		camera.fov = BASE_FOV / (_zoom if raised else 1.0)
	if walker != null and "look_scale" in walker:
		walker.look_scale = 1.0 / (_zoom if raised else 1.0)
	_frame.queue_redraw()


func zoom() -> float:
	return _zoom


## Take a photo of the view now: saved, judged against the shots, a print shown.
func take() -> void:
	if _busy:
		return
	_busy = true
	var camera := get_viewport().get_camera_3d()
	var got := judge(camera) if camera != null else []
	# hide every overlay for the one frame the picture is taken from
	var hidden := []
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.visible:
			hidden.append(n)
			n.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for n in hidden:
		if is_instance_valid(n):
			n.visible = true
	_click.play()
	_taken += 1
	var file := "%s/day%d_%s_%d.jpg" % [DIR, world.day, world.clock().replace(":", ""), _taken]
	img.save_jpg(file, 0.9)
	var where := _where()
	var names := []
	for id in got:
		if not _got.has(id):
			_got[id] = {"file": file, "day": world.day, "time": world.clock(), "where": where, "weather": world.weather}
			names.append(_shot(id)[2])
	_save()
	print("photos: %s%s" % [file, (" | " + ", ".join(names)) if not names.is_empty() else ""])
	_show_print(img, names)
	if _shown:
		_refresh()
	_busy = false


## The shots (ids) the view from `camera` gets now, got before or not.
func judge(camera: Camera3D) -> Array:
	var subjects := _subjects()
	var out := []
	var h: float = DAYLIGHT.solar(world.hour)  # shots' hours are a midsummer's, laid over today's day
	var rays := [0]
	for s in SHOTS:
		var hours: Vector2 = s[6]
		if hours != Vector2.ZERO and not _in_hours(h, hours):
			continue
		if s[7] != "" and world.weather != s[7]:
			continue
		if s.size() > 9 and not _season_ok(s[9]):
			continue
		var n := 0
		for t in subjects.get(s[3], []):
			if _in_frame(camera, t[0], t[1], s[4], rays, t[2]):
				n += 1
				if n >= s[5]:
					break
		if n >= s[5]:
			out.append(s[0])
	return out


## Everything that can be in a photo now: what -> [[aim point, the node whose own collision does not count]].
func _subjects() -> Dictionary:
	var out := {}
	for node in world._life:
		if not is_instance_valid(node):
			continue
		var list := []
		if node.has_method("sightings"):
			list.append_array(node.sightings())
		if node.has_method("photo_subjects"):
			list.append_array(node.photo_subjects())
		for s in list:
			if not out.has(s[0]):
				out[s[0]] = []
			out[s[0]].append([s[1], s[2] if s.size() > 2 else null, null])
	for s in SHOTS:
		var what: String = s[3]
		if what.begins_with("prop:") and not out.has(what):
			out[what] = []
			for id in what.substr(5).split(","):
				for p in _props.get(id, []):
					out[what].append([p[1], p[0], p[2]])
	out["village"] = []
	for sec in world._sections.values():
		if sec.has_node("Buildings"):
			for house in sec.get_node("Buildings").get_children():
				if house is Node3D:
					out["village"].append([house.global_position + Vector3.UP * HOUSE_UP, house, null])
	out["lake"] = []
	for lake in world.lakes:
		var r: Array = lake["rect"]
		var y := float(lake["level"]) + 0.1
		var c := Vector2((r[0] + r[2]) / 2.0, (r[1] + r[3]) / 2.0)
		for k in [Vector2(0, 0), Vector2(-0.25, 0), Vector2(0.25, 0), Vector2(0, -0.25), Vector2(0, 0.25)]:
			out["lake"].append([Vector3(c.x + k.x * (r[2] - r[0]), y, c.y + k.y * (r[3] - r[1])), null, null])
	return out


## Is `at` in the picture: in front, inside the frame's edges, near enough after the zoom, nothing in the way
## (but `own`, the subject itself). With `foot` (a landmark's), that too is in the frame, and the thing stands at
## least MIN_SPAN of the picture's height from foot to top.
func _in_frame(camera: Camera3D, at: Vector3, own, near_m: float, rays: Array, foot = null) -> bool:
	if not _on_screen(camera, at):
		return false
	if foot != null:
		if not _on_screen(camera, foot):
			return false
		var view_h := get_viewport().get_visible_rect().size.y
		if camera.unproject_position(at).distance_to(camera.unproject_position(foot)) < MIN_SPAN * view_h:
			return false
	var eye := camera.global_position
	var d := eye.distance_to(at)
	if d * camera.fov / BASE_FOV > near_m or d < 0.05:
		return false
	if rays[0] >= MAX_RAYS:
		return false
	rays[0] += 1
	var q := PhysicsRayQueryParameters3D.create(eye, at)
	if walker != null:
		q.exclude = [walker.get_rid()]
	if not _clear(camera, eye, at, own):
		return false
	return foot == null or _clear(camera, eye, (at + foot) / 2.0, own)


## Nothing solid and no tree's leaves between `eye` and `at` (but `own`, the subject itself).
func _clear(camera: Camera3D, eye: Vector3, at: Vector3, own) -> bool:
	var d := eye.distance_to(at)
	var q := PhysicsRayQueryParameters3D.create(eye, at)
	if walker != null:
		q.exclude = [walker.get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and eye.distance_to(hit["position"]) <= d - CLEAR_M:
		if not (own is Node and is_instance_valid(own) and (hit["collider"] == own or own.is_ancestor_of(hit["collider"]))):
			return false
	# the leaves: crowns along the way (not one the eye or the subject is in: a bird in a tree, you under one)
	var lo := Vector2(minf(eye.x, at.x), minf(eye.z, at.z))
	var hi := Vector2(maxf(eye.x, at.x), maxf(eye.z, at.z))
	for cx in range(floori(lo.x / CROWN_CELL_M), floori(hi.x / CROWN_CELL_M) + 1):
		for cz in range(floori(lo.y / CROWN_CELL_M), floori(hi.y / CROWN_CELL_M) + 1):
			for box in _crowns.get(Vector2i(cx, cz), []):
				var b: AABB = box
				if b.has_point(eye) or b.grow(0.5).has_point(at):
					continue
				if b.intersects_segment(eye, at):
					return false
	return true


func _on_screen(camera: Camera3D, at: Vector3) -> bool:
	if camera.is_position_behind(at):
		return false
	var view := get_viewport().get_visible_rect().size
	var sp := camera.unproject_position(at)
	return sp.x >= view.x * EDGE_IN and sp.x <= view.x * (1.0 - EDGE_IN) and sp.y >= view.y * EDGE_IN 			and sp.y <= view.y * (1.0 - EDGE_IN)


func _find_props() -> void:
	for sec in world._sections.values():
		if not sec.has_node("Props"):
			continue
		for prop in sec.get_node("Props").get_children():
			if prop is Node3D and prop.scene_file_path != "" and prop.scene_file_path.get_file().begins_with("tree_"):
				for box in _crown_boxes(prop):
					for cx in range(floori(box.position.x / CROWN_CELL_M), floori(box.end.x / CROWN_CELL_M) + 1):
						for cz in range(floori(box.position.z / CROWN_CELL_M), floori(box.end.z / CROWN_CELL_M) + 1):
							var k := Vector2i(cx, cz)
							if not _crowns.has(k):
								_crowns[k] = []
							_crowns[k].append(box)
	var wanted := {}
	for s in SHOTS:
		if String(s[3]).begins_with("prop:"):
			for id in String(s[3]).substr(5).split(","):
				wanted[id] = true
	for sec in world._sections.values():
		if not sec.has_node("Props"):
			continue
		for prop in sec.get_node("Props").get_children():
			if not prop is Node3D or prop.scene_file_path == "":
				continue
			var id: String = prop.scene_file_path.get_file().get_basename()
			if wanted.has(id):
				if not _props.has(id):
					_props[id] = []
				_props[id].append([prop, prop.global_position + Vector3.UP * AIM_UP.get(id, 2.0) * prop.scale.y,
						prop.global_position + Vector3.UP * 0.3])


## A tree's leaves as boxes (world frame), shrunk to CROWN_SHRINK across: its leaf cards ("*_foliage"), or for a
## tree made in one piece the top of it, from CROWN_FROM of its height up.
static func _crown_boxes(tree: Node3D) -> Array:
	var out := []
	var meshes := tree.find_children("*", "MeshInstance3D", true, false)
	var leaves := meshes.filter(func(m): return String(m.name).ends_with("_foliage"))
	if leaves.is_empty():
		var whole := AABB()
		var first := true
		for m in meshes:
			if String(m.name).ends_with("_shadow"):
				continue
			var b: AABB = m.global_transform * m.get_aabb()
			whole = b if first else whole.merge(b)
			first = false
		if first:
			return out
		var cut := whole.size.y * CROWN_FROM
		leaves = [AABB(whole.position + Vector3(0, cut, 0), whole.size - Vector3(0, cut, 0))]
	else:
		leaves = leaves.map(func(m): return m.global_transform * m.get_aabb())
	for b in leaves:
		var box: AABB = b
		var shrink := 0.5 * (1.0 - CROWN_SHRINK)
		out.append(AABB(box.position + Vector3(box.size.x * shrink, box.size.y * shrink * 0.5, box.size.z * shrink),
				Vector3(box.size.x * CROWN_SHRINK, box.size.y * (1.0 - shrink), box.size.z * CROWN_SHRINK)))
	return out


## Whether now is the time of year `cond` wants (see SHOTS).
func _season_ok(cond: Dictionary) -> bool:
	var now: Dictionary = world.season_now
	for k: String in cond:
		if k == "season":
			if SEASONS.season(now.get("p", SEASONS.MIDSUMMER)) != cond[k]:
				return false
		elif k.begins_with("-"):
			if float(now.get(k.substr(1), 0.0)) > float(cond[k]):
				return false
		elif float(now.get(k, 0.0)) < float(cond[k]):
			return false
	return true


static func _in_hours(h: float, from_to: Vector2) -> bool:
	return fposmod(h - from_to.x, 24.0) < fposmod(from_to.y - from_to.x, 24.0)


func _where() -> String:
	var p := walker.global_position if walker != null else Vector3.ZERO
	var sec: Node3D = world.section_at(p.x, p.z)
	return world.title_of(sec.section_name) if sec != null else "beyond the paths"


func _shot(id: String) -> Array:
	for s in SHOTS:
		if s[0] == id:
			return s
	return []


# -- the print and the album ---------------------------------------------------------------------------------

func _build_print() -> void:
	_print = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.95, 0.93, 0.88)
	style.set_content_margin_all(8)
	style.content_margin_bottom = 10
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 10
	_print.add_theme_stylebox_override("panel", style)
	_print.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_print)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_print.add_child(box)
	_print_pic = TextureRect.new()
	_print_pic.custom_minimum_size = Vector2(288, 162)
	_print_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_print_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	box.add_child(_print_pic)
	_print_text = _label(14, Color(0.2, 0.18, 0.15))
	_print_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_print_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_print_text.custom_minimum_size.x = 288
	box.add_child(_print_text)
	_print.modulate.a = 0.0
	_print.visible = false


func _show_print(img: Image, names: Array) -> void:
	var small := img.duplicate() as Image
	small.resize(576, int(576.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	_print_pic.texture = ImageTexture.create_from_image(small)
	_print_text.text = ("Got: " + ", ".join(names) + "\n%d of %d in the album  · V" % [_got.size(), SHOTS.size()]) \
			if not names.is_empty() else "Saved  · V for the album"
	_print.visible = true
	_print.reset_size()
	var view := get_viewport().get_visible_rect().size
	var to := Vector2(view.x - _print.size.x - 30.0, view.y - _print.size.y - 30.0)
	_print.position = to + Vector2(0, 40)
	_print.rotation = deg_to_rad(-2.0)
	if _print_tween != null:
		_print_tween.kill()
	_print_tween = create_tween()
	_print_tween.set_parallel(true)
	_print_tween.tween_property(_print, "modulate:a", 1.0, 0.25)
	_print_tween.tween_property(_print, "position", to, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_print_tween.chain().tween_interval(PRINT_S if names.is_empty() else PRINT_S * 1.6)
	_print_tween.chain().tween_property(_print, "modulate:a", 0.0, 0.6)
	_print_tween.chain().tween_callback(func() -> void: _print.visible = false)


func _build_album() -> void:
	_album = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	_album.add_theme_stylebox_override("panel", style)
	_album.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_album)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_album.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	_album_title = _label(24, TITLE)
	_album_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_album_title)
	_album_count = _label(14, SUBTLE)
	_album_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_album_count)
	_album_grid = GridContainer.new()
	_album_grid.columns = 2
	_album_grid.add_theme_constant_override("h_separation", 26)
	_album_grid.add_theme_constant_override("v_separation", 10)
	box.add_child(_album_grid)
	var foot := _label(12, Color(SUBTLE, 0.7))
	foot.text = "Left and Right to turn the page  · O opens the photos folder  · C raises the camera  · V to hide"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(foot)
	_album.modulate.a = 0.0
	_album.visible = false


func _toggle_album() -> void:
	_shown = not _shown
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if _shown:
		_refresh()
		_album.visible = true
		_print.visible = false
		_tween.tween_property(_album, "modulate:a", 1.0, FADE_S)
	else:
		_tween.tween_property(_album, "modulate:a", 0.0, FADE_S)
		_tween.tween_callback(func() -> void: _album.visible = false)


func _refresh() -> void:
	_album_title.text = "Photo album  · %s" % PAGES[_page]
	_album_count.text = "%d of %d shots  · %d photos taken" % [_got.size(), SHOTS.size(), _taken]
	for c in _album_grid.get_children():
		c.queue_free()
	for s in SHOTS:
		if s[1] != _page:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.custom_minimum_size.x = 400
		_album_grid.add_child(row)
		var pic := TextureRect.new()
		pic.custom_minimum_size = THUMB
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(pic)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var name := _label(16, GOT if _got.has(s[0]) else NOT_GOT)
		name.text = s[2] if _got.has(s[0]) or s[0] != "dragon" else "?"
		text.add_child(name)
		var note := _label(12, Color(SUBTLE, 0.85))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 240
		text.add_child(note)
		if _got.has(s[0]):
			var g: Dictionary = _got[s[0]]
			note.text = "Day %d at %s, %s." % [int(g["day"]), g["time"], g["where"]]
			pic.texture = _thumb(g["file"])
		else:
			note.text = s[8]
			var blank := Image.create(16, 9, false, Image.FORMAT_RGB8)
			blank.fill(Color(0.16, 0.18, 0.17))
			pic.texture = ImageTexture.create_from_image(blank)
	_album.reset_size()
	var view := get_viewport().get_visible_rect().size
	_album.position = Vector2((view.x - _album.size.x) / 2.0, maxf(20.0, (view.y - _album.size.y) / 2.0))


func _thumb(file: String) -> Texture2D:
	var img := Image.load_from_file(ProjectSettings.globalize_path(file)) if FileAccess.file_exists(file) else null
	if img == null:
		img = Image.create(16, 9, false, Image.FORMAT_RGB8)
		img.fill(Color(0.3, 0.25, 0.2))
	else:
		img.resize(int(THUMB.x * 2), int(THUMB.y * 2), Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(img)


func _label(size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A shutter: two short clicks of filtered noise, made here (no sound file).
static func _shutter() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.12)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := 0.0
	for i in n:
		var t := float(i) / rate
		var env := exp(-t * 180.0) + 0.6 * exp(-maxf(0.0, t - 0.06) * 220.0) * (1.0 if t >= 0.06 else 0.0)
		last = last * 0.55 + rng.randf_range(-1.0, 1.0) * 0.45
		data.encode_s16(i * 2, int(clampf(last * env * 0.9, -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s


# -- keeping it ----------------------------------------------------------------------------------------------

func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary:
		if data.get("got") is Dictionary:
			for id in data["got"]:
				if not _shot(id).is_empty() and data["got"][id] is Dictionary:
					_got[id] = data["got"][id]
		_taken = int(data.get("taken", 0))


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"got": _got, "taken": _taken}, "\t"))


## The viewfinder: corner marks, a faint rule of thirds, the zoom, and what the keys do.
class Viewfinder extends Control:
	var photos: CanvasLayer

	func _draw() -> void:
		var s := size
		var m := Vector2(s.x * 0.06, s.y * 0.06)
		var c := Color(1, 1, 1, 0.85)
		var l := minf(s.x, s.y) * 0.06
		for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var p := Vector2(lerpf(m.x, s.x - m.x, corner.x), lerpf(m.y, s.y - m.y, corner.y))
			var dx := l if corner.x == 0 else -l
			var dy := l if corner.y == 0 else -l
			draw_line(p, p + Vector2(dx, 0), c, 2.0)
			draw_line(p, p + Vector2(0, dy), c, 2.0)
		var faint := Color(1, 1, 1, 0.16)
		for k in [1.0 / 3.0, 2.0 / 3.0]:
			draw_line(Vector2(s.x * k, m.y), Vector2(s.x * k, s.y - m.y), faint, 1.0)
			draw_line(Vector2(m.x, s.y * k), Vector2(s.x - m.x, s.y * k), faint, 1.0)
		var mid := s / 2.0
		draw_line(mid - Vector2(10, 0), mid + Vector2(10, 0), c, 1.0)
		draw_line(mid - Vector2(0, 10), mid + Vector2(0, 10), c, 1.0)
		var font := get_theme_default_font()
		draw_string(font, Vector2(m.x, s.y - m.y + 26), "x%.1f" % photos.zoom(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
		draw_string(font, Vector2(s.x - m.x - 420, s.y - m.y + 26),
				"Click to take  · wheel to zoom  · C to lower", HORIZONTAL_ALIGNMENT_RIGHT, 420, 14, Color(c, 0.7))
