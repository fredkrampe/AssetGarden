extends RefCounted
## What the villagers say (interactions.gd asks it when you talk to one with Q): who each is, a greeting for the
## hour and the weather, and then one piece of local talk that helps, taken in turn from four topics:
##
## - a story thread (stories.gd): where to begin one not started, or where its next clue is;
## - a happening (events.gd): one not seen yet, where and when, and whether tonight is the night;
## - a find (finds.gd): the nearest section with a find of a set not looked at yet;
## - the wildlife (field_guide.gd): a creature not seen yet, and where and when to look.
##
## Each villager goes round the topics from where they left off, skipping one with nothing left to tell; a piece
## of talk told this walk is not told again while others are left. With nothing left, they talk about the
## weather. The first time you speak to one they say their name, and the prompt uses it after that; who you have
## met is kept in user://talk.json.
##
## Every other time you talk to someone, with no errand on, they ask a favour instead (errands.gd); one you carry
## a message to answers it; one whose errand is on reminds you of it.

const STORIES := preload("res://world/stories.gd")
const SEASONS := preload("res://world/seasons.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const SAVE := "user://talk.json"
const SECONDS := 14.0  # how long the card stays up
const TOPICS := ["story", "event", "find", "wildlife", "season"]

## Model id -> who: name, first name, what the prompt calls them before you have met, the card's head, how they
## say who they are, how they bring up a piece of talk, and their own small talk.
const PEOPLE := {
	"villager_shepherd": {
		"name": "Tom Hesketh", "first": "Tom", "role": "the shepherd", "head": "THE SHEPHERD",
		"meet": "\"Tom Hesketh. I've kept sheep on these hills since before you were born, I shouldn't wonder.\"",
		"lead": ["\"I'll tell you a thing, since you ask.", "\"Here's something for you.",
			"\"You walk about a fair bit. Listen.", "\"Now then."],
		"small": ["\"Sheep know the weather before I do. They're all lying down, so we'll see.\"",
			"\"Forty years on these hills, and I still lose a ewe in the bracken once a week.\"",
			"\"Nothing to tell today. Grass is growing. That's news enough for a shepherd.\""],
	},
	"villager_farmwife": {
		"name": "Martha Pike", "first": "Martha", "role": "the farmwife", "head": "THE FARMWIFE",
		"meet": "\"Martha Pike, from the farm down the lane. And you'll be the walker everyone's talking about.\"",
		"lead": ["\"Now, you didn't hear this from me.", "\"Well, I shouldn't say, but.",
			"\"Have you heard? Everyone's saying.", "\"Come here, I'll tell you something."],
		"small": ["\"Bread to bake, hens to feed, and my husband thinks the house cleans itself.\"",
			"\"I've no news today. Nobody tells me anything any more.\"",
			"\"Mind the lane by our gate, it's all mud. I tell him every year.\""],
	},
	"villager_farmer": {
		"name": "Will Garrow", "first": "Will", "role": "the farmer", "head": "THE FARMER",
		"meet": "\"Will Garrow. My father had the farm, and his father. Now I've got it, and the debts with it.\"",
		"lead": ["\"If it's any use to you.", "\"Here, you might want to know this.",
			"\"Something you might like to hear.", "\"For what it's worth."],
		"small": ["\"Another day, another fence to mend. The cows lean on them out of spite, I swear.\"",
			"\"Can't stop long. That field won't plough itself.\"",
			"\"Not much doing. Waiting on the weather, same as always.\""],
	},
	"villager_traveller": {
		"name": "Wren Mallory", "first": "Wren", "role": "the traveller", "head": "THE TRAVELLER",
		"meet": "\"Wren Mallory. I go where the roads go, and I hear what's said along them.\"",
		"lead": ["\"Something I picked up on the road.", "\"A word from the last inn I stopped at.",
			"\"You're a walker too, so here's one for you.", "\"I hear all sorts on the road."],
		"small": ["\"I've walked from the coast this month. My boots have had enough, even if I haven't.\"",
			"\"No news from the road today. Quiet, for once.\"",
			"\"Every village thinks its own hill is the finest. They're all right, mostly.\""],
	},
}

## How to start a story thread not begun yet (thread id -> the talk). Started ones get the next clue (_story).
const THREAD_TALK := {
	"lost_house": "There was a great house once, at the end of the Lost Avenue, and a lady who lived there. They say the statue at the gate still knows her name.",
	"rudds_gold": "Black Jack Rudd robbed the market road, and they hanged him for it, but his gold was never found. Read the old board at the Toll House, if you're curious.",
	"followed_music": "A boy went missing once, years back. Followed music into the woods, they said. His mother waited for him on the bench by the Fairy Ring.",
	"abbey_bell": "The abbey bell was never found after the abbey fell. The old saint in the Abbey Ruins might tell you where it went, if you look closely.",
}

## A happening not seen yet (event id -> where it is and what it is).
const EVENT_TALK := {
	"bonfire": "They light a great fire on Bonfire Hill after dark, every third night, and half the village goes up to watch.",
	"beacons": "On dry nights they light the beacons on the Watch Tower, Beacon Hill and the Hill Fort, for a couple of hours after dark. You can see them for miles.",
	"bloomery": "The ironworkers at the Bloomery keep their furnaces roaring all day. Sparks everywhere. Worth a look, but not in the rain.",
	"star": "The star that fell at Starfall isn't dead. On a clear night, round midnight, it wakes and glows.",
	"fairy_dance": "Stay out late and go to the Fairy Ring near midnight, when it's dry. You'll see the little lights dancing. Don't join in.",
	"procession": "Past midnight, on the Corpse Road, the old dead walk the coffin way with their lanterns. I've seen it. Never again.",
	"dawn": "Be at the Stone Circle at sunrise on a clear morning. The stones catch the first light like they were made for it.",
	"lambing": "Lambing time up at the sheepfold. Tom's hardly slept, but the lambs are a sight, skipping about the fold.",
	"haymaking": "They're getting the hay in over at the hay meadows, while the weather holds. Hot work.",
	"harvest_supper": "Harvest's in, near enough, and there's a supper laid out before the tithe barn of an evening. Everyone's welcome.",
	"bonfire_night": "It's bonfire night up on Bonfire Hill this week. The great fire, and rockets after dark. You'll see it for miles.",
	"carols": "The carol singers go round the lamp on the green at Clock Cross of a winter's evening. Takes me back, every year.",
	"frost_fair": "When the mill pond freezes hard they hold a frost fair out on the ice. Braziers, booths, skating. Not every winter, mind.",
	"lantern_men": "Don't go out on Lantern Moss after dark. The lantern men walk there, little lights over the bog, and they'll lead you in if you follow.",
	"green_lanterns": "Once a week of a summer evening the bowling club sits out on the green with lanterns and a fire. They don't mind folk watching.",
	"all_souls": "It's All Souls. They light candles on the graves in the lych yard below the church of an evening. It's a lovely sight, and a sad one.",
	"well_dressing": "They've dressed the well at Ladywell. Go down of an evening, when the candles are lit round it. Make a wish while you're there.",
	"midsummer_dawn": "It's midsummer. Get up to the Hoarstone before sunrise and watch the sun come up through the stones. Mind it's a clear morning.",
	"lammas_fair": "The Lammas fair's on at Lammas Field! Sheep, cider, cheeses, the lot. I've spent more than I meant already.",
	"stag_light": "It's midwinter. On a clear night the stone stag up on the mountain shines, round about midnight. Climb the Stag Stair if your legs will take it.",
	"highwayman": "There's a light rides the old coach road through Rogue's Hollow, some nights, small hours. They hanged him there, you know. I don't go that way after dark.",
	"beating_bounds": "It's Rogationtide. The parson's taking us round the bounds at the Mark Oak in the morning. The boys get bumped on the stones so they'll remember where they are.",
	"cheese_rolling": "Whitsun! They're rolling the cheeses down Cheese Hill today, south of Nether Cross. Go and watch the lads go head over heels after them.",
	"candlemas": "It's Candlemas. They light candles in the old spital chapel out by the mill brook of an evening, for the poor souls that were kept there.",
	"maypole_dance": "It's May Day! They're dancing the maypole on the green below the windmill. Go and see the ribbons plait themselves round it.",
	"lavender_harvest": "They're cutting the lavender below the topiary cottage. The whole lane smells of it, and the still house is going day and night.",
	"yew_lights": "It's Midsummer Eve. Don't go up to the Seven Yews tonight, late. Or do, and tell me what you see. I never have the nerve.",
	"hop_picking": "The hops are in at Oast Farm. Half the parish is up there picking; the pay's poor but the cider's free.",
	"kiln_firing": "They're firing the kiln at the brickfield tonight. You'll see it glow from the coach road, and the smoke off the neck.",
	"flitting": "It's Beltane, and they're taking the cattle up to the shieling above the loch. They'll not be down again till the harvest.",
	"peat_cutting": "They're cutting the peats on the moss under the mountain. Back-breaking work, but it's a warm winter that's cut in spring.",
	"stone_lifting": "It's the gathering! The lads are up at the lifting stones on the pass, trying the big one. Nobody's lifted it in my lifetime.",
	"drovers_tryst": "The drovers are in at the Kingshouse with their beasts. Rough company, but they've news from every market in the country.",
	"samhain_fire": "It's Samhain. They've lit the fire at the old broch above the loch. Keep to the paths tonight; they say the door's open both ways.",
	"still_running": "If you see smoke in the fold above the loch tonight, you never saw it. Understood? Good.",
	"travellers_fire": "The travellers are on the common again. There'll be fiddling round their fire tonight, and a horse or two changing hands.",
	"shearing": "They're shearing at the fold west of the oast. The shearers come round every year, and they don't half eat.",
	"baking_day": "It's baking day! The oven's been fired at the bakehouse since dawn. Take your loaf up before the heat goes.",
	"gleaning": "The carts are in, so the gleaning's open in the cornfield by the cooper's. Every ear you pick up is bread at Christmas.",
	"glow_worms": "Go down the sunken lane under the ducking pond tonight. The glow-worms are out, all along the banks.",
	"mummers": "The mummers are out! St George, the Turkish Knight and the Doctor with his bottle, on the green by the alehouse tonight.",
	"maze_running": "It's Easter, and they're running the turf maze above the Lode. My little brother fell over on the third ring.",
	"dyeing_day": "They've fired the vats at the dyers' yard. If you see a man with blue arms to the elbow, he's not ill, he's a dyer.",
	"hurdle_making": "The hurdle makers are in the copse above the tannery. They'll make you a hurdle in an hour, and it'll last ten years.",
	"eel_lanterns": "The eels are running on the Lode. You'll see the eel men's lanterns by the weir tonight, if there's no moon.",
	"washing_day": "It's washing day. Every woman in the hamlet is down at the stones on the Lode, and woe betide you if you muddy the water.",
	"wassail": "It's Twelfth Night! They're wassailing the apple trees in the cider orchard, toast in the branches and a shotgun for the bad spirits.",
	"charcoal_burning": "The colliers have a clamp burning in Charcoal Wood. They'll not sleep a wink till it's done.",
	"cairn_dawn": "It's midwinter. If the morning's clear, be up at the Long Cairn on the fells for sunrise. They say the sun goes right in, down the passage, to whoever's lying there.",
	"moss_lights": "There's lights out on Cotton Moss these nights, up past Eagle Crag. Bog lights, my father called them. Don't follow them; the moss has no bottom.",
	"white_hind": "My grandad saw the white hind once, up on the Hind Fell, shining like the moon among the stones. Nobody hunts up there. Nobody would dare.",
	"moonbow": "Have you seen the moonbow at High Force? A clear night and a big moon, and there's a bow in the spray like a rainbow gone pale. Under the mountain, past Deer Fell.",
	"grey_lady": "Nobody goes near the old peel after dark. There's a light goes round the top of it, slow, like someone walking the walls with a candle. The grey lady, they call her.",
	"frost_dawn": "Go down to the Frost Hollow on a clear winter morning. Every thorn white as a ghost, and when the sun comes over, the whole hollow goes gold.",
	"knockers": "The old mine past Raven Rigg's been dead a hundred years. But go up of a night and there's little lights round the shaft. The knockers, my gran said. Still working.",
	"drowned_bell": "There was a village where the mere is now, church and all. The tower's still standing out in the water. Some still nights there's a light in the belfry, swinging, like someone's ringing a bell you can't hear.",
	"hermit_fire": "A holy man lived out in Wildcat Wood once, all alone in a stone cell. That was hundreds of years back. But some evenings you'll see his fire through the trees.",
	"kings_watch": "There's a stone king lying on his back past Wildcat Wood, big as a barn. Some clear nights a light comes up on his brow, slow, like he's thinking. Keeping watch, they say, till he gets up again.",
	"angel_lights": "There was a great house up past the wood once. All gone but the garden walls, and the angels. Some nights little lights go about among them, like someone's looking for something they lost.",
	"temple_dawn": "Up on Temple Hill, at midsummer, the sun comes up right down between the columns. Whoever built it knew what they were about.",
	"delvers_dig": "There's folk camped up past the yew hollow, digging for the old realm. Go up on a dry day and you'll see them in their trench, scraping away with little trowels.",
	"delvers_fire": "Those delvers up on the plateau sit round their fire of an evening, telling each other what they've found. Go up and sit with them, they won't mind.",
	"night_watch": "Up on the ridge past the gate there's stone guardians stood in a line. Shepherds say some nights there's lights going along them, slow, like the watch changing.",
	"drowned_hand": "There's a mere up in the fells with a stone hand coming out of it, big as a tree. On a clear night, they say, a light comes into its palm, like it's holding a star.",
	"kings_vigil": "The old kings are buried high up, past the aqueduct, in stone boxes in rows. Every third night or so a light walks between them, slow, like someone keeping watch.",
	"star_motes": "Up on the Star Court, on a clear night, little lights come up off the ground and drift round the stones. The old folk said the realm read the stars there.",
	"mourners_candles": "There's stone figures kneeling round a dolmen up on the fell past the beacon. Some evenings there's candles burning at their knees. Nobody owns to lighting them.",
	"colossus_dawn": "There's a giant's legs stood on the fell above the gill, nothing above the knee. At midsummer the sun comes up right between them, they say.",
	"lions_eyes": "Two stone lions sit by a tarn right up under the edge of the world. On a clear night, now and then, their eyes light up. I wouldn't go up there alone.",
	"watchmans_round": "Down in God's Acre, below the old mansion, they still keep a watchman, against the body-snatchers. Every other night you'll see his lantern going round the graves.",
	"masons_work": "The masons in the yard on the old drive cut every headstone in God's Acre. Go by on a dry day and you'll hear the chisels before you see them.",
	"temple_lanterns": "At midsummer the young folk carry lanterns round the mansion's old mere, past the little temple, and out on the landing. Pretty, if it's dry.",
	"gibbet_light": "There's a gibbet still stood on the heath past the owlet wood. Empty, mind, these hundred years. But some nights, late, there's lights round it. I go the long way.",
	"sawyers_work": "There's a pair of sawyers down in the dell below the masons' yard. One stands up on the log, one down under it, and the saw goes all day. You'll hear it a mile off.",
	"shepherds_watch": "When the lambs come the shepherds sit up all night in the bield on the high pasture, past the gibbet. You can see their fire from the valley.",
	"glassmaking": "The glassmakers have a furnace in the wood west of the kingfisher pool. Every other day they fire it, and it roars like a beast. They burn half the wood to make a window.",
	"cherry_fair": "At midsummer there's a cherry fair in the old garth by the kingfisher pool. Cherries by the basket, and dancing under the trees.",
	"hedge_laying": "Come the back end the hedger lays the hedges in the little closes south of the glassworks. Cuts each stem half through and bends it over. It grows back thick as a wall.",
	"bath_lights": "There's old Roman baths in the meadows south of the kingfisher pool, all tumbled down. Some nights, late, there's lights going over the floor of it. Bathers, my gran said.",
	"mithras_candles": "South of the kingfisher pool there's a heathen temple in a ring of yews. Christmas time, somebody lights candles in it. Nobody owns to it.",
	"bell_casting": "The bellfounders are casting a bell for the church in the field east of the old temple. They do it at night, every few days. The furnace glows like the mouth of hell.",
	"legion_march": "The old road over the rise in the south-east, the Romans made that. Some nights, past midnight, they say the legion marches it still. Lanterns, all in a line.",
	"bark_peeling": "When the sap's up in spring the bark peelers come to the oakwood south of Hazel Gill. They strip the felled oaks for the tannery. The bark comes off in a sheet, like a coat.",
	"bodgers_turning": "There's bodgers in the wood up past the bark peelers, turning chair legs on their pole lathes. Treadle, treadle, all day long, and the shavings fly.",
	"cave_lamps": "Up under the crag past the bodgers there's a cave where they've dug up bones. Bear, they say, and worse. Some nights the diggers work on late, and there's lamplight in the cave mouth.",
	"fort_watch": "Where the old road ends there's the Roman fort, all fallen in. Some nights there's a fire inside the walls. Shepherds, maybe. Maybe not.",
	"arena_ghosts": "Past the old fort there's a round place where the Romans had their games. Lions, and men fighting. Near midnight, some nights, there's lights going round and round the sand.",
	"michaelmas_drove": "At Michaelmas the drovers bring the cattle down the old Roman road and through the ford, bound for the southern fairs. You hear them a mile off.",
	"coracle_lanterns": "In autumn the fishers on the mere by the ford go out at night in their little round boats with a lantern each. Like stars come down on the water.",
	"clootie_may": "In May folk go up to the rag well south of the fort of a morning and tie a rag on the thorn. As the rag rots, your trouble goes. Don't ever take one off.",
	"flax_pulling": "In high summer they pull the flax in the garth out in the far corner, root and all, and stand it in stooks. Then it's laid on the grass to rot, and then it's linen.",
	"post_rider": "There's a rider goes down the old road past the Roman inn in the dead of night, lantern swinging, riding like the devil. Nobody's ever seen him come back.",
	"parentalia": "South of the old inn the Romans buried their dead along the road. In the last of the winter folk still light candles there of an evening. For the old ones, they say.",
	"cranberry_picking": "In autumn the women go out on the moss west of the mere for cranberries. Wet feet, red hands, and a tub of berries for the market by noon.",
	"besom_making": "The broom squires on the heath south of the mere make besoms all winter. Birch for the head, hazel for the handle, a strip of bramble to bind it.",
	"saffron_picking": "There's a walled close below the rag well where they grow the saffron crocus. You pick it at dawn before the sun opens them, and it takes a field of flowers to fill a thimble.",
	"mosaic_dig": "A ploughman turned up a Roman floor in the field east of the saffron close. A dolphin, all little stones! Now there's gentlemen digging there every summer with brushes.",
	"hawking": "The falconer out on the down keeps hawks in his mews. Some mornings he flies them, and they come back to his fist like a dog to a whistle.",
	"linen_laying": "In spring the linen's laid out on the green past the flax garth, and watered, and turned, and the sun bleaches it white as a swan.",
	"compline": "Go down to the priory of a night, after dark. The monks walk round the cloister with their lanterns, singing low, and then they go to bed till the bell wakes them again at two.",
	"chantry_lights": "There's a chantry in the wood west of the priory, where a monk was paid to say masses for a dead lord. He's long gone, but there's lights among the graves there still of a night.",
	"alms_dole": "Every morning the almoner at the priory gate hands out the bread that's left over. Pilgrims, beggars, anyone. They're waiting on the benches before it's light.",
	"malting": "The maltings past the tannery fire the kiln every other day. You can smell it from here, like toast. Barley goes in, malt comes out, and then it's ale.",
	"grange_harvest": "When the corn's ripe up at the grange the lay brothers are out with their sickles, and the stooks go up in rows. The priory's farm feeds the whole house.",
	"herb_gathering": "The infirmarer's out in his herb garth at dawn in summer, picking. Feverfew, rue, sage, lavender. He'll physic you for anything, if you can stand the taste.",
	"milling": "The priory has its own mill on the brook below the gatehouse, and everyone round about has to grind there. The miller takes his toll. Miller's thumb, they say.",
	"wildfowler_fire": "There's a wildfowler lives out on the marsh by the priory mill, in a hut on the rise. Of an evening you see his fire, and you hear the cranes calling on the mere.",
	"corpus_play": "Come Corpus Christi the guild drags the pageant wagon out onto the green and plays the whole world from the Creation to Doomsday. The devil's always the baker. He enjoys it.",
	"camp_ball": "At Shrovetide the two villages play camp-ball on the close: no sides to speak of, no rules to speak of, and a goal stone at either end. Somebody always breaks something.",
	"anchoress_candle": "There's an anchoress walled up in the cell against the little chapel south of the chantry wood. Walled in for life. Of an evening the pilgrims light candles under her squint and tell her their troubles, and she prays for them all night.",
	"clogging": "The cloggers are in the alder carr where the pike brook rises. They cut the soles green and stack them in rings to dry, like little towers. Alder doesn't split, see.",
	"strip_sowing": "In spring the priory's tenants are out sowing their strips in the open field, broadcast from the hip, a strip each and the balks between. The crows follow them up and down.",
	"pike_lamping": "Some nights the priory's fishermen go round the Pike Pool with lamps. They're after the old pike. Forty year he's been in there, they say, and he's had a duckling or two.",
	"reed_fire": "The reedcutters work the fen below the crane marsh all winter, cutting and stooking. Of an evening they've a fire by their hut on the bank; it's cold work, standing in water.",
	"millstone_dressing": "Up in the old delph south of the heath the masons cut millstones out of the gritstone and dress the grooves in them. Every mill from here to the sea grinds on our stone.",
	"stocks_day": "Somebody's in the stocks at the cross above the ferry pool most weeks. Short weight, or a fight at the alehouse, or swearing at the reeve. You sit there all day and the whole parish comes by to tell you about yourself.",
	"woad_milling": "In summer they crush the woad in the horse mill south of the washing place. The leaves go in green and come out a black paste, and the paste is rolled into balls and dried. Smells like old cabbage. The blue comes later, in the vats.",
	"rick_building": "Come the end of harvest they build the ricks at the farm by Pageant Green. There's an art to it: build it wrong and it leans, or it heats up inside and takes fire. Old Tom builds them. Nobody else is allowed to.",
	"barghest": "Don't go through the holly wood south of the stocks after dark. There's a black dog walks that path, big as a calf, eyes like lamps. The barghest. Meet it and you'll hear of a death before the month's out.",
	"flax_lifting": "They sink the flax in the pond in the hollow and leave it to rot, then lift it and stand it in stooks to dry. The smell! It kills the fish, they say. Then it's scutched and spun and comes out linen.",
	"pannage": "In the autumn the swineherd takes the pigs out into the oakwood for the acorns. Pannage, it's called; you pay the lord a penny a pig. He knocks the acorns down with a long pole, and they come running.",
	"mistletoe_cutting": "Before Christmas they cut the mistletoe in the old orchard south of the oakwood, up ladders with hooks. It goes to every village round in bundles. Hang it in the house and the house is lucky all year.",
	"green_man_garland": "At Whitsun we go up to the grove on the knoll and garland the green man, and dance round him. He's an old stone head, older than the church, leaves coming out of his mouth. The priest pretends not to know.",
	"hob_light": "There's a hob lives in the cave in the rocks south of the holly wood. Leave him a bowl of cream on the step and he'll thresh your corn in the night; you see his light in there, small hours. Never give him clothes, mind, or he's gone for good.",
	"may_garlands": "On May morning the children at Cottars' End go round with their garlands, hoops of cowslips and bluebells on a stick, and sing at the well for a penny. Give them one or the luck goes out of the year.",
	"honey_taking": "The bee master takes the honey at summer's end, from the skeps in the old wall below the orchard, the bee boles. He tells the bees all the news first, births and deaths, or they'd up and leave.",
	"stave_cutting": "The bowyer cuts his staves in the yew wood in winter, when the sap's down, and leaves them years to season. Heart and sap in the one stave, that's the secret. He says. He won't tell you the rest.",
	"nix_lights": "Keep the children off the bank of the Nix Mere. There's a nix in it, all green hair, and she wants company. On still nights you see lights going over the water. Don't you follow them.",
	"fiddlers_dance": "Summer evenings the fiddler plays on the green by the alehouse and the whole village dances. Old Tom's been fiddling there fifty years. They say he learned it off a man under the hill.",
	"bog_oak_digging": "They're digging black oaks out of the moss south of the Pike Pool. Trees from before the Flood, hard as iron and black as your hat. The joiners pay well for it, if it doesn't split drying.",
	"dyke_lamp": "In the winter the dyke-reeve walks the dyke every evening with his lamp, past the windpump, watching the water. If the bank goes, the whole fen goes under, and us with it.",
	"lynchet_reaping": "They're reaping the lynchets, the steps on the hill south of Hob's Hole. Ploughed that way since the old people, every strip a family's, and you reap it bent double on the slope.",
	"butter_market": "It's market day at the Butter Cross once a week, of a morning. The farm wives sit on the steps with their butter and eggs; mind you get there early, the cheeses go first.",
	"fairy_rade": "Cross the little bridge in the dell by the fairy brook without a good evening and they'll follow you home. Summer nights you can see them riding over it, little lights, round midnight.",
	"withy_cutting": "The basket maker's cutting withies in the Willow Holt, down along the fairy brook. Every winter he cuts the pollards back to the knuckle, and every summer they're higher than your head again.",
	"lady_day_candles": "At Lady Day they light candles at the Fen Chapel, out in the fen past the windpump. You see them from the dyke of an evening, all those little lights on the hummock.",
	"ore_winding": "There's still one bell pit worked on the rise east of the windpump. Two men on the windlass winding up the ironstone, and a third down the hole with a candle, poor soul.",
	"nymph_light": "The Romans had a shrine at the spring south of Tomb Street, to the water nymphs. Some clear nights a light comes up out of the water there. I'd not go and look, myself.",
	"wake_fair": "The parish wake's on the green east of Tomb Street, a whole week of it in high summer. The ox turns on the spit from first light, and there's a pig's tail greased on top of the pole for whoever climbs it.",
	"pest_lamp": "Nobody's lived in the pest house on the down since the plague, and yet there's a lamp in the window some nights. Don't go up there. They left food at the plague stone and took the coins out of the vinegar, and still they died.",
	"teasel_cutting": "They're cutting teasels in the field south of the fairy dell, for the fullers. Spiky things; the fullers set them in frames and drag them over the wet cloth to raise the nap. No machine does it as well.",
	"plough_monday": "It's Plough Monday. The plough boys dress up and drag the plough round the parish from the ox stalls, and if you don't give them a penny they plough up your doorstep.",
	"lighter_lanterns": "Of an evening the fen lighters come down the lode dyke to the staithe with their lanterns lit, a string of them, bringing peat and corn. You can see them from a long way off, across the fen.",
	"maidens_dance": "The Nine Maidens were girls who danced on the Sabbath, and the piper with them, and they were all turned to stone. Some clear nights the lights go round the ring as though they're dancing still.",
	"walnut_beating": "It's Michaelmas, and they're beating the walnuts on the Walnut Walk. A woman, a dog and a walnut tree, the more you beat them the better they be, they say. Well, the tree, anyway.",
	"danes_gold": "The dene holes on the chalk knoll go down a long way, into rooms in the chalk. The Danes hid in them, and hid their gold too. Some nights there's a glow down the big one. Men have gone down after it and not come up.",
	"watchman_round": "The watchman goes round the blind house every night with his lantern, east of Wake Green. Anyone drunk on the green spends the night in there, and the watchman sees he doesn't get out.",
	"fen_lantern": "The lantern on the fen church tower's lit every night from dusk till dawn. A lady lost in the fen fog left money for it, they say, when the light from the tower brought her home. You can see it from the staithe.",
	"guthlac_pilgrims": "On Saint Guthlac's day the pilgrims go down the fen causeway with their lanterns, to where he lived in his hut among the devils of the fen. He fought them off with a psalter and a whip, they say.",
	"crow_scaring": "The crow boys are out in the field by the fen at first light, a penny a day to run about with their clappers and keep the rooks off the seed. The scarecrows don't fool the rooks for long.",
	"popinjay_shoot": "Whit Monday the bowmen shoot at the popinjay, the painted bird on top of the mast past the Crow Field. Whoever knocks it off is captain of the popinjay for a year, and drinks free at the guild's ale.",
	"coin_glint": "There's a log in the glade below the Walnut Walk with coins hammered in all over it, for wishes. Take one out and you take the wish that went with it, so don't. Some nights it shines, they say.",
	"truffle_hunt": "The truffle men are in the wood below the dene holes with their pigs. The pig finds them by the smell and the man has to get it off them before it eats them. They fetch a fortune in the town.",
	"knappers_work": "The knappers east of the dene holes make gun flints, hundreds a day, tap tap tap. Fine work, and dusty; it gets into their chests and they cough black in the end.",
	"mop_fair": "Michaelmas there's the mop fair below the guildhall: the shepherds stand with a tuft of wool in their hats, the carters with whipcord, the maids with a mop. A farmer hires you for the year with a shilling.",
	"quintain_tilt": "Shrovetide the lads tilt at the quintain on the green past the popinjay ground. Hit the shield and the arm swings round, and if you're slow the sandbag knocks you flat. The girls come to laugh at them.",
	"night_anglers": "Summer nights the anglers go round the Sallow Mere with their lanterns after the big tench. The eels come up in the dark too. They say the mere has no bottom in the middle.",
	"salt_boiling": "The salt boilers at the springs keep their fires going all day under the pans, boiling the brine down till there's only the white salt left. The brook off the spring runs salt all the way to the mere.",
	"holloway_carrier": "The carrier comes down the holloway at dusk with his lantern swinging, every other night. It's so deep in there the light goes out of the sky an hour before it does up top.",
	"george_fire": "Saint George's eve they light a fire on Dragon Hill, by the white scar where he killed the dragon. Nothing will grow where its blood ran, and nothing ever has. You can see the fire from the kennels.",
	"wise_lamp": "The wise woman east of the guildhall keeps candles lit in her porch every evening, so folk know they can knock. She set my boy's arm when it was broke, and charmed the warts off my hands.",
	"boxing_day_meet": "Boxing Day the hunt meets at the kennels past the wise woman's. The hounds go mad with it, and half the parish comes out to see them off. The fox mostly gets away, they say.",
	"elf_music": "On midsummer night you can hear music inside the Elf Hill, and see their lights on top. Don't go into the ring of thorns round it. A man who did came out a hundred years later and nobody knew him.",
	"lighter_lamps": "Evenings the lighters tie up at the Hythe with their lamps lit, in from the turf fens. The lightermen sleep aboard and play cards by lamplight. You can hear them laughing right across the water.",
	"sedge_mowing": "Early summer the cutters are out mowing the sedge below the teasel field. It cuts your hands to ribbons if you grab it wrong, but it thatches a roof that lasts longer than the man who made it.",
	"goose_drive": "Before Michaelmas the goose-herds on Goose Green round up the geese to walk them to market. They tar the birds' feet so they last the road. The geese have other ideas about it, mostly.",
	"eel_fair": "Etheldreda's fair at the Eel Market, that's when the fen pays its dues in eels. Thousands of them, in tubs, in baskets, still wriggling. The abbey used to take its rent in eels, they say.",
	"sluice_round": "The sluice keeper walks the dyke with his lantern every other night, watching the water. If the sea comes over the bank the whole fen drowns, so he doesn't sleep much in the spring tides.",
	"stilt_race": "At the summer feast they race on stilts at the drove. Fen folk walk on them over the floods all winter, so they're quicker on stilts than you or I are on foot. Someone always goes in the dyke.",
	"wildfowlers": "Winter mornings the wildfowlers go out on the Washland before it's light, after the duck coming in off the sea. You see their lanterns go out and then go dark when they settle in the reeds to wait.",
	"samphire": "Late summer the women go out on the marsh past the sea bank for the samphire. Pickled, it keeps all winter. Mind the creeks, though: the tide comes in quicker than you can run.",
	"dune_games": "In summer the fisher children are out on the dunes all day, rolling down them and digging in the sand. The warrener shouts at them for frightening his rabbits, and they shout back.",
	"cocklers": "When the tide's out of a morning the cocklers go down on the sands with their rakes and riddles. You keep to the poles out there; the sand in the hollows will take a cart and a horse.",
	"herring_smoke": "The herring are in, and the smokehouse at the net lofts is going day and night. Oak chips, slow. You'll smell it from the sea bank. My clothes have smelt of it since I was a boy.",
	"saltern_pans": "They're boiling at the saltern, down below the eel market. They let the sea in at high tide, let it lie, and boil what's left in the pans over a turf fire till it's all salt. The eel men buy it by the basket.",
	"oyster_dredgers": "The dredgers at the oyster creek are out before light, while there's an R in the month. You'll see their lanterns going down to the jetty. They lay the young oysters on the beds and dredge the grown ones.",
	"corpse_lights": "Don't walk the wreck strand on a winter night. The ship came ashore in a gale with all her crew, and they're buried in the sand by her. Some nights there are lights going over her ribs, looking for the way home.",
	"holm_lamp": "There's a lamp lit in the chapel on the holm every night, dusk to dawn, and has been since before the sea bank was built. The boats steer by it round the end of the sands. The pilgrims leave oil for it.",
	"sheep_wash": "They're washing the marsh sheep down at the looker's hut, through the dyke a few at a time before the shearing. The sheep hate it and so do the lookers. Wet to the waist all day.",
	"bourne_lights": "The bourne at Winterbourne runs dry all summer and comes back in the dead of winter. At Candlemas, when it's running full, they set candles along it all through the hamlet to welcome it home. A good bourne, a good year.",
	"smugglers_run": "If you're in the sunken lane late at night and you see lanterns coming up from the cove, turn your face to the wall. Watch the wall, my dear, while the gentlemen go by. Them as watches see nothing, and keep their teeth.",
	"orchard_wassail": "Twelfth Night they wassail the perry orchard. Round the old tree with lanterns, toast in the branches for the robins, perry poured on the roots and a lot of shouting to wake the trees up. Hats full, caps full, three-bushel bags full.",
	"belt_wrestling": "Midsummer they wrestle for the belt on the green below the lane. Three falls, no kicking above the knee. The alehouse keeps the belt behind the bar the rest of the year, with the names of every man that's won it.",
	"corn_carting": "The post mill's going hard now the harvest's in. Every farm on the downs brings its corn up the rise. The miller turns the whole mill round on its post to face the wind; I've seen him do it on his own with the tail pole.",
	"ebb_milling": "The tide miller keeps sea hours, not sun hours. When the ebb starts he goes down with his lantern and lets the water out under the wheel, and grinds till the pond's empty, middle of the night or not.",
	"cave_lamp": "There's a cave under the ness at Kettle Cove that floods at high water. Some nights there's a light in it after midnight. The excise men say it's smugglers; the fishers say it's the drowned ones, and they don't go and look.",
	"huers_cry": "In late summer the huer is up on Gull Ness all day, watching the water. When the sea goes dark and red with pilchards he shouts Hevva! through his trumpet and waves his bushes to steer the boats round the shoal.",
	"tolmen_passing": "Up at the Tolmen in May the mothers pass their babies through the holed stone at sunrise, nine times against the sun, to cure the rickets and the croup. My mother put me through. I've never had a day's croup since, so there.",
	"furze_swaling": "End of winter they swale the furze on the down: burn off the old stuff in patches so the young shoots come up green for the beasts. You'll smell it for miles. Mind your washing.",
	"sheep_shearing": "The shearing gang comes over the downs in early summer and does the Skylark Down flock at the fold by the hut. A good man takes a fleece off in the time it takes to sing a verse. The shepherd gives them a can of beer for every score.",
	"barrow_lights": "On winter nights there's lights go over the barrows up on the crown of the down. Old kings, they say, buried with their gold, walking round to count it. Men have dug for it. None of them dug twice.",
	"coastguard_patrol": "There's always a coastguard out on the cliff path at night, lantern and all, from the row down to the light and back. Wreckers, smugglers, a ship in trouble; he's looking for all three. They don't drink in our alehouse, the coastguards.",
	"fossil_hunting": "The clay slips down onto the beach every winter and the curiosity hunters are down there splitting stones. Snakestones, coiled up like a sleeping adder; thunderbolts like a bullet. The gentry pay a shilling for a good one.",
	"lighthouse_lamp": "The keeper lights the lamp at the light on the point at sunset and sits up with it all night, winding the clockwork that turns it. Twenty years and he's never once let it go out. He says he can't sleep in the dark any more.",
	"samphire_gathering": "Midsummer the samphire men go up the cliffs below Gull Ness on ropes and ladders for the rock samphire. Pickled, it is, and sent up to London in barrels. Half way up the cliff, hanging by a rope; a dreadful trade.",
	"kite_flying": "When the spring winds get up the children are all out on the Kite Field with their kites, paper and lath and a tail of rag bows. Half of them end up in the thorn hedge.",
	"well_lamp": "Somebody lights candles at the wishing well of an evening, now and then. A girl wanting a sweetheart, or a mother with a sick child. You don't ask, and you don't blow them out.",
	"swallet_lights": "The stream goes into the hole at the Swallet and comes out again, they say, at a spring three miles off. A duck went in once and came out the other end with its feathers all gone. And some nights there's lights over the hole.",
	"wethers_drinking": "The grey wethers are sheep turned to stone, and on Christmas Eve at midnight they go down to the swallet to drink. Don't be on the slope then. Anything in their way gets crushed, and they're back in their places by the time the clock's done striking.",
	"sand_digging": "They're digging in the sand pit again. Builders' sand, and sand for the floors, scattered fresh on the flags and swept out on Saturday. The children slide down the faces when the diggers aren't looking.",
	"orchid_hunting": "The parson's on the orchid bank every fine day this time of year, with his little book. Bee orchids, fly orchids, the lady's tresses. He presses them, poor things. Says he's found one that looks like a monkey.",
	"pool_skating": "Nothing runs in or out of the blind pool, so it's the first to freeze and the last to thaw. When it bears, the whole village is out skating on it, bones strapped to their boots, and a brazier for the chestnuts.",
	"horse_scouring": "Every summer's end the whole village goes up and scours the white horse, pulling the weeds out of the chalk and raking it clean. Let it go a few years and the turf takes it back, and then where would we be? There's beer afterwards, and cheese rolling.",
	"down_evensong": "Once a week the parson walks up to the little chapel on the down and says evensong for the shepherds. Half a dozen come, and their dogs, and the dogs behave better than the shepherds.",
	"telegraph_signalling": "The signalmen on Telegraph Hill can send a word from the coast to London in a quarter of an hour, hill to hill, if it's clear. They sit up there all day with a spyglass. In a fog they sit up there all day with nothing.",
	"barn_threshing": "They're threshing at the Coombe Farm. You hear the flails from the top of the down, thump and thump all day, and the chaff blows out of the barn doors like snow.",
	"wheatear_catching": "The shepherd boys cut hundreds of little traps in the turf up on the Wheatear Down, like the letter T. A wheatear runs into the dark when a cloud goes over the sun, and in it falls. They sell them for a penny a dozen to the coach for the London inns. Fat as butter, they say.",
	"lambing_lantern": "The shepherd's living out at the lambing fold now, in his hut on wheels, and up every hour of the night with his lantern. He'll not see his own bed till the last ewe's lambed.",
	"hangman_ghost": "A man stole a sheep and tied its legs round his neck to carry it, and sat down to rest against that stone. The sheep kicked and slipped off behind it, and the rope strangled him. They found them both in the morning. Some nights he's there still.",
	"ridgeway_drove": "The drovers come along the Ridgeway every autumn with the cattle from the west, keeping to the top where there's no tolls to pay. They've done it since before there were roads, and before there were tolls.",
	"bostal_carter": "Of an evening you'll see the carter's lantern going up the bostal, back and forth across the face of the hill like a needle. He gets down and walks the horses up the steep bends; you don't ride up the bostal.",
	"kelp_burning": "They're burning kelp at the west end of the beach. They gather the weed after the storms, dry it and burn it in the stone pits for days, and the lump that's left goes to the glassworks. You can smell it from the lighthouse.",
	"rock_pooling": "The children are all down at the rock pools below the fossil beach, turning stones for crabs. Mind the weed on the ledges, it's like soap. And mind the tide; it comes in round the back of them.",
	"lifeboat_practice": "The lifeboat crew are out at the slip below the lighthouse, practising. Every man of them a fisherman, and when the maroon goes they drop whatever they're doing and run, nets or supper or bed.",
	"boats_coming_in": "Of an evening the boats come in at the capstan beach and they haul them up the shingle with the capstans, walking round and round with the bars. Get your fish off the beach then, before the dealers take it all.",
	"shrimping": "The shrimpers go out between the groynes first thing, pushing their nets through the shallows up to their knees. Boiled on the beach, with bread and butter: there's nothing better.",
	"point_fire": "When a boat's late they light a fire by the cairn on the point, so the men can find the gap between the skerries. The lighthouse shows them the coast, but only the fire shows them home.",
	"sea_bathing": "In high summer the town comes out to bathe at the sands below the dunes. They change in the machines and the dipper ducks the timid ones under. Good for the blood, they say.",
	"pier_lamps": "The anglers go out on the pier of an evening with their lamps, for bass and whiting. They sit out there half the night. You'll see the lamps from the dunes.",
	"ship_crew": "The Ship Stones on the spur above the sea are a ship, a king's ship, set out in stones round his grave. Some clear nights his crew are seen aboard her, lights moving about the stones. Waiting for a wind, my father said.",
	"hob_forge_glow": "Leave a horse tied by the stones at the end of the long barrow, with a silver penny on the capstone, and in the morning the penny's gone and the horse is shod. The hob does it. Some nights you see his fire under the stones. Don't watch him at it.",
	"wreckers_lantern": "The wreckers used to walk a lantern along the cliff by the old church on wild nights, so a ship would take it for a light in harbour and run in on the rocks. They're long hanged. The lantern still goes along there some nights.",
	"arch_sunrise": "Get down to the Sea Arch at sunrise near midsummer, if it's clear, and the sun comes up right through the hole in the chalk. The fishermen take it for luck, the whole summer's catch.",
	"band_plays": "There's a band on the bandstand along the Promenade some summer evenings. Brass, mostly, and a drum. The whole beach comes up to listen, and the bathing women stand about in their good hats.",
	"mermaid_song": "On clear nights there's a mermaid sits on the big rock off the sea's east end, where the seals lie, combing her hair and singing. A lad swam out to her once. They found his clothes on the shingle.",
	"gun_drill": "The gunners at the Martello tower drill every few days, hauling at the ropes and running the shot about, though the gun's not been fired since the old king's day. In case the French come, they say. They've been coming a long while.",
	"camp_fires": "The militia are camped behind the Martello tower all summer, and you can see their cook fires from the down of an evening. Stew and more stew. Half of them are ploughboys and the other half are worse.",
	"militia_drill": "The militia drill on the turf south of their tents of a morning, marching and wheeling about, and the sergeant roaring at them. You'd laugh, but don't let him see you.",
	"drowned_crew": "There's a dead whale on the shingle at the sea's west end, nothing left of it but the bones. They say the drowned come up out of the sea some nights and go in under its ribs, out of the cold. You see their lights. Leave them be.",
	"hurrying_lights": "The thorns on the slope over the whale are all blown one way, like folk running uphill from the sea. Some nights there's lights running up through them the same way. My grandmother said, don't look back the way they're running from.",
	"punchbowl_light": "The pool down in the Punchbowl has no bottom. A carter sounded it with all his rope tied together and never touched. Some nights a light comes up out of it, and goes down again. Like somebody looking up to see who's there.",
	"foxfire": "The old logs in the Foxfire Wood shine at night, a cold green light like a glow-worm's. Foxfire, it is, the rot in the wood. Don't take a piece home: it's the wood's, and the wood comes looking for it.",
	"stone_frost": "The stone stumps up on the shelf were a forest once, before Noah. On midwinter night, if it's clear, the big one in the middle lights up blue, and you hear the old trees creak in a wind that isn't blowing.",
	"carr_wisps": "Keep to the boards through the Pale Carr after dark. There's lights out among the white birches, and they'll seem to be a lantern going home just ahead of you. They're not. A drover followed one, and his dog came home alone.",
	"white_lady": "There's a lady walks on Mist Mere at dusk in the back end of the year, all in white, out over the water among the dead oaks and back. A girl drowned herself there for a soldier. Don't speak to her. She'll think you're him.",
	"willow_follower": "Walk through the willows under the scarp at night and you'll hear them coming after you, the old pollards, creaking. Stop, and they stop. Look round, and there's only a little light back along the path. Keep walking.",
	"hush_let_go": "The miners up at the Hush dam the beck for days, then knock out the sluice and let it all go at once. It tears the hillside open down to the ore. Don't be in the gully when they do it; they don't always shout first.",
	"gold_panning": "There's gold in the beck below the Hush, they say: the miners' floods wash it down out of the mountain. The prospectors up there pan all summer. One of them found a nugget the size of a pea, and they've been there ever since.",
	"prospectors_fire": "Of an evening you can see the prospectors' fire at Gold Beck from the kilns. They sit up there round it weighing their dust, and arguing who found which grain.",
	"cup_marks_dawn": "The old people who cut the cups and rings on the rock above the lochan knew what they were about. At the spring equinox the sun comes over the shoulder of the mountain and fills them one by one, they say.",
	"lochan_ice": "When Mirror Lochan freezes hard they go out and saw the ice in blocks and cart it down for the ice house. Clearest ice there is, from that water. They say you can see the mountain in the blocks.",
	"bilberry_picking": "The bilberries are out on the brow above the tan yard. Everybody goes picking; you can tell who's been by their purple fingers. Bilberry pie on Sunday, if the children don't eat them all on the way down.",
	"echo_hunt": "Don't go up to Echo Crag on a winter night. There's a hunt runs along the top of it, lights and a horn, and the crag gives the horn back so you can't tell where they are. The refuge keeps its door on the latch for anyone who's heard it.",
	"refuge_lamp": "There's always a lamp in the refuge window of an evening, up on the mountain above the hush. Somebody walks up to light it every day, and there's dry wood and a blanket inside. If the mist comes down, ring the bell.",
}

## The time of year, as folk talk of it (seasons.gd season -> lines), and what is coming up next.
const SEASON_TALK := {
	"spring": ["Hear the birds this morning? Every hedge is singing. Spring's here, no mistake.",
		"Swallows'll be back any day now. They always come back to the same barn, you know.",
		"Daffodils out in the meadows, and bluebells in the woods soon. Best time of year, this."],
	"summer": ["Long days, these. It's light till near nine.",
		"Swallows over the pond every evening. They'll be gone before you know it.",
		"Butterflies everywhere this year. It's the warm, I reckon."],
	"autumn": ["Leaves turning. Geese'll be going over any day, you'll hear them before you see them.",
		"Nights drawing in. The swallows have gone already, every last one.",
		"Hedgehogs are fattening up for the winter. Mind where you step after dark."],
	"winter": ["Dark by five. I don't mind the cold, it's the dark I can't abide.",
		"Robin on my fence every morning, singing away. The only one that does, this time of year.",
		"The redwings are in, come for the berries. Hedges full of them."],
}

## A seasonal event drawing near (event id -> the talk; %s: how many days off).
const COMING_TALK := {
	"lambing": "Lambing'll start up at the sheepfold %s. Tom's been getting the fold ready.",
	"haymaking": "If the weather's kind we'll be haymaking %s.",
	"harvest_supper": "There'll be a harvest supper at the tithe barn %s, once the corn's in.",
	"bonfire_night": "Bonfire night's %s. They've been stacking wood on the hill for weeks.",
	"carols": "The carol singers will be out at Clock Cross %s. I'll be there.",
	"frost_fair": "If this cold keeps up, the mill pond might freeze hard enough for a frost fair %s.",
	"green_lanterns": "The bowling club'll be sitting out on the green of an evening %s, once summer comes in.",
	"all_souls": "All Souls is %s. I'll take a candle down to the lych yard for my mother.",
	"well_dressing": "They'll be dressing the well at Ladywell %s. My girl's been picking flowers for it all week.",
	"midsummer_dawn": "Midsummer's %s. Some go up to the Hoarstone to see the sun rise through it. I'd rather my bed.",
	"lammas_fair": "The Lammas fair's %s. I'm saving up for it.",
	"stag_light": "Midwinter's %s. My grandad swore the stone stag on the mountain lights up then. I've seen something, mind.",
	"beating_bounds": "We'll be beating the bounds at the Mark Oak %s. Bring a stout pair of boots.",
	"cheese_rolling": "The cheese rolling's %s, Whitsun. My cousin broke his arm at it last year and he's going again.",
	"candlemas": "Candlemas is %s. There'll be candles in the old Lazar House again.",
	"maypole_dance": "May Day's %s. My girl's to dance the maypole this year; she's been practising round the washing line.",
	"lavender_harvest": "They'll be cutting the lavender %s, down by the still. Smells like heaven for a week.",
	"yew_lights": "Midsummer Eve's %s. You know what they say about the Seven Yews on Midsummer Eve.",
	"hop_picking": "Hop picking's %s at Oast Farm. They'll want every pair of hands.",
	"flitting": "The flitting's %s. The cattle go up to the shieling for the summer, and half the young folk with them.",
	"peat_cutting": "We'll be cutting the peats %s, up past the falls. Bring a strong back.",
	"stone_lifting": "The gathering's %s. My brother swears he'll lift the big stone at the pass this year.",
	"drovers_tryst": "The drovers will come through %s, bound for the trysts. The Kingshouse will be full to the rafters.",
	"samhain_fire": "Samhain's %s. There'll be a fire at the broch, and nobody out on the loch after dark.",
	"travellers_fire": "The travellers will be back on the common %s. My mother says lock the hens up; my father says go and hear the fiddle.",
	"shearing": "The shearers come %s. Every sheep in the parish goes through the fold west of the oast.",
	"gleaning": "Gleaning's %s, once the corn's carted. I've a sack ready.",
	"glow_worms": "The glow-worms come out %s, down in the sunken lane. Little green lamps in the grass.",
	"mummers": "The mummers will play on the green %s. My uncle's the Doctor; he's had the same lines for thirty years.",
	"maze_running": "They run the turf maze %s, at Easter. Nobody knows who cut it. It was there before the church.",
	"hurdle_making": "The hurdle makers will be in the copse %s, when the sap's down.",
	"eel_lanterns": "The eels run %s, on the dark nights. Watch for the lanterns along the Lode.",
	"wassail": "Twelfth Night's %s. We'll wassail the orchard; the trees won't bear if we don't.",
	"cairn_dawn": "Midwinter's %s. If you've a clear morning, go up to the Long Cairn on the fells and watch the sun come up into it.",
	"moss_lights": "The bog lights'll be out on Cotton Moss %s, when the nights draw in. Look, but stay on the planks.",
	"frost_dawn": "The hard frosts'll come %s. Then the Frost Hollow under the mountain goes white of a morning.",
	"temple_dawn": "Midsummer's %s. Get yourself up Temple Hill before sunrise, if it's clear, and watch the sun come down the columns.",
	"colossus_dawn": "Midsummer's %s. If it's clear, the sun comes up between the colossus's legs, up past Rime Gill. Go up the night before.",
	"temple_lanterns": "Midsummer's %s. They'll be carrying lanterns round Temple Mere of an evening, if it keeps dry.",
	"shepherds_watch": "Lambing starts %s up on the high pasture. The shepherds'll have their fire going in the bield of a night.",
	"cherry_fair": "The cherry fair's %s, in the garth by the kingfisher pool. Bring a basket and a good pair of shoes.",
	"hedge_laying": "The hedger'll be laying the hedges in the closes %s, once the leaves are down.",
	"mithras_candles": "Christmas is %s. Somebody'll light candles in the old heathen temple south of the pool again, you watch.",
	"bark_peeling": "The bark peelers'll be in the oakwood %s, when the sap rises.",
	"bodgers_turning": "The bodgers come back to their wood %s, once the weather turns.",
	"michaelmas_drove": "Michaelmas is %s. The drovers'll bring the cattle down through the ford then.",
	"coracle_lanterns": "Come autumn, %s, the fishers on the mere'll be out with their lanterns of a night.",
	"clootie_may": "May's %s. Go up to the rag well of a morning and tie a rag on the thorn, for luck.",
	"flax_pulling": "They'll be pulling the flax in the far garth %s.",
	"parentalia": "The candles go on the old tombs %s, at the winter's end.",
	"cranberry_picking": "The cranberries'll be ripe on the moss %s.",
	"besom_making": "The broom squires start their besoms %s, once the winter's in.",
	"saffron_picking": "The saffron'll flower in the walled close %s. You've to be up at dawn for it.",
	"mosaic_dig": "The gentlemen come back to dig at the Roman floor %s.",
	"linen_laying": "They'll lay the linen out on the green %s.",
	"grange_harvest": "They'll be harvesting up at the priory grange %s.",
	"herb_gathering": "The infirmarer'll be out in his herb garth at dawn %s, once the summer's in.",
	"corpus_play": "The guild'll play the Corpus Christi play on Pageant Green %s. Bring something to sit on.",
	"camp_ball": "It's camp-ball on the Camping Close %s. Shrovetide. Keep your shins out of it.",
	"clogging": "The cloggers'll be back in the alder carr %s, once the sap's up.",
	"strip_sowing": "They'll be sowing the strip field %s.",
	"reed_fire": "The reedcutters'll be out in the fen %s, once the reed's died back for the winter.",
	"woad_milling": "They'll be crushing the woad at the horse mill %s, once the leaves are grown.",
	"rick_building": "They'll be building the ricks in the rick yard %s, when the harvest's in.",
	"flax_lifting": "They'll be lifting the flax out of the retting pond %s. Hold your nose.",
	"pannage": "The swineherd'll have the pigs out in the oakwood %s, when the acorns fall.",
	"mistletoe_cutting": "They'll be cutting the mistletoe in the old orchard %s, before Christmas.",
	"green_man_garland": "We'll be garlanding the green man in the grove %s. Whitsun. Bring flowers.",
	"may_garlands": "The children'll be round with their May garlands at Cottars' End %s.",
	"honey_taking": "The bee master'll be taking the honey at the bee boles %s.",
	"stave_cutting": "The bowyer'll be cutting his staves in the yew wood %s, once the sap's down.",
	"fiddlers_dance": "There'll be dancing on Fiddlers' Green %s, when the summer evenings come.",
	"bog_oak_digging": "They'll be back digging the bog oaks %s, once the moss dries out.",
	"dyke_lamp": "The dyke-reeve starts walking the dyke with his lamp %s, when the floods come.",
	"lynchet_reaping": "They'll be reaping the lynchets %s, when the barley's ripe.",
	"fairy_rade": "The fairies ride over the bridge in the dell %s, once the summer comes in.",
	"withy_cutting": "The basket maker cuts his withies %s, when the willows are bare.",
	"lady_day_candles": "They'll light the candles at the Fen Chapel %s, at Lady Day.",
	"wake_fair": "The parish wake comes round %s, on the green past Tomb Street.",
	"teasel_cutting": "They'll be cutting the teasels %s, at the summer's end.",
	"plough_monday": "Plough Monday comes round %s, after Twelfth Night.",
	"walnut_beating": "They'll be beating the walnuts %s, at Michaelmas.",
	"guthlac_pilgrims": "Saint Guthlac's day comes round %s; the pilgrims go down the causeway of an evening.",
	"crow_scaring": "The crow boys will be out %s, when the sowing starts.",
	"popinjay_shoot": "They'll be shooting the popinjay %s, at Whitsun.",
	"truffle_hunt": "The truffle men will be in the wood %s, in the autumn.",
	"mop_fair": "The mop fair comes round %s, below the guildhall.",
	"quintain_tilt": "They'll be tilting at the quintain %s, at Shrovetide.",
	"night_anglers": "The night anglers will be out on the mere %s, when the summer nights come.",
	"george_fire": "Saint George's fire is lit on Dragon Hill %s.",
	"boxing_day_meet": "The hunt meets at the kennels %s, on Boxing Day.",
	"elf_music": "Midsummer night is %s off; there'll be music in the Elf Hill.",
	"sedge_mowing": "They'll be mowing the sedge %s, in early summer.",
	"goose_drive": "The goose drive on Goose Green is %s, before Michaelmas.",
	"eel_fair": "The eel fair is %s, at Saint Etheldreda's.",
	"stilt_race": "The stilt race at the drove is %s, at the summer feast.",
	"wildfowlers": "The wildfowlers will be going out on the washes %s, when winter comes.",
	"samphire": "They'll be gathering samphire past the sea bank %s, in late summer.",
	"dune_games": "The children will be out on the dunes %s, once summer comes.",
	"herring_smoke": "The herring will be in %s, and the smokehouse going, once autumn comes.",
	"saltern_pans": "They'll be boiling the salt at the saltern %s, once the weather's warm.",
	"oyster_dredgers": "The dredgers will be going out on the oyster creek %s, when the months have an R in them.",
	"corpse_lights": "The lights will be on the wreck strand %s, once winter comes.",
	"sheep_wash": "They'll be washing the marsh sheep %s, before the shearing at the start of summer.",
	"bourne_lights": "They'll be setting the candles on the bourne %s, at Candlemas.",
	"orchard_wassail": "They'll be wassailing the perry orchard %s, at Twelfth Night.",
	"belt_wrestling": "They'll be wrestling for the belt %s, at midsummer.",
	"corn_carting": "They'll be carting the corn up to the post mill %s, after the harvest.",
	"huers_cry": "The huer will be up on Gull Ness %s, when the pilchards come in late summer.",
	"tolmen_passing": "They'll be passing the children through the holed stone %s, in May.",
	"furze_swaling": "They'll be swaling the furze on the down %s, at winter's end.",
	"sheep_shearing": "The shearers will be on the Skylark Down %s, in early summer.",
	"barrow_lights": "The lights will be over the barrows %s, when the winter nights come.",
	"samphire_gathering": "The samphire men will be on the cliffs %s, at midsummer.",
	"kite_flying": "The children will be out flying their kites %s, when the spring winds come.",
	"swallet_lights": "The nights are drawing in; they'll be seeing lights at the swallet again %s.",
	"wethers_drinking": "It'll be Christmas Eve %s, when the grey wethers go down to drink.",
	"sand_digging": "They'll open the sand pit again %s, once the ground's dried out.",
	"orchid_hunting": "The orchids will be up on the bank %s, and the parson with them.",
	"pool_skating": "If the frost holds, the blind pool will bear %s, and we'll all be skating.",
	"horse_scouring": "We'll be scouring the white horse %s, at the end of the summer.",
	"barn_threshing": "They'll be threshing at the Coombe Farm %s, once the harvest's in.",
	"wheatear_catching": "The wheatears will be in %s, and the shepherd boys out at their traps.",
	"lambing_lantern": "The ewes will be lambing %s, and the shepherd out at the fold all night.",
	"ridgeway_drove": "The drovers will be along the Ridgeway %s, with the cattle for the fairs.",
	"kelp_burning": "They'll be burning the kelp %s, once the summer's in.",
	"rock_pooling": "The children will be down at the rock pools %s, when summer comes.",
	"shrimping": "The shrimpers will be out between the groynes %s.",
	"sea_bathing": "The bathing machines will be down at the water %s, in high summer.",
	"arch_sunrise": "The sun will come up through the sea arch %s, at midsummer.",
	"band_plays": "The band will be playing on the Promenade %s, when the summer comes.",
	"camp_fires": "The militia will be in camp %s, for the summer.",
	"militia_drill": "The militia come into camp %s, and drill all summer.",
	"stone_frost": "The stone forest will wake %s, at midwinter.",
	"white_lady": "The white lady will walk on Mist Mere %s, in the autumn.",
	"gold_panning": "The prospectors will be back at Gold Beck %s, when the beck's not in flood.",
	"cup_marks_dawn": "The spring equinox is %s; go up to the Cup Marks for the sunrise.",
	"lochan_ice": "If the frost holds, they'll be cutting ice on Mirror Lochan %s.",
	"bilberry_picking": "The bilberries on the brow will be ripe %s.",
	"echo_hunt": "The winter nights are coming %s; keep away from Echo Crag after dark then.",
}

## A find not looked at yet (set id -> the talk, %s the section).
const FIND_TALK := {
	"runestones": "There's a runestone at %s, carved by people long before us. Nobody can read it now.",
	"shrines": "There's a little wayside shrine at %s. Travellers stop there for luck.",
	"wells": "There's a well at %s, with the sweetest water for miles around.",
	"stones": "There's an old stone at %s that nobody will plough near, and nobody will say why.",
	"statues": "There's a statue at %s. My cousin swears it turned its head once.",
	"sundials": "There's a sundial at %s, if you ever want to know the hour properly.",
	"hoards": "Outlaws hid their takings somewhere off the path at %s, they say. Nobody's found it yet.",
	"gnomes": "Somebody at %s keeps a garden gnome. Silly little thing. You'd walk right past it.",
}

## A creature not seen yet (field guide id -> the talk). Those not here use the field guide's own hint.
const WILDLIFE_TALK := {
	"fox": "There's a fox about. It goes along the hedges and walls after dusk. Watch your hens, I always say.",
	"deer": "Go to the edge of the woods at dawn or dusk, and keep still. The roe deer come out to graze.",
	"owl": "There's a barn owl that sits on the fence posts at night. You won't hear it fly.",
	"bat": "At dusk, look up over the roofs. The bats come out to hunt the moths.",
	"rabbit": "The rabbits are out on the open grass at dawn and dusk. Mind you, they'll be off the moment they see you.",
	"squirrel": "There are red squirrels in the woods. Round and round the trunks they go, by day.",
	"firefly": "After dusk, in the long grass, you might see the fireflies blinking.",
	"wisp": "Don't follow the little lights in the mystic places at night. Will-o'-the-wisps. They come to you, if you let them.",
	"fairy": "There are fairies about the glowing places, from dusk till dawn. Small, and very quick.",
	"fish": "Stand by a lake a while on a sunny day. The fish jump, if you've got the patience.",
	"duck": "The ducks are out on the lakes by day, if you want company.",
	"frog": "Walk softly by the water's edge and you'll hear the frogs before they plop in.",
	"swallow": "In the morning and the evening, the swallows skim low over the lakes.",
	"butterfly": "On a sunny day, the butterflies are round every flower.",
	"bee": "The bees are busy round the hives when the sun's out.",
	"dragon": "My grandfather swore he saw a dragon over the mountain in the east, on a clear day. Nobody believed him. I did.",
	"hedgehog": "There's a hedgehog comes snuffling along our hedge of a night, spring through autumn. Get too close and it rolls itself up.",
	"robin": "Robins sing all winter, when everything else has gone quiet. Look for the red breast on the fence posts.",
	"redwing": "The redwings come in from the north for the winter. Flocks of them, low over the fields, calling thin as a whistle.",
	"goose": "Listen in autumn, you'll hear the geese before you see them. High up, in a great V, honking all the way.",
}

## What they say about what they are doing (folk.gd doing): at work by an asset id, or going home.
const DOING_TALK := {
	"stall_market": ["\"Eggs, butter, honey, all fresh this morning. Can't stop long, there's the stall to mind.\"",
		"\"Brisk trade today. Everyone wants honey when the sun's out.\""],
	"pump_water": ["\"Twenty buckets a day. You'd think the house drank it.\""],
	"well_stone": ["\"Sweetest water in the parish, this. Worth the winding.\""],
	"churn_milk": ["\"Butter won't churn itself, more's the pity.\""],
	"hay_bale_01": ["\"Hay to get in while the weather holds. Can't stop long.\""],
	"scarecrow": ["\"The rooks laugh at him. I've told him to look fiercer.\""],
	"pumpkin_pile_01": ["\"Biggest crop in years. My back knows it, too.\""],
	"wheelbarrow": ["\"One more load and I'll stop. That's what I said an hour ago.\""],
	"log_pile_01": ["\"Wood for the winter. You can never have too much.\""],
	"gate_field_01": ["\"This gate's been sticking all week. Thought I'd see to it.\""],
	"trough_water": ["\"Just filling the trough. Thirsty lot.\""],
	"sheep_01": ["\"Just keeping an eye on this lot. They'd be off over the hill if I didn't.\""],
	"shepherds_hut": ["\"Taking my ease by the hut. A shepherd's day is mostly watching.\""],
	"sign_tavern": ["\"Waiting on a cart going north. Could be an hour. Could be a week.\""],
	"signpost_crossroads": ["\"Just working out which way's shortest. The signpost and I disagree.\""],
	"home": ["\"Off home now. It's getting dark.\"", "\"I'll not stop, I'm for my supper.\""],
	"home_rain": ["\"Can't stop, I'm getting soaked!\"", "\"Home, before this gets any worse!\""],
}
const DOING_SAME := {"stall_market_awning": "stall_market", "well_stone_gabled": "well_stone", "sheep_02": "sheep_01"}

## Fish not caught yet (fishing.gd id -> the talk), told with the wildlife.
const FISHING_TALK := {
	"old_pike": "There's a pike in one of these lakes older than I am. Thirty pound if it's an ounce. My father hooked it once, and it took his rod.",
	"trout": "If you've a rod, try the streams at first light, after a night's rain. The trout come up for anything then.",
	"carp": "The carp only feed at night, in summer. Sit by still water with a lantern and be patient.",
	"tench": "Tench bite at dawn, in the lakes, when there's a mist on the water. Lovely fish. Green as a bottle.",
	"grayling": "Grayling, now: a winter fish. When the streams are cold and clear, they'll take a bait at midday.",
}

const GREET := {
	"dawn": ["Up early, you are.", "Morning. The day's barely started."],
	"day": ["Good day to you.", "Hello there.", "Well, hello."],
	"evening": ["Evening.", "Getting late, isn't it?"],
	"night": ["You're out late.", "What are you doing out at this hour?"],
}
const WEATHER := {
	"fair": ["Fine weather for walking.", "Clear skies, for once."],
	"overcast": ["Grey old sky.", "Looks like it might turn."],
	"rain": ["Wet enough for you?", "This rain's set in, I reckon."],
	"fog": ["Can't see your hand in front of you in this.", "Thick fog today. Stay on the paths."],
	"snow": ["Snowing again! Mind how you go.", "Bitter out, isn't it? Snow'll lie, I reckon."],
}

var world: Node3D
var finds: Node  # finds.gd: _found, _have, _story
var errands: Node  # errands.gd: favours asked, messages carried
var fishing: Node  # fishing.gd: what has been caught

var _met := {}  # model id -> the day you met
var _told := {}  # what has been told this walk -> true
var _topic := {}  # model id -> the topic to start from next time
var _talks := {}  # model id -> how many times talked to this walk
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	_load()


## What the prompt calls them: their first name once met, else what they are.
func call_them(id: String) -> String:
	var who: Dictionary = PEOPLE.get(id, {})
	if who.is_empty():
		return "the villager"
	return who["first"] if _met.has(id) else who["role"]


## Talking to one: the card to show, {"head", "title", "text", "seconds", "low"} (low: below the one talking).
func say(id: String, at: Vector3, doing := "") -> Dictionary:
	var who: Dictionary = PEOPLE.get(id, {})
	if who.is_empty():
		return {"head": "A VILLAGER", "title": "", "text": "\"Hello.\"", "seconds": SECONDS, "low": true}
	var parts := []
	if not _met.has(id):
		_met[id] = world.day
		_save()
		parts.append(who["meet"])
	else:
		parts.append("\"%s %s\"" % [_pick(GREET[_part()]), _pick(WEATHER.get(world.weather_name(), WEATHER["fair"]))])
	var busy := _doing_line(doing)
	if busy != "":
		parts.append(busy)
	var n: int = _talks.get(id, 0)
	_talks[id] = n + 1
	var reply: String = errands.message_for(id) if errands != null else ""
	var ask: String = ""
	if reply == "" and errands != null and n % 2 == 1:  # every other talk, with nothing on, a favour
		ask = errands.offer(id, at)
	if reply != "":
		parts.append(reply)  # a message carried to them: their answer
	elif ask != "":
		parts.append("\"%s\"" % ask)
		parts.append(errands.offer_note())
	else:
		var reminder: String = errands.reminder(id) if errands != null else ""
		if reminder != "":
			parts.append(reminder)
		var news := _news(id, at)
		if news.is_empty():
			if reminder == "":
				parts.append(_pick(who["small"]))
		else:
			parts.append("%s %s\"" % [_pick(who["lead"]), news])
	print("talk: %s" % who["name"])
	return {"head": who["head"], "title": who["name"], "text": "\n\n".join(parts), "seconds": SECONDS, "low": true}


func _doing_line(doing: String) -> String:
	var key := doing.trim_prefix("work:")
	if key == "home" and world.weather == "rain":
		key = "home_rain"
	key = DOING_SAME.get(key, key)
	return _pick(DOING_TALK[key]) if DOING_TALK.has(key) else ""


## One piece of talk: the next topic round from where this villager left off that has something new to tell.
func _news(id: String, at: Vector3) -> String:
	var start: int = _topic.get(id, _rng.randi() % TOPICS.size())
	for fresh_only in [true, false]:
		for i in TOPICS.size():
			var k: int = (start + i) % TOPICS.size()
			var items := _items(TOPICS[k], at)
			for item in items:
				if fresh_only and _told.has(item[0]):
					continue
				_told[item[0]] = true
				_topic[id] = (k + 1) % TOPICS.size()
				return item[1]
	return ""


## What there is to tell about a topic, best first: [[key, talk]...].
func _items(topic: String, at: Vector3) -> Array:
	match topic:
		"story":
			return _story_items()
		"event":
			return _event_items()
		"find":
			return _find_items(at)
		"wildlife":
			return _wildlife_items()
		"season":
			return _season_items()
	return []


## The time of year: what it is like (SEASON_TALK), and what seasonal happening is coming up (COMING_TALK).
func _season_items() -> Array:
	var out := []
	var ev := _events()
	if ev != null:
		var soonest := ""
		var soonest_d := INF
		for e in ev.EVENTS:
			if not COMING_TALK.has(e["id"]):
				continue
			var d: float = ev.days_to_season(e)
			if d > 0.0 and d < soonest_d:
				soonest_d = d
				soonest = e["id"]
		if soonest != "" and soonest_d <= 10.0:
			var when := "any day now" if soonest_d < 1.5 else ("in a few days" if soonest_d < 4.5 else "in a week or so")
			out.append(["season:coming:%s" % soonest, COMING_TALK[soonest] % when])
	var season := SEASONS.season(world.season_now.get("p", SEASONS.MIDSUMMER))
	var lines: Array = SEASON_TALK.get(season, [])
	if not lines.is_empty():
		var i := _rng.randi() % lines.size()
		out.append(["season:%s:%d" % [season, i], lines[i]])
	return out


func _story_items() -> Array:
	var out := []
	if finds == null:
		return out
	for t in STORIES.THREADS:
		var step: int = finds._story.get(t["id"], 0)
		if step >= t["clues"].size():
			continue
		if step == 0:
			out.append(["story:%s:0" % t["id"], THREAD_TALK.get(t["id"], t["begin"])])
		else:
			var clue: Dictionary = t["clues"][step]
			out.append(["story:%s:%d" % [t["id"], step], "About %s: folk say there's more to %s at %s than meets the eye. Go and look." % [
				t["title"], clue["look"], world.title_of(clue["section"])]])
	if out.is_empty():  # every story told: the gathering (gathering.gd), till you have joined it
		for n in world.get_children():
			if "gathered" in n and n.gathered == 0:
				out.append(["story:gathering", "We've a fire going on Fair Green of an evening now, all of us. Come and join us after dusk. Everyone wants to hear how you did it."])
	return out


func _event_items() -> Array:
	var ev := _events()
	if ev == null:
		return []
	var out := []
	var later := []
	for e in ev.EVENTS:
		if ev._seen.has(e["id"]) or not EVENT_TALK.has(e["id"]):
			continue
		var when := _when(e)
		var item := ["event:" + e["id"], EVENT_TALK[e["id"]] + (" " + when[1] if when[1] != "" else "")]
		(out if when[0] else later).append(item)
	return out + later  # those on soon first


## Is it on soon, and what to say about when: [soon, words].
func _when(e: Dictionary) -> Array:
	var h: float = world.hour
	var ev := _events()
	var hours: Vector2 = ev.today_hours(e) if ev != null else Vector2(e["hours"][0], e["hours"][1])
	var w: String = world.weather
	if ev != null and e.has("season") and not ev.in_season(e):
		var days: float = ev.days_to_season(e)
		if days <= 0.0:  # in its season but waiting on the ice
			return [false, "The pond's not frozen hard enough yet, though."]
		var name := SEASONS.season(e["season"].x + 0.01)
		return [false, "That's %s, though: %s off yet." % [
			{"spring": "in the spring", "summer": "in the summer", "autumn": "in the autumn", "winter": "in the winter"}[name],
			"a few days" if days < 4.5 else ("a week or so" if days < 10.0 else "a good while")]]
	if (e["weather"] == "dry" and w == "rain"):
		return [false, "Not in this %s, mind." % world.weather_name()]
	if (e["weather"] == "clear" and w != "fair"):
		return [false, "Only under a clear sky, mind."]
	var on := (hours.x <= h and h < hours.y) if hours.x < hours.y else (h >= hours.x or h < hours.y)
	var day: int = world.day
	if not on and hours.x <= h:
		day += 1  # its next start is tomorrow
	var start := hours.x if not on else h
	var evening: int = day if start >= 12.0 else day - 1
	if on:
		evening = world.day if h >= 12.0 else world.day - 1
	if e["every"] > 1:
		var off: int = posmod(evening - 1, e["every"])
		if off != 0:
			var wait: int = e["every"] - off
			return [false, "Not tonight, though. Give it %d more night%s." % [wait, "" if wait == 1 else "s"]]
	if on:
		return [true, "It's going on right now, if you hurry."]
	if fposmod(hours.x - DAYLIGHT.set_h, 24.0) < 8.0 or fposmod(hours.x - DAYLIGHT.set_h, 24.0) > 23.0:
		return [true, "Tonight, if the weather holds."]  # from about sunset into the night
	if absf(hours.x - DAYLIGHT.rise_h) < 1.0:
		return [true, "Tomorrow at first light, if the sky stays clear."]
	return [true, ("Tomorrow, from %d o'clock." % int(hours.x)) if hours.x <= h else "Later today."]


func _find_items(at: Vector3) -> Array:
	var out := []
	if finds == null:
		return out
	for set_id in finds._have:
		if not FIND_TALK.has(set_id):
			continue
		for name in finds._have[set_id]:
			if finds._found[set_id].has(name):
				continue
			var sec: Node3D = world._by_name.get(name)
			if sec == null:
				continue
			var d := Vector2(sec.position.x - at.x, sec.position.z - at.z).length()
			out.append([d, "find:%s:%s" % [set_id, name], FIND_TALK[set_id] % world.title_of(name)])
	out.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	return out.map(func(x) -> Array: return [x[1], x[2]])


func _wildlife_items() -> Array:
	var guide := _guide()
	if guide == null:
		return []
	var out := []
	for id in guide._order:
		if guide._seen.has(id):
			continue
		out.append(["wildlife:" + id, WILDLIFE_TALK.get(id, "%s: %s" % [guide._kinds[id][0], guide._kinds[id][3]])])
	if fishing != null:
		for id in FISHING_TALK:
			if not fishing.caught.has(id):
				out.append(["fishing:" + id, FISHING_TALK[id]])
	out.shuffle()
	return out


func _events() -> Node:
	for n in world._life:
		if is_instance_valid(n) and n.has_method("journal_lines"):
			return n
	return null


func _guide() -> Node:
	for n in world.get_children():
		if "_kinds" in n and "_order" in n:
			return n
	return null


func _part() -> String:
	var h: float = DAYLIGHT.solar(world.hour)  # a midsummer's hour: dawn and dusk follow the season
	if h >= 4.5 and h < 8.0:
		return "dawn"
	if h >= 8.0 and h < 18.5:
		return "day"
	if h >= 18.5 and h < 21.5:
		return "evening"
	return "night"


func _pick(lines: Array) -> String:
	return lines[_rng.randi() % lines.size()]


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and data.get("met") is Dictionary:
		_met = data["met"]


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"met": _met}, "\t"))
