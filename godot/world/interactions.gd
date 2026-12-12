extends Node
## Small things to do (finds.gd asks it, and shows its prompt and cards): sit on a bench and rest till the next
## part of the day, read a signpost, ring a bell, drink from a pump or a well, light or put out a lantern, pat
## the sheep and cows, read a gravestone, peer into a crypt (by night it answers back), wish at the moon well, look over a
## market stall, watch the deer or a windmill's sails, lay a hand on a stone stag, look at the ducking stool, the
## maypole, the topiary peacocks, the bottle kiln and the oast house, pick a sprig of lavender, look out to the
## crannog and into the broch, look over the bothy still, take a peat, try a lifting stone (the bigger, the less
## it gives), admire a painted wagon, look at the cloth on the tenters, warm your hands at the bread oven, look
## through the hag stone (by night you see more than you should), pull an ear from a stook, lift an eel trap,
## pick an apple, look over the cider press, watch the doves at the dovecote, look at a charcoal clamp, add a stone
## to a cairn on the fells, lay a hand on an old Scots pine, look down into the grikes of a limestone pavement,
## watch the beavers' lodge, look up at the ruined pele tower, look into the old engine house, look in at an
## empty cottage, look at the broken bridge, listen for the drowned bell from the mere's shore, look at the fallen
## king, the sunken head, a broken column and a weathered angel in the lost realm, look into a delver's tent, look up
## at a stone guardian, the ruined arch, the aqueduct and the drowned hand on the plateau beyond it, look at a king's
## tomb, the bronze armillary sphere, a stone mourner and the broken colossus in the high fells, look at the
## mausoleum in God's Acre, the temple on the mere, the old orangery and the gibbet in the lost mansion's park,
## look at the saw pit in the sawyers' dell and the shepherds' wattle hurdles on the high pasture, look at the
## glassmakers' furnace, the Roman hypocaust, the altars of Mithras and the new-cast bell south of the kingfisher pool
## and pick a cherry in the Cherry Garth (its trees are tree_apple, made cherries by SECTION_KINDS), watch the
## bodgers' pole lathe, look into the Bone Cave, look at a coracle on the Coracle Mere and tie a rag to the thorn at
## the Clootie Well (SECTION_KINDS also makes the Legion Fort's altar, arch and columns, the Amphitheatre's columns,
## the Legion Road's tomb altars and milestones, Stane Ford's milestone and the bodgers' shelter their own things),
## read a Roman tombstone on Tomb Street, pick saffron in the Saffron Close, look at the dolphin floor in the
## Mosaic Field, at a hawk on its block at the Hawking Mews and at the linen on the Bleach Green (SECTION_KINDS
## makes Tomb Street's altars, coffins and domed tomb Roman ones, and the Mosaic Field's tent the antiquaries'),
## listen at the door of the priory church and walk the cloister round the priory's garth,
## look over the pageant wagon on Pageant Green, at the dressed well at Ladywell, at the millstones in the Millstone
## Delph and at the reed stooks in the Reedcutters' Fen, sit in the stocks at Stocks Cross, look at the woad mill on
## the Woad Ground and under the granary in the Rick Yard, scratch a pig's back in the Pannage Wood, look up at the
## mistletoe in the Mistletoe Orchard and at the green man in his grove (SECTION_KINDS makes the giant head his),
## listen at the bee boles, look at a black bog oak in the Bog Oaks and into Hob's cave (SECTION_KINDS makes Hob's
## Hole's cave mouth his), sit on the steps of the butter cross, look down the bell pit, look at the nymphs' shrine
## at the Nymphaeum (its altar, floor and stone) and at the withies drying in the Willow Holt, look at the plague
## stone, a teasel rack and the blind house, at the Nine Maidens (their standing stones, by SECTION_KINDS) and into
## the great dene hole (SECTION_KINDS makes the Dene Holes' cave mouth one), look up at the popinjay, press a coin
## into the coin tree, pick up a flint at the Knappers' Yard, look at a scarecrow and up at the fen lantern (the
## Lantern Tower's ruined church tower, by SECTION_KINDS), tilt at the quintain, look into a salt pan at the Salt
## Springs, pat the hounds at the Hunt Kennels, smell the wise woman's herbs (her drying racks, by SECTION_KINDS) and
## touch the stones on Dragon Hill and at the Elf Hill's door (by SECTION_KINDS), wind the sluice gate in the Sea
## Bank, shoo the geese on Goose Green, mend the nets on a net rack, look at the wreck on the strand, into the holm
## chapel (SECTION_KINDS makes Chapel Holm's chapel one) and in at the looker's hut and the warrener's
## (SECTION_KINDS, from the shepherd's huts), look at the mill wheel on a watermill, pick a pear in the Perry Orchard
## (SECTION_KINDS), look into the hollow oak in Smugglers' Lane and the cave at Kettle Cove, and stand on the huer's
## cairn on Gull Ness (SECTION_KINDS), look up at the lighthouse, crawl through the holed stone at the Tolmen, look
## at a barrow on the Tumulus, split a stone for a snakestone on the Fossil Beach, pick rock samphire under the
## Samphire Cliffs and look in at the shepherd's hut on the Skylark Down (SECTION_KINDS), make a wish at the Wishing
## Well (its well-head, by SECTION_KINDS), look into the Swallet (its cave mouth), lay a hand on a grey wether (the
## Grey Wethers' boulders), look at the orchids on the Orchid Bank (`flowers_orchid_01`) and at the sand face in the Sand
## Pit (its crag slabs), look up at the shutter telegraph, look in at the Down Chapel (its chapel, by SECTION_KINDS),
## look into the shepherd's hut at the Lambing Fold, look at the Hangman's Stone (its runestone) and read the
## waystone on the Ridgeway (its lifting stone), look in a bathing machine, the crab pots and a beached fishing boat,
## at the lifeboat and the driftwood, push a capstan bar, look in a rock pool (SECTION_KINDS makes the Rock Pools'
## limestone ledges pools) and at a kelp pit (the Kelp Shore's fire pits), look up at the Martello tower, listen at
## the bandstand, look out at the sea arch and at a grey seal, lay a hand on a stone of the Ship Stones (its
## runestones, by SECTION_KINDS), look under the capstone at Hob's Forge (its dolmen), look over the Cliff Church
## (its ruined tower) and into a militiaman's tent (the Militia Camp's tents), walk under the whale's ribs, look
## along a crooked thorn, knock on a dead birch, sit on a stone stump, read the stone at Crooked Thorns (its
## runestone, by SECTION_KINDS), look at the foxfire on a log in the Foxfire Wood (its fallen logs), look down into
## the Punchbowl's pool and out over Mist Mere (their bog oaks), and look at the scarecrow in the Walking Willows,
## watch a wild goat, trace the cups and rings on the marked rocks, and at the new places on the mountain the Hush's
## sluice, the prospectors' tents, the shouting stone under Echo Crag and the refuge bell (SECTION_KINDS),
## talk to the villagers (talk.gd says what they say), and join the gathering by the fire on
## Fair Green once the stories are told (gathering.gd). Come within reach of one and look at it, and the prompt
## says what Q does; a clue or a find not looked at yet comes first.
##
## Sitting lowers the eye and hurries the clock on (as N does); moving (WASD, Space, P, H) or Q gets up again. A
## lantern lit or put out by hand stays so till the lamps next change at dusk or dawn (night_lights.gd).

const SOUNDS := preload("res://world/sounds.gd")
const TALK := preload("res://world/talk.gd")
const ERRANDS := preload("res://world/errands.gd")
const FISHING := preload("res://world/fishing.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const TALK_M := 3.2  # a villager this near can be talked to
const REACH_M := 3.5
const LOOK_DEG := 30.0
const PART_NAMES := ["sunrise", "the morning", "the afternoon", "sunset", "nightfall"]  # world.gd PARTS_H
const BELL_STROKES := 3
const BELL_GAP_S := 1.7

## Asset id -> what it is.
const KINDS := {
	"bench_park": "bench", "bench_park_ornate": "bench",
	"signpost_crossroads": "signpost",
	"bell_tower": "bell", "bell_tower_pavilion": "bell",
	"pump_water": "pump",
	"well_stone": "well", "well_stone_gabled": "well",
	"lamp_lantern": "lantern",
	"sheep_01": "sheep", "sheep_02": "sheep",
	"cow_01": "cow",
	"gravestone_01": "grave", "gravestone_02": "grave", "gravestone_03": "grave", "gravestone_04": "grave",
	"gravestone_05": "grave",
	"crypt_01": "crypt", "crypt_02": "crypt",
	"well_moon": "wish",
	"stall_market": "stall", "stall_market_awning": "stall",
	"deer_01": "deer",
	"windmill": "mill", "windmill_capped": "mill",
	"statue_stag": "stag",
	"ducking_stool": "stool", "maypole": "maypole", "topiary_peacock": "topiary", "kiln_bottle": "kiln",
	"oast_house": "oast", "lavender_bush": "lavender",
	"crannog": "crannog", "broch": "broch", "pot_still": "still", "peat_stack": "peat", "lifting_stone": "lift",
	"vardo": "vardo", "tenter_frame": "tenter", "bread_oven": "oven", "holed_stone": "hagstone", "corn_stook": "stook",
	"eel_trap": "eel", "tree_apple": "apple", "cider_press": "press", "dovecote": "doves", "charcoal_clamp": "clamp",
	"cairn_01": "cairn", "tree_pine_scots": "pine",
	"limestone_pavement": "clints", "beaver_lodge": "lodge", "peel_ruin": "peel",
	"engine_house_ruin": "engine", "cottage_ruin": "cottage", "bridge_broken": "brokenbridge",
	"church_tower_ruin": "drowned",
	"statue_fallen_king": "king", "statue_head_giant": "head", "column_broken": "column",
	"statue_angel_weathered": "angel",
	"tent_canvas": "tent", "statue_guardian": "guardian", "arch_ruin": "arch", "aqueduct_ruin": "aqueduct",
	"statue_hand_giant": "hand",
	"sarcophagus_stone": "sarcophagus", "armillary_ruin": "sphere", "statue_mourner": "mourner",
	"statue_legs_colossal": "colossus",
	"mausoleum_domed": "mausoleum", "rotunda_ruin": "rotunda", "orangery_ruin": "orangery", "gibbet": "gibbet",
	"saw_trestle": "sawpit", "hurdle_wattle": "hurdle",
	"glass_furnace": "furnace", "bath_hypocaust": "hypocaust", "altar_roman": "altar", "bell_mould": "newbell",
	"pole_lathe": "lathe", "cave_mouth": "cave", "coracle": "coracle", "clootie_thorn": "clootie",
	"stele_roman": "stele", "crocus_saffron": "saffron", "mosaic_floor": "mosaic", "hawk_block": "hawk",
	"linen_bleach": "linen", "priory_church": "priorychurch", "cloister_walk": "cloister",
	"pageant_wagon": "pageant", "well_dressing": "dressing", "millstone": "millstone", "reed_stook": "reedstook",
	"village_stocks": "stocks", "woad_mill": "woadmill", "pig_01": "pig", "staddle_granary": "granary",
	"mistletoe_ball": "mistletoe", "bee_bole_wall": "beeboles", "bog_oak": "bogoak",
	"market_cross": "marketcross", "bell_pit_windlass": "bellpit",
	"plague_stone": "plague", "teasel_rack": "teasel", "blind_house": "blindhouse", "runestone": "_stone",
	"popinjay_pole": "popinjay", "coin_log": "coins", "flint_pile": "flints", "scarecrow": "scarecrow",
	"quintain": "quintain", "salt_pan": "saltpan", "hound_couple": "hounds",
	"sluice_gate": "sluice", "goose_gaggle": "geese",
	"net_rack": "nets", "ship_wreck": "wreck", "chapel": "_chapel", "shepherds_hut": "_hut",
	"watermill": "wheel", "tree_oak_ancient": "_oak",
	"lighthouse": "light", "flowers_parsley_01": "_parsley", "barrow_mound": "barrow",
	"boulder_02": "_sarsen", "flowers_orchid_01": "orchid", "crag_face_01": "_slab",
	"shutter_telegraph": "telegraph",
	"bathing_machine": "bathing", "crab_pots": "crabpots", "capstan_wooden": "capstan", "lifeboat_carriage": "lifeboat",
	"driftwood_01": "driftwood", "fishing_boat_beached": "fishingboat", "fire_pit": "_firepit",
	"martello_tower": "martello", "bandstand": "bandstand", "chalk_arch": "seaarch", "seal_grey": "seal",
	"dolmen": "_dolmen",
	"whale_skeleton": "whalebones", "thorn_windswept": "crookedthorn", "birch_dead": "palebirch",
	"stone_stump": "stonestump", "log_fallen": "_log",
	"goat_feral": "goat", "cup_ring_rock": "cupmarks",
}
## A section where an asset is something else (section -> {kind -> kind}): the Cherry Garth's trees are cherries,
## the Legion Fort's altar, arch and columns are the legion's, the Legion Road's altars are tombs and its columns
## milestones, the bodgers' tent is their shelter, the Nymphaeum's altar, floor and stone are the nymphs' shrine,
## the Willow Holt's stooks are withies, the Nine Maidens' standing stones are maidens, the Dene Holes' cave mouth is
## a dene hole, the Lantern Tower's ruined church tower is the lantern, the Wise Woman's teasel racks are her herbs,
## Dragon Hill's standing stone is the dragon stone, the Elf Hill's is the elves' door, Chapel Holm's chapel is the
## holm chapel, and the shepherd's huts at the Looker's Hut and the Dune Links are the looker's, the warrener's, the
## Perry Orchard's trees are pears, the old oak in Smugglers' Lane is the hollow oak, Kettle Cove's cave is where the
## tubs are hidden, Gull Ness's cairn is the huer's, the Tolmen's holed stone is the cure stone, the Fossil
## Beach's flint heaps are the curiosity hunters', the Samphire Cliffs' parsley is rock
## samphire, the Skylark Down's hut is the shepherd's, the Wishing Well's well-head takes wishes, the Swallet's cave
## mouth is the swallow hole, the Grey Wethers' boulders are the wethers, the Sand Pit's crag slabs are the sand
## face, the Down Chapel's chapel is the shepherds' chapel, the Lambing Fold's hut is the lambing shepherd's, the
## Hangman's Stone's runestone is the hangman's stone, the Ridgeway's lifting stone is the waystone, the Rock Pools'
## limestone ledges are rock pools, the Kelp Shore's fire pits are kelp pits, the Ship Stones' runestones are the
## ship's stones, Hob's Forge's dolmen is the hob's forge, the Cliff Church's ruined tower is the cliff church, the
## Militia Camp's tents are militiamen's, Crooked Thorns' runestone is the thorn stone, the Foxfire Wood's fallen
## logs carry the foxfire, the Punchbowl's and Mist Mere's bog oaks look out over their water, the Walking Willows'
## scarecrow is the willow man, the Hush's sluice is the hush dam, Gold Beck's tents the prospectors', Echo Crag's
## lifting stone the shouting stone and the Refuge Hut's bell the refuge bell. A kind starting with "_" does nothing
## on its own (runestones stand for many things across the world): only a section that maps it to a real kind makes
## it something to look at.
const SECTION_KINDS := {
	"cherry_garth": {"apple": "cherry"},
	"legion_fort": {"altar": "fortaltar", "arch": "fortarch", "column": "fortcolumn"},
	"amphitheatre": {"column": "fortcolumn"},
	"legion_road": {"altar": "tombaltar", "column": "milestone"},
	"stane_ford": {"column": "milestone"},
	"bodgers_wood": {"tent": "bodgertent"},
	"tomb_street": {"altar": "tombaltar", "sarcophagus": "romancoffin", "mausoleum": "romantomb"},
	"mosaic_field": {"tent": "digtent"},
	"green_man": {"head": "greenman"},
	"hob_hole": {"cave": "hobcave"},
	"nymphaeum": {"altar": "nymph", "mosaic": "nymph", "stele": "nymph"},
	"willow_holt": {"reedstook": "withies"},
	"nine_maidens": {"_stone": "maiden"},
	"dene_holes": {"cave": "denehole"},
	"lantern_tower": {"drowned": "lantern"},
	"wise_womans": {"teasel": "herbs"},
	"dragon_hill": {"_stone": "dragonstone"},
	"elf_hill": {"_stone": "elfdoor"},
	"chapel_holm": {"_chapel": "holmchapel"},
	"lookers_hut": {"_hut": "looker"},
	"dune_links": {"_hut": "warren"},
	"perry_orchard": {"apple": "pear"},
	"smugglers_lane": {"_oak": "hollowoak"},
	"kettle_cove": {"cave": "tubcave"},
	"gull_ness": {"cairn": "huer"},
	"tolmen": {"hagstone": "tolmen"},
	"fossil_beach": {"flints": "fossils"},
	"samphire_cliffs": {"_parsley": "samphire"},
	"skylark_down": {"_hut": "shepherd"},
	"wishing_well": {"well": "wish"},
	"swallet": {"cave": "swallet"},
	"grey_wethers": {"_sarsen": "wether"},
	"sand_pit": {"_slab": "sandface"},
	"down_chapel": {"_chapel": "downchapel"},
	"lambing_fold": {"_hut": "lambinghut"},
	"hangmans_stone": {"_stone": "hangman"},
	"ridgeway": {"lift": "waystone"},
	"rock_pools": {"clints": "rockpool"},
	"kelp_shore": {"_firepit": "kelppit"},
	"ship_stones": {"_stone": "shipstone"},
	"hobs_forge": {"_dolmen": "hobforge"},
	"cliff_church": {"drowned": "cliffchurch"},
	"militia_camp": {"tent": "militiatent"},
	"crooked_thorns": {"_stone": "thornstone"},
	"foxfire_wood": {"_log": "foxfire"},
	"punchbowl": {"bogoak": "punchpool"},
	"mist_mere": {"bogoak": "merewater"},
	"walking_willows": {"scarecrow": "willowman"},
	"the_hush": {"sluice": "hushdam"},
	"gold_beck": {"tent": "prospector"},
	"echo_crag": {"lift": "echostone"},
	"refuge_hut": {"bell": "refugebell"},
}
const REACH := {"bell": 6.0, "well": 4.0, "crypt": 5.5, "wish": 4.0, "deer": 6.0, "mill": 6.0, "stag": 8.0,
		"stool": 4.5, "maypole": 4.0, "kiln": 6.5, "oast": 8.0, "topiary": 3.0, "lavender": 2.0,
		"crannog": 10.0, "broch": 9.0, "still": 3.0, "peat": 2.5, "lift": 2.2,
		"vardo": 5.0, "tenter": 4.0, "oven": 3.5, "hagstone": 3.2, "stook": 2.0,
		"eel": 2.2, "apple": 3.0, "press": 3.0, "doves": 6.0, "clamp": 4.5,
		"cairn": 2.8, "pine": 2.6, "clints": 3.0, "lodge": 10.0, "peel": 9.0,
		"engine": 9.0, "cottage": 6.0, "brokenbridge": 7.0, "drowned": 24.0,
		"king": 8.0, "head": 5.0, "column": 3.5, "angel": 3.5,
		"tent": 3.5, "guardian": 4.0, "arch": 7.0, "aqueduct": 10.0, "hand": 20.0,
		"sarcophagus": 3.5, "sphere": 4.0, "mourner": 3.5, "colossus": 8.0,
		"mausoleum": 6.0, "rotunda": 6.0, "orangery": 9.0, "gibbet": 3.5,
		"sawpit": 3.5, "hurdle": 2.4,
		"furnace": 4.0, "hypocaust": 5.0, "altar": 2.5, "newbell": 3.2, "cherry": 3.0,
		"lathe": 3.2, "cave": 7.0, "coracle": 2.5, "clootie": 3.5, "fortaltar": 2.5, "fortarch": 6.0,
		"fortcolumn": 3.0, "tombaltar": 2.5, "milestone": 2.2, "bodgertent": 3.5,
		"stele": 2.4, "saffron": 1.6, "mosaic": 5.0, "hawk": 2.4, "linen": 2.8, "romancoffin": 3.0, "romantomb": 6.0,
		"digtent": 3.5, "priorychurch": 15.0, "cloister": 5.5, "pageant": 4.5, "dressing": 2.6, "millstone": 2.4,
		"reedstook": 2.4, "stocks": 2.4, "woadmill": 4.0, "pig": 2.2, "granary": 4.5, "mistletoe": 3.2,
		"greenman": 5.0, "beeboles": 3.6, "bogoak": 3.6, "hobcave": 7.0, "marketcross": 3.6, "bellpit": 3.0,
		"nymph": 4.0, "withies": 2.4, "plague": 2.2, "teasel": 2.6, "blindhouse": 4.0,
		"maiden": 2.4, "denehole": 7.0, "popinjay": 4.0, "coins": 3.0, "flints": 2.6, "scarecrow": 2.2, "lantern": 9.0,
		"quintain": 3.0, "saltpan": 3.0, "hounds": 2.4, "herbs": 2.6, "dragonstone": 3.0, "elfdoor": 3.0, "sluice": 4.0,
		"geese": 2.6, "nets": 2.6, "wreck": 9.0, "holmchapel": 6.0, "wheel": 6.0, "pear": 3.0, "hollowoak": 3.0,
		"tubcave": 6.0, "huer": 3.0, "light": 6.0, "tolmen": 3.0, "barrow": 6.5, "fossils": 3.0, "samphire": 3.0,
		"shepherd": 3.0, "swallet": 6.0, "wether": 3.0, "orchid": 2.4, "sandface": 4.5, "telegraph": 6.0,
		"downchapel": 6.5, "lambinghut": 3.5, "hangman": 3.0, "waystone": 3.0, "bathing": 3.0, "crabpots": 2.2,
		"capstan": 2.6, "lifeboat": 4.5, "driftwood": 3.0, "fishingboat": 4.0, "rockpool": 3.2, "kelppit": 2.8,
		"martello": 9.0, "bandstand": 6.0, "seaarch": 24.0, "seal": 4.0, "shipstone": 3.0, "hobforge": 4.0,
		"cliffchurch": 8.0, "militiatent": 3.5, "whalebones": 9.0, "crookedthorn": 3.0, "palebirch": 3.0,
		"stonestump": 2.5, "thornstone": 3.0, "foxfire": 3.5, "punchpool": 10.0, "merewater": 10.0, "willowman": 2.4,
		"goat": 4.0, "cupmarks": 3.2, "hushdam": 3.5, "prospector": 3.5, "echostone": 3.0, "refugebell": 3.0}
## Kinds whose reach grows with the prop's scale (the great stag on Stag Summit is 17 m long), never under REACH_M.
const REACH_SCALES := ["stag"]
const SHELTER_LINES := {
	"roof": ["You stand in the dry and watch the rain come down in sheets beyond the edge of the roof.",
		"The rain drums on the roof over your head. You are in no hurry.",
		"Water runs off the eaves in a ragged curtain. Inside it, you are dry and content."],
	"eaves": ["You stand close in against the wall, under the eaves, and watch the rain come down past you.",
		"Water drips from the eaves in a line in front of your boots. Behind it, you are nearly dry.",
		"You tuck yourself in under the eaves. Somewhere inside, someone is cooking supper."],
	"tree": ["You put your back to the trunk. The leaves overhead take most of the rain.",
		"Under the tree the rain is only a patter and the odd fat drop down your neck.",
		"You wait under the branches, breathing in the smell of wet earth."],
}  # bigger things are reached from further off (from their middle)

const LINES := {
	"bench": [
		"You sit, stretch your legs out, and let the world go by for a while.",
		"The bench is worn smooth by everyone who rested here before you.",
		"You sit and listen. Little by little you hear more: a wren, the grass, something far off.",
		"Nothing needs doing. You watch the light move slowly over the land.",
		"A good bench, in a good spot. Someone chose it well.",
	],
	"pump": [
		"A few creaks of the handle, a cough, and then cold water gushes out. It tastes of stone.",
		"You work the handle and drink from your hands. The water is so cold it makes your teeth ache.",
		"The pump groans, then gives a generous splash, most of it over your boots.",
		"Clear water, sweet and cold. You feel ready to walk on.",
	],
	"well": [
		"You wind the bucket up, hand over hand, and drink. The water is cold and tastes of the deep earth.",
		"The rope creaks, the bucket comes up brimming, and the water is as clear as glass.",
		"You drink from the tin cup on its chain. Somewhere below, a drop falls back into the dark.",
		"Cold water, a little mossy, very welcome.",
	],
	"bell": [
		"The bell swings, and its note rolls out over the land and comes back from the hills.",
		"You pull the rope. The first stroke startles the birds; by the last, they are used to it.",
		"The bell rings out, deep and slow. Somewhere far off, a dog answers.",
	],
	"sheep": [
		"The sheep lets you scratch behind its ears, then wanders off, chewing.",
		"Its wool is thick and warm and smells of rain and grass.",
		"The sheep gives you a long look, decides you have nothing to eat, and goes back to grazing.",
		"It leans into your hand, quite heavily, and sighs.",
	],
	"grave": [
		"HERE LIES JOSIAH TWELL, MILLER. HE GAVE GOOD WEIGHT. The rest is moss.",
		"IN LOVING MEMORY OF MARY ANN, WHO SANG. Below, someone has scratched a little bird.",
		"The letters are worn to shallow dents. You can feel a date with your fingertips, but not read it.",
		"SACRED TO THE MEMORY OF THOMAS PIKE, DROWNED IN HATCH POND. HE WOULD GO OUT IN THE FOG.",
		"HERE REST TWO SISTERS, NELL AND KATE. THEY NEVER DID AGREE. The stone leans one way, then the other.",
		"AS I AM NOW, SO YOU MUST BE. PREPARE FOR DEATH AND FOLLOW ME. Someone has added, in chalk: NOT YET.",
		"ABEL CROOK, SEXTON. HE DUG FOR OTHERS FORTY YEARS AND NOW HAS ONE OF HIS OWN.",
		"Only a name is left, HESTER, and a carved hand pointing upwards.",
		"GONE BEFORE. That is all it says. Fresh primroses lie at its foot.",
		"WILLIAM GARROW, FARMER. HIS FURROWS WERE STRAIGHT. A Garrow still farms nearby, you think.",
		"HERE LIES A STRANGER, FOUND ON THE MOSS. GOD KNOWS HIS NAME.",
		"The stone is so old the lichen has made a map on it, grey islands in a green sea.",
	],
	"crypt": [
		"You peer through the bars. Steps go down into the dark, and a cold breath comes up them, smelling of stone.",
		"Inside, dust lies thick on a stone shelf. Something small scuttles away from the light.",
		"The iron is rusted almost through. Carved over the door, a skull grins at nobody in particular.",
		"It is very quiet in there. Quieter, somehow, than it should be.",
	],
	"crypt_night": [
		"You peer into the dark. From somewhere far below comes a slow, patient knock. Then nothing.",
		"A faint light moves deep inside, like a candle being carried, and goes out as you watch.",
		"The gate creaks, though there is no wind. You decide you have seen enough.",
		"You hear your own name, very softly, from the bottom of the steps. Probably the wind.",
	],
	"wish": [
		"The coin turns over and over going down, and lands without a sound. Something feels settled.",
		"You wish, and a bubble rises from the deep and breaks. That is supposed to be a good sign.",
		"The coin drops in among a hundred others, a whole silver bed of other people's wishes.",
		"You wish for the obvious thing. The water ripples once, as if it had heard that one before.",
		"For a moment the moon's reflection wobbles in the well, though there is no moon up.",
		"You can't think what to wish for, so you wish for the people who come after you. That seems to do.",
	],
	"stall": [
		"Cheeses in waxed cloths, a whole round of something blue, and a woman who swears it will keep till winter.",
		"Ribbons in every colour, pins, buttons and a tray of little tin brooches shaped like hares.",
		"Gingerbread men and honey cakes. The stallholder breaks a corner off one for you to try.",
		"Apples, pears and late plums, and a barrel of last year's cider that smells like next week's headache.",
		"Pots and pans, a pair of good boots, and a fiddle with three strings, all at the one stall.",
		"Wool, fleeces and knitted stockings; the sheep they came from are in the pens across the field.",
	],
	"deer": [
		"The deer lifts its head and watches you, ears turning, then goes back to grazing. You are not worth running from.",
		"A fallow buck, his antlers broad and flat. He looks at you as if you were the one in the park.",
		"The deer flicks its white tail and steps away under the oaks, unhurried.",
		"So still it might be the stone stag's living twin. Then it snorts, and moves off.",
	],
	"mill": [
		"The sails go round with a long creak and a swish, and the whole mill seems to breathe.",
		"Up close the sails are enormous, canvas on a lattice of wood, sweeping down past your head.",
		"From inside comes the rumble of the stones grinding, and flour dust drifts from the door.",
		"The miller has set the sails to the wind; they turn, steady as a clock, over the whole south country.",
	],
	"stag": [
		"The stone is cold and rough with lichen, but under your palm it feels faintly warm, like a sleeping beast.",
		"Spirals are cut into its flank, worn almost smooth by the hands of everyone who has stood here before you.",
		"You lay a hand on it and the wind drops for a moment. Somewhere far below, a dog barks.",
		"Up close it is all antler and shoulder, and its stone eye looks out over the whole country as if keeping watch.",
	],
	"stool": [
		"The chair at the end of the beam is black with damp. They ducked scolds in it, once, and worse.",
		"You lean on the beam and it dips, creaking, the empty chair swinging out over the green water.",
		"Someone has carved initials in the arm of the chair. The ducks below take no notice of it at all.",
		"The post is sound oak, the iron worn bright where the beam turns. It could still be used, if anyone wanted.",
	],
	"maypole": [
		"The pole is a whole straight ash, painted in stripes, with the faded ends of last May's ribbons at the top.",
		"You walk once round the maypole, as you are supposed to for luck. A crow on the garland watches you do it.",
		"Up close you can see the grooves worn in the turf where the dancers go round, year after year.",
		"The garland at the top rustles in the wind. Come May Day, the whole green will be dancing.",
	],
	"topiary": [
		"A peacock in clipped yew, its tail fanned out behind it, every leaf in its place. It must take all summer.",
		"The bird's head is a little lopsided, as if it had turned to look at you. You could swear it had not, before.",
		"Snip marks on the yew are still fresh; somebody was out here this morning with the shears.",
		"It smells of resin and green shade. A wren goes in under the tail and does not come out.",
	],
	"kiln": [
		"Warmth still comes off the brick, and the air at the mouth smells of smoke and baked clay.",
		"You look up the neck of the kiln to a small round of sky. It is like standing in a great brick bottle.",
		"Bricks stacked inside in a lattice, waiting for the next firing. The kiln burns three nights to bake them.",
		"The bricks of the kiln itself are glazed black and green by the heat, nothing like the red ones it makes.",
	],
	"oast": [
		"The cowl on the kiln turns slowly to keep its back to the wind, and the smell of hops comes down from it.",
		"Through the door, the drying floor upstairs, and sacks of hops pressed hard into long pockets.",
		"The round kiln, the square barn and that white cowl on top, pointing its finger at the weather.",
		"A sweet, bitter, sleepy smell. They say a pillow of hops will put anyone to sleep.",
	],
	"lavender": [
		"You pinch off a sprig and roll it between your fingers. The smell stays on your hands for an hour.",
		"Bees are working every flower spike, too busy to mind you. You take one sprig and leave them the rest.",
		"A sprig of lavender goes in your buttonhole. You smell like a linen press all the way down the lane.",
		"Grey-green leaves and violet spikes, humming with bees. The air is so sweet it is almost too much.",
	],
	"crannog": [
		"Out on the water the old roundhouse stands on its piles, its thatch dark with damp. Smoke has not gone up from it in a long while.",
		"They built out into the loch so nobody could come at them unseen. You count the stepping stones: one is missing, on purpose.",
		"A heron stands on the crannog's gangway, as still as one of the piles. When it finally flies, it does not hurry.",
		"The thatch whispers in the wind off the loch. Under the platform the water is black and very deep, or looks it.",
	],
	"broch": [
		"You duck through the low door into the hollow of the broch. The wall is so thick it is a passage, and a stair climbs inside it.",
		"Dry stone, no mortar, and it has stood two thousand years. The stones are fitted so close you cannot get a knife between them.",
		"From the doorway the whole glen is laid out: the loch, the crannog, the falls. Whoever built it wanted to see you coming.",
		"Inside, a ring of sky and the wind going round. Rooks nest in the gaps in the wall and do not like you being here.",
	],
	"still": [
		"Hammered copper, green at the seams, and a worm of pipe coiling down into the tub. The hearth under it is still warm.",
		"A smell of malt and peat smoke. Whoever runs it is not far off, and would rather you had not found it.",
		"The copper is polished where hands go and black where the fire goes. A cask beside it has no excise mark at all.",
		"You hear the burn and nothing else. Then, somewhere up the fold, a whistle, and then nothing again.",
	],
	"peat": [
		"You take a dry peat off the stack. It is light as cork and smells of the moss it was cut from.",
		"The stack is built like a little house, the turfs leaned so the rain runs off. You take one and close the gap.",
		"A peat for somebody's fire. On a cold night up here, one of these is worth more than money.",
		"The cut peat is black and fibrous; you can see the old roots of heather in it, a thousand years of them.",
	],
	"vardo": [
		"Every inch of the wagon is painted: scrolls and horseshoes and roses, gold leaf on green. The little door at the back is open a crack.",
		"A curl of smoke from the stovepipe in the bow-top roof. Inside, someone is singing under their breath, and stops when you come near.",
		"The wheels are taller than you, red with yellow lining. A lurcher under the wagon opens one eye at you and closes it again.",
		"Brass lamps either side of the door, polished bright. They have been everywhere, these wagons, and will be gone by the next moon.",
	],
	"tenter": [
		"The wet cloth is stretched taut on the frame, hooked along both rails so it dries square. You are on tenterhooks, you think, and smile.",
		"Russet and blue and undyed cream, row on row of it, steaming faintly in the sun. The whole field smells of wool and fuller's earth.",
		"You run a thumb along the hooks. One sharp tug and the cloth would tear; the fuller would know who it was by nightfall.",
		"The wind fills the long lengths like sails. Somewhere a fuller is counting them, and counting you.",
	],
	"oven": [
		"You hold your hands to the oven's flank. The clay is warm right through, though it was fired at dawn.",
		"A smell of new bread comes out of the oven mouth. The baker raked the embers out at first light and put the loaves in on a long peel.",
		"The dome is patched and blackened round the mouth. Half the lane brings its dough here on baking day, each loaf marked with a slash of its own.",
		"Ashes in the bed of the oven, a peel and a rake leaning by it. It will be a week before it is fired again.",
	],
	"hagstone": [
		"You stoop and look through the hole in the stone. The knoll, the thorns, the lane, all as they were, and somehow farther off.",
		"Children are passed through the hole for luck, and the sick to be cured. The edge of it is worn smooth as soap.",
		"You put your eye to the hole. A sheep on the far slope turns and looks straight back at you.",
		"Through the hag stone, they say, you see the other folk as they are. In daylight you see only the cooper's roof.",
	],
	"hagstone_night": [
		"You look through the hole. Down by the thorns, where there was nothing, there is a little light, and then there is not.",
		"Through the stone the ring of thorns is full of shapes, standing quite still. You take your eye away. Nothing. You do not look again.",
		"You look through the stone, and something on the far side looks back through it at you.",
		"The night through the hag stone is not the same night. The stars are wrong, and someone is dancing on the knoll.",
	],
	"stook": [
		"You pull an ear from the stook and rub it in your palms. Blow the chaff off and the grains are hard and gold.",
		"Sheaves leaned together in eights, heads up, to dry in the sun and wind. Three Sundays in the field, and then they go in.",
		"A harvest mouse goes up the stook and over the top. You are left holding one ear of corn and feeling large.",
		"The stubble pricks your ankles. The gleaners will be in after the carts, picking up what you are holding.",
	],
	"eel": [
		"You lift the trap out of the shallows. Something long and dark and furious is inside it, going round and round. You put it back.",
		"Woven willow, tight as a basket, with a funnel inside so the eels can get in and never find the way out. You know the feeling.",
		"Empty, and smelling of river. The eel-man says they only run on the dark nights, when there is no moon to see them by.",
		"Two eels in it, thick as your wrist, tied in knots round each other. Somebody's supper, and not yours.",
	],
	"apple": [
		"You reach up and twist an apple off. It is small and sharp and makes your eyes water, a cider apple. You eat it anyway.",
		"An old tree, half hollow, propped on a forked stick, and still bearing. There is mistletoe in the top of it.",
		"The apples are russet and rough-skinned. This one is sweet as honey, and you take a second for the road.",
		"A wasp has got there first, and is drunk on it. You leave the rest of the windfalls to him.",
	],
	"press": [
		"A great oak screw comes down through the beam onto the cheese of pulp and straw. The juice runs brown and sweet into the tub.",
		"The press smells of apples and sour wood. The floor round it is sticky, and every wasp in the parish knows.",
		"You lean on the bar and the screw turns a quarter, groaning. A trickle of juice comes out of the spout. It is very hard work.",
		"Layers of pomace wrapped in straw, stacked like a fat brown cake. In a month this will be cider, and in two the whole village will know.",
	],
	"doves": [
		"The doves go in and out of the lantern on top, clattering. Inside, you hear hundreds of them murmuring in the dark.",
		"You look in at the low door: nest holes from floor to roof, a ladder that turns on a post to reach them all. A smell of feathers and dust.",
		"A cloud of doves goes up off the roof all at once, wheels round the yard and settles again, exactly where they were.",
		"Only the lord of the manor may keep a dovecote, and his doves eat everybody else's corn. Nobody says so in his hearing.",
	],
	"clamp": [
		"A low dome of turf and earth, warm when you lay a hand on it. Thin smoke leaks from the vents. Inside, the wood is turning to charcoal.",
		"The collier watches it day and night: if it catches and flares, the whole burn is ashes. He sleeps in snatches beside it.",
		"Blue smoke seeps out of the turf and hangs between the trees. Everything here, the leaves, the logs, the collier, smells of it.",
		"A blackened ring in the clearing where the last clamp was opened. A few lumps of charcoal glitter in the ash, light as cork.",
	],
	"cairn": [
		"You find a stone that fits and set it on the top. The wind takes the breath out of you. Somebody will put one on yours one day.",
		"Every walker who comes this way adds a stone, so the cairn grows a little each year. Yours sits on top, newest of all.",
		"The stones are cold and spotted with lichen, grey and orange. Far below the moor runs away to the hamlets, the smoke of their chimneys very small.",
		"You add your stone. A wheatear bobs on a rock nearby, watching, then flits off along the fell.",
	],
	"pine": [
		"The bark is warm in the sun, in flaking plates of orange and red. It smells of resin. This tree was old when the oldest villager was born.",
		"High up, the crown sways and creaks in a wind you can hardly feel down here. A red squirrel scolds you from a branch.",
		"Its neighbours lie where the gale threw them, roots in the air. This one held. You can feel how deep it goes.",
		"Pine needles, years deep, soft underfoot. Somewhere among the trees a deer moves off, unhurried.",
	],
	"clints": [
		"You crouch at a grike, a crack a hand wide and deeper than your arm. Down in the cool dark, ferns grow that the sheep can never reach.",
		"The grey stone is full of little shells and stalks, sea creatures from a sea that was here before the hills. Rain has worn every block round.",
		"A gust whistles across the pavement. Down in the grike there is no wind at all; hart's-tongue ferns and a herb Robert, perfectly still.",
		"Somewhere under your feet the becks are running. You can hear them, faintly, a long way down in the rock.",
	],
	"lodge": [
		"A heap of gnawed sticks out in the water, pale chewed ends showing. Nothing moves. Then a ring spreads on the still water, and is gone.",
		"A brown head cuts a silver V across the mere, towing a leafy branch. It reaches the lodge, and dives with a slap of its flat tail.",
		"The lodge is caked with mud, packed by small hands. Somewhere inside, warm and dry above the water, the family sleeps the day away.",
		"Every birch by the shore is gnawed to a point. The beavers have dammed the beck and drowned the wood, and made the whole mere.",
	],
	"peel": [
		"The walls are thick as a man is tall. They built it to hold off the raiders who came over the fells for the cattle, long ago.",
		"Looking up through the roofless tower: grey stone, a square of sky, the stubs of the floor beams. A raven croaks from the broken top.",
		"Nettles and elder where the hall stood. A carved stone over the doorway, worn almost smooth: a shield, and letters no one can read now.",
		"The wind moans in the slit windows. Nobody has lived here for three hundred years, and the dale is quieter for it.",
	],
	"engine": [
		"You look up through the great arch where the beam engine once rocked. Nothing in there now but nettles, and a square of sky.",
		"The chimney goes up and up, its top broken off. Swifts scream round it. Once it smoked day and night, and the whole fell shook with the engine.",
		"A rusted bolt as thick as your wrist still sticks out of the wall. Below it, the stone is worn smooth where something heavy moved for years.",
		"Down the old shaft the stones have fallen in, but you can still hear water dripping somewhere far below, in the dark where the men worked.",
	],
	"cottage": [
		"You look in through the empty window. Nettles fill the room. A fireplace in the gable end, with a hook still in it for the kettle.",
		"The roof timbers lie where they fell, soft with moss. Somebody's whole life happened in this one room, and nobody remembers their name.",
		"A rose has gone wild over the doorway, still flowering for no one. Somebody planted it to be pretty, once.",
		"The wind comes through the window holes and out of the door. Ivy has the chimney. In a hundred years it will be a heap of stones.",
	],
	"brokenbridge": [
		"The two halves of the arch reach out over the beck and stop, a stride short of each other. The keystone lies down in the water.",
		"The packhorses came this way once, strings of them with lead from the mine. When the bridge fell, nobody built it up again.",
		"The parapet stones are worn hollow where the horses' loads rubbed. Ferns grow in every crack of the broken arch.",
		"The beck roars in the gorge below. You could almost jump the gap. Almost.",
	],
	"drowned": [
		"The tower stands out in the still water, its foot stained dark. Swallows go in and out of the belfry where the bell hung.",
		"Under the clear water near the shore you can see a wall running out into the mere, and a doorstep, worn in the middle.",
		"They say on still nights you can hear the bell, a long way down, as if it were ringing under the water.",
		"A fish rises by the tower and the rings spread across to the shore. The church's whole village is down there, under the mud.",
	],
	"king": [
		"He lies on his back in the bracken, longer than a barn, his crown still on, staring up at the sky. Moss has filled his eyes.",
		"One great arm lies broken off beside him, the hand still half closed. A wren has made her nest between the fingers.",
		"His sword lies along his side, worn smooth by rain. Nobody remembers whose king he was, or when he fell.",
		"Lichen has crowned him a second time, gold and grey. Sheep shelter in the lee of his shoulder when the wind is up.",
	],
	"head": [
		"Only the head is left above the moss, as big as a cottage, sunk to the chin. The eyes are closed, as if it were asleep.",
		"Every winter the bog takes it a little deeper. The old men say when they were boys you could see its shoulders.",
		"Cotton grass grows in the cracks of its brow. Whoever it was, a ruler of something, it has been forgotten longer than it ruled.",
		"You lay a hand on the cold stone cheek. Water seeps up round your boots. The face does not seem to mind.",
	],
	"column": [
		"The column stands alone, broken off two thirds of the way up. Its fluting is worn almost smooth, and ivy has started to climb it.",
		"The rest of it lies in drums in the grass, as if someone had pushed it over and gone away. Nobody ever put it back.",
		"You stand where the temple floor was and look down the rows. Birches grow where the roof kept the rain off.",
		"A kestrel sits on the broken top and watches you. It is the tallest thing on the hill, and it knows it.",
	],
	"angel": [
		"The angel stands with her head bowed and her hands together. One wingtip has broken off. Her face is worn away to almost nothing.",
		"Brambles have grown up round her plinth. She has been praying here for someone for longer than anyone can remember.",
		"Green lichen runs down her face like tear stains. They call this the Weeping Garden, and now you see why.",
		"There are letters on her plinth, nearly gone. You can make out IN LOVING, and nothing after.",
	],
	"tent": [
		"You look in at the open flap. Two bedrolls, a lamp, a stack of notebooks, and a tray of potsherds laid out in rows, each with a little paper label.",
		"Inside the tent it smells of canvas and woodsmoke. A drawing of the dig is pinned to the ridge pole, every stone numbered.",
		"A box of finds sits by the bed: a bronze pin, a bead of blue glass, a coin worn so smooth you can barely see the king on it.",
		"Somebody's left a mug of tea going cold, and a book open face down: a history of the old realm, half its pages turned down at the corners.",
	],
	"guardian": [
		"You look up at the guardian. His spear goes up past his helmet, his face worn smooth by rain. He has been looking the same way for a thousand years.",
		"His shield is cracked across, and lichen has grown in the carving on it. Whatever badge it bore, nobody can read it now.",
		"Up close you can see the mason's marks on his plinth, little crosses and arrows. Somebody carved him, stone by stone, and was proud of it.",
		"The wind hums round him. A wheatear sits on his helmet and flicks its tail. He does not seem to mind.",
	],
	"arch": [
		"The arch stands beside the old road, its top half fallen. Once the kings came home through it with their armies. Now sheep go round it.",
		"Carved on the piers, worn almost flat, are marching men and horses, and a king in a chariot. Grass grows from the top of his head.",
		"You stand under the arch and look through. The old road is gone to turf, but you can still see its line, going north into the fells.",
		"Half its blocks lie round its feet where they fell, cut so square you could still build with them. Nobody ever has.",
	],
	"aqueduct": [
		"The arches stride down the glen side and stop, broken off in mid-air. Water ran along the top once, all the way to the realm's cities.",
		"You look up through the tallest arch. Ivy has climbed all the way to the channel, and ferns grow where the water ran.",
		"The beck runs under the arches, small and quick. The aqueduct was built to carry a river; the beck never needed it.",
		"The stones are so well fitted there is no mortar between them. Swallows nest in the channel now, high up out of reach.",
	],
	"hand": [
		"Out in the mere the great hand rises from the water, fingers half open, reaching for the sky. Somewhere under the mud is the rest of him.",
		"The water is so still the hand stands in its own reflection, reaching up and reaching down at once.",
		"A heron stands on one of the fingers, as still as the stone. When it flies, the hand looks lonelier.",
		"They say the colossus fell when the realm fell, and the mere rose round him. Only his hand is left, still reaching for something.",
	],
	"sarcophagus": [
		"On the lid a king lies carved in stone, hands folded, crown on his brow. Rain has worn his face away; only the crown is sharp.",
		"The lid has been pushed aside a hand's breadth. Inside is only dark, and the smell of cold stone. Whoever moved it did not move it far.",
		"Round the sides march carved figures, worn almost flat: men with spears, a ship, a tree with stars in its branches.",
		"There is a name cut at the king's feet, in letters nobody reads now. Moss has filled them in, green on grey.",
	],
	"sphere": [
		"The bronze rings cross and cross again round the rod, green with age. One has slipped and hangs loose, as if a star had fallen out.",
		"Tiny marks run round each ring, too many to count. Somebody once knew what every one of them meant.",
		"You line your eye up with the rod. It points north, straight at the edge of the world, and the place where the pole star rises.",
		"The wind sets the loose ring swinging, and it creaks against the others. Up here it is the only sound but the curlews.",
	],
	"mourner": [
		"The mourner kneels with head bowed under the hood, hands clasped to the breast. You cannot see a face; perhaps there never was one.",
		"Rain has run down the stone robes for so long it has worn grooves in them, like tears.",
		"There is a stub of candle at the mourner's knees, burnt down to nothing, and a little pool of old wax on the stone.",
		"All seven kneel facing the dolmen. Whoever they grieve for, they have been grieving longer than the realm has been gone.",
	],
	"colossus": [
		"You stand by his feet. The toes alone come up to your waist. Above the knees there is only sky.",
		"His sandal straps are carved so finely you can see the stitching. The rest of him lies all down the fell.",
		"On the plinth there was writing once, a long boast in great letters. Only one word is left, and nobody can read it.",
		"His head lies below in the heather, face to the sky. From here it looks as if he is still trying to stand up.",
	],
	"mausoleum": [
		"Over the bronze door the family's arms are carved in the pediment, a stag and three stars. The mansion they lived in is gone; this is what is left of them.",
		"The door is green with age and shut fast. Through the crack you can just see a marble shelf, and a glint that might be a coffin handle.",
		"Names run down the side of the portico, one under another, two hundred years of them. The last line has a date and no name.",
		"Up on the dome a young birch has taken root. In a few more years it will have the whole roof off.",
	],
	"rotunda": [
		"Eight columns stood round the little temple once; six are still standing, holding up half a dome. The rest lies on the steps.",
		"Someone built this only to be looked at across the water. From the far shore, on a still day, it stands in the mere twice.",
		"Under the dome the floor is laid in a star of coloured stones. The lilies have grown right up to the bottom step.",
		"Names are scratched on the columns, lovers' names, and a heart with an arrow, from summers long ago.",
	],
	"orangery": [
		"The glass roof is still on, just, clouded green and cracked, half its panes gone, over a floor of nettles. Once there were orange trees in tubs here, in the cold north.",
		"There is a stove at the back wall, rusted shut, and the pipes that carried its heat along under the floor.",
		"A fig still grows against the warm stone of the back wall, wild now, leaves as big as plates.",
		"Through the empty arches the whole mere lies below, and the temple at its edge. They built it for the view as much as for the oranges.",
	],
	"sawpit": [
		"The trunk lies along the trestle, half sawn into planks, the long saw still standing in the cut. One man works it from on top, one from underneath, in the sawdust.",
		"The man underneath is the bottom sawyer, and he gets the dust in his eyes all day. The top sawyer gets the better money. They do not swap.",
		"The sawdust lies ankle deep round the trestle, pale and sweet-smelling. Oak, by the colour of it, for the planks of someone's floor.",
		"Marks along the trunk in chalk show where each cut is to go, straight as a ruler down its length.",
	],
	"furnace": [
		"A low dome of stone and clay, blackened round its mouths. Put your hand near and it is warm even on a frosty morning: they never let it right out.",
		"Inside, through the stoking hole, a pot of glass glows orange, thick as honey. The glassmaker gathers it on the end of a long iron pipe.",
		"The cullet heap glitters by the door: broken glass, green and brown, saved to go back into the pot. Nothing is wasted but the wood.",
		"Forest glass, they call it, green as a pond, full of little bubbles. They cut a whole hillside of beech to keep this fire fed a year.",
	],
	"hypocaust": [
		"Rows of little pillars of flat red tiles, knee high, stand in the sunken floor. The real floor lay on top of them, and the fire's heat ran underneath.",
		"In one corner a piece of the old floor is left: a mosaic, a dolphin, its tail gone, in tiny stones of blue and white and red.",
		"The hot room was here, and the warm room beyond it, and the cold plunge at the end. They came from the villa to sit and talk in the steam.",
		"A tile has a dog's paw print in it, pressed into the wet clay sixteen hundred years ago, and never rubbed out.",
	],
	"altar": [
		"A squat stone altar, a hollow in its top for the offering. The letters on its face are worn nearly smooth: DEO SOLI INVICTO, to the unconquered sun.",
		"Three altars stand before the god at the end of the nave, where the worshippers lay along the benches either side, in the dark.",
		"There is a little wreath carved on the altar's face, and a bull's head. The god killed a bull, and the world began from its blood.",
		"Somebody has left a coin in the hollow of the altar, a new one. And a sprig of holly, not yet dry.",
	],
	"newbell": [
		"The new bell stands on its beams by the pit, dark gold under the last of its clay mould. Tap it with a knuckle and it hums for a long time.",
		"They dug a pit, built the mould of clay and dung and hair, and ran the bronze in from the furnace in one go. If it cracks, they start again.",
		"Round the shoulder are letters, cast in: the parish's name, the year, and a line asking God to save the people who ring it.",
		"The founder strikes it with a wooden mallet and listens with his eyes shut. A little sharp, he says. He will tune it with a chisel inside the rim.",
	],
	"lathe": [
		"You press the treadle and the leg spins one way, let it up and the springy pole pulls it back the other. Cut on the down stroke, rest on the up.",
		"A chair leg, half turned, sits between the poppets, pale and wet with sap. Green wood turns sweet as cheese. Dry wood fights you.",
		"Shavings lie in curls round the lathe, ankle deep. They go on the fire at night, and the bodgers sit by it and talk.",
		"Six legs and three stretchers for a chair. A bodger turns a gross of legs in a week and sells them to the chair makers in the town.",
	],
	"cave": [
		"The cave mouth breathes cold air at you, even in summer. A string runs into the dark from a peg, the diggers' way back out.",
		"Just inside, the floor is dug down in squares, each with a label on a stick. Bones of bear, it says on one, and on the next, hyena.",
		"Your voice goes into the cave and does not come back. Somewhere deep in, water drips into water.",
		"The diggers found a flint blade among the bones, and the marks of a fire. Somebody sheltered here, long before anybody else in the world.",
	],
	"coracle": [
		"A round little boat, like half a walnut shell: willow laths and tarred hide. A man carries it on his back like a beetle and paddles it in circles.",
		"You lift the edge. It weighs nothing. There is a net folded in the bottom and a little wooden club for the fish.",
		"Two men in two coracles drag a net between them down the mere, and close it round the fish. They have done it the same way for two thousand years.",
		"The hide is patched in three places, tarred over and over. It will last another winter, the fisher says, if he does not sit in it heavy.",
	],
	"clootie": [
		"You tear a strip from your sleeve, dip it in the spring and tie it on the thorn. As it rots away, so they say, your trouble goes with it.",
		"Rags of every colour hang from the old thorn, hundreds of them, faded to grey at the top, bright at the bottom where they are new.",
		"Somebody has tied a baby's ribbon on the lowest branch, and a strip of bandage. The water in the basin is clear and very cold.",
		"Nobody takes a rag off the clootie tree. Whoever does takes the trouble that was tied to it.",
	],
	"fortaltar": [
		"An altar before the emperor's statue in the headquarters, where the standards were kept. The letters say it was set up by the commander of the cohort.",
		"The legion's pay chest was kept in a cellar under this room. Somebody has dug in the corner, looking for it, and found nothing but rubble.",
		"On the altar's side a jug and a dish are carved, for the wine and the offering. The top is hollow and holds rainwater.",
		"Every new year the soldiers swore to the emperor here, in their ranks in the courtyard. Now there are sheep in the courtyard.",
	],
	"fortarch": [
		"A single arch of the fort's headquarters still standing, its keystone hanging by a thread of mortar. Nobody walks under it.",
		"The arch frames the hills to the east. The soldiers on watch saw that same line of hills every morning for three hundred years.",
		"There is graffiti cut in the arch's pier: a name, a phallus for luck, and a little horse.",
		"Swallows nest under the arch in summer, in the crack where the stones are pulling apart.",
	],
	"fortcolumn": [
		"A broken column, its drums tumbled in the grass round its foot. It held up a roof once, and soldiers sheltered under it out of the rain.",
		"The column's fluting is full of lichen, orange and grey. Somebody has scratched a game board on the base, nine men's morris.",
		"Stand by the column and look round: the walls, the gates, the long barracks. The fort was a little town of soldiers.",
		"A wren sings from the top of the column, loud as a trumpet for a bird so small.",
	],
	"tombaltar": [
		"A tomb altar by the road, set up for a soldier who died far from home. The letters give his name, his legion and his years: twenty-five.",
		"The Romans buried their dead along the roads outside their towns, so the travellers going by would read their names and remember them.",
		"A little dish carved on the altar's side, and a jug, for the wine the family poured to the dead on his day.",
		"Somebody has put wild flowers on the tomb altar, as if the soldier were not sixteen hundred years dead.",
	],
	"milestone": [
		"A milestone, a short round pillar beside the road. The numbers on it count the miles to the fort, worn almost away.",
		"The Romans set a stone every thousand paces. This one has an emperor's name on it, and the name chiselled out again by the next.",
		"You sit on the milestone a moment. The road goes on straight as a rule as far as you can see.",
		"A carter's wheel has scraped the milestone's side, a long bright scar in the old stone.",
	],
	"stele": [
		"A soldier's tombstone: he stands in his niche in his cloak, a spear in his hand. Below, the letters: he served eighteen years and lived forty.",
		"The tombstone of a freedwoman, set up by her husband. She holds a little dog in her lap, carved in the stone, and a mirror.",
		"To the spirits of the dead, the letters begin, as they all do. The rest is a name from the far side of the empire, and the word for sweetest.",
		"Somebody has scratched a cross on the tombstone, long after it was set up, to make the old dead safe. Lichen has grown over the cross too.",
	],
	"saffron": [
		"Each crocus holds three threads of red. You nip them out with your nails, and your fingers come away yellow.",
		"It takes the threads of a hundred and fifty flowers to make a pinch of saffron. The pickers work bent double from first light.",
		"The crocuses open lilac in the sun, and by noon the picking is spoiled. Saffron is gathered at dawn or not at all.",
		"The threads are dried over a fire in the shed by the gate, on a sieve, and weighed on the scales like gold. They sell like it too.",
	],
	"mosaic": [
		"A dolphin leaps in the middle of the floor, all in tiny stones, its back blue, its belly cream, its eye a single black tessera.",
		"Round the dolphin runs a border like plaited rope, red and white and black. The plough tore one corner away; the stones lie loose in the furrow.",
		"This was a dining room once. The couches stood round the edge, and the dolphin was in the middle, for the guests to look at as they ate.",
		"Somebody has washed the floor with a bucket to bring the colours up. In the wet, the dolphin is alive. Dry, it fades to dust colour.",
	],
	"hawk": [
		"The hawk turns its head and looks at you with one black eye, quite without fear. Its feet grip the block; the jesses hang from its legs.",
		"A peregrine, the falconer's best. She stoops on a pigeon faster than anything else alive, and comes back to the lure.",
		"Little bells on the hawk's legs tinkle when she shifts. If she is lost, the falconer will hear her in the woods.",
		"She rouses, shaking out every feather at once, and settles neat again. The falconer says that is a happy hawk.",
	],
	"linen": [
		"A length of linen laid on the grass, pegged at the edges. The sun and the dew bleach it, a little whiter every day for weeks.",
		"The bleacher waters the linen from a can and turns it every few days, so it bleaches even. Grey goes to cream, cream to white.",
		"From the flax in the garth to this: pulled, retted, broken, scutched, spun, woven. And then a month on the grass.",
		"The bleachers keep a dog, and sleep in the hut beside the green. Linen has been stolen off the grass before now.",
	],
	"romancoffin": [
		"A stone coffin by the road, its lid carved like a roof with tiles. Romans who could pay were buried like this, in stone, by the way.",
		"The coffin's lid has been lifted and put back crooked. Inside, a farmer found a skeleton with a coin in its mouth, to pay the ferryman.",
		"Carved on the side, a wreath and a name. The family stood here on her day each year and poured wine through a hole in the lid.",
		"Rainwater lies in the coffin's lid where it has cracked. Birds drink from it.",
	],
	"romantomb": [
		"A domed tomb by the road, a whole family's: the letters over the door give the father's name, and his wife's, and three children's.",
		"The door is a single slab of stone, long since broken. Inside, niches in the walls for the urns of ashes, all empty now.",
		"The Romans built their tombs along the roads out of town, the bigger the better, so travellers would read the names and remember.",
		"A robed figure stands before the tomb on her plinth, her face gone, her hand still raised. The mother of the house, perhaps.",
	],
	"digtent": [
		"The antiquaries' tent: a camp table, a drawing board with the floor drawn on it stone by stone, and boxes of tesserae sorted by colour.",
		"Inside, trays of finds with little labels: a hairpin of bone, an oyster shell, a coin of Constantine, a bit of painted plaster.",
		"A letter on the table, half written, to a learned society in London. The dolphin, it says, is the finest in the county.",
		"Brushes, trowels, a sieve, a bucket. In the corner, a hamper and a bottle of claret. The antiquaries do not dig on empty stomachs.",
	],
	"priorychurch": [
		"Through the great west door, singing: a few voices, slow and low, the same notes over and over, rising to the vault and dying away.",
		"The church is empty but for one old monk on his knees by the altar. The candles gutter. Somewhere above, a pigeon claps its wings.",
		"Light falls through the tall windows in colours onto the floor: blue robes, a red sun, a gold crown, a saint with a wheel.",
		"The bell in the tower begins: one stroke, a long wait, another. Across the garth, doors open, and the monks come in to the office.",
	],
	"pageant": [
		"The wagon's lower room is curtained off: the players' tiring house, where Noah gets his beard on and the devil his horns.",
		"Up on the stage, the backdrop: gold stars on blue for Heaven. Turn it round and it's red flames for Hell. The guild paid for both.",
		"Painted on the wagon's side, the guild's arms: the bakers', three wheatsheaves and a pair of scales. They play the Last Supper, naturally.",
		"Under the wagon, in a box: a gilt crown, a pair of wings, a rope for Judas and a great pasteboard head for the whale.",
	],
	"dressing": [
		"Close to, it is all petals: thousands of them, pressed one by one into wet clay, red and yellow and blue. Seeds for the outlines, moss for the grass.",
		"The saint by the well, in a robe of hydrangea and a halo of buttercups. Her face is eggshell. It took three days to make, and lasts a week.",
		"Along the bottom, in rice and beans: GIVE THANKS FOR THE WATER. The spring has never failed, not even in the drought year.",
		"The clay's kept wet; someone has been round with a watering can. Already a few petals are curling at the edges.",
	],
	"millstone": [
		"Coarse grey gritstone, full of hard white grains: it cuts the corn without needing much dressing. The quarry's known for it.",
		"The grooves run out from the eye in straight lines, in sets, like the slices of a pie. Each mason cuts them his own way; a miller can tell whose.",
		"A crack right across this one. Months of work, and it split on the last day. It'll lie here now till the grass takes it.",
		"Chisel marks round the rim, fresh and pale. On the face, scratched small, a mason's mark: a cross with a hook on one arm.",
	],
	"reedstook": [
		"Bundles of reed as long as a man is tall, tied at the waist, the feathery heads all at the top. Dry, they rattle in the wind.",
		"A good thatch of water reed lasts sixty years. These bundles will go on the priory barns, and on cottages two counties off.",
		"The cut ends are clean and square, done with a scythe under the ice in the cold months. Reed cut green won't keep.",
		"A reed warbler's old nest, woven round three stems, has come in with one bundle. Nobody had the heart to pull it out.",
	],
	"stocks": [
		"You sit on the plank and put your ankles in the holes. It is not comfortable. Somebody has carved WAT TYLER into the top board.",
		"The wood round the leg holes is worn smooth and dark by a hundred years of ankles. There's a rotten cabbage leaf stuck to the post.",
		"Sitting in the stocks, the whole crossing looks at you. A woman at the pump says, quite loudly, that she always knew.",
		"The hasp hangs open and the padlock's rusted. In the old days they'd leave you here all night, and the barghest came by.",
	],
	"woadmill": [
		"The great stone wheel stands on its edge in the trough, the sweep reaching out for the horse. The trough is stained black-green to the rim.",
		"In the trough, the crushed leaves: a dark green mash that smells of cabbage and something worse. It turns the hands blue, eventually.",
		"The horse walks round and round all day, and the wheel rolls round after him, crushing. A boy walks behind with a rake.",
		"The post in the middle is worn bright where the sweep turns on it. Someone has hung a horseshoe on it, points up.",
	],
	"pig": [
		"You scratch the pig behind the ears. It leans into your hand with its whole weight and grunts, deeply content.",
		"The pig looks up at you, snout covered in earth, and goes straight back to the acorns. You are not an acorn.",
		"Coarse ginger bristles, warm underneath. The pig sighs and lies down on your foot. The swineherd laughs.",
		"A notch in its ear: the swineherd's mark, so he knows his own come Martinmas. It's chewing something with great care.",
	],
	"granary": [
		"The granary stands on stone mushrooms, high off the ground. Rats climb the stems and can't get round the caps. Nobody tells the rats.",
		"Under the granary it is cool and dry, and a hen has made her nest by the last staddle. Three brown eggs.",
		"The step to the door is loose, set a hand's breadth off, so nothing can climb in. You have to step across the gap.",
		"Through a crack in the boards: a smell of corn, and the dust in the light. The seed corn for next year is in there, and the tithe.",
	],
	"mistletoe": [
		"A great ball of mistletoe hangs in the apple tree, green when everything else is bare, white berries like pearls.",
		"Mistletoe grows on the tree without touching the ground: the old ones thought it must have come down from the sky.",
		"The thrushes eat the berries and wipe their beaks on the bark, and that's how it spreads, branch to branch. The stuff is sticky as glue.",
		"Too much mistletoe and the tree starves. The cutters take most of it each winter, and leave a little for luck.",
	],
	"beeboles": [
		"Four little alcoves in the wall, each with its straw skep, set to catch the sun and turned from the wind. The bees come and go at the doors.",
		"You put your ear near a skep and the whole wall hums. A bee walks over your knuckle, decides you are not a flower, and goes.",
		"The bee master has tied a scrap of black crape on each skep. Somebody died in the hamlet last week, and the bees must be told.",
		"Under the niches the stone is worn smooth where generations of bee masters have leaned to listen. It is warm from the sun.",
	],
	"bogoak": [
		"The trunk is black right through, hard as iron and cold to the touch, as though it never dried out from the deep.",
		"It lay in the moss since before anyone was here, they say: since before the Flood. The rings are too close to count.",
		"A long split runs down it where it dried too fast. The diggers cover the new ones with wet sacking so they don't crack.",
		"Knock on it with your knuckle and it rings like stone. The joiner in the village makes crosses and caskets from it, black as jet.",
	],
	"hobcave": [
		"On the step, the cottars' bowl of cream, licked clean. Beside it, the corn threshed and the chaff swept into a neat pile.",
		"The cave goes back into the bank further than the light does. Something small coughs in there, politely, and is quiet.",
		"A tiny pair of clogs stands by the mouth, worn down at the heels. Nobody in the hamlet has feet that size.",
		"Never give a hob clothes, the cottars say: a coat or a hat and he's offended, and gone for good, and the luck with him.",
	],
	"marketcross": [
		"You sit on the bottom step. It is worn into a hollow by four hundred years of farm wives and their baskets.",
		"Cut in the shaft, half gone: a price for butter by the pound, set by the lord's steward. Somebody has scratched a lower one beside it.",
		"The steps are cool even in summer. The butter is set out on them in the shade of the shaft, on cabbage leaves, to keep it firm.",
		"The cross head is broken off at one arm. Struck by lightning, they say, the year the market cheated a widow on her eggs.",
	],
	"bellpit": [
		"You look down past the bucket into the dark. Far down, a candle moves, and a voice calls up for the rope.",
		"The pit opens out at the bottom like a bell, they tell you, as wide as they dare dig before the roof comes in. Then they start a new one.",
		"The rope creaks round the drum. A bucket comes up full of reddish stone, heavy and rusty-smelling: ironstone, for the bloomery.",
		"Round you, the old pits have fallen in, rings of spoil with heather growing in the hollows. One day this one will be the same.",
	],
	"nymph": [
		"Cut in the stone, worn soft by water and hands: TO THE NYMPHS OF THE SPRING, FOR A VOW FULFILLED. Somebody's prayer, answered.",
		"Bent pins and bits of coloured glass lie in the cracks of the old floor. People still bring them, though nobody says to whom.",
		"The water comes up cold and clear between the stones and goes chattering away downhill. It tastes of iron and moss.",
		"A little clay figure, a woman with long hair, stands among the offerings. It is new: someone made it this year.",
	],
	"withies": [
		"Bundles of long straight willow rods stooked to dry, brown and red and yellow, each kind for a different basket.",
		"Some bundles stand in the brook, soaking, to keep them supple. Peeled, they come up white as bone for the best work.",
		"A half-made eel trap lies by the stook, its ribs woven tight at the mouth and loose at the tail, the way the eels like.",
		"Each pollard is cut back to its fat knuckle every winter. By August the rods will be higher than your head again.",
	],
	"plague": [
		"A hollow in the top of the stone, stained dark. They filled it with vinegar, and the sick left their coins in it to be cleansed.",
		"The village left bread and cheese here and went away; the sick came down from the pest house for it after dark. Neither saw the other.",
		"Somebody has left a penny in the dry basin, green with age. Nobody will touch it, even now.",
		"The stone marks where the village ended in the plague year. Beyond it, the down and the pest house; nobody crossed it for a summer.",
	],
	"teasel": [
		"The heads are dry and prickly, each hook curved like a cat's claw. The fullers set them in a frame and drag them over the wet cloth.",
		"Bundles of teasels on their stalks, hung head down to dry. They rattle in the wind like tiny seed rattles.",
		"A good teasel raises the nap without tearing the cloth. The fullers say no iron comb was ever made to do it as well.",
		"Rainwater collects in the cups where the leaves meet the stalk, they say, and the birds drink from them. These are cut and dry.",
	],
	"blindhouse": [
		"No windows: that's why they call it blind. Just the heavy door and two little grilles high up, for air.",
		"Somebody inside snores, then stops, then calls out to ask what the time is. You decide not to answer.",
		"A drunk spends the night here and goes before the justice in the morning. It is cold in there even in summer, they say, and smells of it.",
		"Scratched in the stone by the door, initials and a date, and a little gallows. Somebody's idea of a joke, you hope.",
	],
	"maiden": [
		"Nine girls who danced on the Sabbath, turned to stone where they stood, and the piper running off beyond them. That's the tale.",
		"Count them and you'll never get the same number twice, the children say. You count nine. Then, going round again, ten.",
		"This one leans a little, as though caught turning in the dance. A daisy chain has been hung over its top.",
		"The piper stone stands off by itself to the north-east. He fled when the music stopped, they say, but not fast enough.",
	],
	"denehole": [
		"The shaft drops straight into the chalk, white walls going down to dark. A dropped pebble takes a long time to land.",
		"At the bottom, they say, it opens into rooms like a clover leaf, cut in the chalk by hand. Who cut them, nobody knows: the Danes, the old men say.",
		"Cold air breathes up out of the hole and smells of wet chalk. Somewhere down there, water drips.",
		"Footholds are cut in the side of the shaft, worn smooth. Somebody used to go down here often. Nobody does now.",
	],
	"greenman": [
		"The green man's face looks out of the grass, leaves growing from his mouth and twining through his beard, moss on his brow.",
		"Older than the church, older than the priory, older than anyone knows. The ploughmen leave a crust and some ale at his chin.",
		"Old garlands lie round him, brown and dry, and some fresh ones: cowslips, may blossom, a crown of oak leaves.",
		"His eyes are half open, as though he has just woken, or is about to sleep. In the shade of the oaks he seems to smile.",
	],
	"cloister": [
		"Round the cloister walk the arches throw bars of sun and shade. A monk reads at a desk in the north walk, his finger on the line.",
		"In the west walk the novices sit at their lessons on a stone bench, chanting their Latin after the master.",
		"The garth in the middle is all grass, the well in its centre. Nobody walks on the grass. It is for looking at, and for thinking.",
		"Carved on a column capital, among the leaves: a little face with its tongue out. The mason who made it is long dead.",
	],
	"bodgertent": [
		"The bodgers' shelter: a canvas over a pole, two blankets, a kettle, a tin of tea. They live in the wood from spring till the leaves fall.",
		"Inside, a sharp drawknife wrapped in sacking, and a whetstone. A blunt knife is a bodger's ruin.",
		"Legs are stacked by the shelter in a criss-cross, to season. Good beech, they say, from the trees that grow tall and straight.",
		"A pipe and a twist of baccy by the bed, and a fiddle with three strings. Of an evening the wood hears the fiddle.",
	],
	"cherry": [
		"You reach up and pick a cherry, dark as a bruise. It is warm from the sun and sweet, and you spit the stone as far as you can.",
		"The birds have had the top of the tree. You get what they left, low down, two to a stalk.",
		"An old tree, its bark shining red and peeling in bands round the trunk. It has fed this village every summer for a hundred years.",
		"The cherries are pale, yellow and red, the old kind. Sharp at first, then sweet. You take a handful for the road.",
	],
	"hurdle": [
		"A panel of hazel rods woven tight between stakes, light enough for one man to carry two. Ten of them make a pen for a ewe and her lambs.",
		"The weave is close and even, the rods split and bent round the end stakes without a crack. Somebody knows their trade.",
		"The hurdles keep the wind off the lambs as well as keeping them in. Inside, it is quiet and smells of straw.",
		"There is a twist of wool caught in the weave, and a little hoof mark in the mud at the foot.",
	],
	"gibbet": [
		"The post is grey and split with age, the chain on the arm rusted into one piece. It creaks a little in the wind.",
		"Nobody has hung here for a hundred years and more. They left it standing as a warning, and then forgot what it was warning of.",
		"Someone has tied a sprig of rowan to the post, low down, against whatever walks the heath at night.",
		"From the crossways the roads go off over the heath to nowhere in particular. A fingerpost leans beside them, its arms worn blank.",
	],
	"cow": [
		"The cow breathes warm grassy breath at you and lets you rub its broad forehead.",
		"Its hide is warm in the sun. It swishes its tail and goes on chewing.",
		"The cow considers you with enormous, patient eyes, and lows softly.",
		"It nudges your hand with its wet nose, in case you have an apple.",
	],
	"popinjay": [
		"The bird on top of the mast is carved wood, painted green and red, with a hooked beak. It is meant to be a parrot; nobody here has ever seen one.",
		"Arrows stick out of the mast at odd heights, and one bent shaft hangs from the crossbar. Whoever fired that one had a bad Whitsun.",
		"Knock the popinjay off and you are captain for a year: first at the butts, first at the ale, and you lead the shooting next Whitsun.",
		"The bird has been knocked down and nailed back so often that its tail is half nails. Somebody has given it a new red eye.",
	],
	"coins": [
		"You find a gap among the old pennies and press yours in edgeways. It goes in with a little scrape, and stays.",
		"Some of the coins are green and swollen into the bark, older than anyone's grandmother. One is so worn the king's head is gone.",
		"The wood is grey and splitting under all that copper. A wish for every coin, they say; the log must hold a thousand.",
		"Somebody has bent a pin and pushed it in beside the coins. A poor wish, or a cheap one.",
	],
	"flints": [
		"A flint nodule, white and chalky outside like a bone. Where it has been struck it shines glassy black, sharp as a knife.",
		"A thin grey flake, clear as horn at the edge when you hold it to the light. The knappers sweep up thousands of these.",
		"A finished gun flint, squared and bevelled, no bigger than your thumbnail. A soldier's musket in some far war will strike it.",
		"You tap two flints together and they smell of struck matches. A spark, almost.",
	],
	"scarecrow": [
		"Straw for a body and a turnip for a head, in somebody's old coat and a hat with the brim gone. A rook sits on its arm.",
		"Its sleeves flap in the wind and its stick arms creak. From a field away it looks like a man; close to, it looks like a bad dream.",
		"Somebody has given it a clay pipe. The farmer's old trousers, by the patches.",
		"The rooks have pulled straw out of its chest for their nests. It looks thinner every week.",
	],
	"lantern": [
		"High on the tower is the lantern, an octagon of glass and lead, where the sexton lights the lamp at dusk every night of the year.",
		"On a foggy night you can't see your own feet on the fen, but you can see the lantern, and walk towards it.",
		"A lady lost in the fen fog was brought home by the church lights, they say, and left money to keep the lantern lit for ever.",
		"The tower leans a little away from the fen, settling into the clay of its island. The sexton says it has always leant.",
	],
	"quintain": [
		"You give the shield a good shove and run. The arm swings round, the sandbag sails over your head, and somebody behind you whoops.",
		"The shield is painted with a Saracen's face, half scraped off by a hundred lance points. Someone has added a moustache.",
		"You hit the shield too gently. The arm turns slowly round and the sandbag nudges you in the back like an old dog.",
		"The post is worn smooth where the arm turns. Grandfathers tilted at this quintain, and their grandfathers before them.",
	],
	"saltpan": [
		"The brine is boiling down in the iron pan. Round the rim the salt has grown in white crusts like hoar frost.",
		"You lick a finger and touch the crust. Salt, sharp enough to make your eyes water. The boilers rake it out in heaps to dry.",
		"Under the pan the fire hole glows. The boilers burn a wagon of wood for every few sacks of salt.",
		"The pan is patched with rivets where it burned through. The boilers say it has outlasted three of them.",
	],
	"hounds": [
		"The hounds crowd round you, tails going, sniffing your pockets for anything that smells of dinner.",
		"One hound leans its whole weight on your legs and sighs. The other has already lost interest and wandered off.",
		"Their names are painted on a board in the kennels: Ranter, Bellman, Dido, Trumpet. These two answer to all of them.",
		"A hound puts its nose in the air and gives a long, rolling bay. Every other hound in the kennels joins in.",
	],
	"herbs": [
		"Bunches of herbs hang drying on the rack: sage and rue, tansy and feverfew. The smell is bitter, green and clean.",
		"Some of the bunches you know, some you don't. One is tied with a red thread, and you leave that one alone.",
		"Comfrey for bones, she says, willow bark for pain, and foxglove for the heart, but only from her hand.",
		"Bundles of yarrow hang at the end of the rack. Girls ask her for it to dream of who they will marry.",
	],
	"dragonstone": [
		"This is where Saint George stood, they say, when he struck the dragon. The stone is warm on the sunny side.",
		"A long scratch runs down the stone. The dragon's claw, say the children. A plough, says the farmer.",
		"From the stone you look across at the bare scar on the hilltop. Not a blade of grass, and the sheep will not cross it.",
		"Someone has scratched a cross and a date into the stone. The date is so old the numbers look wrong.",
	],
	"elfdoor": [
		"You knock on the stone. Nothing. Then, very faintly, from deep in the hill, something that might be a laugh.",
		"There is a crack down the middle of the stone just wide enough for a fingertip. Cold air comes out of it.",
		"Run round the hill seven times widdershins and the door opens, they say. Nobody says what happens next.",
		"Someone has left a bowl of milk at the foot of the stone. It is empty, and the bowl is clean.",
	],
	"sluice": [
		"You lean on the winding wheel. It does not move an inch. The keeper winds it at low tide, when the sea is not pushing back.",
		"Below the gate the outfall runs out across the marsh to the sea. Above it the whole fen drains down to this one door.",
		"The gate's timbers are black and green with weed up to a line. That line is where the sea reached in the great flood.",
		"Someone has carved a date into the crossbeam and a little boat beside it. Nobody remembers who.",
	],
	"geese": [
		"You flap your arms at the geese. The gander lowers his head, hisses, and comes straight at you. You leave.",
		"The geese waddle off a few yards, complaining loudly, and start grazing again exactly as before.",
		"One goose looks at you with a hard blue eye, as if it knows your name and does not think much of it.",
		"Their feathers go to the fletchers for arrows and their down into the squire's pillows. The geese are not consulted.",
	],
	"nets": [
		"You find a tear the size of a fist and knot it shut, the way the old men do, with the netting needle. It takes longer than it looks.",
		"The nets are stiff with salt and smell of tar and fish. The cork floats knock together on the rail when the wind gets up.",
		"A herring scale glints in the mesh, and a crab claw, and a scrap of weed. The sea leaves something in every net.",
		"The fishers barked their nets in oak bark to make them last. These are brown as a hazelnut, and nearly as old as the boats.",
	],
	"wreck": [
		"The ribs stand up out of the sand like a great beast's. The timbers are grey and soft as cork, and the iron bolts have bled rust down them.",
		"Nobody knows her name. She came ashore in a winter gale before anyone now living was born, and the sea has been taking her back ever since.",
		"Every gale the sand shifts and shows more of her, or less. Once, they say, a whole cabin came up, with a chest in it, and was gone by the next tide.",
		"There's a hole in her planking you could walk through. Inside it is dark and smells of weed. Something drips.",
	],
	"holmchapel": [
		"A little bare room, whitewashed, with a stone altar and the lamp on its chain. The floor is worn into hollows by pilgrims' knees.",
		"Ship marks are scratched in the plaster by the door, dozens of them, each one a thank-you for coming home.",
		"There's a jar of oil by the altar and a box for pennies. The pilgrims fill the one and the other fills itself, the hermit used to say.",
		"From the door you can see right out over the pool to the sands. On a clear night the lamp in here must show for miles.",
	],
	"looker": [
		"A narrow bed, a stove, a lantern on a hook, and a shelf of tins: tar for the sheep's feet, salve, a bottle of something for the cold.",
		"The looker's tallies are scratched on the door frame, one mark a sheep, five a gate. The marsh flock is bigger than it looks.",
		"His crook leans by the door, and a pair of boots caked to the knee in marsh mud. The hut stands on wheels, for moving with the flock.",
		"Through the little window you can see the whole marsh, out to the chapel holm. That's what a looker does: look.",
	],
	"warren": [
		"Purse nets hang from the roof in bundles, and a ferret box with air holes stands in the corner. Something in it rustles.",
		"The warrener's lord owns the rabbits on the dunes, and the warrener keeps them for him: fur for the hatters, meat for the pot.",
		"A row of traps on a nail, a spade, a dog's lead, and a tally stick with notches for every dozen taken this winter.",
		"The hut smells of rabbit and woodsmoke. Outside, the dunes are full of burrows; you can feel the ground is hollow underfoot.",
	],
	"wheel": [
		"The wheel turns slow and heavy, water spilling off each paddle in a sheet. Inside the mill the stones rumble like far-off thunder.",
		"Green weed trails from the paddles, and the timber is black with wet. The whole mill trembles faintly in time with it.",
		"A wagtail runs along the wheel-race, picking at whatever the water brings down. The noise doesn't trouble it at all.",
		"The miller greases the axle with tallow every morning. You can smell it, warm, under the smell of wet flour.",
	],
	"pear": [
		"Hard little perry pears, too sharp to eat. Bite one and your mouth turns inside out; press it and it makes the best drink in the shire.",
		"Pears for your heirs, they say: a perry pear tree takes a lifetime to bear well, and then bears for two more.",
		"This tree is older than the cottage. Its bark is cracked into squares like a chessboard, and mistletoe hangs in its top.",
		"Wasps are drunk on the windfalls in the grass. The whole orchard smells of fermenting fruit.",
	],
	"hollowoak": [
		"The oak is hollow right down to the roots, a room inside it big enough for a man to stand in. The floor is trodden smooth.",
		"Someone has stacked bracken in the hollow, and under the bracken the wood is marked with rings, as though barrels have stood there.",
		"A tub stands half in the roots, its rope sling still on it. It smells of brandy. Best not to ask whose it is.",
		"Scratched into the bark inside, low down where nobody would see: a tally of marks, and a date, and a little drawing of a ship.",
	],
	"tubcave": [
		"The cave goes back further than the light reaches. The floor is wet sand, and the high-water line is above your head.",
		"Iron rings are set in the rock at the back, where a boat could be tied. Somebody has used them, and not long ago.",
		"A heap of old nets and a tarpaulin, and under the tarpaulin the round shapes of tubs. They didn't wash up here on their own.",
		"Your voice comes back from the dark three times over. The fishers say the cave runs right under the ness to the other side.",
	],
	"huer": [
		"From the cairn you can see the whole bay. The huer watches here for the water to darken where a shoal of pilchards rises.",
		"Two bushes lie by the cairn, worn smooth at the handles. The huer waves them to steer the seine boats round the shoal.",
		"A long tin trumpet hangs on a nail by the hut door. Hevva! the huer shouts through it, and the whole village runs for the boats.",
		"The wind up here never stops. The gorse is clipped flat by it, and the sheep stand with their tails to the sea.",
	],
	"light": [
		"The tower goes up and up, whitewash streaked grey by the salt. Gulls sit along the gallery rail at the top, all facing into the wind.",
		"The door at the foot is iron-studded and painted green. Above it, carved in the lintel: a date, and the words LET THERE BE LIGHT.",
		"Inside, a stair winds up the wall with no rail. The keeper carries the oil up it every afternoon, two cans at a time.",
		"Up in the lantern the great glass lens catches the sun and throws little rainbows across the turf all round your feet.",
	],
	"tolmen": [
		"You crawl through the hole on hands and knees. The stone is worn smooth inside by all the bodies that have gone through it before you.",
		"Nine times through against the sun cures the rickets, they say. Once through, for luck, can't hurt.",
		"Pins are pushed into the cracks round the hole: bent pins, hundreds of them, rusty and new. Questions asked of the stone.",
		"Look through the hole from the west and the two standing stones frame the sunrise on May morning, exactly.",
	],
	"barrow": [
		"A long low mound, ringed with stones half sunk in the turf. Whoever lies under it was laid there before anyone counted years.",
		"There's a dip in the top where someone dug for gold, long ago. The grass has grown back over it, and the heather.",
		"The shepherds won't sit on the barrows. They say you'll fall asleep and wake up a hundred years on.",
		"A skylark goes up from the side of the mound, singing, higher and higher until you lose it in the sky.",
	],
	"fossils": [
		"The stone falls open in two halves, and inside, perfect, a coiled snakestone: ribbed and curled like a sleeping adder.",
		"Nothing in this one but grey stone. The hunters say you split twenty for every one worth keeping.",
		"A thunderbolt, long and pointed like a bullet, shining like amber where the light comes through it. Fallen in a storm, they say.",
		"A little shell, perfect, turned to stone. The parson says the Flood left them here. The hunters just say a penny each.",
	],
	"samphire": [
		"Thick fleshy leaves, salty and sharp, smelling strongly of the sea. It grows in the cracks where nothing else can.",
		"Pickled in vinegar it goes to the London markets in little barrels. The gatherers are paid by the bushel.",
		"The best grows high on the cliff face, where only a man on a rope can reach it. You pick what you can from the foot.",
		"Gulls wheel and scream overhead, telling the whole cliff you are here. Their nests are on the ledges above.",
	],
	"shepherd": [
		"A bunk across the end, a little iron stove, a shelf of medicine bottles for the sheep. It smells of tar and wool and smoke.",
		"The shepherd lives up here all lambing time, sleeping in snatches between rounds of the fold with his lantern.",
		"A lamb is asleep in a box by the stove, wrapped in a sack: an orphan he's bringing on with a bottle.",
		"On the wall a calendar, years old, and a row of tally sticks notched for every lamb born on the down.",
	],
	"swallet": [
		"The stream runs in under the chalk and is gone, with a sound like somebody gargling far down. Then nothing.",
		"Drop a leaf on the water and watch it turn, and slide, and go under the lip of the rock. It comes out at a spring three miles off, they say.",
		"Cold air breathes out of the hole, smelling of wet stone. In a dry summer the stream fails and you can climb in a little way. Nobody goes far.",
		"Somebody has tied a rag to the rail on the lip. For luck, or for somebody who went in, you can't tell.",
	],
	"wether": [
		"The stone is warm from the sun and grey as a fleece, lumped and rounded. Lying in the turf like this, from far off you'd take it for a sheep.",
		"There are hollows in the top worn smooth, holding rainwater. The real sheep come and drink from them, among their stone cousins.",
		"Count them and you'll get a different number every time, the shepherds say, because they move about at night. You count, and lose count.",
		"The builders came for these once, to break them up for the church. The cart broke its axle on the first load, and they left the rest.",
	],
	"orchid": [
		"A little spike of pink flowers, each one shaped like a bee sitting on a petal. Close up the bee has fur, and a face.",
		"Purple orchids, freckled leaves, and among them a pale one that smells of vanilla in the warm air.",
		"The turf is short as a lawn, nibbled by the rabbits and the sheep, and full of thyme and tiny flowers. Nothing tall grows here to shade them.",
		"There's a peg in the turf where the parson marked his monkey orchid. The orchid's gone. Somebody dug it up, the parson says, and he says it darkly.",
	],
	"sandface": [
		"Bands of yellow and rust and white sand in the face, laid down flat like the pages of a book. Sand martins' holes riddle the top.",
		"A shovel's left stuck in the spoil, and the marks of the last cut are sharp in the face. The sand trickles down where you touch it.",
		"In the bottom of the face, a layer of round pebbles, smooth as eggs. The sea was here once, they say. You look south, and it's not far off still.",
		"The children have dug a cave into the soft face, with a shelf for a candle. The diggers will fill it in. They always do.",
	],
	"telegraph": [
		"Six black shutters in a frame on the roof of the hut, each turned open or shut by a rope. Sixty-three ways to set them: a letter, a number, a whole word.",
		"The next station is a speck on the far hill. On a clear day the signalmen read it through the glass as easily as a page.",
		"A message came through once from the coast, they say, in nine minutes: a ship sighted. By noon the whole county knew, and half of it had gone to look.",
		"The ropes are worn shiny where hands have pulled them. Scratched on the door frame, tallies of days of fog: rows and rows of them.",
	],
	"downchapel": [
		"Flint walls a yard thick and a floor of beaten chalk. Six pews, a plain table and a window looking out over the down.",
		"The shepherds are buried with a tuft of wool in their hands, so that on the Judgment Day they can show why they so seldom came to church.",
		"A crook leans by the door, left by somebody who came in for evensong and went home without it. It has been there a long time.",
		"The bell in the turret is rung by a rope through the roof. You can hear it in three parishes, and the sheep lift their heads in all of them.",
	],
	"lambinghut": [
		"A stove the size of a hatbox, a bunk, a shelf of bottles and tins: tar, turpentine, salve, gin. The gin is for the lambs, he says.",
		"A box by the stove with straw in it, for the weak lambs to warm. One is in it now, asleep, with its legs out stiff.",
		"On a nail by the door, a lantern, a crook and a smock. On the floor, a dog, who opens one eye at you and closes it again.",
		"Tally marks chalked on the wall: the lambs born, the ewes lost. More marks on the first side than the second, this year.",
	],
	"hangman": [
		"A tall grey stone, leaning a little. One side is worn smooth at about the height of a man's back, as if somebody leant against it, often.",
		"He stole a sheep and carried it with its legs tied round his neck, and sat down here to rest. The sheep slipped behind the stone, and the rope hanged him.",
		"Nobody grazes their sheep close to the stone, though nobody will say why. The grass round it is long.",
		"Somebody has left a coin on top of the stone. For the hangman or for the sheep, you can't tell.",
	],
	"waystone": [
		"Letters cut in the stone and worn nearly away: a hand pointing west, and a word that might be a town, or might be a name.",
		"The green road runs east and west as far as you can see, along the very top of the down, out of the mud of the vale. It was old when the Romans came.",
		"Ruts in the turf, and hoofprints, and the marks of the drovers' dogs. The road is wide because the beasts spread out to graze as they walk.",
		"A tinker has scratched his mark on the stone: a circle with a cross in it. Good for a meal here, it means, or bad. You can't remember which.",
	],
	"bathing": [
		"A narrow bench, two pegs for clothes and a scrap of looking-glass. The floor is gritty with sand and it smells of wet wool.",
		"The horse draws it down into the water with you inside, changing; then you step off the back into the sea, and nobody on the beach sees a thing.",
		"Someone has scratched a name and a heart into the boards by the door, and a date, long ago.",
		"The canvas hood at the front comes down to the water, so a lady can go in without being looked at. The stripes have faded pink in the sun.",
	],
	"crabpots": [
		"Willow pots, woven round, with a funnel in the top: the crab climbs in after the bait and can't find the way out.",
		"Empty, and smelling powerfully of old bait. A strand of weed is caught in the weave.",
		"One pot has a hole patched with tarred twine. They mend them all winter, by the fire.",
		"A small green crab sidles out of the bottom one and away under the shingle.",
	],
	"capstan": [
		"You lean on the bar and the drum creaks round a little way, the rope tightening down the shingle to the boat.",
		"It won't budge: it takes four men walking round to bring a boat up the beach.",
		"The bar is worn smooth and pale where hands have pushed it for years.",
		"The pawl clacks on the iron ring as the drum turns, so it can't run back if the men let go.",
	],
	"lifeboat": [
		"Ten oars stowed along the thwarts, and cork belts hung on the pegs ready. On the carriage she can be run down the slip and off in a minute.",
		"The boat is painted white and blue, and cork-fendered all round. Her name is on the bow in gold.",
		"A board on the house wall lists the rescues: ships, dates and how many saved, the oldest ones faded nearly away.",
		"They launch her into seas that would sink any other boat on the coast. She rights herself if she goes over.",
	],
	"driftwood": [
		"Silver-grey and smooth as bone, worn by the sea. It might have come from anywhere.",
		"There are old nail holes in it: a ship's timber, once.",
		"It is dry and light. It would burn well, with blue and green flames from the salt.",
		"A little crab has made its home in a crack in the root.",
	],
	"fishingboat": [
		"Nets heaped in the bottom, still wet, with weed and a few silver scales caught in the mesh.",
		"Her strakes overlap like a roof, tarred black. The sail is furled and tied along the yard.",
		"A wicker basket of mackerel under a wet sack, and a tin mug on the thwart.",
		"Her name and number are painted on the bow, and a blue eye on each side so she can see her way home.",
	],
	"rockpool": [
		"Red anemones closed up like jellies on the rock, and a shrimp, clear as glass, flicking away from your shadow.",
		"A crab backs into a crack under the weed, its claws up.",
		"Limpets clamped tight to the stone, and periwinkles, and a starfish in the deepest corner.",
		"The water is so clear you can see every pebble, until a breeze wrinkles the top.",
	],
	"kelppit": [
		"A pit lined with stones, black and glassy inside where the kelp has been burned down to a hard grey lump.",
		"The weed is laid out beside it to dry for a week first, turned every day.",
		"The lump of kelp ash is broken up with iron bars and sold to the glassworks and the soap boilers.",
		"It smells of smoke and iodine, sharp in the nose.",
	],
	"martello": [
		"Walls as thick as a man is tall, and the door halfway up the side, with a ladder they can pull in after them. Nobody walks in uninvited.",
		"There is one great gun on the roof that turns all the way round. It has been fired twice: once to try it, and once at a whale.",
		"They built a string of these along the coast against the French. The French never came, and the gunners grew old waiting.",
		"Round, so a cannon ball glances off. Squat, so a ship can barely see it over the brow. Somebody thought hard about this.",
	],
	"bandstand": [
		"Empty music stands in a ring and a cigar end on the boards. The band has gone home to tea.",
		"The iron is painted green and the roof striped like a tent at a fair. On a still evening you can hear it from the pier.",
		"A notice on the post: the band will play on fine evenings through the season, collection for the lifeboat.",
		"Under the boards the children have hidden a hoard of pebbles and a dead crab. Generations of children, by the look of it.",
	],
	"seaarch": [
		"The sea has worn a door right through the chalk. When the tide runs, the waves go through it and boom inside.",
		"One day the top will fall and leave two stacks standing in the sea. The fishermen's grandfathers said the same.",
		"At midsummer the sun comes up through the hole. The fishermen row out to see it, for luck with the catch.",
		"Gulls along the top of it, and the turf there never trodden. Nobody has ever got up to it, though plenty have tried.",
	],
	"seal": [
		"It lifts its head and looks at you with great wet eyes, then lies down again, unimpressed.",
		"A seal hauled out on the shingle, plump as a sack of meal. They lie here at low water and sing to each other.",
		"The fishermen grumble at the seals for the fish they take. The fishermen's wives leave them alone: a seal may be somebody's drowned son.",
		"It scratches its belly with a flipper and sighs like an old man by the fire.",
	],
	"shipstone": [
		"The stones are set in the shape of a ship, tallest at stem and stern. She points east, to the sunrise, and the sea below.",
		"A king lies amidships, they say, under the little cairn, with his sword and his gold, waiting for a wind.",
		"The stone is cold even in the sun. Someone has scratched a little boat on it, a long time ago.",
		"Count the stones and you never get the same number twice. Everyone tries it; everyone gets a different answer.",
	],
	"hobforge": [
		"A little stone chamber at the end of the long barrow, black inside, smelling of soot and iron.",
		"There's a worn hollow on top of the capstone, the size of a penny. Leave one there with your horse tied by, and come back in the morning.",
		"A bent horseshoe nail lies on the floor of the chamber, bright as if it were made yesterday.",
		"They say a smith who watched the hob at work went blind in one eye. Look away while there's time.",
	],
	"cliffchurch": [
		"The tower still stands, but the chancel went over the cliff in the great storm, and half the churchyard with it.",
		"Bones come out of the cliff face after the rains, and the curate goes down with a sack to bury them again, further in.",
		"On stormy nights the old bells are heard ringing under the sea, out where the rest of the parish lies.",
		"The last service was held here with the sea coming in under the door. The parson preached on Noah, and kept it short.",
	],
	"militiatent": [
		"Six men's packs round the pole, a pair of boots drying, a fiddle wrapped in a shirt.",
		"A letter half written by a candle stub: 'Dear Mother, the food is bad but there is a great deal of it.'",
		"A red coat hung up with care, its buttons polished to gold. Its owner is out at drill in his shirt.",
		"Straw on the ground and a smell of wet canvas. A tin cup with initials scratched in it: J.H., his cup, keep off.",
	],
	"whalebones": [
		"The ribs arch over you like the beams of a church roof, grey and pitted, and the wind makes a low note going through them.",
		"It came ashore in a great storm before anybody's grandfather. The village lived on its oil for a winter, and then nobody would touch it.",
		"Inside the ribs the shingle is dry and swept smooth, as if somebody sleeps here. There are no footprints going in.",
		"The skull lies open-jawed toward the sea, as though it were still calling to the others out there.",
	],
	"crookedthorn": [
		"Every branch streams one way, inland, combed by a hundred years of wind off the sea. It looks like somebody running with their hair flying.",
		"The bark is black and knotted, and caught on the thorns are tufts of grey wool. Not sheep's wool, by the feel of it.",
		"Look down the slope the way the thorns are fleeing, and there is only the sea, and the bones on the shingle.",
		"A few haws left on it, dark red, that no bird will take. The birds don't come up here much.",
	],
	"palebirch": [
		"It sounds hollow, and something inside goes quiet.",
		"White as a bone, peeling in strips like paper. They all died standing when the water came up, and never fell down.",
		"Bracket fungus climbs the trunk in shelves. On the lowest one someone has left a ring of pebbles, carefully.",
		"Its top is snapped off jagged. Out here in the carr, nothing grows back.",
	],
	"stonestump": [
		"The stone still has the rings in it, hundreds of them, close as the pages of a book. The tree was old before it turned to stone.",
		"Cold, even in the sun. Put your ear to it and you might hear wind in leaves, a long way off.",
		"The bark is there in stone, every crack of it, and a beetle's tunnel running under it, older than the hills.",
		"Hollow in the middle, where the heart rotted out before the stone came. Rainwater stands in it, perfectly still.",
	],
	"thornstone": [
		"Letters cut in it, worn almost away. You can make out a name, and a word that might be 'return'. Or 'returned'.",
		"Someone has stacked little stones on it as a cairn, the way they do on graves. Fresh ones, today.",
		"It stands where the paths meet, leaning inland like the thorns. Even the stone is trying to get away from the sea.",
		"The sheep won't graze near it. The turf round it is long and grey and never cropped.",
	],
	"foxfire": [
		"The rotten wood shines green along the log, cold to the touch. Close to, you can read your hand by it.",
		"It brightens as you lean in, and dims as you lean back. As if it were breathing. As if it knew.",
		"Fungus threads through the punk wood like veins, and wherever they run, the light runs too.",
		"The old people say foxfire marks the road the fairies take. This one runs straight off into the dark.",
	],
	"punchpool": [
		"The water is black and so still the yews stand in it upside down, every needle. Nothing moves on it, not even a fly.",
		"A carter once tied all his ropes together and let a stone down in the middle. He never felt it touch, and he never drove this way again.",
		"Mist lies in the bottom of the bowl long after the sun is on the down above, as if it were poured in and left.",
		"Drop a pebble and listen. The rings go out across the water, and come back to the middle, which they should not.",
	],
	"merewater": [
		"The drowned oaks stand grey in the pale water, all their branches reaching the same way, toward the far shore.",
		"No wind on the mere, though the reeds are moving. The mist lies on the water like breath on a glass.",
		"There's a ring of stones under the water near the edge, a hearth maybe. There was a village here before the mere.",
		"A heron stands in the shallows, quite still, watching the water. It has been watching it all day.",
	],
	"willowman": [
		"There is no field here to keep the crows off. Nobody knows who put him up, or why he faces the path.",
		"His coat is green with age and his head is a sack stuffed with willow leaves. Fresh leaves. Somebody changes them.",
		"His arms are willow withies, and they have put out shoots. He is growing.",
		"You could swear he stood nearer the ditch yesterday.",
	],
	"goat": [
		"It stares back at you with yellow eyes, slotted like a letterbox, chewing. It has decided you are not worth moving for.",
		"Great swept-back horns, a beard, a coat like an old rug. Nobody owns these goats; they have been on the crags longer than the bandits.",
		"It goes up a face you would want a rope for, without hurrying, and stands on a ledge no wider than its hooves.",
		"A smell of goat on the wind long before you see it. Then a clatter of stones above, and a whole family is looking down.",
	],
	"cupmarks": [
		"Little round hollows pecked into the rock, each ringed by one, two, three grooves, worn so smooth by weather they feel like water.",
		"A groove runs from the middle cup out through all the rings and away down the slope, as if something were meant to flow out of it.",
		"Nobody knows who cut them, or why. Rain fills the cups and for a while each one holds a little round piece of sky.",
		"Somebody has left a hazelnut in one of the cups, and a white pebble in another. You leave them where they are.",
	],
	"hushdam": [
		"A bank of turf and stone across the head of the gully, the beck backed up behind it, and a timber sluice to let it go.",
		"When the miners knock out the sluice the whole pond goes down the gully at once, roaring, and strips the hill to the bare rock and the ore.",
		"The gully below is raw and grey, boulders the size of carts thrown about like pebbles. All of that the water did, in an afternoon.",
		"Chalked on the sluice timber: a date, and 'LET GO' underlined twice. The next one is not far off, by the level of the water.",
	],
	"prospector": [
		"Bedrolls, a frying pan, a tin box with a padlock. Whatever is in the box, nobody is going to show you.",
		"A pan leans against the tent pole, black sand still in its bottom. Turn it to the light and a few specks shine back.",
		"A map of the beck drawn on the canvas in charcoal, every bend marked, and crosses that have been rubbed out and drawn again.",
		"A note pinned to the flap: GONE TO THE KILNS FOR FLOUR. DON'T TOUCH THE BOX. WE WILL KNOW.",
	],
	"echostone": [
		"You shout hello. A heartbeat, then the crag shouts it back, then again fainter, from further round the face.",
		"You call your own name. It comes back from three places at once, and for a moment it is somebody else's voice.",
		"You whistle. The crag whistles back, and then, a long moment after, once more, though you only whistled once.",
		"You keep quiet. The crag says nothing either. A raven goes over, and the crag answers it twice.",
	],
	"refugebell": [
		"One clear note, and it goes out over the hush and the crags and down the mountain. Somewhere a sheep answers.",
		"Rung when the mist comes down, three strokes at a time, so anyone lost up on the tops can walk towards it.",
		"On the frame, a brass plate with names: walkers and shepherds the bell brought in, and below, fewer, those it didn't.",
		"The rope is worn shiny. Inside the hut: dry wood, a blanket, a kettle, and the logbook, with today's weather in it already.",
	],
}

var world: Node3D  # world.gd: set before adding to the tree
var walker: CharacterBody3D  # walker.gd

var _props := {}  # section name -> [the section node's instance id, [[kind, prop node]...]]
var _last_line := {}  # kind -> the line said last, not to say it twice running
var _talk: RefCounted  # talk.gd
var errands: Node  # errands.gd (finds.gd's journal reads it)
var fishing: Node  # fishing.gd (finds.gd's journal reads it)
var _fire: Node  # gathering.gd (progress.gd makes it)


func _ready() -> void:
	errands = ERRANDS.new()
	errands.world = world
	add_child(errands)
	fishing = FISHING.new()
	fishing.world = world
	fishing.walker = walker
	add_child(fishing)
	_talk = TALK.new()
	_talk.world = world
	_talk.finds = get_parent()
	_talk.errands = errands
	_talk.fishing = fishing


## What can be done now: ["stand", null] sitting, else [kind, prop] for the thing looked at within reach, or [].
func nearest(camera: Camera3D) -> Array:
	if walker != null and walker.seated:
		return ["stand", null]
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	if fishing.state != "":
		return ["fishing", null]  # a line out: Q reels in, or strikes
	var fire := _gathering()
	if fire != null:
		var join: Array = fire.nearest(eye, fwd)
		if not join.is_empty():
			return join  # the gathering round the fire on Fair Green (gathering.gd)
	var errand: Array = errands.nearest(eye, fwd)
	if not errand.is_empty():
		return errand  # the errand's place or stray comes first
	var best := []
	var best_dot := cos(deg_to_rad(LOOK_DEG))
	for sec in _sections_near(eye):
		for p in _props_of(sec):
			var node: Node3D = p[1]
			if not is_instance_valid(node) or node.has_meta("folk_seated"):  # a villager sits there (folk.gd)
				continue
			var base := node.global_position
			var reach: float = REACH.get(p[0], REACH_M)
			if p[0] in REACH_SCALES:
				reach = maxf(REACH_M, reach * node.global_basis.get_scale().x)
			if Vector2(base.x - eye.x, base.z - eye.z).length() > reach:
				continue
			var dot := fwd.dot((base + Vector3.UP * 0.6 * node.global_basis.get_scale().y - eye).normalized())
			if dot > best_dot:
				best_dot = dot
				best = [p[0], node]
	var folk := _folk()
	if folk != null:
		for t in folk.talk_targets():
			var node: Node3D = t[0]
			var base := node.global_position
			if Vector2(base.x - eye.x, base.z - eye.z).length() > TALK_M:
				continue
			var dot := fwd.dot((base + Vector3.UP * 1.0 - eye).normalized())
			if dot > best_dot:
				best_dot = dot
				best = ["villager", node, t[1]]
	if best.is_empty() and _can_shelter():
		best = ["shelter", null]  # under a roof or a tree in the rain: wait it out
	if best.is_empty():
		best = fishing.nearest(eye, fwd)  # looking out over water
	return best


## The prompt for what nearest() found.
func prompt(near: Array) -> String:
	match near[0]:
		"stand":
			return "Q  Stand up"
		"villager":
			return "Q  Talk to %s" % _talk.call_them(near[2])
		"errand":
			return errands.prompt()
		"fish", "fishing", "ice":
			return fishing.prompt(near[0])
		"shelter":
			return "Q  Wait out the %s" % world.weather_name()
		"gathering":
			return _gathering().prompt()
		"bench":
			return "Q  Sit and rest till %s" % _next_part_name()
		"signpost":
			return "Q  Read the signpost"
		"bell":
			return "Q  Ring the bell"
		"pump":
			return "Q  Drink from the pump"
		"well":
			return "Q  Draw a drink from the well"
		"lantern":
			return "Q  Put out the lantern" if _lit(near[1]) else "Q  Light the lantern"
		"sheep":
			return "Q  Pat the sheep"
		"cow":
			return "Q  Pat the cow"
		"grave":
			return "Q  Read the stone"
		"crypt":
			return "Q  Peer into the crypt"
		"wish":
			return "Q  Drop a coin and make a wish"
		"stall":
			return "Q  Look over the stall"
		"deer":
			return "Q  Watch the deer"
		"mill":
			return "Q  Watch the sails"
		"stag":
			return "Q  Lay a hand on the stag"
		"stool":
			return "Q  Look at the ducking stool"
		"maypole":
			return "Q  Walk round the maypole"
		"topiary":
			return "Q  Admire the topiary"
		"kiln":
			return "Q  Look into the kiln"
		"oast":
			return "Q  Look in at the oast"
		"lavender":
			return "Q  Pick a sprig of lavender"
		"crannog":
			return "Q  Look out at the crannog"
		"broch":
			return "Q  Look into the broch"
		"still":
			return "Q  Look over the still"
		"peat":
			return "Q  Take a peat for the fire"
		"lift":
			return "Q  Try to lift the stone"
		"vardo":
			return "Q  Admire the painted wagon"
		"tenter":
			return "Q  Look at the cloth"
		"oven":
			return "Q  Warm your hands at the oven"
		"hagstone":
			return "Q  Look through the hag stone"
		"stook":
			return "Q  Pull an ear of corn"
		"eel":
			return "Q  Lift the eel trap"
		"apple":
			return "Q  Pick an apple"
		"press":
			return "Q  Look over the cider press"
		"doves":
			return "Q  Watch the doves"
		"clamp":
			return "Q  Look at the clamp"
		"cairn":
			return "Q  Add a stone to the cairn"
		"pine":
			return "Q  Lay a hand on the old pine"
		"clints":
			return "Q  Look down into the grikes"
		"lodge":
			return "Q  Watch the beavers' lodge"
		"peel":
			return "Q  Look up at the tower"
		"engine":
			return "Q  Look into the engine house"
		"cottage":
			return "Q  Look in at the empty cottage"
		"brokenbridge":
			return "Q  Look at the broken bridge"
		"drowned":
			return "Q  Listen for the drowned bell"
		"king":
			return "Q  Look at the fallen king"
		"head":
			return "Q  Look at the sunken head"
		"column":
			return "Q  Look at the broken column"
		"angel":
			return "Q  Look at the stone angel"
		"tent":
			return "Q  Look into the tent"
		"guardian":
			return "Q  Look up at the guardian"
		"arch":
			return "Q  Look at the ruined arch"
		"aqueduct":
			return "Q  Look up at the aqueduct"
		"hand":
			return "Q  Look at the drowned hand"
		"sarcophagus":
			return "Q  Look at the king's tomb"
		"sphere":
			return "Q  Look at the bronze sphere"
		"mourner":
			return "Q  Look at the mourner"
		"colossus":
			return "Q  Look up at the colossus"
		"mausoleum":
			return "Q  Look at the mausoleum"
		"rotunda":
			return "Q  Look at the temple"
		"orangery":
			return "Q  Look into the orangery"
		"gibbet":
			return "Q  Look at the gibbet"
		"sawpit":
			return "Q  Look at the saw pit"
		"hurdle":
			return "Q  Look at the hurdles"
		"furnace":
			return "Q  Look into the furnace"
		"hypocaust":
			return "Q  Look at the hypocaust"
		"altar":
			return "Q  Look at the altar"
		"newbell":
			return "Q  Look at the new bell"
		"cherry":
			return "Q  Pick a cherry"
		"lathe":
			return "Q  Try the pole lathe"
		"cave":
			return "Q  Look into the cave"
		"coracle":
			return "Q  Look at the coracle"
		"clootie":
			return "Q  Tie a rag to the thorn"
		"fortaltar", "tombaltar":
			return "Q  Look at the altar"
		"fortarch":
			return "Q  Look at the arch"
		"fortcolumn":
			return "Q  Look at the column"
		"milestone":
			return "Q  Look at the milestone"
		"bodgertent":
			return "Q  Look in at the shelter"
		"stele":
			return "Q  Read the tombstone"
		"saffron":
			return "Q  Pick the saffron"
		"mosaic":
			return "Q  Look at the floor"
		"hawk":
			return "Q  Look at the hawk"
		"linen":
			return "Q  Look at the linen"
		"romancoffin":
			return "Q  Look at the coffin"
		"romantomb":
			return "Q  Look at the tomb"
		"digtent":
			return "Q  Look in at the tent"
		"priorychurch":
			return "Q  Listen at the church door"
		"cloister":
			return "Q  Walk the cloister"
		"pageant":
			return "Q  Look over the pageant wagon"
		"dressing":
			return "Q  Look at the well dressing"
		"millstone":
			return "Q  Look at the millstone"
		"reedstook":
			return "Q  Look at the reed stook"
		"stocks":
			return "Q  Sit in the stocks"
		"woadmill":
			return "Q  Look at the woad mill"
		"pig":
			return "Q  Scratch the pig's back"
		"granary":
			return "Q  Look under the granary"
		"mistletoe":
			return "Q  Look up at the mistletoe"
		"greenman":
			return "Q  Look at the green man"
		"beeboles":
			return "Q  Listen at the bee boles"
		"bogoak":
			return "Q  Look at the bog oak"
		"hobcave":
			return "Q  Look into Hob's cave"
		"marketcross":
			return "Q  Sit on the butter cross steps"
		"bellpit":
			return "Q  Look down the bell pit"
		"nymph":
			return "Q  Look at the nymphs' shrine"
		"withies":
			return "Q  Look at the withies"
		"plague":
			return "Q  Look at the plague stone"
		"teasel":
			return "Q  Look at the teasels"
		"blindhouse":
			return "Q  Look at the blind house"
		"maiden":
			return "Q  Look at the maiden stone"
		"denehole":
			return "Q  Look down the dene hole"
		"popinjay":
			return "Q  Look up at the popinjay"
		"coins":
			return "Q  Press a coin into the coin tree"
		"flints":
			return "Q  Pick up a flint"
		"scarecrow":
			return "Q  Look at the scarecrow"
		"lantern":
			return "Q  Look up at the fen lantern"
		"quintain":
			return "Q  Tilt at the quintain"
		"saltpan":
			return "Q  Look into the salt pan"
		"hounds":
			return "Q  Pat the hounds"
		"herbs":
			return "Q  Smell the herbs"
		"dragonstone":
			return "Q  Touch the dragon stone"
		"elfdoor":
			return "Q  Knock on the elves' door"
		"sluice":
			return "Q  Wind the sluice gate"
		"geese":
			return "Q  Shoo the geese"
		"nets":
			return "Q  Mend the nets"
		"wreck":
			return "Q  Look at the wreck"
		"holmchapel":
			return "Q  Look in at the holm chapel"
		"looker":
			return "Q  Look in at the looker's hut"
		"warren":
			return "Q  Look in at the warrener's hut"
		"wheel":
			return "Q  Look at the mill wheel"
		"pear":
			return "Q  Pick a pear"
		"hollowoak":
			return "Q  Look into the hollow oak"
		"tubcave":
			return "Q  Look into the cave"
		"huer":
			return "Q  Stand on the huer's cairn"
		"light":
			return "Q  Look up at the lighthouse"
		"tolmen":
			return "Q  Crawl through the holed stone"
		"barrow":
			return "Q  Look at the barrow"
		"fossils":
			return "Q  Split a stone"
		"samphire":
			return "Q  Pick rock samphire"
		"shepherd":
			return "Q  Look into the shepherd's hut"
		"swallet":
			return "Q  Look into the swallet"
		"wether":
			return "Q  Lay a hand on the grey wether"
		"orchid":
			return "Q  Look at the orchids"
		"sandface":
			return "Q  Look at the sand face"
		"telegraph":
			return "Q  Look up at the telegraph"
		"downchapel":
			return "Q  Look in at the chapel"
		"lambinghut":
			return "Q  Look into the shepherd's hut"
		"hangman":
			return "Q  Look at the stone"
		"waystone":
			return "Q  Read the waystone"
		"bathing":
			return "Q  Look in the bathing machine"
		"crabpots":
			return "Q  Look in the crab pots"
		"capstan":
			return "Q  Push on the capstan bar"
		"lifeboat":
			return "Q  Look at the lifeboat"
		"driftwood":
			return "Q  Pick over the driftwood"
		"fishingboat":
			return "Q  Look in the boat"
		"rockpool":
			return "Q  Look in the rock pool"
		"kelppit":
			return "Q  Look at the kelp pit"
		"martello":
			return "Q  Look up at the Martello tower"
		"bandstand":
			return "Q  Listen at the bandstand"
		"seaarch":
			return "Q  Look out at the sea arch"
		"seal":
			return "Q  Watch the seal"
		"shipstone":
			return "Q  Lay a hand on the stone"
		"hobforge":
			return "Q  Look under the capstone"
		"cliffchurch":
			return "Q  Look over the Cliff Church"
		"militiatent":
			return "Q  Look into the tent"
		"whalebones":
			return "Q  Walk under the whale's ribs"
		"crookedthorn":
			return "Q  Look along the crooked thorn"
		"palebirch":
			return "Q  Knock on the dead birch"
		"stonestump":
			return "Q  Sit on the stone stump"
		"thornstone":
			return "Q  Read the stone"
		"foxfire":
			return "Q  Look at the foxfire"
		"punchpool":
			return "Q  Look down into the pool"
		"merewater":
			return "Q  Look out over the mere"
		"willowman":
			return "Q  Look at the scarecrow"
		"goat":
			return "Q  Watch the wild goat"
		"cupmarks":
			return "Q  Trace the cups and rings"
		"hushdam":
			return "Q  Look at the hush dam"
		"prospector":
			return "Q  Look at the prospectors' tent"
		"echostone":
			return "Q  Shout to the crag"
		"refugebell":
			return "Q  Ring the refuge bell"
	return ""


## Does it. Returns the card to show, {"head", "title", "text"}, or {} for none.
func act(near: Array) -> Dictionary:
	var kind: String = near[0]
	var prop: Node3D = near[1]
	match kind:
		"fish", "fishing", "ice":
			return fishing.act(kind, get_viewport().get_camera_3d())
		"shelter":
			var under: String = _shelter().cover()
			walker.sit(walker.global_position, walker.rotation.y)
			world.wait_out_rain()
			var what: String = world.weather_name()
			return {"head": "SHELTERING", "title": "Till the %s stops" % what,
				"text": _pick_line(SHELTER_LINES[under]).replace("rain", what) + "
Move to get up."}
		"stand":
			walker.seated = false
			return {}
		"errand":
			return errands.act()
		"gathering":
			return _gathering().join()
		"villager":
			var doing: String = _folk().doing(prop)  # before they stop to listen
			_folk().listen(prop)
			var was_strolling: bool = walker != null and walker.stop()  # stand still to talk; P strolls on
			var card: Dictionary = _talk.say(near[2], walker.global_position if walker != null else prop.global_position,
				doing)
			if was_strolling:
				card["text"] += "

P walks on."
			return card
		"bench":
			var part := _next_part_name()
			var front := prop.global_basis.z
			front.y = 0.0
			front = front.normalized()
			walker.sit(prop.global_position + front * 0.35, atan2(front.x, front.z) + PI)
			world._hurry_to = world._next_part(world._hurry_to if world._hurry_to >= 0.0 else world.hour)
			print("interactions: resting on a bench till %s" % part)
			return {"head": "RESTING", "title": "Till %s" % part, "text": _line(kind) + "\nMove to get up."}
		"signpost":
			return {"head": "THE SIGNPOST", "title": world.title_of(_section_of(prop)), "text": _ways(prop)}
		"bell":
			_ring(prop)
			return {"head": "THE BELL", "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"pump", "well":
			_play(prop, "step_splash", 0.0, 1.0, 1.1)
			return {"head": "A DRINK", "title": "Fresh water", "text": _line(kind)}
		"lantern":
			prop.set_meta("lamp", "off" if _lit(prop) else "on")
			for n in world._life:
				if is_instance_valid(n) and n.has_method("relight"):
					n.relight()
			return {}
		"grave":
			return {"head": "A GRAVESTONE", "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"crypt":
			var h: float = world.hour
			var night: bool = h < DAYLIGHT.rise_h - 0.5 or h > DAYLIGHT.set_h + 0.75
			return {"head": "THE CRYPT", "title": world.title_of(_section_of(prop)),
				"text": _line("crypt_night" if night else "crypt")}
		"wish":
			return {"head": "THE WISHING WELL", "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"stall":
			return {"head": "THE STALL", "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"deer":
			return {"head": "THE DEER", "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"mill":
			return {"head": "THE WINDMILL", "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"stag":
			return {"head": "THE STONE STAG", "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"stool", "maypole", "topiary", "kiln", "oast", "lavender":
			var heads := {"stool": "THE DUCKING STOOL", "maypole": "THE MAYPOLE", "topiary": "THE TOPIARY",
					"kiln": "THE BOTTLE KILN", "oast": "THE OAST HOUSE", "lavender": "LAVENDER"}
			return {"head": heads[kind], "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"crannog", "broch", "still", "peat":
			var heads := {"crannog": "THE CRANNOG", "broch": "THE BROCH", "still": "THE STILL", "peat": "A PEAT"}
			return {"head": heads[kind], "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"lift":
			return {"head": "THE LIFTING STONES", "title": world.title_of(_section_of(prop)), "text": _lift_line(prop)}
		"vardo", "tenter", "oven", "stook", "eel", "apple", "press", "doves", "clamp", "cairn", "pine", "clints", "lodge", "peel", "engine", "cottage", "brokenbridge", "drowned", "king", "head", "column", "angel", "tent", "guardian", "arch", "aqueduct", "hand", "sarcophagus", "sphere", "mourner", "colossus", "mausoleum", "rotunda", "orangery", "gibbet", "sawpit", "hurdle", "furnace", "hypocaust", "altar", "newbell", "cherry", "lathe", "cave", "coracle", "clootie", "fortaltar", "fortarch", "fortcolumn", "tombaltar", "milestone", "bodgertent", "stele", "saffron", "mosaic", "hawk", "linen", "romancoffin", "romantomb", "digtent", "priorychurch", "cloister", "pageant", "dressing", "millstone", "reedstook", "stocks", "woadmill", "pig", "granary", "mistletoe", "greenman", "beeboles", "bogoak", "hobcave", "marketcross", "bellpit", "nymph", "withies", "plague", "teasel", "blindhouse", "maiden", "denehole", "popinjay", "coins", "flints", "scarecrow", "lantern", "quintain", "saltpan", "hounds", "herbs", "dragonstone", "elfdoor", "sluice", "geese", "nets", "wreck", "holmchapel", "looker", "warren", "wheel", "pear", "hollowoak", "tubcave", "huer", "light", "tolmen", "barrow", "fossils", "samphire", "shepherd", "swallet", "wether", "orchid", "sandface", "telegraph", "downchapel", "lambinghut", "hangman", "waystone", "bathing", "crabpots", "capstan", "lifeboat", "driftwood", "fishingboat", "rockpool", "kelppit", "martello", "bandstand", "seaarch", "seal", "shipstone", "hobforge", "cliffchurch", "militiatent", "whalebones", "crookedthorn", "palebirch", "stonestump", "thornstone", "foxfire", "punchpool", "merewater", "willowman", "goat", "cupmarks", "hushdam", "prospector", "echostone", "refugebell":
			var heads := {"vardo": "THE PAINTED WAGON", "tenter": "THE TENTERS", "oven": "THE BREAD OVEN",
					"stook": "THE STOOKS", "eel": "THE EEL TRAP", "apple": "AN APPLE", "press": "THE CIDER PRESS",
					"doves": "THE DOVECOTE", "clamp": "THE CHARCOAL CLAMP", "cairn": "THE CAIRN",
					"pine": "THE OLD PINE", "clints": "THE CLINTS", "lodge": "THE BEAVERS' LODGE",
					"peel": "THE PELE TOWER", "engine": "THE ENGINE HOUSE", "cottage": "THE EMPTY COTTAGE",
					"brokenbridge": "THE BROKEN BRIDGE", "drowned": "THE DROWNED CHURCH",
					"king": "THE FALLEN KING", "head": "THE SUNKEN HEAD", "column": "THE BROKEN COLUMN",
					"angel": "THE STONE ANGEL", "tent": "THE DELVERS' CAMP", "guardian": "THE STONE GUARDIAN",
					"arch": "THE RUINED ARCH", "aqueduct": "THE AQUEDUCT", "hand": "THE DROWNED HAND",
					"sarcophagus": "THE KINGS' REST", "sphere": "THE STAR COURT", "mourner": "THE STONE MOURNER",
					"colossus": "THE BROKEN COLOSSUS", "mausoleum": "GOD'S ACRE", "rotunda": "THE TEMPLE ON THE MERE",
					"orangery": "THE OLD ORANGERY", "gibbet": "GALLOWS HEATH",
					"sawpit": "THE SAW PIT", "hurdle": "THE LAMBING PENS", "furnace": "THE GLASS FURNACE",
					"hypocaust": "THE ROMAN BATHS", "altar": "THE MITHRAEUM", "newbell": "THE NEW BELL", "cherry": "A CHERRY",
					"lathe": "THE POLE LATHE", "cave": "THE BONE CAVE", "coracle": "A CORACLE", "clootie": "THE CLOOTIE WELL",
					"fortaltar": "THE LEGION FORT", "fortarch": "THE LEGION FORT", "fortcolumn": "THE BROKEN COLUMN",
					"tombaltar": "A ROADSIDE TOMB", "milestone": "A MILESTONE", "bodgertent": "THE BODGERS' SHELTER",
					"stele": "TOMB STREET", "saffron": "THE SAFFRON CLOSE", "mosaic": "THE DOLPHIN FLOOR", "hawk": "THE HAWKING MEWS",
					"linen": "THE BLEACH GREEN", "romancoffin": "TOMB STREET", "romantomb": "TOMB STREET", "digtent": "THE MOSAIC FIELD",
					"priorychurch": "THE PRIORY CHURCH", "cloister": "THE CLOISTER", "pageant": "THE PAGEANT WAGON",
					"dressing": "THE WELL DRESSING", "millstone": "A MILLSTONE", "reedstook": "THE REED STOOKS",
					"stocks": "THE STOCKS", "woadmill": "THE WOAD MILL", "pig": "A PIG", "granary": "THE GRANARY",
					"mistletoe": "THE MISTLETOE", "greenman": "THE GREEN MAN", "beeboles": "THE BEE BOLES",
					"bogoak": "A BOG OAK", "hobcave": "HOB'S HOLE", "marketcross": "THE BUTTER CROSS",
					"bellpit": "THE BELL PIT", "nymph": "THE NYMPHAEUM", "withies": "THE WITHIES",
					"plague": "THE PLAGUE STONE", "teasel": "THE TEASELS", "blindhouse": "THE BLIND HOUSE",
					"maiden": "THE NINE MAIDENS", "denehole": "THE DENE HOLES", "popinjay": "THE POPINJAY",
					"coins": "THE COIN TREE", "flints": "THE FLINTS", "scarecrow": "A SCARECROW",
					"lantern": "THE LANTERN TOWER", "quintain": "THE QUINTAIN", "saltpan": "THE SALT PAN",
					"hounds": "THE HOUNDS", "herbs": "THE WISE WOMAN'S HERBS", "dragonstone": "THE DRAGON STONE",
					"elfdoor": "THE ELVES' DOOR", "sluice": "THE SLUICE GATE", "geese": "THE GEESE", "nets": "THE NETS",
					"wreck": "THE WRECK", "holmchapel": "THE HOLM CHAPEL", "looker": "THE LOOKER'S HUT",
					"warren": "THE WARRENER'S HUT", "wheel": "THE MILL WHEEL", "pear": "THE PEARS",
					"hollowoak": "THE HOLLOW OAK", "tubcave": "THE CAVE", "huer": "THE HUER'S CAIRN",
					"light": "THE LIGHTHOUSE", "tolmen": "THE TOLMEN", "barrow": "THE BARROW",
					"fossils": "THE SNAKESTONES", "samphire": "THE SAMPHIRE", "shepherd": "THE SHEPHERD'S HUT",
					"swallet": "THE SWALLET", "wether": "THE GREY WETHERS", "orchid": "THE ORCHID BANK",
					"sandface": "THE SAND PIT", "telegraph": "THE SHUTTER TELEGRAPH", "downchapel": "THE DOWN CHAPEL",
					"lambinghut": "THE LAMBING FOLD", "hangman": "THE HANGMAN'S STONE", "waystone": "THE RIDGEWAY",
					"bathing": "THE BATHING MACHINE", "crabpots": "THE CRAB POTS", "capstan": "THE CAPSTAN",
					"lifeboat": "THE LIFEBOAT", "driftwood": "DRIFTWOOD", "fishingboat": "THE FISHING BOAT",
					"rockpool": "THE ROCK POOL", "kelppit": "THE KELP PIT", "martello": "THE MARTELLO TOWER",
					"bandstand": "THE BANDSTAND", "seaarch": "THE SEA ARCH", "seal": "A GREY SEAL",
					"shipstone": "THE SHIP STONES", "hobforge": "HOB'S FORGE", "cliffchurch": "THE CLIFF CHURCH",
					"militiatent": "THE MILITIA CAMP", "whalebones": "THE WHALE'S BONES",
					"crookedthorn": "A CROOKED THORN", "palebirch": "A DEAD BIRCH", "stonestump": "A STONE STUMP",
					"thornstone": "THE THORN STONE", "foxfire": "THE FOXFIRE", "punchpool": "THE PUNCHBOWL",
					"merewater": "MIST MERE", "willowman": "THE WILLOW MAN", "goat": "A WILD GOAT",
					"cupmarks": "THE CUP AND RING MARKS", "hushdam": "THE HUSH DAM",
					"prospector": "THE PROSPECTORS' TENT", "echostone": "ECHO CRAG", "refugebell": "THE REFUGE BELL"}
			return {"head": heads[kind], "title": world.title_of(_section_of(prop)), "text": _line(kind)}
		"hagstone":
			var h: float = world.hour
			var night: bool = h < DAYLIGHT.rise_h - 0.5 or h > DAYLIGHT.set_h + 0.75
			return {"head": "THE HAG STONE", "title": world.title_of(_section_of(prop)),
				"text": _line("hagstone_night" if night else "hagstone")}
		"sheep", "cow":
			_play(prop, kind, 0.0, randf_range(0.9, 1.1))
			return {"head": "A FRIENDLY PAT", "title": "The " + kind, "text": _line(kind)}
	return {}


## Trying a lifting stone: the small ones go up, the middle ones nearly, the big ones not at all (by its scale).
func _lift_line(prop: Node3D) -> String:
	var s: float = prop.scale.x
	if s < 1.15:
		return ["You get your arms round it and heave, and up it comes, onto your knee and onto the plinth. The smallest one, but still.",
			"It comes up easily enough. Any boy of twelve can lift this one, they say, and every boy of twelve has."].pick_random()
	if s < 1.4:
		return ["You heave until your ears sing. It rocks, lifts a hand's breadth, and settles back in its hollow.",
			"Up to your knee, and there it stays, and then it is back on the ground and you are sitting next to it."].pick_random()
	if s < 1.85:
		return ["You strain at it. Nothing. It might as well be part of the mountain.",
			"Your hands slide off the smooth stone. It has been polished by a thousand men failing to lift it."].pick_random()
	return ["The great stone. You lay a hand on it and decide, wisely, not to. Only one man ever put it on the plinth, they say, and he was half giant.",
		"You heave at the biggest stone and it does not notice. Somewhere a crow laughs at you, quite distinctly."].pick_random()


## In rain, sheltered, standing (shelter.gd): you could wait it out here.
func _can_shelter() -> bool:
	var sh := _shelter()
	return sh != null and world.weather == "rain" and float(world.weather_now()["rain"]) > 0.3 and sh.sheltered() 		and not world._wait_dry


func _shelter() -> Node:
	for n in world._life:
		if is_instance_valid(n) and n.has_method("sheltered"):
			return n
	return null


func _pick_line(lines: Array) -> String:
	return lines[randi() % lines.size()]


func _gathering() -> Node:
	if _fire == null or not is_instance_valid(_fire):
		_fire = null
		for n in world.get_children():
			if n.has_method("join"):
				_fire = n
	return _fire


func _folk() -> Node:
	for n in world._life:
		if is_instance_valid(n) and n.has_method("talk_targets"):
			return n
	return null


func _next_part_name() -> String:
	var from: float = world._hurry_to if world._hurry_to >= 0.0 else world.hour
	return PART_NAMES[world.PARTS_H.find(world._next_part(from))]


func _line(kind: String) -> String:
	var lines: Array = LINES[kind]
	var pick: String = lines[randi() % lines.size()]
	if pick == _last_line.get(kind, "") and lines.size() > 1:
		pick = lines[(lines.find(pick) + 1) % lines.size()]
	_last_line[kind] = pick
	return pick


## A lantern is lit when night_lights.gd's light on it is showing.
func _lit(prop: Node3D) -> bool:
	for c in prop.get_children():
		if c is OmniLight3D:
			return c.visible
	return false


## What a signpost's arms say (signposts.gd keeps it on the prop), north first, clockwise.
func _ways(prop: Node3D) -> String:
	var out := []
	for sign in prop.get_meta("signs", []):
		out.append("%s:  %s" % [String(sign[0]).capitalize(), sign[1]])
	if out.is_empty():
		return "The arm is blank: the ways lead off into land not walked yet."
	return "\n".join(out)


func _section_node(prop: Node) -> Node3D:
	var n := prop.get_parent()
	while n != null and not ("section_name" in n):
		n = n.get_parent()
	return n as Node3D


func _section_of(prop: Node) -> String:
	var sec := _section_node(prop)
	return String(sec.section_name) if sec != null else ""


func _ring(prop: Node3D) -> void:
	for i in BELL_STROKES:
		_play(prop, "bell", i * BELL_GAP_S, randf_range(0.97, 1.03), 0.0, 6.0)


## Plays sound `id` at the prop after `delay` seconds, for `length` seconds (0: all of it).
func _play(prop: Node3D, id: String, delay: float, pitch: float, length := 0.0, up := 1.0) -> void:
	var stream := SOUNDS.stream(id)
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.unit_size = 40.0 if id == "bell" else 6.0
	player.position = Vector3.UP * up
	prop.add_child(player)
	var tree := get_tree()
	if delay > 0.0:
		await tree.create_timer(delay).timeout
	if not is_instance_valid(player):
		return
	player.play()
	if length > 0.0:
		await tree.create_timer(length).timeout
	else:
		await player.finished
	if is_instance_valid(player):
		player.queue_free()


## The sections round `at` (its own and the eight about it).
func _sections_near(at: Vector3) -> Array:
	var out := []
	var g := Vector2i(roundi(at.x / 48.0), -roundi(at.z / 48.0))
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var sec: Node3D = world._sections.get(g + Vector2i(dx, dy))
			if sec != null:
				out.append(sec)
	return out


## The props of a section that can be used (found again for a section swapped in after an edit).
func _props_of(sec: Node3D) -> Array:
	var name: String = sec.section_name
	if _props.has(name) and _props[name][0] == sec.get_instance_id():
		return _props[name][1]
	var list := []
	var holder: Node = sec.get_node_or_null("Props")
	if holder != null:
		for prop in holder.get_children():
			if prop is Node3D and prop.scene_file_path != "":
				var id: String = prop.scene_file_path.get_file().get_basename()
				if KINDS.has(id):
					var kind: String = KINDS[id]
					kind = SECTION_KINDS.get(name, {}).get(kind, kind)
					if not kind.begins_with("_"):  # "_" kinds are used only where SECTION_KINDS names them
						list.append([kind, prop])
	_props[name] = [sec.get_instance_id(), list]
	return list
