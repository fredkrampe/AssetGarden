extends Node3D
## Timed events (world.gd makes this with the birds and critters, in screenshots too): things that happen in
## particular places at particular hours, built here from fire, smoke, glowing motes and lights (EVENTS):
##
## - The bonfire on Bonfire Hill, after dusk every third night (the evening's day, counting from the first).
## - The beacons on the Watch Tower, Beacon Hill and the Hill Fort, lit for two hours after dark on dry nights,
##   seen from far off.
## - The bloomery at work by day: its two furnaces burning, sparks and smoke.
## - The fallen star at Starfall waking on clear nights round midnight: a slow cold pulse of light, motes rising.
## - The fairy dance at the Fairy Ring near midnight, when it is dry: lights circling the ring of toadstools.
## - The procession on the Corpse Road past midnight: pale lanterns moving slowly along the coffin way.
## - The dawn at the Stone Circle on a clear morning: the ring lit gold, motes of light rising from it.
## - The lantern men on Lantern Moss at night: pale lights wandering low over the bog, going out and coming back.
## - Lanterns on the bowling green on summer evenings, once a week when it is dry: a long table, lanterns and a fire.
## - The highwayman's lantern in Rogue's Hollow, every third night in the small hours: one pale light riding hard
##   along the old coach road, and then nothing for a long while.
##
## Some come only at their time of year (an event's "season": the year's positions it runs between, seasons.gd):
## - Lambing at the sheepfold in spring, by day: new lambs skipping about the round fold.
## - Haymaking in the hay meadows in high summer, on dry days: the hay piled in cocks, chaff drifting.
## - The harvest supper before the tithe barn at summer's end, of an evening: a long table, lanterns and a fire.
## - Bonfire night on Bonfire Hill one week in autumn: the great bonfire (the every-third-night one gives way to
##   it then) and rockets bursting over the hill.
## - Carol singers round the lamp on the green at Clock Cross on winter evenings: cloaked figures with
##   lanterns, singing (sounds/carols, once you supply it).
## - The frost fair on the mill pond, by day, when it has frozen hard ("need": "ice", seasons.gd ice): braziers
##   and booths out on the ice, and skaters going round.
## - All Souls in the lych yard, of an evening for a few days in late autumn: candles lit on the graves.
## - The well dressing at Ladywell, of an evening as spring turns to summer: candles round the holy well.
## - Midsummer sunrise at the Hoarstone, on a clear midsummer morning: the dolmen on the down lit gold.
## - The Lammas fair on Lammas Field, by day at the start of harvest when it is dry: booths, braziers, a crowd.
## - The stag's midwinter light on Stag Summit, on clear nights round midwinter: the stone stag glowing in slow
##   pulses, motes rising off it, seen from far below.
## - Beating the bounds at the Mark Oak at Rogationtide, late in spring, of a morning when it is dry: the parish
##   walking its bounds up the line of mere stones and round the oak, wands in hand.
## - The cheese rolling on Cheese Hill at Whitsun, by day when it is dry: cheeses bowled from the crown down the
##   east face, the young men tumbling after them into the hay bales, a crowd at the top and the foot.
## - Candlemas at the Lazar House as winter wanes, of an evening: candles lit in and round the old spital chapel.
## - May Day on Maypole Green, by day when it is dry: eight dancers weaving their ribbons round the maypole.
## - The lavender harvest at the Lavender Still at midsummer, by day when it is dry: the cutters bent along the rows.
## - Midsummer Eve at the Seven Yews, late at night: pale lights going in and out among the yews.
## - Hop picking at Oast Farm at summer's end, by day when it is dry: the pickers at the bins among the poles.
## - The flitting to the shieling at Beltane, by day when it is dry: the cattle driven up past the summer huts.
## - Cutting the peats at the Peat Banks in spring, by day when it is dry: the cutters bent along the banks.
## - Trying the lifting stones at the summer's end gathering, by day when it is dry: the lads heaving at the stones.
## - Drovers at the Kingshouse on autumn evenings: their supper laid out before the inn, lanterns and a fire.
## - The Samhain fire before the broch on Broch Knowe at the end of autumn, after dark, seen right down the glen.
## - The travellers' fire at the camp on the common, of an evening from spring to autumn when it is dry.
## - Shearing at the Shearing Fold in early summer, by day when it is dry: the shearers bent over the sheep in the pens.
## - Gleaning in the Gleaners' Field at harvest, by day when it is dry: the gleaners bent among the stooks.
## - The glow-worms in Glow-worm Lane on summer nights: little green lights low along the banks of the sunken lane.
## - The mummers on Mummers' Green at Christmas, of an evening when it is dry: the players going through their play.
## - Running the turf maze at Easter, by day when it is dry: the young folk racing round its rings.
## - Hurdle making in Hurdle Copse through the winter, by day when it is dry: the makers at work in the clearing.
## - The eel men's lanterns on the Lode on dark autumn nights: lights going slowly along the bank by the weir.
## - Wassailing the apple trees at the Cider Orchard at Twelfth Night, of an evening when it is dry: a line of
##   lanterns going up and down the rows.
## - The midwinter dawn at the Long Cairn on the wild fells, on a clear morning: the first sun looking down the
##   passage, the forecourt stones lit gold.
## - The bog lights on Cotton Moss on autumn nights: pale lights wandering over the black pools below the fells.
## - Hoar frost in the Frost Hollow on clear winter mornings: the first sun lighting the rimed thorns gold.
## - The midsummer dawn on Temple Hill, on a clear morning: the first sun shining down the broken colonnade.
## - The colossus's dawn, on a clear midsummer morning: the first sun shining between the broken colossus's legs.
## - The temple lanterns on Temple Mere on midsummer evenings when it is dry: a line of lanterns going round the
##   east shore past the ruined temple and out along the old landing.
## - The shepherds' watch in the Shepherds' Bield at lambing time, late winter into spring, of a night when it is
##   dry: their fire burning in the lee of the bield on the high pasture, seen from right down the valley.
## - The cherry fair in the Cherry Garth at midsummer, by day when it is dry: the young folk at play among the trees.
## - Hedge laying in the Hedgers' Closes as autumn turns to winter, by day when it is dry: the hedgers at the new hedge.
## - The unconquered sun at the Mithraeum at Christmas, of an evening: candles lit in the old temple's sunken nave.
## - Bark peeling in the Bark Peelers' oakwood in late spring, by day when it is dry: the peelers at the felled oaks.
## - The bodgers at their pole lathes in the Bodgers' Wood from spring to autumn, by day when it is dry.
## - The Michaelmas drove over Stane Ford, by day when it is dry: the cattle driven south down the old road.
## - The coracle men's lanterns on the Coracle Mere on autumn nights: lights going slowly out over the water.
## - Tying the rags at the Clootie Well in May, of a dry morning: the wishers at the thorn above the spring.
## - Pulling the flax in the Flax Garth in high summer, by day when it is dry: the pullers bent among the stooks.
## - The Parentalia on Tomb Street in late winter, of an evening: candles at the Roman tombs along the old road.
## - Cranberry picking on the Cranberry Moss in autumn, of a dry morning: the pickers bent among the cotton grass.
## - Besom making on Besom Heath in winter, by day when it is dry: the broom squires binding birch by their hut.
## - Saffron picking in the Saffron Close in autumn, at dawn when it is dry: the pickers among the crocus beds.
## - The dig at the Mosaic Field in summer, by day when it is dry: the antiquaries uncovering the dolphin floor.
## - Laying the linen on the Bleach Green in spring, of a dry morning: the bleachers spreading it on the grass.
## - The harvest at the Priory Grange in late summer, by day when it is dry: the lay brothers among the stooks.
## - Gathering herbs in the Infirmary Garth in summer, at dawn when it is dry: the infirmarer and his helpers.
## - The Corpus Christi play on Pageant Green in early summer, by day when it is dry: the players before the wagon.
## - Camp-ball on the Camping Close at Shrovetide, by day when it is dry: the two villages scrumming over the close.
## - The cloggers at work in the Cloggers' Carr from spring to autumn, by day when it is dry: cutting the soles.
## - Sowing the Strip Field in spring, by day when it is dry: the sowers walking the strips.
## - The reedcutters' fire in the Reedcutters' Fen through the winter, of a dry evening, by their hut on the bank.
## - Crushing the woad at the Woad Ground in summer, by day when it is dry: the dyers at the horse mill.
## - Building the ricks in the Rick Yard in late summer, by day when it is dry: the farmhands up on the stacks.
## - Lifting the flax from the Retting Pond in late summer, by day when it is dry: the retters on the banks.
## - Pannage in the Pannage Wood in autumn, by day when it is dry: the swineherd knocking down acorns for the pigs.
## - Cutting the mistletoe in the Mistletoe Orchard before Christmas, by day when it is dry: the cutters on their
##   ladders.
## - Garlanding the green man at Whitsun, by day when it is dry: the villagers dancing round his head in the grove.
## - The May garlands at Cottars' End on May morning, by day when it is dry: the children round the well on the green.
## - Taking the honey at the Bee Boles at summer's end, by day when it is dry: the bee master at the bee-bole wall.
## - Cutting the bow staves in the Bowyers' Wood in winter, by day when it is dry: the bowyer and his man in the yard.
## - Dancing on Fiddlers' Green on summer evenings, every other one when it is dry: the village dancing to the fiddle.
## - Digging the bog oaks from spring to autumn, by day when it is dry: the diggers at the black oak in its pit.
## - The dyke-reeve's lamp at the Windpump through autumn and winter, of an evening: one lamp going along the dyke.
## - Reaping the lynchets at harvest, by day when it is dry: the reapers along the top strip of the terraced hill.
## - The fairy rade at Fairy Bridge on summer nights, every third dry one round midnight: small lights over the bridge.
## - Cutting the withies in the Willow Holt in winter, by day when it is dry: the basket makers at the pollards.
## - Lady Day at the Fen Chapel early in spring, of an evening: candles in and round the chapel on its hummock.
## - The parish wake on Wake Green for a week in high summer, by day when it is dry: booths, a crowd, the ox roast.
## - Cutting the teasels in the Teasel Field at summer's end, by day when it is dry: the cutters along the rows.
## - Plough Monday at the Ox Pasture after Twelfth Night, by day when it is dry: the plough boys in the yard.
## - Beating the walnuts on the Walnut Walk at Michaelmas, by day when it is dry: poles in the trees, nuts gathered.
## - Saint Guthlac's pilgrims on the Fen Causeway in spring, of an evening: lanterns going south along the causeway.
## - The crow boys in the Crow Field in the spring sowing, at dawn when it is dry: running about with their clappers.
## - Shooting the popinjay at Whitsun, by day when it is dry: the bowmen round the mast.
## - Hunting the truffles in the Truffle Wood in autumn, by day when it is dry: the hunters and their pigs in the
##   clearing.
## - The mop fair below the Guildhall at Michaelmas, by day when it is dry: the hiring fair, booths and a crowd.
## - Tilting at the quintain on the Quintain Green at Shrovetide, by day when it is dry: the young men running at it.
## - The night anglers on the Sallow Mere in summer, one dry night in two: their lanterns along the shore.
## - Saint George's fire on Dragon Hill in spring, after dark when it is dry: the bonfire beside the dragon's scar.
## - The Boxing Day meet at the Hunt Kennels on Boxing Day morning: the hunt gathering in the kennel yard.
## - The music in the Elf Hill on midsummer nights near midnight: lights dancing on its crown.
## - Mowing the sedge in the Sedge Fen in early summer, by day when it is dry: the cutters at work among the ricks.
## - The goose drive on Goose Green before Michaelmas, of a dry morning: the goose-herds rounding up the flock.
## - The eel fair at the Eel Market at Saint Etheldreda's in autumn, by day when it is dry: stalls and a crowd round
##   the cross.
## - The stilt race on the Stilt Drove at the summer feast, by day when it is dry: the fen folk racing on stilts.
## - The wildfowlers on the Washland in winter, every other dry morning before dawn: their lanterns going out from
##   the bothy.
## - Gathering samphire beyond the Sea Bank in late summer, by day when it is dry: the gatherers out on the salt
##   marsh.
## - Games on the Dune Links in summer, by day when it is dry: the fisher children running on the dunes.
## - The herring smoking at the Net Lofts through the autumn herring season, by day: the smokehouse fires.
## - Boiling the salt at the Saltern from late spring to autumn, by day when it is dry: fires under the pans.
## - The oyster dredgers going out at Oyster Creek from autumn to spring, every other morning before dawn: lanterns
##   down to the jetty.
## - The corpse lights over the Wreck Strand every other winter night: pale lights over the wreck.
## - Washing the marsh sheep at the Looker's Hut at the start of summer, by day when it is dry: the sheep through the
##   dyke.
## - Candles on the bourne at Winterbourne at Candlemas, of an evening: the hamlet greets the stream's return.
## - Wassailing the Perry Orchard at Twelfth Night, of an evening: lanterns round the old tree.
## - Wrestling for the belt on the Wrestling Green at midsummer, by day when it is dry: the young men in the ring.
## - Carting the corn to the Post Mill after harvest, by day when it is dry: sacks carried up the steps.
## - The huer on Gull Ness in late summer, by day when it is dry: watching the sea for the shoals.
## - Passing through the holed stone at the Tolmen in May, at sunrise when it is dry: children passed through for a
##   cure.
## - Swaling the furze on the Furze Down at winter's end, by day when it is dry: patches of old gorse burnt off.
## - Shearing on the Skylark Down in early summer, by day when it is dry: the shearers at the fold by the hut.
## - Lights over the barrows at the Tumulus on winter nights now and then, late: the old dead walking.
## - Gathering the samphire under the Samphire Cliffs at midsummer, by day when it is dry: the gatherers on their
##   ladders.
## - Flying the kites on the Kite Field in spring, by day when it is dry: the children running about the field.
## - Lights over the Swallet now and then on autumn and early winter nights, late.
## - The grey wethers going down to drink on Christmas Eve, around midnight: pale lights off the slope towards the
##   Swallet.
## - Digging the sand in the Sand Pit from spring to autumn, by day when it is dry: the diggers at the face.
## - Looking for the orchids on the Orchid Bank in early summer, by day when it is dry: the parson and his daughter
##   on the bank.
## - Skating on the Blind Pool in deep winter, by day when it has frozen hard ("need": "ice"): skaters and a brazier
##   on the ice.
## - Scouring the White Horse at summer's end, by day when it is dry: the village along the horse's lines.
## - Threshing in the barn at the Coombe Farm in autumn, by day: the threshers with their flails in the doorway.
## - The shepherd boys at the wheatear traps on the Wheatear Down in late summer, by day when it is dry.
## - The shepherd's lantern at the Lambing Fold all night through the lambing, at the end of winter.
## - The drove on the Ridgeway in autumn, by day when it is dry: cattle driven west along the green road.
## - Burning the kelp on the Kelp Shore in summer, by day when it is dry: smoke from the stone pits above the tide
##   line.
## - Children at the Rock Pools in summer, by day when it is dry: running over the ledges after crabs.
## - Shrimping on the Groyne Sands from late spring to autumn, early on dry mornings: the shrimpers in the shallows
##   between the groynes.
## - Bathing from the machines on the Bathing Sands in high summer, on clear days: bathers at the water's edge.
## - Sunrise through the arch at the Sea Arch at midsummer, on a clear morning: the first sun through the hole in the
##   chalk.
## - The band on the Promenade's bandstand on summer evenings, every other one when it is dry: folk round it
##   listening.
## - The militia's cook fires in the Militia Camp in summer, every evening: two fires at the end of the tent lines.
## - The militia drilling in the Militia Camp in summer, every other morning when it is dry: the men on the drill
##   ground.
## - The stone forest wakes at the Stone Forest at midwinter, near midnight on a clear night: a blue light in the
##   great stone stump.
## - The white lady on Mist Mere in autumn, at dusk every other evening: a pale shape going slowly out over the water
##   among the drowned oaks.
## - Panning for gold in Gold Beck from spring to autumn, by day when it is dry: the prospectors bent over their pans
##   along the beck.
## - The equinox sunrise on the Cup Marks, in spring on clear mornings: the sun into the carved rings.
## - Cutting ice on Mirror Lochan in deep winter when it freezes hard, by day: men sawing blocks out on the ice.
## - Picking the bilberries on Bilberry Brow in late summer, by day when it is dry: pickers among the bushes with
##   their baskets.
## - The hunt along Echo Crag on winter nights near midnight, every third one: lights running along the top of the
##   crag.
##
## And some all year: the bottle kiln at the Brickfield fired every third night, its mouth glowing and smoke going
## up from the neck; break time at the Dame School, the children running about the yard; the still in the
## Smugglers' Bothy run every other night, a glow and a thread of smoke in the hidden fold; baking day at the
## Bakehouse once a week, of a morning, the great oven fired and smoke going up; the vats fired at the Dyers'
## Yard every third day; washing day at the Washing Place on the Lode once a week, of a morning; and the charcoal
## clamp at Charcoal Wood burning every third night, a glow and smoke in the clearing; and the white hind on the
## Hind Fell, seen on clear nights now and then, a pale glow moving among the boulders where no one lives; the
## moonbow at High Force, on clear nights round midnight, a pale glow in the spray of the fall; and the grey lady
## on the Peel Ruin, now and then near midnight, one pale light going slowly round the broken top of the tower;
## in the forsaken valley north of Raven Rigg, the knockers at the old Engine House every third night, small lights
## moving about the fallen-in shaft; the drowned bell, now and then on a still night near midnight, a light swinging
## in the belfry of the church tower out in the mere; and the hermit's fire glowing in the ruined cell in Wildcat
## Wood of an evening, every fourth day when it is dry; in the lost realm beyond, the king's watch, on a clear
## night now and then, a slow light waking on the fallen stone king's brow; and the angel lights in the Weeping
## Garden every third dry night, small pale lights drifting among the weathered angels; on the high plateau north
## of it, the delvers at work in their dig by day when it is dry, and their fire lit in the camp of an evening;
## the night watch, every fourth night in the small hours, three lights going slowly along the line of stone
## guardians on the Watchers Ridge; and the drowned hand, on a clear night now and then, a pale light gathering
## in the palm of the giant stone hand that rises from Hand Mere; in the high fells beyond, the kings' vigil, every
## third night near midnight, a pale light going slowly along the rows of tombs at the Kings' Rest; the star
## motes, small lights rising and drifting among the standing stones of the Star Court on clear nights; the
## mourners' candles, every seventh evening, candles burning at the knees of the stone mourners on their fell; and
## the lions' eyes, on a clear night now and then, a light waking in the eyes of the two stone lions at Lions Tarn;
## and in the lost mansion's park on the south-east edge, the watchman's round, every other night, one lantern going
## slowly round the paths of God's Acre among the graves; the masons at work in the Masons' Yard by day when it is
## dry; and the gibbet light, now and then in the small hours, pale lights drifting round the old gibbet on Gallows
## Heath; and in the wild valley south of the park, the sawyers at the saw pit in Sawyers' Dell by day when it is
## dry; and south of the kingfisher pool, the glassmakers' furnace at work in Glasshouse Wood every other day; the
## bath house lights, now and then near midnight, pale lights drifting over the hypocaust of the Roman Baths; the
## bell casting in the Bellfounders' Field every fifth night, the furnace and the pit fire burning; and the legion's
## march, every seventh night in the small hours, a line of lanterns going along the old Roman road; and where
## the road ends, the watch fire lit in the Legion Fort every fourth dry night, lamps in the Bone Cave every fifth
## evening where the diggers work late, and every sixth night near midnight the ghosts of the games, pale lights
## circling the sand of the Amphitheatre; and south of the ford, the post rider's lantern going hard down the road
## past the Mansio every fifth night in the small hours, and the falconer flying his hawks on the Hawking Mews
## every other dry morning; and at the priory south of the baths, the monks going round the cloister garth with
## their lanterns at Compline every night, lights among the graves in the Chantry Wood after dark, the dole of
## bread at the almonry every morning, the malt kiln fired every other day at the Malt House, the miller at work
## at the Priory Mill by day, and the wildfowler's fire by his hut on the Crane Marsh every other dry evening; and
## south-west of the priory, candles lit below the anchoress's squint at the Anchorhold every evening, the lamps of
## the priory's fishermen going round the Pike Pool every third dry night, and the masons dressing the millstones in
## the Millstone Delph by day when it is dry; and south of the Lode, someone in the stocks at Stocks Cross one day
## a week, the neighbours gathered round, and the barghest in Barghest Wood every fifth night round midnight, two
## lamp-like eyes coming down the path; and along the south edge below them, a light at the mouth of Hob's cave
## every third night in the small hours, and pale lights going over the Nix Mere every other dry night; and in the
## far south, market day at the Butter Cross one dry morning a week, the miners winding at the bell pit by day,
## and a pale light welling up at the Nymphaeum's spring every fourth clear night; and below them, a lamp at the
## Pest House every other evening, the lightermen's lanterns coming down to the Staithe every other evening, the
## Nine Maidens dancing one clear night in seven, a glow in the great dene hole every fifth night, and the watchman
## going round the Blind House every night; and further south, the fen lantern lit on the tower of the Lantern Tower
## every night from dusk to dawn, a glint going over the coins in the coin tree's log every third clear night, and
## the knappers at work in the Knappers' Yard by day when it is dry; and below the guildhall, the salt boilers' fires
## under the pans at the Salt Springs by day, the carrier's lantern down the Holloway every other evening, and the
## wise woman's candles in her porch every evening; and down in the far fen, the lamps on the lighters at the Hythe
## every evening and the sluice keeper's lantern on his round at the Fen Sluice every other night; and along the
## coast, the cocklers on the Cockle Sands every other dry morning and the lamp in the chapel at Chapel Holm every
## night; and west of the Hythe, the smugglers coming up Smugglers' Lane every third night, the tide miller going
## down at the ebb every other evening and the lamp in the cave at Kettle Cove every third night; and on the south
## shore, the coastguard on his rounds every night, the curiosity hunters on the Fossil Beach every other day and the
## light on the point every night; lights at the wishing well every third evening (`well_lamp`); the shepherds'
## evensong in the Down Chapel one evening in seven (`down_evensong`), the signalmen at the telegraph on Telegraph
## Hill by day (`telegraph_signalling`), a pale light at the Hangman's Stone now and then (`hangman_ghost`) and a
## carter's lantern climbing the Bostal every other evening (`bostal_carter`); and on the sea beach below the
## lighthouse, the lifeboat crew at practice one morning in seven, the boats hauled up the Capstan Beach every
## evening, a fire on the Skerry Point one night in four, and the anglers' lamps at the Fishing Pier every other
## evening; and at the sea's two ends, the sea-king's crew at the Ship Stones one clear night in three, the hob's
## fire under the stones at Hob's Forge every fourth night, the wreckers' lantern along the brink below the Cliff
## Church every fifth night, the mermaid on her rock at Mermaid's Rock one clear night in six, and the gunners at
## drill before the Martello tower every third day; and in the lonely west under the down, the drowned coming up out
## of the sea to the whale's ribs at Whale Bones every fourth night, the hurrying lights up through Crooked Thorns
## every third, the light in the Punchbowl's pool every fifth, the foxfire on the fallen logs of the Foxfire Wood and
## the will-o'-the-wisps over the Pale Carr every night, and the follower on the path through the Walking Willows
## every third night; and on the mountain's east flank, the miners letting the Hush go every fourth dry morning (kind
## `folk`, `work`), the prospectors' fire at Gold Beck on dry evenings (kind `fire`) and the lamp at the Refuge Hut
## every evening (kind `candles`).
##
## An event's hours follow the day's: each end is a clock hour (the night ones, round midnight) or an hour from
## today's sunrise or sunset ("rise+1.5", "set-0.3": daylight.gd, so shorter days in winter bring the evening
## events on earlier and the day's work later; today_hours()). Each fades in and out over RAMP_H at the ends. Walking (a walker to look), an event counts as
## seen once it is under way and you look towards it (within LOOK_DEG of the middle of the view, within its
## `see` metres) for SEE_S: a note comes up, and the journal (finds.gd, Tab) lists the events, which you have
## seen and when to look for the rest. What has been seen is kept in user://events.json.

const SAVE := "user://events.json"
const UPDATE_S := 0.25
const RAMP_H := 0.3
const LOOK_DEG := 30.0
const SEE_S := 1.5
const NOTE_S := 5.0

## id, name, the places (section, x, z in its frame; "lake:NAME" for the middle of that lake's ice), its hours
## ([from, to]: a clock hour, or "rise"/"set" and hours after or before it),
## the weather it needs ("" any, "dry" no rain, "clear" fair only), every how many nights (1 every night), what
## it looks like, how far off it can be seen, and the journal's hint. Optional: "season" (the year's positions,
## seasons.gd, it runs between; it may wrap round past 4), "not_season" (when it does not), "need" ("ice": only
## while still water is frozen hard). A procession may set "count" (lanterns, 7), "speed" (m/s, 0.9), "gap"
## (metres between them, 3.2), "lift" (how high they are carried, 1.15), "pause" (metres of nothing before
## they come round again, 30), "glow" (how big and bright each lantern is, 1) and "warm" (true: candle-yellow
## lanterns, not pale ghost ones). "bounds" and "cheeses" walk or roll along their "path" (section frame) on the ground.
## A "pulse" may set "lift" (metres up: over water, where the ground is the lake's bed). A "forge" may set "smoke" ([x, y, z] off the fire, section frame, that its smoke rises from: a chimney). "maypole" takes "count" dancers round a
## pole whose ribbons hang from "top" metres; "folk" takes "count" people at "scale" (the rigged villagers, in turn,
## or plain figures where they are not imported), "mode" "work" (at their "spots", [x, z] off the middle, turned to it,
## playing "anim", default "Farm_Harvest", with a basket each unless "basket" is false) or "play" (jogging about within
## `size` metres; "kites" of them fly kites). "drove" takes "count" cattle
## and two drovers along its "path" (section frame), "gap" metres apart at "speed", "pause" metres between droves.
## Every kind's people (folk, supper, carols, fair, bounds, cheeses, maypole, drove) are the rigged villagers, in turn,
## each looping an animation that fits what it does (`_body`), or plain figures where they are not imported.
## The way the kites fly (down the wind, world frame).
const KITE_WIND := Vector3(0.8, 0.0, 0.6)

const EVENTS := [
	{"id": "bonfire", "name": "The bonfire on Bonfire Hill", "at": [["bonfire_hill", -2.0, -5.0]],
		"hours": ["set+0.8", 1.5], "weather": "dry", "every": 3, "kind": "fire", "size": 2.2, "see": 160.0,
		"not_season": Vector2(2.3, 2.6), "hint": "Lit after dusk, every third night, if it is dry."},
	{"id": "beacons", "name": "The beacons lit", "at": [["watch_tower", 12.5, -11.0], ["beacon_hill", -3.0, 3.0],
			["hill_fort", 3.5, -5.0]],
		"hours": ["set+1", "set+3"], "weather": "dry", "every": 1, "kind": "fire", "size": 1.4, "see": 400.0,
		"hint": "Fires on the high places, for two hours after dark on dry nights."},
	{"id": "bloomery", "name": "The bloomery at work", "at": [["bloomery", -6.0, -9.0], ["bloomery", -1.0, -10.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "forge", "size": 0.7, "see": 50.0,
		"hint": "The ironworkers keep their furnaces going by day, but not in the rain."},
	{"id": "star", "name": "The star wakes", "at": [["starfall", 8.0, 0.0]],
		"hours": [22.0, 3.0], "weather": "clear", "every": 1, "kind": "pulse", "size": 1.0, "see": 90.0,
		"hint": "On clear nights, around midnight, where the star fell."},
	{"id": "fairy_dance", "name": "The fairy dance", "at": [["fairy_ring", -12.03, 6.98]],
		"hours": [23.0, 1.0], "weather": "dry", "every": 1, "kind": "dance", "size": 3.4, "see": 40.0,
		"hint": "In the ring of toadstools near midnight, when it is dry."},
	{"id": "procession", "name": "The procession on the Corpse Road", "at": [["corpse_road", 0.0, 0.0]],
		"hours": [0.0, 2.0], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 45.0,
		"path": [[-24, -6], [-14, -4], [-4, -1], [6, 4], [14, 8], [24, 12]],
		"hint": "Past midnight, along the old coffin way."},
	{"id": "dawn", "name": "Dawn at the Stone Circle", "at": [["stone_circle", -12.5, -6.0]],
		"hours": ["rise-0.2", "rise+1.3"], "weather": "clear", "every": 1, "kind": "dawn", "size": 6.5, "see": 60.0,
		"hint": "At sunrise, on a clear morning."},
	{"id": "lambing", "name": "Lambing at the sheepfold", "at": [["sheepfold", 13.7, 7.5]],
		"hours": ["rise+1.5", "set-1.5"], "weather": "", "every": 1, "kind": "lambs", "size": 3.6, "see": 45.0,
		"season": Vector2(0.15, 0.85), "hint": "In spring, by day: new lambs at the round fold on the upland pasture."},
	{"id": "haymaking", "name": "Haymaking", "at": [["hay_meadow", 0.0, -9.0]],
		"hours": ["rise+4", "set-1.5"], "weather": "dry", "every": 1, "kind": "hay", "size": 11.0, "see": 70.0,
		"season": Vector2(1.2, 1.9), "hint": "In high summer, on dry days: the hay cut and piled up in the hay meadows."},
	{"id": "harvest_supper", "name": "The harvest supper", "at": [["tithe_barn", 4.5, -3.0]],
		"hours": ["set-1.2", "set+2.8"], "weather": "dry", "every": 1, "kind": "supper", "size": 7.0, "see": 60.0,
		"season": Vector2(1.85, 2.3), "hint": "At summer's end, of an evening: tables set out before the tithe barn."},
	{"id": "bonfire_night", "name": "Bonfire night", "at": [["bonfire_hill", -2.0, -5.0]],
		"hours": ["set+0.2", "set+5"], "weather": "dry", "every": 1, "kind": "fireworks", "size": 2.8, "see": 500.0,
		"season": Vector2(2.3, 2.6), "hint": "One week in autumn, after dark: the great bonfire and rockets over Bonfire Hill."},
	{"id": "carols", "name": "The carol singers", "at": [["clock_cross", 6.5, 3.8]],
		"hours": ["set-0.3", "set+3.7"], "weather": "", "every": 1, "kind": "carols", "size": 1.3, "see": 40.0,
		"season": Vector2(3.1, 3.95), "hint": "On winter evenings, round the lamp on the green at Clock Cross."},
	{"id": "frost_fair", "name": "The frost fair", "at": [["lake:mill_pond", 0.0, 0.0]],
		"hours": ["rise+1.75", "set-0.75"], "weather": "", "every": 1, "kind": "fair", "size": 9.0, "see": 120.0,
		"season": Vector2(3.1, 3.95), "need": "ice",
		"hint": "In deep winter, when the mill pond freezes hard, by day: braziers, booths and skaters on the ice."},
	{"id": "lantern_men", "name": "The lantern men on the moss", "at": [["lantern_moss", -3.0, 1.0]],
		"hours": ["set+1.2", 3.0], "weather": "", "every": 1, "kind": "wisps", "size": 9.0, "see": 70.0,
		"hint": "At night, out over the bog between the knolls south of the church."},
	{"id": "green_lanterns", "name": "Lanterns on the bowling green", "at": [["bowling_green", 2.0, -2.5]],
		"hours": ["set-1", "set+2"], "weather": "dry", "every": 7, "kind": "supper", "size": 6.0, "see": 60.0,
		"season": Vector2(0.9, 1.8), "hint": "On a summer evening, once a week, when it is dry: the club sits out on the green."},
	{"id": "all_souls", "name": "All Souls in the lych yard", "at": [["lych_yard", -7.0, -3.0]],
		"hours": ["set-0.3", "set+4"], "weather": "", "every": 1, "kind": "candles", "size": 8.0, "see": 50.0,
		"season": Vector2(2.2, 2.45), "hint": "For a few evenings in late autumn: candles on the graves below the church."},
	{"id": "well_dressing", "name": "The well dressing at Ladywell", "at": [["ladywell", -6.5, 3.5]],
		"hours": ["set-0.5", "set+3"], "weather": "", "every": 1, "kind": "candles", "size": 3.5, "see": 40.0,
		"season": Vector2(0.85, 1.05), "hint": "As spring turns to summer, of an evening: the holy well dressed with candles."},
	{"id": "midsummer_dawn", "name": "Midsummer sunrise at the Hoarstone", "at": [["hoarstone_down", 1.5, -11.0]],
		"hours": ["rise-0.2", "rise+1.3"], "weather": "clear", "every": 1, "kind": "dawn", "size": 5.0, "see": 60.0,
		"season": Vector2(1.4, 1.6), "hint": "At midsummer, at sunrise on a clear morning: the dolmen on the down."},
	{"id": "lammas_fair", "name": "The Lammas fair", "at": [["lammas_field", 3.0, -8.0]],
		"hours": ["rise+1.75", "set-0.5"], "weather": "dry", "every": 1, "kind": "fair", "size": 7.0, "see": 120.0,
		"season": Vector2(1.6, 1.8), "hint": "At Lammas, as the harvest begins, by day: the fair on the field south of the allotments."},
	{"id": "stag_light", "name": "The stag's midwinter light", "at": [["stag_summit", 8.0, -19.0]],
		"hours": [22.0, 2.0], "weather": "clear", "every": 1, "kind": "pulse", "size": 6.0, "see": 300.0,
		"season": Vector2(3.4, 3.6), "hint": "Round midwinter, on clear nights near midnight: up the Stag Stair to the summit, or watch from below."},
	{"id": "highwayman", "name": "The highwayman's lantern", "at": [["rogues_hollow", 0.0, 7.0]],
		"hours": [0.5, 3.0], "weather": "", "every": 3, "kind": "procession", "size": 1.0, "see": 70.0,
		"count": 1, "speed": 6.5, "lift": 2.1, "pause": 160.0,
		"path": [[-24, 4], [-14, 6], [-4, 8], [6, 6], [14, 3], [24, 2]],
		"hint": "Some nights, in the small hours, on the old coach road through Rogue's Hollow."},
	{"id": "beating_bounds", "name": "Beating the bounds", "at": [["mark_oak", -5.0, 3.0]],
		"hours": ["rise+2", "rise+6"], "weather": "dry", "every": 1, "kind": "bounds", "size": 1.0, "see": 60.0,
		"season": Vector2(0.75, 0.95),
		"path": [[-19.5, 21], [-15, 16.5], [-10.5, 12], [-6, 7.5], [-5.5, 0.5], [-6.8, -4.0], [-3.5, 1.6], [1, 2],
			[4.5, -0.2], [5.5, -3.5], [8, 7.8], [-2, 4.5], [-12, 1], [-17, 11], [-19.5, 21]],
		"hint": "At Rogationtide, late in spring, of a morning when it is dry: the parish walks its bounds round the Mark Oak."},
	{"id": "cheese_rolling", "name": "The cheese rolling", "at": [["cheese_hill", 13.0, -6.5]],
		"hours": ["rise+3", "rise+7"], "weather": "dry", "every": 1, "kind": "cheeses", "size": 1.0, "see": 90.0,
		"season": Vector2(0.95, 1.15), "path": [[5, -4], [21, -9]],
		"hint": "At Whitsun, by day when it is dry: cheeses bowled down Cheese Hill south of Nether Cross, and the young men after them."},
	{"id": "candlemas", "name": "Candlemas at the Lazar House", "at": [["lazar_house", -10.0, -6.0]],
		"hours": ["set-0.3", "set+3.5"], "weather": "", "every": 1, "kind": "candles", "size": 6.0, "see": 50.0,
		"season": Vector2(3.85, 4.05),
		"hint": "At Candlemas, as winter wanes, of an evening: candles in the old spital chapel by the mill brook's spring."},
	{"id": "maypole_dance", "name": "Dancing the maypole", "at": [["maypole_green", -6.0, 9.0]],
		"hours": ["rise+3", "set-2"], "weather": "dry", "every": 1, "kind": "maypole", "size": 4.0, "see": 70.0,
		"season": Vector2(0.62, 0.78), "count": 8, "top": 6.2,
		"hint": "At May Day, by day when it is dry: the ribbons danced round the maypole on the green below the windmill."},
	{"id": "lavender_harvest", "name": "The lavender harvest", "at": [["lavender_still", 12.0, -14.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 70.0,
		"season": Vector2(1.35, 1.6), "count": 7, "scale": 1.0, "mode": "work",
		"spots": [[-7.8, -5.6], [-4.2, -2.4], [-0.6, -5.6], [3.0, -0.8], [6.6, -4.0], [-2.4, 2.4], [4.8, 4.0]],
		"hint": "At midsummer, by day when it is dry: the field below the topiary cottage cut for the still."},
	{"id": "yew_lights", "name": "Midsummer Eve at the Seven Yews", "at": [["seven_yews", 0.0, -4.0]],
		"hours": [22.5, 1.5], "weather": "", "every": 1, "kind": "wisps", "size": 5.5, "see": 60.0,
		"season": Vector2(1.44, 1.56),
		"hint": "On Midsummer Eve, late at night: inside the ring of yews on the knoll above the maypole green."},
	{"id": "hop_picking", "name": "Hop picking", "at": [["oast_farm", -15.0, -8.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 70.0,
		"season": Vector2(1.8, 2.05), "count": 9, "scale": 1.0, "mode": "work",
		"spots": [[-5.75, -8.0], [-3.25, -6.7], [-0.75, -9.3], [1.75, -4.1], [-5.75, -1.5], [-3.25, 2.4],
			[-0.75, 1.1], [1.75, 5.0], [4.25, -3.0]],
		"hint": "At summer's end, by day when it is dry: the pickers in the hop garden below the windmill hill."},
	{"id": "kiln_firing", "name": "The kiln fired", "at": [["brickfield", 4.0, -9.3]],
		"hours": ["set+0.3", 5.0], "weather": "", "every": 3, "kind": "forge", "size": 0.9, "see": 160.0, "smoke": [0.0, 9.6, -2.7],
		"hint": "Every third night, after dark: the bottle kiln at the brickfield on the coach road west of Rogue's Hollow."},
	{"id": "school_break", "name": "Break at the dame school", "at": [["dame_school", 8.0, -12.0]],
		"hours": ["rise+3.2", "rise+3.7"], "weather": "dry", "every": 1, "kind": "folk", "size": 4.6, "see": 50.0,
		"count": 8, "scale": 0.68, "mode": "play",
		"hint": "Of a dry morning, for half an hour: the children let out into the yard of the little school by the pond."},
	{"id": "flitting", "name": "The flitting to the shieling", "at": [["shieling", -10.0, 0.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "drove", "size": 1.0, "see": 80.0,
		"season": Vector2(0.66, 0.82), "count": 6, "gap": 3.2, "speed": 0.8, "pause": 30.0,
		"path": [[-23.5, 0.4], [-12, -0.6], [-2, -1.8], [6, -5], [10, -16], [6, -21]],
		"hint": "At Beltane, as spring turns to summer, by day when it is dry: the cattle driven up to the summer huts above the loch."},
	{"id": "drovers_tryst", "name": "Drovers at the Kingshouse", "at": [["kingshouse", -12.0, 0.0]],
		"hours": ["set-1", "set+3"], "weather": "dry", "every": 1, "kind": "supper", "size": 6.0, "see": 60.0,
		"season": Vector2(2.0, 2.3), "hint": "In autumn, of an evening when it is dry: the drovers at their supper before the lonely inn on the high road."},
	{"id": "still_running", "name": "The still running", "at": [["smugglers_bothy", -7.2, -0.6]],
		"hours": ["set+1", 3.5], "weather": "", "every": 2, "kind": "forge", "size": 0.5, "see": 60.0,
		"hint": "Every other night, after dark: a fire in the hidden fold above the loch, where the bothy is."},
	{"id": "peat_cutting", "name": "Cutting the peats", "at": [["peat_banks", 12.0, -2.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 70.0,
		"season": Vector2(0.35, 0.62), "count": 6, "scale": 1.0, "mode": "work",
		"spots": [[-2.6, -12.0], [-2.2, -2.0], [-2.6, 8.0], [4.4, -9.0], [4.6, 2.0], [-2.4, 13.0]],
		"hint": "In spring, by day when it is dry: the peats cut on the moss under the mountain, beyond the falls."},
	{"id": "stone_lifting", "name": "Trying the lifting stones", "at": [["lifting_stones", -9.0, 0.0]],
		"hours": ["rise+3", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(1.7, 1.88), "count": 6, "scale": 1.0, "mode": "work",
		"spots": [[1.6, -5.0], [1.4, -2.6], [1.2, 0.0], [1.4, 2.8], [1.8, 5.8], [-2.2, 0.4]],
		"hint": "At the summer's end gathering, by day when it is dry: the lads trying the stones on the pass between the corrie and the loch."},
	{"id": "samhain_fire", "name": "The Samhain fire at the broch", "at": [["broch_knowe", -1.9, -0.05]],
		"hours": ["set+0.3", 23.5], "weather": "dry", "every": 1, "kind": "fire", "size": 1.8, "see": 300.0,
		"season": Vector2(2.36, 2.48), "hint": "At Samhain, as autumn ends, after dark when it is dry: the fire before the old broch on its knoll above the loch."},
	{"id": "travellers_fire", "name": "The travellers' fire", "at": [["travellers_camp", 6.0, -12.0]],
		"hours": ["set-0.5", 23.5], "weather": "dry", "every": 1, "kind": "fire", "size": 1.1, "see": 90.0,
		"season": Vector2(0.6, 2.4), "hint": "From spring to autumn, of an evening when it is dry: the fire among the painted wagons on the common above the hop garden."},
	{"id": "shearing", "name": "Shearing at the fold", "at": [["shearing_fold", 14.0, 1.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(1.0, 1.25), "count": 6, "scale": 1.0, "mode": "work",
		"spots": [[-3.5, -5.0], [-3.0, 2.0], [-4.5, 6.0], [3.0, -4.0], [3.5, 3.0], [4.5, 7.0]],
		"hint": "In early summer, by day when it is dry: the flocks shorn in the hurdle pens west of the oast farm."},
	{"id": "baking_day", "name": "Baking day", "at": [["bakehouse", 6.5, 7.0]],
		"hours": ["rise+0.5", "rise+5"], "weather": "", "every": 7, "kind": "forge", "size": 0.6, "see": 60.0,
		"smoke": [0.0, 2.3, 0.0],
		"hint": "Once a week, of a morning: the great oven fired at the bakehouse at the lane end west of the yews."},
	{"id": "gleaning", "name": "Gleaning", "at": [["gleaners_field", -8.0, 0.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 70.0,
		"season": Vector2(1.9, 2.1), "count": 7, "scale": 1.0, "mode": "work",
		"spots": [[-1.5, 0.0], [-4.5, -4.0], [1.5, 4.0], [-7.5, 8.0], [4.5, -8.0], [-1.5, -12.0], [-7.5, -4.0]],
		"hint": "At harvest, by day when it is dry: the gleaners among the stooks in the cornfield south of the cooper's yard."},
	{"id": "glow_worms", "name": "Glow-worms in the lane", "at": [["glowworm_lane", 0.0, 0.0]],
		"hours": ["set+1", 1.0], "weather": "", "every": 1, "kind": "wisps", "size": 10.0, "see": 50.0,
		"season": Vector2(1.2, 1.7), "hint": "On summer nights: little lights along the banks of the sunken lane under the ducking pond."},
	{"id": "mummers", "name": "The mummers' play", "at": [["mummers_green", 9.0, 9.0]],
		"hours": ["set-0.5", "set+3"], "weather": "dry", "every": 1, "kind": "folk", "size": 4.5, "see": 50.0,
		"season": Vector2(3.45, 3.62), "count": 6, "scale": 1.0, "mode": "play",
		"hint": "At Christmas, of an evening when it is dry: the mummers on the green by the alehouse above the ferry pool."},
	{"id": "maze_running", "name": "Running the maze", "at": [["turf_maze", 4.0, 6.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 8.0, "see": 60.0,
		"season": Vector2(0.38, 0.52), "count": 8, "scale": 0.72, "mode": "play",
		"hint": "At Easter, by day when it is dry: the young folk running the turf maze on its rise above the Lode."},
	{"id": "dyeing_day", "name": "The vats fired", "at": [["dyers_yard", -12.0, -8.0], ["dyers_yard", -5.0, -8.0]],
		"hours": ["rise+1", "set-1"], "weather": "", "every": 3, "kind": "forge", "size": 0.5, "see": 60.0,
		"hint": "Every third day: the fires under the vats at the dyers' yard on the lane above the Lode."},
	{"id": "hurdle_making", "name": "Hurdle making", "at": [["hurdle_copse", -1.0, -3.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(3.1, 3.95), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-3.5, -3.5], [3.5, -3.5], [4.5, 2.5], [-4.5, 3.5]],
		"hint": "Through the winter, by day when it is dry: the hurdle makers in their clearing in the copse above the tannery."},
	{"id": "eel_lanterns", "name": "The eel men's lanterns", "at": [["eel_weir", 0.0, 4.0]],
		"hours": ["set+1", 2.0], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 60.0,
		"season": Vector2(2.1, 2.5), "count": 3, "speed": 0.35, "gap": 6.0, "lift": 0.9, "pause": 25.0,
		"path": [[20, 1.5], [10, 3.5], [0, 4.5], [-10, 5.0], [-22, 4.5]],
		"hint": "On dark autumn nights: the eel men going along the Lode by the weir with their lanterns."},
	{"id": "washing_day", "name": "Washing day", "at": [["washing_place", 0.0, 2.0]],
		"hours": ["rise+1.5", "rise+6"], "weather": "dry", "every": 7, "kind": "folk", "size": 1.0, "see": 50.0,
		"count": 5, "scale": 1.0, "mode": "work",
		"spots": [[-5.0, 0.6], [-1.0, 0.8], [2.5, 0.8], [5.0, 0.4], [1.5, -16.5]],
		"hint": "Once a week, of a dry morning: the washing done at the stones on the Lode above the ferry pool."},
	{"id": "wassail", "name": "Wassailing the orchard", "at": [["cider_orchard", 10.0, 9.0]],
		"hours": ["set-0.2", "set+3"], "weather": "dry", "every": 1, "kind": "procession", "size": 1.0, "see": 60.0,
		"season": Vector2(3.62, 3.72), "count": 7, "speed": 0.6, "gap": 2.6, "lift": 1.2, "pause": 18.0,
		"path": [[-4, 6.6], [8, 6.8], [22, 6.8], [22.5, 11.4], [10, 11.4], [-2, 11.4], [-6, 16.2], [10, 16.2], [22, 16.2]],
		"hint": "At Twelfth Night, of an evening when it is dry: lanterns among the apple trees of the cider orchard below Windy Knoll."},
	{"id": "charcoal_burning", "name": "The clamp burning", "at": [["charcoal_wood", -8.0, -17.0]],
		"hours": ["set-1", "rise+1"], "weather": "", "every": 3, "kind": "forge", "size": 0.6, "see": 70.0,
		"smoke": [0.0, 1.8, 0.0],
		"hint": "Every third night: the charcoal clamp smouldering in the burners' clearing in Charcoal Wood."},
	{"id": "cairn_dawn", "name": "Midwinter dawn at the Long Cairn", "at": [["long_cairn", 7.4, -0.4]],
		"hours": ["rise-0.2", "rise+1.3"], "weather": "clear", "every": 1, "kind": "dawn", "size": 5.0, "see": 80.0,
		"season": Vector2(3.42, 3.58),
		"hint": "At midwinter, at sunrise on a clear morning: the long cairn on the ridge of the wild fells north of Eagle Crag."},
	{"id": "moss_lights", "name": "The bog lights on Cotton Moss", "at": [["cotton_moss", -2.0, 4.0]],
		"hours": ["set+1.5", 2.0], "weather": "", "every": 1, "kind": "wisps", "size": 9.0, "see": 60.0,
		"season": Vector2(2.0, 2.9),
		"hint": "On autumn nights: out over the black pools of the bog below the fells, north of Buzzard Scar."},
	{"id": "white_hind", "name": "The white hind", "at": [["hind_fell", -4.0, 8.0]],
		"hours": [23.0, 2.0], "weather": "clear", "every": 7, "kind": "pulse", "size": 1.2, "see": 120.0,
		"hint": "On a clear night, once in a while, near midnight: a pale light among the boulders of the Hind Fell."},
	{"id": "moonbow", "name": "The moonbow at High Force", "at": [["high_force", 2.0, -14.0]],
		"hours": [22.5, 1.5], "weather": "clear", "every": 4, "kind": "pulse", "size": 2.5, "see": 80.0,
		"hint": "On a clear night now and then, round midnight: in the spray of the waterfall under the mountain's north face."},
	{"id": "grey_lady", "name": "The grey lady", "at": [["peel_ruin", 7.0, -2.0]],
		"hours": [23.0, 1.5], "weather": "", "every": 5, "kind": "procession", "size": 1.0, "see": 90.0,
		"count": 1, "speed": 0.35, "lift": 11.0, "pause": 0.0,
		"path": [[12.1, -2.0], [10.6, 1.6], [7.0, 3.1], [3.4, 1.6], [1.9, -2.0], [3.4, -5.6], [7.0, -7.1], [10.6, -5.6], [12.1, -2.0]],
		"hint": "Some nights, near midnight: on the broken top of the ruined pele tower east of Beaver Mere."},
	{"id": "frost_dawn", "name": "Hoar frost at sunrise", "at": [["frost_hollow", -8.0, -10.0]],
		"hours": ["rise-0.2", "rise+1.2"], "weather": "clear", "every": 2, "kind": "dawn", "size": 9.0, "see": 70.0,
		"season": Vector2(2.9, 3.95),
		"hint": "On a clear winter morning, at sunrise: down in the Frost Hollow at the mountain's foot."},
	{"id": "knockers", "name": "The knockers", "at": [["engine_house", 2.5, 4.5]],
		"hours": ["set+1.5", 2.0], "weather": "", "every": 3, "kind": "wisps", "size": 3.5, "see": 60.0,
		"hint": "Every few nights, after dark: round the old shaft by the ruined engine house north of Raven Rigg."},
	{"id": "drowned_bell", "name": "The drowned bell", "at": [["drowned_hamlet", -4.0, 4.0]],
		"hours": [23.0, 2.0], "weather": "dry", "every": 6, "kind": "procession", "size": 1.0, "see": 120.0,
		"count": 1, "speed": 0.3, "lift": 11.0, "pause": 0.0,
		"path": [[-0.6, 4.0], [-1.6, 6.4], [-4.0, 7.4], [-6.4, 6.4], [-7.4, 4.0], [-6.4, 1.6], [-4.0, 0.6], [-1.6, 1.6], [-0.6, 4.0]],
		"hint": "Now and then on a still night, near midnight: in the church tower standing out in the drowned mere."},
	{"id": "hermit_fire", "name": "The hermit's fire", "at": [["wildcat_wood", -15.0, -6.0]],
		"hours": ["set-0.3", 23.5], "weather": "dry", "every": 4, "kind": "fire", "size": 0.6, "see": 60.0,
		"hint": "Some evenings when it is dry: in the ruined hermit's cell, deep in Wildcat Wood north of Owl Wood."},
	{"id": "kings_watch", "name": "The king's watch", "at": [["fallen_king", 7.0, -2.0]],
		"hours": [22.0, 2.0], "weather": "clear", "every": 5, "kind": "pulse", "size": 2.5, "see": 120.0,
		"hint": "On a clear night now and then: on the fallen stone king in the lost realm north of Wildcat Wood."},
	{"id": "angel_lights", "name": "The angel lights", "at": [["weeping_garden", -6.0, 2.0]],
		"hours": ["set+1.0", 1.5], "weather": "dry", "every": 3, "kind": "wisps", "size": 9.0, "see": 60.0,
		"hint": "Every few dry nights: among the stone angels in the Weeping Garden, the walled garden gone wild."},
	{"id": "temple_dawn", "name": "Midsummer dawn at the temple", "at": [["temple_hill", 2.0, -2.0]],
		"hours": ["rise-0.2", "rise+1.2"], "weather": "clear", "every": 1, "kind": "dawn", "size": 10.0, "see": 90.0,
		"season": Vector2(1.4, 1.6),
		"hint": "On a clear midsummer morning, at sunrise: among the broken columns on Temple Hill."},
	{"id": "delvers_dig", "name": "The delvers at their dig", "at": [["delvers_camp", -13.0, -6.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 4, "scale": 1.0, "mode": "work", "spots": [[-2.6, 0.4], [2.2, -1.6], [0.6, 2.6], [3.0, 1.6]],
		"hint": "By day when it is dry: in the trench up the slope from the delvers' camp, on the plateau north of the yew hollow."},
	{"id": "delvers_fire", "name": "The delvers' fire", "at": [["delvers_camp", -3.0, 9.0]],
		"hours": ["set-0.5", 23.0], "weather": "dry", "every": 1, "kind": "fire", "size": 0.9, "see": 80.0,
		"hint": "Of an evening when it is dry: among the tents of the delvers' camp under the northern fells."},
	{"id": "night_watch", "name": "The night watch", "at": [["watchers_ridge", 0.0, -1.0]],
		"hours": [23.5, 3.0], "weather": "", "every": 4, "kind": "procession", "size": 1.0, "see": 120.0,
		"count": 3, "speed": 0.5, "gap": 5.0, "lift": 1.4, "pause": 12.0,
		"path": [[-18.0, -1.0], [18.0, -1.0], [18.0, -2.0], [-18.0, -2.0], [-18.0, -1.0]],
		"hint": "Every few nights, in the small hours: along the line of stone guardians on the Watchers Ridge."},
	{"id": "drowned_hand", "name": "The drowned hand", "at": [["hand_mere", -2.0, 2.0]],
		"hours": [22.5, 2.0], "weather": "clear", "every": 5, "kind": "pulse", "size": 1.5, "see": 120.0, "lift": 2.6,
		"hint": "On a clear night now and then: in the palm of the giant stone hand rising from Hand Mere, under the Beacon Scar."},
	{"id": "kings_vigil", "name": "The kings' vigil", "at": [["kings_rest", 12.0, 10.0]],
		"hours": [23.0, 2.5], "weather": "", "every": 3, "kind": "procession", "size": 1.0, "see": 90.0,
		"count": 1, "speed": 0.4, "gap": 4.0, "lift": 1.2, "pause": 20.0,
		"path": [[4.5, 10.0], [19.5, 10.0], [19.5, 10.6], [4.5, 10.6], [4.5, 10.0]],
		"hint": "Every third night, near midnight: between the rows of stone tombs at the Kings' Rest, above the aqueduct glen."},
	{"id": "star_motes", "name": "The star motes", "at": [["star_court", 1.0, 5.0]],
		"hours": ["set+1.5", 3.0], "weather": "clear", "every": 2, "kind": "wisps", "size": 10.0, "see": 90.0,
		"hint": "On clear nights, every other one: among the standing stones round the bronze sphere on the Star Court."},
	{"id": "mourners_candles", "name": "The mourners' candles", "at": [["mourners_fell", 6.0, -4.0]],
		"hours": ["set-0.3", "set+4"], "weather": "", "every": 7, "kind": "candles", "size": 6.5, "see": 60.0,
		"hint": "One evening in seven: at the knees of the stone mourners kneeling round the dolmen on the Mourners' Fell."},
	{"id": "colossus_dawn", "name": "Midsummer dawn at the colossus", "at": [["broken_colossus", -5.0, -5.0]],
		"hours": ["rise-0.2", "rise+1.2"], "weather": "clear", "every": 1, "kind": "dawn", "size": 9.0, "see": 90.0,
		"season": Vector2(1.4, 1.6),
		"hint": "On a clear midsummer morning, at sunrise: between the legs of the broken colossus, above Rime Gill."},
	{"id": "lions_eyes", "name": "The lions' eyes", "at": [["lions_tarn", -4.5, -11.5], ["lions_tarn", 4.5, -11.5]],
		"hours": [22.5, 2.0], "weather": "clear", "every": 6, "kind": "pulse", "size": 0.6, "see": 90.0, "lift": 1.2,
		"hint": "On a clear night now and then: in the eyes of the two stone lions keeping the shore of Lions Tarn."},
	{"id": "watchmans_round", "name": "The watchman's round", "at": [["gods_acre", -1.0, 0.0]],
		"hours": [22.0, 4.0], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 70.0,
		"count": 1, "speed": 0.5, "gap": 4.0, "lift": 1.1, "pause": 25.0,
		"path": [[-10.6, -9.6], [-8, -13], [-3, -6], [-2.5, -3], [8, -6], [16, -5], [16, 14], [2, 14], [-1, 6],
			[-3, -6], [-8, -13], [-10.6, -9.6]],
		"hint": "Every other night, late: a lantern going round among the graves of God's Acre, below the sunken garden."},
	{"id": "masons_work", "name": "The masons at work", "at": [["masons_yard", 2.0, 12.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 3, "scale": 1.0, "mode": "work", "spots": [[2.0, -1.4], [-3.0, 1.6], [6.5, 2.6]],
		"hint": "By day when it is dry: cutting headstones in the Masons' Yard by the old drive, east of the topiary cottage."},
	{"id": "temple_lanterns", "name": "The temple lanterns", "at": [["temple_mere", 15.0, 0.0]],
		"hours": ["set-0.2", "set+3"], "weather": "dry", "every": 1, "kind": "procession", "size": 1.0, "see": 80.0,
		"season": Vector2(1.4, 1.6), "count": 9, "speed": 0.5, "gap": 3.0, "lift": 1.2, "pause": 24.0,
		"path": [[14, 23], [16, 14], [18.5, 3], [14.6, 2.3], [18.5, 3], [16.4, -4.5], [9.4, -4.5], [4.6, -4.5]],
		"hint": "On midsummer evenings when it is dry: lanterns round the shore of Temple Mere and out along the landing."},
	{"id": "gibbet_light", "name": "The gibbet light", "at": [["gallows_heath", 5.5, 6.5]],
		"hours": [0.5, 3.5], "weather": "", "every": 5, "kind": "wisps", "size": 3.0, "see": 70.0,
		"hint": "Now and then in the small hours: round the old gibbet at the crossways on Gallows Heath."},
	{"id": "sawyers_work", "name": "The sawyers at the pit", "at": [["sawyers_dell", -3.0, -13.5]],
		"hours": ["rise+1.5", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"count": 2, "scale": 1.0, "mode": "work", "spots": [[-1.6, 1.4], [1.8, -1.3]],
		"hint": "By day when it is dry: sawing planks at the saw pit in Sawyers' Dell, in the oakwood south of the masons' yard."},
	{"id": "shepherds_watch", "name": "The shepherds' watch", "at": [["shepherds_bield", 11.0, -5.5]],
		"hours": ["set+0.5", 1.0], "weather": "dry", "every": 1, "kind": "fire", "size": 0.9, "see": 160.0,
		"season": Vector2(3.8, 0.6),
		"hint": "At lambing time, late winter into spring, of a dry night: the shepherds' fire in the bield on the high pasture."},
	{"id": "glassmaking", "name": "The glass furnace", "at": [["glasshouse_wood", -1.0, -13.5]],
		"hours": ["rise+1", "set-1"], "weather": "", "every": 2, "kind": "forge", "size": 0.6, "see": 60.0,
		"smoke": [0.0, 2.8, 0.0],
		"hint": "Every other day: the glassmakers' furnace fired in its clearing in Glasshouse Wood, west of the cherry garth."},
	{"id": "cherry_fair", "name": "The cherry fair", "at": [["cherry_garth", 10.5, 11.0]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 6.0, "see": 60.0,
		"season": Vector2(1.3, 1.55), "count": 8, "scale": 0.85, "mode": "play",
		"hint": "At midsummer, by day when it is dry: the fair among the cherry trees in the garth by the kingfisher pool."},
	{"id": "hedge_laying", "name": "Hedge laying", "at": [["hedgers_closes", 10.0, -9.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(2.6, 3.3), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-1.6, -3.5], [-1.4, 0.5], [2.5, -1.5]],
		"hint": "As autumn turns to winter, by day when it is dry: laying the new hedge in the Hedgers' Closes south of the glasshouse wood."},
	{"id": "bath_lights", "name": "The bath house lights", "at": [["roman_baths", 5.0, -9.0]],
		"hours": [23.0, 3.0], "weather": "", "every": 4, "kind": "wisps", "size": 4.0, "see": 60.0,
		"hint": "Now and then near midnight: over the old tile pillars of the Roman Baths, south-west of the kingfisher pool."},
	{"id": "mithras_candles", "name": "The unconquered sun", "at": [["mithraeum", 0.0, -12.5]],
		"hours": ["set+0.5", "set+5"], "weather": "", "every": 1, "kind": "candles", "size": 3.0, "see": 50.0,
		"season": Vector2(3.45, 3.62),
		"hint": "At Christmas, of an evening: in the sunken nave of the Mithraeum, in its ring of yews south of the kingfisher pool."},
	{"id": "bell_casting", "name": "Casting the bell", "at": [["bellfounders_field", -6.5, -13.5], ["bellfounders_field", -1.4, -10.3]],
		"hours": ["set", "set+4"], "weather": "", "every": 5, "kind": "forge", "size": 0.7, "see": 90.0,
		"hint": "Every fifth night, after sunset: the furnace and the pit fire burning in the Bellfounders' Field, east of the Mithraeum."},
	{"id": "legion_march", "name": "The legion's march", "at": [["legion_road", 7.0, 9.0]],
		"hours": [0.5, 3.5], "weather": "", "every": 7, "kind": "procession", "size": 1.0, "see": 100.0,
		"count": 8, "speed": 0.7, "gap": 2.5, "lift": 1.6, "pause": 30.0,
		"path": [[-9.0, 23.0], [0.0, 15.1], [12.0, 4.5], [23.0, -5.1]],
		"hint": "Every seventh night, in the small hours: along the old Roman road over the rise in the south-east."},
	{"id": "bark_peeling", "name": "Bark peeling", "at": [["bark_peelers", 3.0, -12.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.5, 0.95), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-7.5, -1.8], [5.0, -4.3], [7.0, 3.6], [-8.5, 5.0]],
		"hint": "In late spring, by day when it is dry: stripping the felled oaks in the oakwood south of Hazel Gill."},
	{"id": "bodgers_turning", "name": "The bodgers at their lathes", "at": [["bodgers_wood", 6.0, 11.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.3, 2.7), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-5.0, -1.6], [0.5, -2.3], [5.5, -0.2]],
		"hint": "From spring to autumn, by day when it is dry: turning chair legs on the pole lathes in the wood east of the bark peelers."},
	{"id": "cave_lamps", "name": "Lamps in the Bone Cave", "at": [["bone_cave", 4.5, -7.5]],
		"hours": ["set", "set+4"], "weather": "", "every": 5, "kind": "candles", "size": 2.5, "see": 60.0,
		"hint": "Every fifth evening: the diggers working late by lamplight in the cave under the crag, north-east of the fort."},
	{"id": "fort_watch", "name": "The watch fire at the fort", "at": [["legion_fort", -11.0, -9.5]],
		"hours": ["set+1", "set+5"], "weather": "dry", "every": 4, "kind": "fire", "size": 1.4, "see": 200.0,
		"hint": "Every fourth night when it is dry: a fire inside the walls of the Legion Fort, where the old road ends."},
	{"id": "arena_ghosts", "name": "The ghosts of the games", "at": [["amphitheatre", 1.0, 2.0]],
		"hours": [23.0, 1.0], "weather": "", "every": 6, "kind": "dance", "size": 6.0, "see": 60.0,
		"hint": "Every sixth night near midnight: pale lights circling the sand of the old amphitheatre east of the fort."},
	{"id": "michaelmas_drove", "name": "The Michaelmas drove", "at": [["stane_ford", -8.2, 3.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "drove", "size": 1.0, "see": 80.0,
		"season": Vector2(2.3, 2.5), "count": 6, "gap": 3.2, "speed": 0.8, "pause": 30.0,
		"path": [[-10.0, -23.5], [-9.4, -8.0], [-8.2, 3.0], [-7.0, 14.0], [-6.0, 23.5]],
		"hint": "At Michaelmas, by day when it is dry: the cattle driven south down the old road through the ford."},
	{"id": "coracle_lanterns", "name": "The coracle men's lanterns", "at": [["coracle_mere", 0.0, 0.0]],
		"hours": ["set+1", "set+5"], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 80.0,
		"season": Vector2(2.0, 2.9), "count": 3, "speed": 0.35, "gap": 7.0, "lift": 1.6, "pause": 4.0,
		"path": [[2.0, -10.0], [-6.0, -6.0], [-10.0, 2.0], [-4.0, 9.0], [6.0, 7.0], [9.0, -2.0], [2.0, -10.0]],
		"hint": "Every other night in autumn: the fishers out on the Coracle Mere with lanterns, west of the ford."},
	{"id": "clootie_may", "name": "Tying the rags", "at": [["clootie_well", 2.7, -6.8]],
		"hours": ["rise", "rise+4"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(0.62, 0.72), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[0.6, 0.6], [1.9, -0.6], [3.2, 0.9], [1.9, 2.1]],
		"hint": "In May, of a dry morning: tying rags to the old thorn over the spring south of the fort."},
	{"id": "flax_pulling", "name": "Pulling the flax", "at": [["flax_garth", -9.5, 12.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(1.45, 1.68), "count": 5, "scale": 1.0, "mode": "work",
		"spots": [[-3.0, -3.0], [0.0, 0.0], [3.0, 3.0], [-3.0, 3.0], [3.0, -3.0]],
		"hint": "In high summer, by day when it is dry: pulling the flax in the garth in the world's south-east corner."},
	{"id": "post_rider", "name": "The post rider", "at": [["mansio", -5.0, 0.0]],
		"hours": [0.5, 3.0], "weather": "", "every": 5, "kind": "procession", "size": 1.0, "see": 120.0,
		"count": 1, "speed": 6.5, "lift": 2.1, "pause": 120.0,
		"path": [[-6.0, -23.5], [-5.5, -10.0], [-5.0, 4.0], [-4.5, 14.0], [-4.0, 23.5]],
		"hint": "Every fifth night in the small hours: a lantern riding hard down the old road past the Roman inn south of the ford."},
	{"id": "parentalia", "name": "The Parentalia", "at": [["tomb_street", -3.2, 0.0]],
		"hours": ["set-0.3", "set+4"], "weather": "", "every": 1, "kind": "candles", "size": 9.0, "see": 60.0,
		"season": Vector2(3.72, 3.84),
		"hint": "For a few evenings in late winter: candles at the Roman tombs along the road south of the inn."},
	{"id": "cranberry_picking", "name": "Cranberry picking", "at": [["cranberry_moss", 1.0, 5.0]],
		"hours": ["rise+1", "rise+5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(2.25, 2.55), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-3.0, -1.0], [0.5, 1.5], [4.0, -1.5], [7.0, 2.0]],
		"hint": "In autumn, of a dry morning: picking the cranberries on the wet moss west of the coracle mere."},
	{"id": "besom_making", "name": "Making besoms", "at": [["besom_heath", 4.0, 5.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(3.05, 3.6), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[2.6, 1.6], [-2.6, 1.0], [0.6, -1.6]],
		"hint": "In winter, by day when it is dry: the broom squires binding besoms by their hut on the heath south of the mere."},
	{"id": "saffron_picking", "name": "Picking the saffron", "at": [["saffron_close", 0.0, -12.0]],
		"hours": ["rise", "rise+3"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(2.15, 2.4), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-8.0, -2.5], [-3.0, 2.5], [3.0, -3.0], [8.5, 2.0]],
		"hint": "In autumn, at dawn when it is dry: picking the crocuses in the walled close below the rag well."},
	{"id": "mosaic_dig", "name": "The dig at the mosaic", "at": [["mosaic_field", 0.0, -10.5]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(1.2, 1.8), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-3.8, 1.0], [3.6, -1.5], [0.5, 3.8]],
		"hint": "In summer, by day when it is dry: the antiquaries uncovering the Roman floor in the ploughland east of the saffron close."},
	{"id": "hawking", "name": "Flying the hawks", "at": [["hawking_mews", 8.0, 4.0]],
		"hours": ["rise+2", "rise+6"], "weather": "dry", "every": 2, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 2, "scale": 1.0, "mode": "work",
		"spots": [[0.0, 0.0], [3.0, 2.5]],
		"hint": "Every other dry morning: the falconer flying his hawks on the down in the world's south-east corner."},
	{"id": "linen_laying", "name": "Laying the linen", "at": [["bleach_green", 8.0, -9.0]],
		"hours": ["rise+1", "rise+5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.4, 0.8), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-5.0, -6.7], [0.4, -1.5], [5.8, 3.7], [10.0, -4.1]],
		"hint": "In spring, of a dry morning: spreading the linen on the green east of the flax garth."},
	{"id": "compline", "name": "Compline", "at": [["priory", 1.0, 8.0]],
		"hours": ["set+1", "set+2.2"], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 6, "speed": 0.7, "gap": 1.8, "lift": 1.3, "pause": 6.0,
		"path": [[-2.4, 4.6], [4.4, 4.6], [4.4, 11.4], [-2.4, 11.4], [-2.4, 4.6]],
		"hint": "Every night, an hour after sunset: the monks going round the cloister garth with their lanterns at the priory south of the Roman baths."},
	{"id": "chantry_lights", "name": "Lights in the chantry wood", "at": [["chantry_wood", -11.0, 12.0]],
		"hours": ["set+1.5", 2.0], "weather": "", "every": 1, "kind": "wisps", "size": 7.0, "see": 60.0,
		"hint": "After dark: pale lights among the old graves round the chantry chapel in the wood west of the priory."},
	{"id": "alms_dole", "name": "The dole at the almonry", "at": [["priory_gate", -17.0, 1.6]],
		"hours": ["rise+1", "rise+3"], "weather": "", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"count": 5, "scale": 1.0, "mode": "work",
		"spots": [[-3.0, 0.4], [0.0, 1.2], [3.0, 0.4], [5.5, 1.6], [-5.5, 1.4]],
		"hint": "Every morning: the almoner handing out bread to the pilgrims and the poor at the priory gate."},
	{"id": "malting", "name": "The malt kiln fired", "at": [["malt_house", -12.65, -6.7]],
		"hours": ["rise+1", "set+1"], "weather": "", "every": 2, "kind": "forge", "size": 0.8, "see": 120.0,
		"smoke": [0.0, 10.4, 0.0],
		"hint": "Every other day: the kiln drying the malt at the maltings east of the tannery, smoke from its cowl."},
	{"id": "grange_harvest", "name": "Harvest at the grange", "at": [["priory_grange", 14.5, 14.0]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(1.7, 2.1), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-5.0, -4.0], [-1.0, 1.5], [3.0, -2.5], [6.0, 3.0]],
		"hint": "In late summer, by day when it is dry: the lay brothers stooking the corn at the priory's farm below Cheese Hill."},
	{"id": "herb_gathering", "name": "Gathering the herbs", "at": [["infirmary_garth", -12.0, -3.0]],
		"hours": ["rise", "rise+3"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(1.0, 1.8), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-4.6, -7.0], [2.3, 5.0], [4.6, -9.0]],
		"hint": "In summer, at dawn when it is dry: the infirmarer gathering herbs in the walled garth south of the priory."},
	{"id": "milling", "name": "The miller at work", "at": [["priory_mill", -2.0, -2.0]],
		"hours": ["rise+1.5", "set-1.5"], "weather": "", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"count": 2, "scale": 1.0, "mode": "work",
		"spots": [[-1.6, 1.8], [2.8, 0.6]],
		"hint": "By day: the miller and his man carrying sacks at the priory's watermill on the brook."},
	{"id": "wildfowler_fire", "name": "The wildfowler's fire", "at": [["crane_marsh", 16.6, -13.6]],
		"hours": ["set-0.5", "set+3"], "weather": "dry", "every": 2, "kind": "fire", "size": 1.0, "see": 120.0,
		"hint": "Every other dry evening: the wildfowler's fire by his hut above the marsh mere on the world's south edge."},
	{"id": "corpus_play", "name": "The Corpus Christi play", "at": [["pageant_green", -4.5, 11.0]],
		"hours": [10.0, 16.0], "weather": "dry", "every": 1, "kind": "folk", "size": 3.0, "see": 60.0,
		"season": Vector2(1.05, 1.25), "count": 5, "scale": 1.0, "mode": "play",
		"hint": "In early summer, by day when it is dry: the guild's players before their pageant wagon on the green west of the chantry wood."},
	{"id": "camp_ball", "name": "Camp-ball at Shrovetide", "at": [["camping_close", 10.0, 0.0]],
		"hours": [11.0, 16.0], "weather": "dry", "every": 1, "kind": "folk", "size": 14.0, "see": 80.0,
		"season": Vector2(3.88, 4.02), "count": 14, "scale": 1.0, "mode": "play",
		"hint": "At Shrovetide, at winter's end, by day when it is dry: the two villages fighting over the ball on the Camping Close south of Pageant Green."},
	{"id": "anchoress_candle", "name": "Candles at the anchorhold", "at": [["anchorhold", 16.4, -2.3]],
		"hours": ["set-0.3", "set+4"], "weather": "", "every": 1, "kind": "candles", "size": 1.2, "see": 50.0,
		"hint": "Every evening: the pilgrims' candles burning below the squint of the anchoress's cell, against the little chapel south of the chantry wood."},
	{"id": "clogging", "name": "The cloggers at work", "at": [["cloggers_carr", 11.0, -17.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(0.3, 2.6), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-3.0, -0.6], [2.6, -1.8], [5.2, 1.6]],
		"hint": "From spring to autumn, by day when it is dry: the cloggers cutting soles at their camp in the alder carr where the pike brook rises."},
	{"id": "strip_sowing", "name": "Sowing the strips", "at": [["strip_field", 0.0, -19.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(0.05, 0.35), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-15.2, -1.0], [-5.6, 2.0], [5.6, -1.5], [15.2, 1.5]],
		"hint": "In spring, by day when it is dry: the priory's tenants sowing their strips in the open field south of the infirmary garth."},
	{"id": "pike_lamping", "name": "Lamping on the Pike Pool", "at": [["pike_pool", 0.0, 20.0]],
		"hours": ["set+1", 1.0], "weather": "dry", "every": 3, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 3, "speed": 0.35, "gap": 6.0, "lift": 0.9, "pause": 25.0,
		"path": [[18.0, 14.0], [8.0, 20.5], [-8.0, 21.0], [-19.0, 16.0], [-22.0, 6.0]],
		"hint": "Every third dry night: the priory's fishermen going round the south shore of the Pike Pool with their lamps."},
	{"id": "reed_fire", "name": "The reedcutters' fire", "at": [["reed_fen", 12.0, -7.0]],
		"hours": ["set-1", "set+2.5"], "weather": "dry", "every": 1, "kind": "fire", "size": 1.0, "see": 120.0,
		"season": Vector2(3.0, 4.2),
		"hint": "Through the winter, of a dry evening: the reedcutters' fire by their hut on the bank above the reed beds below the crane marsh."},
	{"id": "millstone_dressing", "name": "Dressing the millstones", "at": [["millstone_delph", 0.0, -9.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-6.0, 1.3], [-1.0, 1.5], [3.6, 1.4]],
		"hint": "By day when it is dry: the masons cutting the grooves in the millstones in the old quarry west of Tomb Street."},
	{"id": "stocks_day", "name": "A day in the stocks", "at": [["stocks_cross", -5.4, 1.6]],
		"hours": ["rise+3", "set-2"], "weather": "dry", "every": 7, "kind": "folk", "size": 1.0, "see": 40.0,
		"count": 3, "scale": 1.0, "mode": "work",
		"spots": [[2.6, -1.2], [3.0, 1.6], [1.4, 3.4]],
		"hint": "One dry day a week: somebody sitting in the stocks on the green above the ferry pool, and the neighbours come to tell them what they think."},
	{"id": "woad_milling", "name": "Crushing the woad", "at": [["woad_ground", 10.0, -13.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(1.0, 2.3), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-5.0, 1.0], [-4.6, -1.8], [3.4, 3.4]],
		"hint": "In summer, by day when it is dry: the dyers feeding woad leaves to the horse mill on the slope south of the washing place."},
	{"id": "rick_building", "name": "Building the ricks", "at": [["rick_yard", 6.0, 12.0]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(1.9, 2.4), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-2.6, -4.0], [-2.4, 4.2], [4.6, 0.6], [8.6, -4.2]],
		"hint": "In late summer, by day when it is dry: the farmhands building the ricks in the yard west of Pageant Green."},
	{"id": "barghest", "name": "The barghest", "at": [["barghest_wood", -5.0, 0.0]],
		"hours": [23.5, 1.5], "weather": "", "every": 5, "kind": "procession", "size": 1.0, "see": 45.0,
		"count": 2, "speed": 0.6, "gap": 0.35, "lift": 0.7, "pause": 60.0,
		"path": [[-4.0, 24.0], [-3.0, 16.0], [-4.0, 8.0], [-5.0, 0.0], [-6.0, -12.0], [-4.0, -24.0]],
		"hint": "Every fifth night round midnight: two eyes like lamps coming up the path through the holly wood south of Stocks Cross. Don't stop to look."},
	{"id": "flax_lifting", "name": "Lifting the flax", "at": [["retting_pond", -19.0, -8.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(2.0, 2.4), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-2.0, -5.0], [-2.6, 1.4], [5.0, -12.6]],
		"hint": "In late summer, by day when it is dry: the retters lifting the flax out of the pond in its hollow and standing it to dry."},
	{"id": "pannage", "name": "Pannage", "at": [["pannage_wood", -12.0, 8.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(2.7, 3.3), "count": 2, "scale": 1.0, "mode": "work",
		"spots": [[0.0, -2.4], [4.0, 3.0]],
		"hint": "In autumn, by day when it is dry: the swineherd knocking down acorns for his pigs in the oakwood west of the Camping Close."},
	{"id": "mistletoe_cutting", "name": "Cutting the mistletoe", "at": [["mistletoe_orchard", 2.0, 4.0]],
		"hours": ["rise+1", "set-0.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(3.15, 3.33), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[2.0, 2.4], [-5.0, -6.0], [8.0, -8.0]],
		"hint": "Before Christmas, by day when it is dry: the cutters taking the mistletoe out of the old apple trees in the orchard south of the oakwood."},
	{"id": "green_man_garland", "name": "Garlanding the green man", "at": [["green_man", 3.0, -4.0]],
		"hours": ["rise+3", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 4.5, "see": 50.0,
		"season": Vector2(0.75, 0.95), "count": 6, "scale": 1.0, "mode": "play",
		"hint": "At Whitsun, by day when it is dry: the villagers dancing round the green man's head in the grove south of the Camping Close."},
	{"id": "hob_light", "name": "Hob at his threshing", "at": [["hob_hole", 7.0, 0.5]],
		"hours": [23.0, 3.0], "weather": "", "every": 3, "kind": "pulse", "size": 1.0, "see": 50.0,
		"hint": "Every third night in the small hours: a light at the mouth of Hob's cave in the rocky bank south of Barghest Wood, where the cottars leave his cream."},
	{"id": "may_garlands", "name": "The May garlands", "at": [["cottars_end", -8.0, 12.0]],
		"hours": ["rise+2", "set-3"], "weather": "dry", "every": 1, "kind": "folk", "size": 4.5, "see": 50.0,
		"season": Vector2(0.62, 0.72), "count": 6, "scale": 0.68, "mode": "play",
		"hint": "On May morning and the days after, when it is dry: the cottars' children carrying their garlands round the well on the green at Cottars' End."},
	{"id": "honey_taking", "name": "Taking the honey", "at": [["bee_boles", 9.0, -4.5]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(1.75, 2.1), "count": 2, "scale": 1.0, "mode": "work",
		"spots": [[-5.0, -2.0], [5.4, -2.2]],
		"hint": "At the end of summer, by day when it is dry: the bee master and his boy taking the honey from the skeps in the bee-bole wall below the orchard."},
	{"id": "stave_cutting", "name": "Cutting the bow staves", "at": [["bowyers_wood", -10.0, -7.0]],
		"hours": ["rise+1", "set-0.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(3.0, 3.9), "count": 2, "scale": 1.0, "mode": "work",
		"spots": [[2.0, -1.6], [-4.4, 2.6]],
		"hint": "In winter, when the sap is down, by day when it is dry: the bowyer and his man splitting yew staves in his yard in the yew wood south of the green man."},
	{"id": "nix_lights", "name": "Lights on the Nix Mere", "at": [["nix_mere", 2.0, -2.0]],
		"hours": ["set+1.5", 2.0], "weather": "dry", "every": 2, "kind": "wisps", "size": 9.0, "see": 70.0,
		"hint": "On still nights, every other one: pale lights going over the water of the Nix Mere below the alder carr. Don't follow them."},
	{"id": "fiddlers_dance", "name": "Dancing on Fiddlers' Green", "at": [["fiddlers_green", 6.0, 13.0]],
		"hours": ["set-1.5", "set+1.5"], "weather": "dry", "every": 2, "kind": "folk", "size": 4.5, "see": 60.0,
		"season": Vector2(1.0, 2.0), "count": 8, "scale": 1.0, "mode": "play",
		"hint": "On summer evenings, every other one when it is dry: the fiddler playing on the green by the alehouse, and the village dancing to him."},
	{"id": "bog_oak_digging", "name": "Digging the bog oaks", "at": [["bog_oaks", -3.0, -8.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.5, 2.6), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-4.0, 0.4], [2.6, -1.6], [5.0, 2.4]],
		"hint": "From spring to autumn, by day when it is dry: the diggers working a black oak out of its pit in the moss south of the Pike Pool."},
	{"id": "dyke_lamp", "name": "The dyke-reeve's lamp", "at": [["windpump", 0.0, 11.0]],
		"hours": ["set+0.5", "set+3"], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 60.0,
		"season": Vector2(2.8, 4.1), "count": 1, "speed": 0.45, "gap": 3.0, "lift": 0.9, "pause": 50.0,
		"path": [[-19.0, 11.4], [-8.0, 11.4], [1.0, 10.8], [8.0, 10.4], [22.0, 10.2]],
		"hint": "Through autumn and winter, of an evening: the dyke-reeve walking the dyke bank with his lamp past the windpump in the drained fen south of the reed beds, watching the water."},
	{"id": "lynchet_reaping", "name": "Reaping the lynchets", "at": [["lynchets", -10.0, 10.5]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 70.0,
		"season": Vector2(1.6, 1.9), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-8.0, 0.5], [-3.0, -0.4], [3.0, 0.3], [8.0, -0.2]],
		"hint": "At harvest, by day when it is dry: the reapers working along the top strip of the lynchets, the terraced hill south of Hob's Hole."},
	{"id": "butter_market", "name": "Market day at the Butter Cross", "at": [["butter_cross", 4.0, 11.0]],
		"hours": ["rise+1.5", "rise+6"], "weather": "dry", "every": 7, "kind": "folk", "size": 1.0, "see": 50.0,
		"count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-6.0, 2.2], [5.8, 2.4], [7.0, -2.4], [-3.0, -3.2]],
		"hint": "One morning a week, when it is dry: the farm wives selling butter, eggs and cheese round the old cross below the cottars' hamlet."},
	{"id": "fairy_rade", "name": "The fairy rade", "at": [["fairy_bridge", 3.0, 5.5]],
		"hours": [23.5, 1.5], "weather": "dry", "every": 3, "kind": "procession", "size": 1.0, "see": 45.0,
		"season": Vector2(1.0, 2.0), "count": 7, "speed": 0.5, "gap": 2.4, "lift": 0.7, "pause": 40.0,
		"path": [[-12.0, -11.0], [-6.0, -6.0], [1.0, -2.0], [2.7, 5.8], [3.6, 12.0], [9.0, 16.0], [13.0, 13.0]],
		"hint": "On summer nights round midnight, every third one when it is dry: small lights riding from the fairy ring over the little bridge in the dell where the fairy brook rises."},
	{"id": "withy_cutting", "name": "Cutting the withies", "at": [["willow_holt", 12.0, 14.0]],
		"hours": ["rise+1", "set-0.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"season": Vector2(3.0, 3.9), "count": 2, "scale": 1.0, "mode": "work",
		"spots": [[-2.0, -1.0], [3.0, 1.0]],
		"hint": "In winter, when the willows are bare, by day when it is dry: the basket maker and his wife cutting withies from the pollards along the fairy brook."},
	{"id": "lady_day_candles", "name": "Lady Day at the Fen Chapel", "at": [["fen_chapel", -6.0, -15.5]],
		"hours": ["set-0.3", "set+3"], "weather": "", "every": 1, "kind": "candles", "size": 6.0, "see": 60.0,
		"season": Vector2(0.05, 0.25),
		"hint": "At Lady Day, early in spring, of an evening: candles in and round the little chapel on its hummock in the fen south of the windpump."},
	{"id": "ore_winding", "name": "Winding at the bell pit", "at": [["bell_pits", 4.0, -9.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 40.0,
		"count": 2, "scale": 1.0, "mode": "work",
		"spots": [[-1.8, 0.0], [1.8, 0.0]],
		"hint": "By day when it is dry: two miners at the windlass handles, winding the ironstone up out of the bell pit on the sandy rise east of the windpump."},
	{"id": "nymph_light", "name": "The nymph's light", "at": [["nymphaeum", 3.0, 2.0]],
		"hours": [1.0, 3.0], "weather": "clear", "every": 4, "kind": "pulse", "size": 3.0, "see": 80.0, "lift": 0.5,
		"hint": "Every fourth clear night in the small hours: a pale light welling up at the Roman spring shrine south of Tomb Street."},
	{"id": "wake_fair", "name": "The parish wake", "at": [["wake_green", 8.0, -11.0]],
		"hours": ["rise+2", "set-0.5"], "weather": "dry", "every": 1, "kind": "fair", "size": 7.0, "see": 120.0,
		"season": Vector2(1.3, 1.45), "hint": "For a week in high summer, by day when it is dry: the wake on the green east of Tomb Street, booths and a crowd, and the ox roasting."},
	{"id": "pest_lamp", "name": "The lamp at the pest house", "at": [["pest_house", 12.0, -12.0]],
		"hours": ["set+0.5", "set+4"], "weather": "", "every": 2, "kind": "candles", "size": 3.0, "see": 90.0,
		"hint": "Every other evening after dark: a lamp lit at the lonely pest house on the down south of the Lynchets, though nobody has lived there since the plague."},
	{"id": "teasel_cutting", "name": "Cutting the teasels", "at": [["teasel_field", -11.0, -2.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(1.7, 2.0), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-4.0, -3.0], [2.0, 0.0], [6.0, 3.0]],
		"hint": "At summer's end, by day when it is dry: the cutters taking the teasel heads for the fullers in the field south of the fairy dell."},
	{"id": "plough_monday", "name": "Plough Monday", "at": [["ox_pasture", -4.0, -5.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 4.0, "see": 60.0,
		"season": Vector2(3.3, 3.45), "count": 6, "scale": 1.0, "mode": "play",
		"hint": "After Twelfth Night, by day when it is dry: the plough boys capering in the yard before the ox stalls, ready to drag the plough round the parish."},
	{"id": "lighter_lanterns", "name": "The lightermen's lanterns", "at": [["staithe", -6.0, 0.0]],
		"hours": ["set+0.3", "set+2.5"], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 3, "speed": 0.5, "gap": 4.0, "lift": 0.9, "pause": 40.0,
		"path": [[-12.0, -22.0], [-12.0, -14.0], [-9.0, -4.0], [-6.0, 8.0], [-3.0, 16.0], [0.0, 22.0]],
		"hint": "Every other evening after dark: the fen lighters coming down the lode dyke to the staithe with their lanterns."},
	{"id": "maidens_dance", "name": "The maidens dancing", "at": [["nine_maidens", -2.0, -7.0]],
		"hours": [23.0, 1.0], "weather": "clear", "every": 7, "kind": "dance", "size": 5.0, "see": 50.0,
		"hint": "One clear night in seven, near midnight: lights going round the ring of the Nine Maidens, as though the girls were dancing still."},
	{"id": "walnut_beating", "name": "Beating the walnuts", "at": [["walnut_walk", 0.0, -4.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(2.15, 2.4), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-4.0, -2.0], [4.0, 1.0], [-4.0, 6.0]],
		"hint": "At Michaelmas, by day when it is dry: the villagers beating the walnut trees with long poles and gathering up the nuts along the walk south of Wake Green."},
	{"id": "danes_gold", "name": "The Danes' gold", "at": [["dene_holes", -4.0, 6.0]],
		"hours": [0.0, 2.0], "weather": "", "every": 5, "kind": "pulse", "size": 2.5, "see": 70.0, "lift": 0.3,
		"hint": "Every fifth night after midnight: a glow down in the great dene hole on the chalk knoll, where the Danes hid their gold."},
	{"id": "watchman_round", "name": "The watchman's round", "at": [["blind_house", -6.0, 9.0]],
		"hours": ["set+1", 2.0], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 1, "speed": 0.4, "lift": 1.0, "pause": 0.0,
		"path": [[-1.5, 9.0], [-2.8, 12.2], [-6.0, 13.5], [-9.2, 12.2], [-10.5, 9.0], [-9.2, 5.8], [-6.0, 4.5], [-2.8, 5.8], [-1.5, 9.0]],
		"hint": "Every night after dark: the watchman going round the blind house with his lantern, east of Wake Green."},
	{"id": "fen_lantern", "name": "The fen lantern", "at": [["lantern_tower", -6.0, -9.0]],
		"hours": ["set+0.2", "rise-0.3"], "weather": "", "every": 1, "kind": "pulse", "size": 1.2, "see": 400.0,
		"lift": 13.0,
		"hint": "Every night from dusk to dawn: the lantern lit high on the church tower on its clay island south of the Fen Chapel, to bring travellers safe over the fen."},
	{"id": "guthlac_pilgrims", "name": "Saint Guthlac's pilgrims", "at": [["fen_causeway", 4.0, 0.0]],
		"hours": ["set-0.2", "set+2.5"], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 70.0,
		"season": Vector2(0.4, 0.55), "count": 8, "speed": 0.5, "gap": 3.0, "lift": 1.15, "pause": 30.0,
		"path": [[6.0, -22.0], [5.0, -12.0], [4.0, 0.0], [4.0, 12.0], [4.0, 22.0]],
		"hint": "On Saint Guthlac's day in spring, of an evening: the pilgrims going south along the fen causeway with their lanterns, past the wayside crosses."},
	{"id": "crow_scaring", "name": "The crow boys", "at": [["crow_field", 0.0, -12.0]],
		"hours": ["rise-0.2", "rise+2.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 8.0, "see": 60.0,
		"season": Vector2(0.1, 0.5), "count": 3, "scale": 0.8, "mode": "play",
		"hint": "In the spring sowing, at dawn when it is dry: the crow boys running about the Crow Field with their clappers, keeping the rooks off the seed."},
	{"id": "popinjay_shoot", "name": "Shooting the popinjay", "at": [["popinjay", 6.0, 10.0]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(0.95, 1.15), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-7.0, -3.0], [0.0, -8.0], [7.0, -5.0], [-5.0, 6.0]],
		"hint": "At Whitsun, by day when it is dry: the bowmen round the mast on the Popinjay ground, shooting up at the painted bird on its top."},
	{"id": "coin_glint", "name": "The coin tree's glint", "at": [["coin_tree", -5.0, -8.0]],
		"hours": [23.0, 1.0], "weather": "clear", "every": 3, "kind": "pulse", "size": 1.0, "see": 50.0,
		"lift": 0.3,
		"hint": "Every third clear night near midnight: a glint going over the coins in the old log in the glade below the Walnut Walk."},
	{"id": "truffle_hunt", "name": "Hunting the truffles", "at": [["truffle_wood", -2.0, 9.0]],
		"hours": ["rise+1.5", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(2.1, 2.7), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-2.0, 2.0], [3.0, -1.0], [-4.0, -3.0]],
		"hint": "In autumn, by day when it is dry: the truffle hunters in the clearing of the Truffle Wood, their pigs rooting under the old trees."},
	{"id": "knappers_work", "name": "The knappers at work", "at": [["knappers_yard", 8.0, 1.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"count": 3, "scale": 1.0, "mode": "work", "spots": [[-3.0, -1.6], [2.6, -1.4], [0.0, 1.4]],
		"hint": "By day when it is dry: the flint knappers at their blocks in the yard east of the Dene Holes, striking gun flints off the cores."},
	{"id": "mop_fair", "name": "The mop fair", "at": [["guildhall", 11.0, 14.0]],
		"hours": ["rise+1.75", "set-0.5"], "weather": "dry", "every": 1, "kind": "fair", "size": 7.0, "see": 120.0,
		"season": Vector2(2.15, 2.3),
		"hint": "At Michaelmas, by day when it is dry: the hiring fair on the green below the guildhall, the shepherds, carters and maids standing with the tokens of their trades."},
	{"id": "quintain_tilt", "name": "Tilting at the quintain", "at": [["quintain_green", 2.0, -8.0]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 8.0, "see": 60.0,
		"season": Vector2(3.88, 4.02), "count": 4, "scale": 1.0, "mode": "play",
		"hint": "At Shrovetide, by day when it is dry: the young men running at the quintain on the green east of the popinjay ground, dodging the sandbag as the arm swings round."},
	{"id": "night_anglers", "name": "The night anglers", "at": [["sallow_mere", -16.0, -8.0]],
		"hours": [22.0, 3.0], "weather": "dry", "every": 2, "kind": "procession", "size": 1.0, "see": 70.0,
		"season": Vector2(1.0, 2.2), "count": 3, "speed": 0.3, "gap": 6.0, "lift": 1.0, "pause": 40.0,
		"path": [[-22.0, 4.0], [-20.0, -6.0], [-15.0, -16.0], [-6.0, -19.0], [2.0, -19.0]],
		"hint": "On dry summer nights, one night in two: the anglers' lanterns moving slowly along the shore of the Sallow Mere below the salt springs."},
	{"id": "salt_boiling", "name": "The salt boilers' fires", "at": [["salt_springs", -7.0, -4.6]],
		"hours": ["rise+1", "set-0.5"], "weather": "", "every": 1, "kind": "forge", "size": 1.2, "see": 90.0,
		"hint": "Every day: the fires under the salt pans at the Salt Springs, the brine boiling down to white salt in the yard before the boiling house."},
	{"id": "holloway_carrier", "name": "The carrier in the holloway", "at": [["holloway", -3.0, 1.0]],
		"hours": ["set-0.3", "set+2"], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 1, "speed": 0.9, "lift": 1.6, "pause": 120.0,
		"path": [[-24.0, 4.0], [-12.0, 4.0], [-3.0, 1.0], [1.0, -8.0], [2.0, -16.0], [2.0, -24.0]],
		"hint": "Every other evening at dusk: the carrier's lantern going down the deep holloway between the salt springs and Dragon Hill."},
	{"id": "george_fire", "name": "Saint George's fire", "at": [["dragon_hill", 13.6, 2.4]],
		"hours": ["set+0.5", "set+3"], "weather": "dry", "every": 1, "kind": "fire", "size": 2.0, "see": 300.0,
		"season": Vector2(0.58, 0.64),
		"hint": "On Saint George's eve in spring, after dark when it is dry: the bonfire on Dragon Hill beside the bare scar where the dragon died."},
	{"id": "wise_lamp", "name": "The wise woman's lamp", "at": [["wise_womans", 5.0, -5.8]],
		"hours": ["set-0.3", "set+3"], "weather": "", "every": 1, "kind": "candles", "size": 2.0, "see": 40.0,
		"hint": "Every evening: the candles in the wise woman's porch at her cottage east of the guildhall, lit for anyone who needs her in the night."},
	{"id": "boxing_day_meet", "name": "The Boxing Day meet", "at": [["hunt_kennels", 0.0, -6.0]],
		"hours": ["rise+1", "rise+4"], "weather": "", "every": 1, "kind": "folk", "size": 7.0, "see": 60.0,
		"season": Vector2(3.47, 3.5), "count": 6, "scale": 1.0, "mode": "play",
		"hint": "On Boxing Day morning: the hunt meeting in the kennel yard, the hounds milling and the field gathering before they move off."},
	{"id": "elf_music", "name": "The music in the hill", "at": [["elf_hill", -4.0, 8.0]],
		"hours": [23.0, 1.0], "weather": "", "every": 1, "kind": "dance", "size": 6.0, "see": 60.0,
		"season": Vector2(1.45, 1.55),
		"hint": "On midsummer nights near midnight: lights dancing on the crown of the Elf Hill below the kennels, and music from inside the hill."},
	{"id": "lighter_lamps", "name": "The lighters' lamps", "at": [["hythe", 1.5, 16.0]],
		"hours": ["set-0.3", "set+3"], "weather": "", "every": 1, "kind": "candles", "size": 3.0, "see": 60.0,
		"hint": "Every evening: the lamps lit on the lighters moored at the Hythe, the fen boats in from the turf fens tied up at the jetty for the night."},
	{"id": "sedge_mowing", "name": "Mowing the sedge", "at": [["sedge_fen", 14.0, -14.0]],
		"hours": ["rise+1", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 6.0, "see": 60.0,
		"season": Vector2(1.15, 1.45), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-6.0, -4.0], [-2.0, 2.0], [3.0, -3.0], [6.0, 3.0]],
		"hint": "In early summer, by day when it is dry: the sedge cutters mowing in the Sedge Fen below the teasel field and stacking the sedge in ricks for thatch."},
	{"id": "goose_drive", "name": "The goose drive", "at": [["goose_green", 0.0, 10.0]],
		"hours": ["rise+1", "rise+5"], "weather": "dry", "every": 1, "kind": "folk", "size": 9.0, "see": 60.0,
		"season": Vector2(2.05, 2.15), "count": 3, "scale": 0.9, "mode": "play",
		"hint": "Before Michaelmas, of a dry morning: the goose-herds rounding up the geese on Goose Green to drive them to the Michaelmas market, the geese scattering every way."},
	{"id": "eel_fair", "name": "The eel fair", "at": [["eel_market", 1.0, 0.0]],
		"hours": ["rise+1.5", "set-0.5"], "weather": "dry", "every": 1, "kind": "fair", "size": 7.0, "see": 120.0,
		"season": Vector2(2.45, 2.6),
		"hint": "At Saint Etheldreda's in autumn, by day when it is dry: the eel fair at the crossroads south of the Lantern Tower, the eel men's stalls and the crowd round the market cross."},
	{"id": "sluice_round", "name": "The sluice keeper's round", "at": [["fen_sluice", -5.0, 0.0]],
		"hours": [22.0, 4.0], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 70.0,
		"count": 1, "speed": 0.8, "lift": 1.3, "pause": 120.0,
		"path": [[4.0, -24.0], [4.0, -8.0], [4.0, 1.0], [-12.0, 2.0], [-24.0, 2.0]],
		"hint": "Every other night: the sluice keeper's lantern going along the causeway and the dyke bank at the Fen Sluice, watching the water."},
	{"id": "stilt_race", "name": "The stilt race", "at": [["stilt_drove", -9.0, 8.0]],
		"hours": ["rise+3", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 7.0, "see": 60.0,
		"season": Vector2(1.3, 1.4), "count": 5, "scale": 1.1, "mode": "play",
		"hint": "At the summer feast, by day when it is dry: the fen folk racing on their stilts on the feast ground by the Stilt Drove."},
	{"id": "wildfowlers", "name": "The wildfowlers", "at": [["washland", -16.0, 4.0]],
		"hours": ["rise-2", "rise"], "weather": "dry", "every": 2, "kind": "procession", "size": 1.0, "see": 70.0,
		"season": Vector2(3.0, 3.95), "count": 3, "speed": 0.5, "gap": 5.0, "lift": 1.0, "pause": 30.0,
		"path": [[-21.0, 6.0], [-16.0, 2.0], [-14.0, -8.0], [-12.0, -16.0], [-12.0, -20.0], [0.0, -20.0]],
		"hint": "In winter, every other dry morning before dawn: the wildfowlers' lanterns going out from their bothy on the Washland to wait for the duck."},
	{"id": "samphire", "name": "Gathering samphire", "at": [["sea_bank", 4.0, 14.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 8.0, "see": 60.0,
		"season": Vector2(1.55, 1.85), "count": 4, "scale": 0.9, "mode": "work",
		"spots": [[-6.0, -3.0], [-2.0, 3.0], [3.0, -2.0], [7.0, 4.0]],
		"hint": "In late summer, by day when it is dry: the samphire gatherers out on the salt marsh beyond the Sea Bank, bent over with their baskets."},
	{"id": "dune_games", "name": "Games on the dunes", "at": [["dune_links", 4.0, 10.0]],
		"hours": ["rise+3", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 6.0, "see": 60.0,
		"season": Vector2(1.0, 1.9), "count": 5, "scale": 0.7, "mode": "play",
		"hint": "In summer, by day when it is dry: the fisher children running and sliding on the dunes at the coast's west end."},
	{"id": "cocklers", "name": "The cocklers on the sands", "at": [["cockle_sands", 4.0, 13.0]],
		"hours": ["rise+1.5", "rise+5"], "weather": "dry", "every": 2, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 4, "scale": 1.0, "mode": "work", "spots": [[-10.0, 5.0], [-4.0, 7.0], [6.0, 6.0], [12.0, 3.0]],
		"hint": "Every other dry morning, when the tide is out: the cocklers raking on the sands below the dunes."},
	{"id": "herring_smoke", "name": "The herring smoking", "at": [["net_lofts", 5.4, 5.0]],
		"hours": ["rise+1", "set"], "weather": "", "every": 1, "kind": "forge", "size": 0.7, "see": 70.0,
		"season": Vector2(2.0, 2.9), "smoke": [2.6, 7.2, 0.0],
		"hint": "Through the herring season in autumn, by day: the smokehouse fires lit in the fishers' hamlet on the shingle."},
	{"id": "saltern_pans", "name": "Boiling the salt",
		"at": [["saltern", -12.0, 4.2], ["saltern", -6.5, 4.0], ["saltern", 5.4, 8.6]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "fire", "size": 0.6, "see": 60.0,
		"season": Vector2(0.8, 2.3),
		"hint": "From late spring to autumn, by day when it is dry: fires under the brine pans before the salt cotes on the marsh."},
	{"id": "oyster_dredgers", "name": "The oyster dredgers going out", "at": [["oyster_creek", 10.0, 18.0]],
		"hours": ["rise-1.5", "rise+0.3"], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 60.0,
		"season": Vector2(2.0, 4.6), "count": 3, "speed": 0.5, "gap": 4.0, "lift": 0.9, "pause": 30.0,
		"path": [[17.0, 17.0], [12.0, 18.0], [6.0, 19.2], [3.0, 19.4], [2.0, 17.0]],
		"hint": "Every other morning before dawn, from autumn to spring: the dredgers' lanterns going down from the oyster house to the jetty on the creek."},
	{"id": "corpse_lights", "name": "The corpse lights on the strand", "at": [["wreck_strand", 0.0, 12.0]],
		"hours": ["set+1.5", 3.0], "weather": "", "every": 2, "kind": "wisps", "size": 7.0, "see": 70.0,
		"season": Vector2(3.0, 3.95),
		"hint": "Every other winter night: pale lights going over the wreck on the strand, where the drowned crew lie."},
	{"id": "holm_lamp", "name": "The lamp at the holm chapel", "at": [["chapel_holm", 15.4, 1.0]],
		"hours": ["set-0.3", "rise+0.2"], "weather": "", "every": 1, "kind": "candles", "size": 2.5, "see": 70.0,
		"hint": "Every night, dusk to dawn: the lamp lit in the chapel on the holm above the pilgrims' pool, for the boats."},
	{"id": "sheep_wash", "name": "Washing the marsh sheep", "at": [["lookers_hut", -1.0, 17.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.85, 1.1), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-3.0, -1.0], [1.0, 0.0], [-1.0, 3.0]],
		"hint": "At the start of summer, by day when it is dry: the lookers washing the marsh sheep in the dyke before the shearing."},
	{"id": "bourne_lights", "name": "Candles on the bourne",
		"at": [["winterbourne", 2.0, -7.0], ["winterbourne", -5.0, 3.0], ["winterbourne", -12.0, 11.0]],
		"hours": ["set-0.3", "set+3"], "weather": "", "every": 1, "kind": "candles", "size": 3.0, "see": 50.0,
		"season": Vector2(3.85, 4.05),
		"hint": "At Candlemas, when the winter bourne rises, of an evening: candles set along the stream through the flint hamlet below the pest house down."},
	{"id": "smugglers_run", "name": "The smugglers' run", "at": [["smugglers_lane", 0.0, -3.0]],
		"hours": [23.0, 3.0], "weather": "", "every": 3, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 4, "speed": 0.6, "gap": 3.0, "lift": 0.9, "pause": 0.0,
		"path": [[-6.0, 24.0], [-4.0, 10.0], [0.0, -2.0], [12.0, -4.0], [24.0, -6.0]],
		"hint": "Every third night, late: shaded lanterns coming up the sunken lane from the cove with the tubs."},
	{"id": "orchard_wassail", "name": "Wassailing the orchard", "at": [["perry_orchard", 1.6, -2.0]],
		"hours": ["set", "set+3"], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 50.0,
		"season": Vector2(3.62, 3.72), "count": 6, "speed": 0.4, "gap": 2.2, "lift": 1.0, "pause": 0.0,
		"path": [[5.6, -2.0], [4.4, 0.8], [1.6, 2.0], [-1.2, 0.8], [-2.4, -2.0], [-1.2, -4.8], [1.6, -6.0], [4.4, -4.8], [5.6, -2.0]],
		"hint": "At Twelfth Night, of an evening: lanterns going round the old tree in the perry orchard, singing to the trees for a good crop."},
	{"id": "belt_wrestling", "name": "Wrestling for the belt", "at": [["wrestling_green", -14.0, 2.0]],
		"hours": ["rise+3", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 4.0, "see": 60.0,
		"season": Vector2(1.4, 1.6), "count": 6, "scale": 1.0, "mode": "play",
		"hint": "At midsummer, by day when it is dry: the young men wrestling in the ring on the green below the lane, for a belt and a purse."},
	{"id": "corn_carting", "name": "Carting the corn to the mill", "at": [["post_mill", 0.0, 6.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(2.0, 2.4), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[2.0, -1.0], [3.0, 2.0], [-1.0, -3.0]],
		"hint": "After harvest, by day when it is dry: sacks of corn carried up to the post mill on its rise above the cove."},
	{"id": "ebb_milling", "name": "The miller going down at the ebb", "at": [["tide_mill", 14.0, -1.0]],
		"hours": ["set+1", "set+4"], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 50.0,
		"count": 1, "speed": 0.4, "lift": 1.0, "pause": 20.0, "glow": 1.8, "warm": true,
		"path": [[-12.0, -10.5], [-6.0, -6.0], [0.0, -4.0], [6.0, -3.5], [12.0, -3.0], [17.0, 1.0], [18.5, 10.0]],
		"hint": "Every other evening after dark: the tide miller going down with his lantern to open the sluice and grind on the ebb."},
	{"id": "cave_lamp", "name": "The lamp in the cave", "at": [["kettle_cove", -17.4, -6.6]],
		"hours": [0.0, 3.0], "weather": "", "every": 3, "kind": "pulse", "size": 1.5, "see": 70.0,
		"lift": 0.8,
		"hint": "Every third night after midnight: a light in the cave under the headland at Kettle Cove, where nobody should be."},
	{"id": "huers_cry", "name": "The huer watching for the shoals", "at": [["gull_ness", -4.0, 1.0]],
		"hours": ["rise+1", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(1.6, 2.2), "count": 2, "scale": 1.0, "mode": "work", "spots": [[0.0, 0.0], [-1.5, 1.5]],
		"hint": "In late summer, by day when it is dry: the huer and his boy on the headland, watching the sea for the pilchard shoals."},
	{"id": "tolmen_passing", "name": "Passing through the holed stone", "at": [["tolmen", 6.0, -3.0]],
		"hours": ["rise", "rise+3"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(0.4, 0.6), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[0.0, 1.6], [0.0, -1.6], [1.8, 2.2]],
		"hint": "In May, at sunrise when it is dry: mothers on the knoll west of the winterbourne, passing their children through the holed stone."},
	{"id": "furze_swaling", "name": "Swaling the furze",
		"at": [["furze_down", 14.0, -14.0], ["furze_down", 19.0, -7.0], ["furze_down", -6.0, -18.0]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "fire", "size": 1.6, "see": 120.0,
		"season": Vector2(3.75, 4.05),
		"hint": "At winter's end, by day when it is dry: the cottagers burning off the old furze on the slope west of the down, to bring on the young shoots."},
	{"id": "sheep_shearing", "name": "Shearing on the down", "at": [["skylark_down", 10.0, -8.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(1.05, 1.3), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-2.0, 1.0], [2.0, -1.5], [-6.0, -6.0]],
		"hint": "In early summer, by day when it is dry: the shearers at the fold by the shepherd's hut on the down south of the winterbourne."},
	{"id": "barrow_lights", "name": "Lights over the barrows",
		"at": [["tumulus", -12.0, -12.0], ["tumulus", -4.0, -16.0], ["tumulus", 14.0, 10.0]],
		"hours": [23.0, 3.0], "weather": "", "every": 2, "kind": "wisps", "size": 4.0, "see": 70.0,
		"season": Vector2(3.0, 4.0),
		"hint": "On winter nights now and then, late: pale lights moving over the old barrows on the crown of the down."},
	{"id": "coastguard_patrol", "name": "The coastguard on his rounds", "at": [["coastguard_row", -6.0, -4.0]],
		"hours": [22.0, 4.0], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 1, "speed": 0.35, "lift": 1.0, "pause": 10.0, "glow": 1.8, "warm": true,
		"path": [[-12.0, -24.0], [-10.0, -12.0], [-6.0, -4.0], [-4.0, 8.0], [-4.0, 24.0]],
		"hint": "Every night, late: the coastguard's lantern going along the cliff-top lane from the row to the light and back."},
	{"id": "fossil_hunting", "name": "Hunting for snakestones", "at": [["fossil_beach", -2.0, 8.0]],
		"hours": ["rise+2", "set-2"], "weather": "", "every": 2, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 3, "scale": 1.0, "mode": "work", "spots": [[-3.0, -1.5], [2.0, 1.0], [6.0, 4.0]],
		"hint": "Every other day, by day: the curiosity hunters on the shingle under the clay slips, splitting stones for snakestones and thunderbolts."},
	{"id": "lighthouse_lamp", "name": "The light on the point", "at": [["lighthouse", 5.0, 13.0]],
		"hours": ["set", "rise"], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 300.0,
		"count": 2, "speed": 0.5, "gap": 2.2, "lift": 11.8, "pause": 0.0, "glow": 2.5, "warm": true,
		"path": [[6.8, 13.0], [6.27, 14.27], [5.0, 14.8], [3.73, 14.27], [3.2, 13.0], [3.73, 11.73], [5.0, 11.2], [6.27, 11.73], [6.8, 13.0]],
		"hint": "Every night from sunset to sunrise: the lamp turning at the top of the lighthouse on the point below Coastguard Row."},
	{"id": "lighthouse_beam", "name": "The light seen from afar", "at": [["lighthouse", 5.0, 13.0]],
		"hours": ["set", "rise"], "weather": "", "every": 1, "kind": "pulse", "size": 3.0, "see": 400.0, "lift": 11.8,
		"hint": "Every night from sunset to sunrise: the lighthouse on the point, seen from all along the shore."},
	{"id": "samphire_gathering", "name": "Gathering the samphire", "at": [["samphire_cliffs", -2.0, -8.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"season": Vector2(1.3, 1.7), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-7.6, -3.2], [7.4, -3.6], [-5.2, 1.2]],
		"hint": "In midsummer, by day when it is dry: the samphire gatherers on their ladders under the cliffs below Gull Ness."},
	{"id": "kite_flying", "name": "Flying the kites", "at": [["kite_field", 2.0, 2.0]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 9.0, "see": 70.0,
		"season": Vector2(0.1, 0.6), "count": 6, "scale": 0.75, "mode": "play", "kites": 4,
		"hint": "In spring, by day when it is dry: the children running with their kites on the open field west of the wishing well."},
	{"id": "well_lamp", "name": "The lamp at the wishing well", "at": [["wishing_well", 6.0, -2.0]],
		"hours": ["set+0.3", "set+3"], "weather": "", "every": 3, "kind": "candles", "size": 2.0, "see": 60.0,
		"hint": "Every third evening after dark: candles left burning on the well-head in the hazel grove under the pest house down."},
	{"id": "swallet_lights", "name": "The lights at the swallet", "at": [["swallet", -1.5, -6.0]],
		"hours": [22.0, 2.0], "weather": "", "every": 5, "kind": "wisps", "size": 5.0, "see": 50.0,
		"season": Vector2(2.3, 3.3),
		"hint": "Now and then on autumn and early winter nights, late: little lights over the hole where the stream goes into the chalk."},
	{"id": "wethers_drinking", "name": "The grey wethers going down to drink", "at": [["grey_wethers", 0.0, 0.0]],
		"hours": [23.0, 1.0], "weather": "", "every": 1, "kind": "procession", "size": 1.0, "see": 70.0,
		"season": Vector2(3.44, 3.5), "count": 7, "speed": 0.3, "gap": 5.0, "lift": 0.8, "glow": 1.8, "pause": 4.0,
		"path": [[-12.0, -10.0], [-6.0, -6.0], [0.0, -2.0], [6.0, 2.0], [12.0, 4.0], [18.0, 5.0], [23.0, 6.0]],
		"hint": "On Christmas Eve, around midnight: pale lights going down off the stone-strewn slope towards the swallet, as the old stones go to drink."},
	{"id": "sand_digging", "name": "Digging the sand", "at": [["sand_pit", -10.0, -10.0]],
		"hours": ["rise+1.5", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.2, 2.6), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-2.0, -4.0], [3.0, -2.0], [7.0, -4.0]],
		"hint": "From spring to autumn, by day when it is dry: the sand diggers at the face of the old pit, filling the barrows and the cart."},
	{"id": "orchid_hunting", "name": "Looking for the orchids", "at": [["orchid_bank", 0.0, 10.0]],
		"hours": ["rise+2.5", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.85, 1.2), "count": 2, "scale": 1.0, "mode": "work", "spots": [[-4.0, -1.0], [3.0, 2.0]],
		"hint": "In early summer, by day when it is dry: the parson and his daughter bent over the turf of the chalk bank, looking for the orchids."},
	{"id": "pool_skating", "name": "Skating on the Blind Pool", "at": [["lake:blind_pool", 0.0, 0.0]],
		"hours": ["rise+1.75", "set-0.5"], "weather": "", "every": 1, "kind": "fair", "size": 6.0, "see": 100.0,
		"season": Vector2(3.1, 3.95), "need": "ice",
		"hint": "In deep winter, when the pool in the hollow of the down freezes hard, by day: the village out skating, with a brazier on the ice."},
	{"id": "horse_scouring", "name": "Scouring the white horse", "at": [["white_horse", 0.0, 0.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 70.0,
		"season": Vector2(1.7, 1.9), "count": 8, "scale": 1.0, "mode": "work",
		"spots": [[-10.0, 3.0], [-3.0, 1.0], [5.0, 1.0], [11.0, 3.0], [-7.0, 8.0], [1.0, 8.5], [9.0, 8.0], [-16.0, -1.5]],
		"hint": "At summer's end, by day when it is dry: the village along the lines of the white horse, weeding and scouring the chalk clean."},
	{"id": "down_evensong", "name": "Evensong at the down chapel", "at": [["down_chapel", -8.5, -3.5]],
		"hours": ["set-0.5", "set+1.5"], "weather": "", "every": 7, "kind": "candles", "size": 2.5, "see": 80.0,
		"hint": "One evening in seven, at dusk: candles lit in the little flint chapel on its knoll, for the shepherds' evensong."},
	{"id": "telegraph_signalling", "name": "Signalling from the telegraph", "at": [["telegraph_hill", -2.0, -2.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 2, "scale": 1.0, "basket": false, "anim": "Interact", "mode": "work", "spots": [[-1.5, 1.5], [2.5, 0.5]],
		"hint": "By day when it is clear enough to see the next hill: the signalmen at the telegraph on the crown, working the shutters and watching through the glass."},
	{"id": "barn_threshing", "name": "Threshing in the barn", "at": [["coombe_farm", 11.0, -3.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(2.0, 2.6), "count": 4, "scale": 1.0, "basket": false, "mode": "work",
		"spots": [[-2.0, 0.0], [0.0, -1.5], [2.0, 0.5], [-1.0, 2.0]],
		"hint": "In autumn, by day: the threshers with their flails on the floor in the doorway of the tithe barn at the Coombe Farm."},
	{"id": "wheatear_catching", "name": "The shepherd boys at the wheatear traps",
		"at": [["wheatear_down", -8.0, -2.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 55.0,
		"season": Vector2(1.6, 1.95), "count": 3, "scale": 0.75, "mode": "work",
		"spots": [[-8.5, -7.0], [5.5, 0.0], [-3.0, 7.0]],
		"hint": "In late summer, by day when it is dry: the shepherd boys going round their little turf traps on the Wheatear Down, taking out the birds."},
	{"id": "lambing_lantern", "name": "The shepherd's lantern at the lambing fold", "at": [["lambing_fold", 7.6, 1.4]],
		"hours": ["set+0.3", "rise-0.5"], "weather": "", "every": 1, "kind": "candles", "size": 2.0, "see": 90.0,
		"season": Vector2(3.85, 4.35),
		"hint": "Through the lambing at the end of winter, all night: the shepherd's lantern burning by his hut at the fold of hurdles."},
	{"id": "hangman_ghost", "name": "The sheep stealer at the stone", "at": [["hangmans_stone", 4.0, -5.0]],
		"hours": [23.0, 2.0], "weather": "", "every": 6, "kind": "wisps", "size": 3.0, "see": 50.0,
		"hint": "Now and then, late at night: a pale light at the hangman's stone on the open down, where the sheep stealer was found."},
	{"id": "ridgeway_drove", "name": "The drove on the Ridgeway", "at": [["ridgeway", 0.0, -3.0]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 1, "kind": "drove", "size": 1.0, "see": 80.0,
		"season": Vector2(2.2, 2.5), "count": 6, "gap": 3.2, "speed": 0.8, "pause": 8.0,
		"path": [[23.5, 0.0], [8.0, -2.0], [-8.0, -4.0], [-23.5, -6.0]],
		"hint": "In autumn, by day when it is dry: cattle driven west along the old green road on the top of the down, to the fairs beyond the vale."},
	{"id": "bostal_carter", "name": "The carter on the bostal", "at": [["bostal", 0.0, 2.0]],
		"hours": ["set+0.2", "set+2.5"], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 70.0,
		"count": 1, "speed": 0.4, "lift": 1.0, "pause": 10.0, "glow": 1.8, "warm": true,
		"path": [[-23.5, 8.0], [-10.0, 11.0], [6.0, 9.0], [10.0, 5.0], [-4.0, 1.0], [-8.0, -3.0], [6.0, -7.0], [23.5, -6.0]],
		"hint": "Every other evening after dark: a carter's lantern climbing the bostal in its hairpin bends, from the vale up to the Ridgeway."},
	{"id": "kelp_burning", "name": "Burning the kelp", "at": [["kelp_shore", -2.0, -9.5]],
		"hours": ["rise+2", "set-1"], "weather": "dry", "every": 1, "kind": "forge", "size": 0.8, "see": 160.0,
		"season": Vector2(1.0, 1.9), "smoke": [0.0, 0.6, 0.0],
		"hint": "In summer, by day when it is dry: the kelp burning in the stone pits above the tide line at the sea's west end, the smoke drifting along the shore."},
	{"id": "rock_pooling", "name": "Children at the rock pools", "at": [["rock_pools", 1.0, 1.0]],
		"hours": ["rise+3", "set-2"], "weather": "dry", "every": 1, "kind": "folk", "size": 5.0, "see": 50.0,
		"season": Vector2(0.9, 2.0), "count": 6, "scale": 0.9, "mode": "play",
		"hint": "In summer, by day when it is dry: the children running over the ledges below the Fossil Beach, looking in the pools for crabs and blennies."},
	{"id": "lifeboat_practice", "name": "The lifeboat crew at practice", "at": [["lifeboat_slip", 4.0, 1.5]],
		"hours": ["rise+2", "rise+5"], "weather": "dry", "every": 7, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 6, "scale": 1.0, "mode": "work", "basket": false, "anim": "Interact",
		"spots": [[-2.6, -2.5], [2.6, -2.5], [-2.6, 0.5], [2.6, 0.5], [-2.4, 3.2], [2.4, 3.2]],
		"hint": "One morning in seven when it is dry: the lifeboat crew round the boat at the head of the slip below the lighthouse, practising the launch."},
	{"id": "boats_coming_in", "name": "Hauling up the boats", "at": [["capstan_beach", -1.0, 1.0]],
		"hours": ["set-2", "set"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 4, "scale": 1.0, "mode": "work", "basket": false, "anim": "Interact",
		"spots": [[-11.5, -3.0], [-10.5, -1.4], [1.5, -2.6], [12.5, -3.2]],
		"hint": "Every evening before sunset when it is dry: the fishermen walking the capstans round to haul the boats up the shingle."},
	{"id": "shrimping", "name": "Shrimping between the groynes", "at": [["groyne_sands", -6.0, 7.0]],
		"hours": ["rise+1", "rise+4"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 50.0,
		"season": Vector2(0.7, 2.3), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[-8.0, 0.0], [0.0, 1.5], [7.0, 0.5]],
		"hint": "From late spring to autumn, early on dry mornings: the shrimpers pushing their nets through the shallows between the groynes."},
	{"id": "point_fire", "name": "The fire on the point", "at": [["skerry_point", 11.5, -4.5]],
		"hours": ["set+0.3", "set+3"], "weather": "", "every": 4, "kind": "fire", "size": 1.4, "see": 300.0,
		"hint": "One night in four, after dark: a fire lit by the cairn on the Skerry Point, for boats still out on the sea."},
	{"id": "sea_bathing", "name": "Bathing from the machines", "at": [["bathing_sands", -3.0, 9.0]],
		"hours": [10.0, 16.0], "weather": "clear", "every": 1, "kind": "folk", "size": 9.0, "see": 60.0,
		"season": Vector2(1.1, 1.9), "count": 6, "scale": 1.0, "mode": "play",
		"hint": "In high summer, on clear days: the bathers on the sands below the dunes, in and out of the bathing machines at the water's edge."},
	{"id": "pier_lamps", "name": "The anglers' lamps on the pier", "at": [["fishing_pier", 3.6, 1.0]],
		"hours": ["set", "set+3"], "weather": "dry", "every": 2, "kind": "candles", "size": 2.5, "see": 90.0,
		"hint": "Every other evening when it is dry: the anglers' lamps at the foot of the pier, as they go out for the night's bass."},
	{"id": "ship_crew", "name": "The sea-king's crew", "at": [["ship_stones", -9.0, -9.5]],
		"hours": [23.0, 2.0], "weather": "clear", "every": 3, "kind": "wisps", "size": 8.0, "see": 70.0,
		"hint": "One clear night in three, round midnight: pale lights moving among the standing stones of the Ship Stones, as though the sea-king's crew were at their oars."},
	{"id": "hob_forge_glow", "name": "The hob at his forge", "at": [["hobs_forge", 14.6, 1.5]],
		"hours": [0.0, 3.0], "weather": "", "every": 4, "kind": "pulse", "size": 1.8, "see": 60.0,
		"lift": 0.8,
		"hint": "Every fourth night after midnight: a red glow under the capstone at the end of the long barrow at Hob's Forge, as though a fire were blown up in there."},
	{"id": "wreckers_lantern", "name": "The wreckers' lantern", "at": [["cliff_church", 0.0, 19.0]],
		"hours": [23.0, 3.0], "weather": "", "every": 5, "kind": "procession", "size": 1.0, "see": 90.0,
		"count": 1, "speed": 0.45, "lift": 1.2, "pause": 0.0, "glow": 1.8, "warm": true,
		"path": [[-20.0, 17.0], [-12.0, 18.5], [-4.0, 19.5], [4.0, 19.6], [10.0, 18.6], [4.0, 19.6], [-4.0, 19.5], [-12.0, 18.5], [-20.0, 17.0]],
		"hint": "Every fifth night in the small hours: a lantern going slowly along the brink below the Cliff Church, as the wreckers once carried one to bring ships in on the rocks."},
	{"id": "arch_sunrise", "name": "Sunrise through the arch", "at": [["sea_arch", -12.0, 19.5]],
		"hours": ["rise-0.3", "rise+0.7"], "weather": "clear", "every": 1, "kind": "pulse", "size": 3.0, "see": 120.0,
		"season": Vector2(1.4, 1.6), "lift": 4.5,
		"hint": "At midsummer, at sunrise on a clear morning: the first sun blazing through the hole in the chalk arch off the Sea Arch beach."},
	{"id": "band_plays", "name": "The band on the bandstand", "at": [["promenade", 0.0, -10.0]],
		"hours": ["set-2", "set+0.5"], "weather": "dry", "every": 2, "kind": "folk", "size": 6.0, "see": 60.0,
		"season": Vector2(1.0, 2.0), "count": 5, "scale": 1.0, "mode": "work", "anim": "Idle", "basket": false,
		"spots": [[-5.0, 2.5], [5.0, 2.5], [-3.5, -4.5], [3.5, -4.5], [0.0, 5.4]],
		"hint": "On summer evenings when it is dry, every other one: the folk standing round the bandstand on the Promenade to hear the band."},
	{"id": "mermaid_song", "name": "The mermaid on her rock", "at": [["mermaid_rock", -6.0, 21.0]],
		"hours": [23.5, 1.5], "weather": "clear", "every": 6, "kind": "pulse", "size": 2.0, "see": 90.0,
		"lift": 6.0,
		"hint": "One clear night in six, near midnight: a pale light on the great rock off the sea's east end at Mermaid's Rock, where the mermaid sits combing her hair."},
	{"id": "gun_drill", "name": "The gunners at drill", "at": [["martello", 0.0, -7.2]],
		"hours": ["rise+2", "set-2"], "weather": "dry", "every": 3, "kind": "folk", "size": 4.0, "see": 50.0,
		"count": 4, "scale": 1.0, "mode": "work", "anim": "Interact", "basket": false,
		"spots": [[-4.0, 0.0], [-1.5, 0.6], [1.5, 0.6], [4.0, 0.0]],
		"hint": "Every third day when it is dry: the gunners at their drill before the gate of the Martello tower on the headland."},
	{"id": "camp_fires", "name": "The militia's cook fires",
		"at": [["militia_camp", 19.0, -12.0], ["militia_camp", 19.0, -6.0]],
		"hours": ["set-0.5", "set+3"], "weather": "", "every": 1, "kind": "fire", "size": 1.2, "see": 120.0,
		"season": Vector2(1.0, 2.0),
		"hint": "In summer, every evening: the cook fires burning at the end of the tent lines in the Militia Camp behind the Martello tower."},
	{"id": "militia_drill", "name": "The militia drilling", "at": [["militia_camp", 0.0, 13.0]],
		"hours": ["rise+1.5", "rise+5"], "weather": "dry", "every": 2, "kind": "folk", "size": 7.0, "see": 60.0,
		"season": Vector2(1.0, 2.0), "count": 8, "scale": 1.0, "mode": "play",
		"hint": "In summer, of a morning when it is dry, every other one: the militia drilling on the turf south of their tents in the Militia Camp."},
	{"id": "drowned_crew", "name": "The drowned at the whale", "at": [["whale_bones", -5.0, 10.0]],
		"hours": [23.5, 3.0], "weather": "", "every": 4, "kind": "procession", "size": 1.0, "see": 80.0,
		"count": 4, "speed": 0.35, "gap": 3.5, "lift": 1.6, "pause": 8.0, "glow": 1.5,
		"path": [[4.0, 16.5], [2.0, 14.0], [-1.0, 12.0], [-4.0, 10.5], [-8.0, 9.5]],
		"hint": "Every fourth night in the small hours: pale lights coming up out of the sea at Whale Bones, one behind another, and going in among the whale's ribs."},
	{"id": "hurrying_lights", "name": "The hurrying lights", "at": [["crooked_thorns", 0.0, 0.0]],
		"hours": [0.0, 3.0], "weather": "", "every": 3, "kind": "procession", "size": 1.0, "see": 70.0,
		"count": 3, "speed": 1.4, "gap": 5.0, "lift": 1.2, "pause": 6.0, "glow": 1.2,
		"path": [[-18.0, 20.0], [-12.0, 12.0], [-8.0, 2.0], [-2.0, -6.0], [6.0, -12.0], [14.0, -18.0]],
		"hint": "Every third night after midnight: small lights going fast up the slope at Crooked Thorns, the way the thorns lean, as though something were after them."},
	{"id": "punchbowl_light", "name": "The light in the Punchbowl", "at": [["punchbowl", -3.0, 3.0]],
		"hours": [1.0, 4.0], "weather": "", "every": 5, "kind": "pulse", "size": 1.6, "see": 70.0,
		"lift": 1.2,
		"hint": "Every fifth night in the small hours: a pale light rising out of the black pool at the bottom of the Punchbowl and sinking back."},
	{"id": "foxfire", "name": "The foxfire",
		"at": [["foxfire_wood", 4.0, -2.0], ["foxfire_wood", -12.0, 10.0], ["foxfire_wood", 12.0, 6.0], ["foxfire_wood", -2.0, 14.0]],
		"hours": ["set+1", 4.0], "weather": "", "every": 1, "kind": "pulse", "size": 0.7, "see": 50.0,
		"lift": 0.3,
		"hint": "Every night after dark: the fallen logs in the Foxfire Wood glowing a cold green, the foxfire, brighter and dimmer as though breathing."},
	{"id": "stone_frost", "name": "The stone forest wakes", "at": [["stone_forest", 4.0, -6.0]],
		"hours": [23.5, 1.5], "weather": "clear", "every": 1, "kind": "pulse", "size": 2.2, "see": 100.0,
		"season": Vector2(3.4, 3.6), "lift": 1.0,
		"hint": "At midwinter, near midnight on a clear night: a blue light in the great stone stump in the middle of the Stone Forest."},
	{"id": "carr_wisps", "name": "Will-o'-the-wisps", "at": [["pale_carr", -8.0, -2.0]],
		"hours": ["set+1", 3.0], "weather": "", "every": 1, "kind": "wisps", "size": 11.0, "see": 60.0,
		"hint": "Every night after dark: lights wandering out over the bog among the dead birches of the Pale Carr, away from the boardwalk."},
	{"id": "white_lady", "name": "The white lady", "at": [["mist_mere", 2.0, -2.0]],
		"hours": ["set-0.3", "set+1.5"], "weather": "", "every": 2, "kind": "procession", "size": 1.0, "see": 70.0,
		"season": Vector2(2.0, 3.0), "count": 1, "speed": 0.25, "lift": 2.1, "pause": 0.0, "glow": 2.0,
		"path": [[12.0, -8.0], [4.0, -4.0], [-4.0, 2.0], [-8.0, 8.0], [-4.0, 2.0], [4.0, -4.0]],
		"hint": "In autumn, at dusk, every other evening: a pale shape going slowly out over the water of Mist Mere among the drowned oaks, the white lady."},
	{"id": "willow_follower", "name": "The follower in the willows", "at": [["walking_willows", 13.0, 10.0]],
		"hours": [22.0, 2.0], "weather": "", "every": 3, "kind": "procession", "size": 1.0, "see": 60.0,
		"count": 1, "speed": 0.5, "lift": 1.4, "pause": 6.0, "glow": 1.4,
		"path": [[14.0, 22.0], [12.5, 14.0], [13.0, 8.0], [16.0, 3.0], [22.0, 0.5]],
		"hint": "Every third night, late: a dim light coming along the path through the Walking Willows behind anyone on it, keeping its distance."},
	{"id": "hush_let_go", "name": "Letting the hush go", "at": [["the_hush", 1.0, -7.0]],
		"hours": ["rise+1.5", "rise+4.5"], "weather": "dry", "every": 4, "kind": "folk", "size": 1.0, "see": 60.0,
		"count": 3, "scale": 1.0, "mode": "work", "anim": "Interact", "basket": false,
		"spots": [[-2.0, -3.2], [2.5, -2.4], [6.5, -0.8]],
		"hint": "Every fourth dry morning: the miners at the dam at the head of the Hush, getting ready to open the sluice and let the water scour the gully."},
	{"id": "gold_panning", "name": "Panning for gold", "at": [["gold_beck", -7.0, -2.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 55.0,
		"season": Vector2(0.3, 2.7), "count": 3, "scale": 1.0, "mode": "work",
		"spots": [[1.6, -6.0], [-0.6, 1.8], [-2.4, 10.0]],
		"hint": "From spring to autumn, by day when it is dry: the prospectors bent over their pans in the beck below the Hush."},
	{"id": "prospectors_fire", "name": "The prospectors' fire", "at": [["gold_beck", 11.2, 1.6]],
		"hours": ["set-0.5", "set+3"], "weather": "dry", "every": 1, "kind": "fire", "size": 0.9, "see": 90.0,
		"hint": "Of a dry evening: the prospectors' fire among their tents at Gold Beck, east of the Lime Kilns."},
	{"id": "cup_marks_dawn", "name": "The equinox sunrise on the cup marks", "at": [["cup_marks", 11.0, -2.0]],
		"hours": ["rise-0.2", "rise+1.3"], "weather": "clear", "every": 1, "kind": "dawn", "size": 5.0, "see": 60.0,
		"season": Vector2(0.42, 0.58),
		"hint": "At the spring equinox, at sunrise on a clear morning: the sun coming over the mountain's shoulder into the carved cups and rings."},
	{"id": "lochan_ice", "name": "Cutting ice on the lochan", "at": [["lake:mirror_lochan", 0.0, 0.0]],
		"hours": ["rise+1.5", "set-1"], "weather": "", "every": 1, "kind": "folk", "size": 1.0, "see": 70.0,
		"season": Vector2(3.1, 3.95), "need": "ice", "count": 3, "scale": 1.0, "mode": "work", "anim": "Interact",
		"basket": false, "spots": [[-4.0, -2.0], [1.0, 3.0], [5.0, -3.0]],
		"hint": "In deep winter when Mirror Lochan freezes hard, by day: the men out on the ice sawing blocks for the ice house."},
	{"id": "bilberry_picking", "name": "Picking the bilberries", "at": [["bilberry_brow", 4.0, -2.0]],
		"hours": ["rise+2", "set-1.5"], "weather": "dry", "every": 1, "kind": "folk", "size": 1.0, "see": 55.0,
		"season": Vector2(1.6, 1.95), "count": 4, "scale": 1.0, "mode": "work",
		"spots": [[-5.0, -4.0], [3.0, -7.0], [7.0, 4.0], [-3.0, 6.0]],
		"hint": "In late summer, by day when it is dry: the village out on Bilberry Brow with their baskets, picking."},
	{"id": "echo_hunt", "name": "The hunt along Echo Crag", "at": [["echo_crag", 12.0, 0.0]],
		"hours": [23.0, 1.5], "weather": "", "every": 3, "kind": "procession", "size": 1.0, "see": 80.0,
		"season": Vector2(2.8, 3.9), "count": 5, "speed": 2.4, "gap": 3.0, "lift": 4.5, "pause": 60.0,
		"path": [[8.4, -16.4], [14.0, -11.0], [17.5, -4.2], [18.0, 3.0], [16.2, 9.4], [11.8, 14.6], [6.0, 17.2]],
		"hint": "On winter nights, every third one near midnight: lights running along the top of Echo Crag, and a horn, they say, that answers itself."},
	{"id": "refuge_lamp", "name": "The lamp at the refuge", "at": [["refuge_hut", 0.5, -6.2]],
		"hours": ["set-0.3", 23.0], "weather": "", "every": 1, "kind": "candles", "size": 1.5, "see": 120.0,
		"hint": "Every evening: the lamp lit at the refuge hut high on the mountain, for anyone still out on the tops."},
]
const ICE_HARD := 0.8  # seasons.gd ice at which the frost fair goes out onto it
const SHEEP_SCENE := "res://assets/sheep_01.glb"
const COW_SCENE := "res://assets/cow_01.glb"
## The rigged villagers an event's folk are made from, taken in turn (folk.gd walks the same four).
const SEAT_FRONT_M := 0.12  # a sitter's feet this far in front of the bench's middle (as folk.gd)
const PEOPLE_SCENES := ["res://assets/villager_farmer.glb", "res://assets/villager_farmwife.glb",
		"res://assets/villager_shepherd.glb", "res://assets/villager_traveller.glb"]
const SOUNDS := preload("res://world/sounds.gd")
const SEASONS := preload("res://world/seasons.gd")
const DAYLIGHT := preload("res://world/daylight.gd")
const SKY_COLOURS := [Color(1.0, 0.35, 0.3), Color(0.4, 0.75, 1.0), Color(1.0, 0.85, 0.4), Color(0.6, 1.0, 0.55),
		Color(1.0, 0.55, 0.9), Color(1.0, 1.0, 1.0)]

const FIRE := Color(1.0, 0.55, 0.2)
const STAR := Color(0.55, 0.85, 1.0)
const GHOST := Color(0.75, 0.88, 1.0)
const WISP := Color(0.62, 1.0, 0.78)
const CANDLE := Color(1.0, 0.72, 0.36)
const GOLD := Color(1.0, 0.78, 0.42)
const FAIRY := [Color(1.0, 0.6, 0.85), Color(1.0, 0.85, 0.45), Color(0.7, 1.0, 0.8), Color(0.75, 0.7, 1.0)]

var world: Node3D  # world.gd: hour, day, weather, _by_name, _walker

var _glow_tex: GradientTexture2D
var _built := []  # per event: {"event", "places": [{"node", "at", "lights": [[OmniLight3D, energy]], "parts":
		# [GPUParticles3D], "sprites": [MeshInstance3D], "path": PackedVector3Array, "length"}], "f": strength}
var _seen := {}  # event id -> {"day", "time"}
var _look := {}  # event id -> how long it has been looked at
var _t := 0.0
var _wait := 0.0
var _note: PanelContainer
var _note_title: Label
var _note_text: Label
var _note_left := 0.0


func _ready() -> void:
	_glow_tex = _radial(Color(1, 1, 1, 1))
	_load()
	for e in EVENTS:
		var b := {"event": e, "places": [], "f": 0.0}
		for at in e["at"]:
			if String(at[0]).begins_with("lake:"):  # on a lake's ice
				var lake := _lake(String(at[0]).substr(5))
				if not lake.is_empty():
					var r: Array = lake["rect"]
					var mid := Vector3((r[0] + r[2]) / 2.0 + at[1], float(lake["level"]) + 0.02, (r[1] + r[3]) / 2.0 + at[2])
					b["places"].append(_build(e, null, Vector2.ZERO, mid))
				continue
			var sec: Node3D = world._by_name.get(at[0])
			if sec == null:
				continue
			b["places"].append(_build(e, sec, Vector2(at[1], at[2])))
		_built.append(b)
	if _walking():
		_build_note()
	_update()


func _walking() -> bool:
	return world.get("_walker") != null


func _process(delta: float) -> void:
	_t += delta
	for b in _built:
		if b["f"] > 0.0:
			_animate(b, delta)
	if _note_left > 0.0:
		_note_left -= delta
		_note.modulate.a = clampf(_note_left, 0.0, 1.0)
		_note.visible = _note_left > 0.0
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = UPDATE_S
	_update()
	if _walking():
		_watch()


## How far each event is under way (0-1), and its fires, lights and motes to match.
func _update() -> void:
	for b in _built:
		var f := _strength(b["event"])
		b["f"] = f
		for p in b["places"]:
			p["node"].visible = f > 0.0
			if f > 0.0 and b["event"]["kind"] == "hay" and not p.has("hay_laid"):
				_build_hay(p, b["event"]["size"])
			for part in p["parts"]:
				part.amount_ratio = f
				part.emitting = f > 0.02
			for l in p["lights"]:
				l[0].visible = f > 0.0
			if p.has("song") and f <= 0.0:
				p["song"].stop()


func _strength(e: Dictionary) -> float:
	var h: float = world.hour
	var f := _window(h, today_hours(e))
	if f <= 0.0 or not in_season(e):
		return 0.0
	var w: String = world.weather
	if (e["weather"] == "dry" and w == "rain") or (e["weather"] == "clear" and w != "fair"):
		return 0.0
	var evening: int = world.day if h >= 12.0 else world.day - 1  # past midnight it is still the night before
	if e["every"] > 1 and posmod(evening - 1, e["every"]) != 0:
		return 0.0
	return f


## `e`'s hours today, as clock hours (from, to): its "rise"/"set" ends put at today's sunrise and sunset.
static func today_hours(e: Dictionary) -> Vector2:
	return Vector2(_hour(e["hours"][0]), _hour(e["hours"][1]))


static func _hour(end: Variant) -> float:
	if not end is String:
		return float(end)
	var text: String = end
	var base := DAYLIGHT.rise_h if text.begins_with("rise") else DAYLIGHT.set_h
	var off := text.trim_prefix("rise").trim_prefix("set")
	return fposmod(base + (float(off) if off != "" else 0.0), 24.0)


## Whether `e` can happen at this time of year: within its "season", outside its "not_season", and with the
## water frozen hard if it needs the ice.
func in_season(e: Dictionary) -> bool:
	var p: float = world.season_now.get("p", SEASONS.MIDSUMMER)
	if e.has("season") and not _between(p, e["season"]):
		return false
	if e.has("not_season") and _between(p, e["not_season"]):
		return false
	if e.get("need", "") == "ice" and float(world.season_now.get("ice", 0.0)) < ICE_HARD:
		return false
	return true


## How many days until `e`'s season next begins (0 while in it).
func days_to_season(e: Dictionary) -> float:
	if not e.has("season"):
		return 0.0
	var p: float = world.season_now.get("p", SEASONS.MIDSUMMER)
	var range_p: Vector2 = e["season"]
	if _between(p, range_p):
		return 0.0
	return fposmod(range_p.x - p, 4.0) * SEASONS.SEASON_DAYS


static func _between(p: float, range_p: Vector2) -> bool:
	return fposmod(p - range_p.x, 4.0) < fposmod(range_p.y - range_p.x, 4.0)


func _lake(name: String) -> Dictionary:
	for lake in world.lakes:
		if lake["name"] == name:
			return lake
	return {}


static func _window(h: float, from_to: Vector2) -> float:
	var since := fposmod(h - from_to.x, 24.0)
	var length := fposmod(from_to.y - from_to.x, 24.0)
	if since >= length:
		return 0.0
	return minf(smoothstep(0.0, RAMP_H, since), smoothstep(0.0, RAMP_H, length - since))


# -- seeing them ---------------------------------------------------------------------------------------------

func _watch() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var fwd := -camera.global_basis.z
	var cos_look := cos(deg_to_rad(LOOK_DEG))
	for b in _built:
		var e: Dictionary = b["event"]
		var looking := false
		if b["f"] > 0.5:
			for p in b["places"]:
				for target in _targets(p):
					var to: Vector3 = target - eye
					if to.length() < e["see"] and fwd.dot(to.normalized()) > cos_look:
						looking = true
		_look[e["id"]] = _look.get(e["id"], 0.0) + UPDATE_S if looking else 0.0
		if _look[e["id"]] >= SEE_S and not _seen.has(e["id"]):
			_seen[e["id"]] = {"day": world.day, "time": world.clock()}
			_save()
			print("events: %s (%d of %d)" % [e["name"], _seen.size(), EVENTS.size()])
			_show_note(e["name"])


## Where to look for an event at a place: its middle, or for the procession its lanterns.
func _targets(p: Dictionary) -> Array:
	if p["sprites"].is_empty() or p["path"].is_empty():
		return [p["at"] + Vector3.UP * 1.5]
	return p["sprites"].map(func(s): return s.global_position)


## What a photo can find here (photos.gd): ["event:<id>", where to look] for each event well under way.
func photo_subjects() -> Array:
	var out := []
	for b in _built:
		if b["f"] > 0.5:
			for p in b["places"]:
				for target in _targets(p):
					out.append(["event:" + b["event"]["id"], target])
	return out


## A fire burning steadily at `at` (in parent's frame), as the bonfires': for the gathering (gathering.gd). Returns
## its light, lit; the caller flickers it.
func campfire(parent: Node3D, at: Vector3, s: float) -> OmniLight3D:
	_flames(parent, at + Vector3.UP * 0.2, s)
	_sparks(parent, at + Vector3.UP * 0.4 * s, s, FIRE)
	_smoke(parent, at + Vector3.UP * (1.2 * s + 0.6), s)
	var l := _light(parent, at + Vector3.UP * (0.8 * s + 0.4), FIRE, 8.0 * s + 4.0)
	l.light_energy = 1.6 + s
	return l


## For the journal (finds.gd): each event's name, whether seen, the hint, and when first seen.
func journal_lines() -> Array:
	var out := []
	for e in EVENTS:
		var s: Dictionary = _seen.get(e["id"], {})
		var when := "" if s.is_empty() else "First seen on day %d at %s." % [int(s["day"]), s["time"]]
		out.append([e["name"], not s.is_empty(), e["hint"], when])
	return out


# -- building them -------------------------------------------------------------------------------------------

func _build(e: Dictionary, sec: Node3D, local: Vector2, on_ice := Vector3.INF) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var at: Vector3 = on_ice if sec == null else sec.to_global(Vector3(local.x, sec.height_at(local.x, local.y), local.y))
	var p := {"node": node, "at": at, "lights": [], "parts": [], "sprites": [], "path": PackedVector3Array(), "length": 0.0,
			"sec": sec, "local": local, "things": []}
	var s: float = e["size"]
	match e["kind"]:
		"fire", "forge":
			p["parts"].append(_flames(node, at + Vector3.UP * 0.2, s))
			p["parts"].append(_sparks(node, at + Vector3.UP * 0.4 * s, s, FIRE))
			var up := Vector3.UP * (1.2 * s + 0.6)
			if e.has("smoke"):  # [x, y, z] off the fire in the section's frame: a chimney's top
				var sm: Array = e["smoke"]
				up = Vector3(sm[0], sm[1], sm[2]) if sec == null else sec.global_transform.basis * Vector3(sm[0], sm[1], sm[2])
			p["parts"].append(_smoke(node, at + up, s * (1.6 if e["kind"] == "forge" else 1.0)))
			p["lights"].append([_light(node, at + Vector3.UP * (0.8 * s + 0.4), FIRE, 8.0 * s + 4.0), 1.6 + s])
		"pulse":
			var lift := Vector3.UP * float(e.get("lift", 0.0))
			p["lights"].append([_light(node, at + lift + Vector3.UP * 2.0, STAR, 28.0), 6.0])
			p["parts"].append(_motes(node, at + lift + Vector3.UP * 0.8, 2.5, STAR, 80, 1.0))
		"dance":
			for i in 12:
				var c: Color = FAIRY[i % FAIRY.size()]
				p["sprites"].append(_sprite(node, c, 0.55))
			p["lights"].append([_light(node, at + Vector3.UP * 1.2, Color(0.7, 1.0, 0.8), 10.0), 1.8])
		"procession":
			for q in e["path"]:
				p["path"].append(sec.to_global(Vector3(q[0], sec.height_at(q[0], q[1]) + float(e.get("lift", 1.15)), q[1])))
			for i in p["path"].size() - 1:
				p["length"] += p["path"][i].distance_to(p["path"][i + 1])
			var glow := float(e.get("glow", 1.0))
			var tint: Color = CANDLE if e.get("warm", false) else GHOST
			for i in int(e.get("count", 7)):  # each lantern lights the way round it a little
				var lantern := _sprite(node, tint, 0.7 * glow)
				p["sprites"].append(lantern)
				var l := _light(lantern, Vector3.ZERO, tint, 6.0 * glow)
				p["lights"].append([l, 0.8 * glow])
		"dawn":
			p["lights"].append([_light(node, at + Vector3.UP * 2.5, GOLD, 22.0), 3.0])
			p["parts"].append(_motes(node, at + Vector3.UP * 0.3, s, GOLD, 130, 0.9))
		"lambs":
			_build_lambs(p, s)
		"hay":  # the cocks are laid when it first gets under way (_update), once rays can find the ground
			p["parts"].append(_motes(node, at + Vector3.UP * 1.0, s * 0.8, Color(1.0, 0.85, 0.45), 90, 0.5))
		"supper":
			_build_supper(p, s)
		"fireworks":
			p["parts"].append(_flames(node, at + Vector3.UP * 0.2, s))
			p["parts"].append(_sparks(node, at + Vector3.UP * 0.4 * s, s, FIRE))
			p["parts"].append(_smoke(node, at + Vector3.UP * (1.2 * s + 0.6), s))
			p["lights"].append([_light(node, at + Vector3.UP * (0.8 * s + 0.4), FIRE, 8.0 * s + 4.0), 1.6 + s])
			_build_rockets(p)
		"carols":
			_build_carols(p, s)
		"fair":
			_build_fair(p, s)
		"wisps":
			for i in 6:  # each a pale light that wanders over the bog, lighting the reeds under it a little
				var w := _sprite(node, WISP, 0.5)
				p["sprites"].append(w)
				p["lights"].append([_light(w, Vector3.ZERO, WISP, 4.5), 0.6])
		"candles":
			_build_candles(p, s)
		"bounds":
			_build_bounds(p, e)
		"cheeses":
			_build_cheeses(p, e)
		"maypole":
			_build_maypole(p, e)
		"folk":
			_build_folk(p, e)
		"drove":
			_build_drove(p, e)
	return p


## The ground at (dx, dz) metres off a place's middle (on the ice, the ice).
func _ground_off(p: Dictionary, dx: float, dz: float) -> Vector3:
	var sec: Node3D = p["sec"]
	if sec == null:
		return p["at"] + Vector3(dx, 0.0, dz)
	var l: Vector2 = p["local"] + Vector2(dx, dz)
	return sec.to_global(Vector3(l.x, sec.height_at(l.x, l.y), l.y))


static func _material(colour: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot_y := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation.y = rot_y
	parent.add_child(m)
	return m


## A cloaked figure (a villager seen at a distance, or after dark): a dark body and a head. Its feet at `at`.
## One of the rigged villagers (the `i`th of PEOPLE_SCENES, in turn) under `parent`, without its collision:
## {"node", "ap"}, or {} when that villager is not imported.
func _person(parent: Node3D, i: int) -> Dictionary:
	var path: String = PEOPLE_SCENES[i % PEOPLE_SCENES.size()]
	if not ResourceLoader.exists(path):
		return {}
	var root := Node3D.new()
	parent.add_child(root)
	var model := (load(path) as PackedScene).instantiate() as Node3D
	for c in model.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()  # no collision: it must not trip the walker or catch rays
	root.add_child(model)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	return {"node": root, "ap": aps[0] if not aps.is_empty() else null}


## Plays `anim` on `ap` over and over (Interact and Farm_Harvest import as one-offs), started `phase` seconds in so
## a group does not move as one; "Idle" where the model has no such animation.
func _loop(ap: AnimationPlayer, anim: String, phase: float) -> void:
	if ap == null:
		return
	if not ap.has_animation(anim):
		anim = "Idle"
		if not ap.has_animation(anim):
			return
	var a := ap.get_animation(anim)
	a.loop_mode = Animation.LOOP_LINEAR
	ap.play(anim)
	ap.seek(fposmod(phase, a.length), true)


## A body for an event: the `i`th villager at `at` (in `parent`'s frame) playing `anim` over and over, marked with
## the "rigged" meta; or, where the villagers are not imported, a plain figure in `colour`.
func _body(parent: Node3D, at: Vector3, colour: Color, i: int, anim: String) -> Node3D:
	var person := _person(parent, i)
	if person.is_empty():
		return _figure(parent, at, colour)
	var f: Node3D = person["node"]
	f.position = at
	f.set_meta("rigged", true)
	_loop(person["ap"], anim, i * 1.37)
	return f


func _figure(parent: Node3D, at: Vector3, colour: Color) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	var body := CapsuleMesh.new()
	body.radius = 0.24
	body.height = 1.45
	_mesh(root, body, _material(colour), Vector3(0, 0.72, 0))
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.24
	_mesh(root, head, _material(Color(0.72, 0.56, 0.45)), Vector3(0, 1.55, 0))
	return root


## Spring lambs: small ones skipping and running about the fold (sheep_01 at half size, or a woolly stand-in).
func _build_lambs(p: Dictionary, r: float) -> void:
	for i in 6:
		var lamb := Node3D.new()
		p["node"].add_child(lamb)
		if ResourceLoader.exists(SHEEP_SCENE):
			var model := (load(SHEEP_SCENE) as PackedScene).instantiate() as Node3D
			for c in model.find_children("*", "CollisionObject3D", true, false):
				c.queue_free()
			model.scale = Vector3.ONE * 0.5
			lamb.add_child(model)
		else:
			var wool := SphereMesh.new()
			wool.radius = 0.22
			wool.height = 0.36
			_mesh(lamb, wool, _material(Color(0.93, 0.92, 0.88)), Vector3(0, 0.32, 0))
		p["things"].append({"node": lamb, "phase": i * 1.7, "r": r * (0.35 + 0.1 * i), "speed": 0.5 + 0.13 * i})


## Haymaking: the hay raked up in rounded cocks across the meadow (off the paths, clear of hedges and props),
## chaff drifting gold in the sun.
func _build_hay(p: Dictionary, r: float) -> void:
	var straw := _material(Color(0.68, 0.58, 0.34), 1.0)
	var cock := SphereMesh.new()  # a dome: the lower half is under the ground
	cock.radius = 0.95
	cock.height = 2.3
	cock.radial_segments = 12
	cock.rings = 8
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var placed := 0
	for i in 40:
		if placed >= 10:
			break
		var a := rng.randf() * TAU
		var d := r * sqrt(rng.randf())
		var g := _ground_off(p, cos(a) * d, sin(a) * d * 0.7)
		if not _open_ground(p, g):
			continue
		var m := _mesh(p["node"], cock, straw, g - p["node"].global_position + Vector3.UP * 0.1, rng.randf() * TAU)
		m.scale = Vector3(1.0, rng.randf_range(0.8, 1.05), 1.0) * rng.randf_range(0.85, 1.1)
		placed += 1
	p["hay_tries"] = int(p.get("hay_tries", 0)) + 1
	if placed > 0 or p["hay_tries"] >= 8:  # (none found: the physics may not be up yet, so it tries again)
		p["hay_laid"] = true


## Room for something to stand at `g`: the bare floor of the section (no prop, hedge or wall within a metre or
## so) and well off its walk path.
func _open_ground(p: Dictionary, g: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	for off in [Vector3.ZERO, Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + off + Vector3.UP * 6.0, g + off - Vector3.UP * 2.0))
		if hit.is_empty() or hit["collider"].name != "Floor":
			return false
	var sec: Node3D = p["sec"]
	if sec != null and sec.has_method("walk_path"):
		var path: Path3D = sec.walk_path()
		if path != null:
			var local := path.to_local(g)
			if path.curve.get_closest_point(local).distance_to(local) < 3.5:
				return false
	return true


## The harvest supper: a long table with benches either side, lanterns along it, a fire to one end, and the
## villagers at it.
func _build_supper(p: Dictionary, length: float) -> void:
	var node: Node3D = p["node"]
	var at: Vector3 = p["at"]
	var wood := _material(Color(0.36, 0.25, 0.15))
	var cloth := _material(Color(0.88, 0.85, 0.76))
	var top := BoxMesh.new()
	top.size = Vector3(length, 0.06, 1.0)
	_mesh(node, top, cloth, at + Vector3(0, 0.76, 0))
	var leg := BoxMesh.new()
	leg.size = Vector3(0.08, 0.74, 0.08)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_mesh(node, leg, wood, at + Vector3(sx * (length / 2.0 - 0.2), 0.37, sz * 0.4))
	var bench := BoxMesh.new()
	bench.size = Vector3(length - 0.4, 0.45, 0.3)
	for sz in [-1.0, 1.0]:
		_mesh(node, bench, wood, at + Vector3(0, 0.22, sz * 0.85))
	var coats := [Color(0.3, 0.22, 0.16), Color(0.42, 0.18, 0.14), Color(0.22, 0.28, 0.2), Color(0.32, 0.3, 0.38),
			Color(0.5, 0.38, 0.22), Color(0.25, 0.2, 0.25)]
	for i in 6:  # sat at the table (a plain figure sits low: only its top half shows above the bench)
		var x := (float(i % 3) - 1.0) * length * 0.3 + (0.4 if i >= 3 else -0.4)
		var f := _body(node, at + Vector3(x, 0.0, 0.85 if i >= 3 else -0.85), coats[i], i, "Sitting_Idle")
		if f.has_meta("rigged"):  # feet just in front of the bench, facing the table (the model faces +z)
			f.position.z = at.z + (0.85 - SEAT_FRONT_M if i >= 3 else -0.85 + SEAT_FRONT_M)
			f.rotation.y = PI if i >= 3 else 0.0
		else:
			f.scale = Vector3(1.0, 0.72, 1.0)
		p["things"].append({"node": f, "phase": i * 1.3})
	for i in 4:
		var x := (float(i) - 1.5) * length / 4.0
		var lantern := _sprite(node, GOLD, 0.45)
		lantern.position = at + Vector3(x, 1.05, 0.0)
		p["lights"].append([_light(node, at + Vector3(x, 1.4, 0.0), GOLD, 7.0), 0.9])
	var fire := at + Vector3(length / 2.0 + 2.5, 0.0, 0.0)
	p["parts"].append(_flames(node, fire + Vector3.UP * 0.2, 0.9))
	p["parts"].append(_sparks(node, fire + Vector3.UP * 0.4, 0.9, FIRE))
	p["lights"].append([_light(node, fire + Vector3.UP * 1.1, FIRE, 11.0), 2.2])


## Rockets for bonfire night: a few emitters that each burst high over the hill in turn, with a flash.
func _build_rockets(p: Dictionary) -> void:
	for k in 3:
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
		pm.direction = Vector3.UP
		pm.spread = 180.0
		pm.initial_velocity_min = 7.0
		pm.initial_velocity_max = 10.0
		pm.gravity = Vector3(0, -3.0, 0)
		pm.damping_min = 2.0
		pm.damping_max = 3.0
		pm.color_ramp = _ramp([0.0, 0.6, 1.0], [Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
		var mat := _glow_material(Color.WHITE, BaseMaterial3D.BILLBOARD_PARTICLES)
		var burst := _particles(p["node"], p["at"] + Vector3.UP * 30.0, 90, 2.2, pm, _quad(0.5, mat))
		burst.one_shot = true
		burst.explosiveness = 0.95
		burst.preprocess = 0.0
		burst.emitting = false
		burst.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
		var flash := _light(p["node"], p["at"] + Vector3.UP * 30.0, Color.WHITE, 60.0)
		p["things"].append({"burst": burst, "mat": mat, "flash": flash, "wait": 0.6 + k * 1.1, "t": 9.0})


## Carol singers: cloaked figures in a half ring by the lamp, each with a lantern on a pole, swaying as they
## sing; their song plays among them (sounds/carols) if you have supplied it.
func _build_carols(p: Dictionary, r: float) -> void:
	var node: Node3D = p["node"]
	var cloaks := [Color(0.25, 0.12, 0.1), Color(0.14, 0.16, 0.24), Color(0.18, 0.2, 0.14), Color(0.3, 0.26, 0.2),
			Color(0.16, 0.13, 0.12)]
	for i in 5:
		var a := PI * (0.15 + 0.7 * i / 4.0)
		var f := _body(node, _ground_off(p, cos(a) * r, sin(a) * r) - node.global_position, cloaks[i], i, "Idle")
		f.rotation.y = atan2(cos(a), sin(a))  # facing the middle
		var lantern := _sprite(f, GOLD, 0.35)
		lantern.position = Vector3(0.28, 1.75, -0.1)
		var l := _light(f, Vector3(0.28, 1.75, -0.1), GOLD, 5.0)
		p["lights"].append([l, 0.7])
		p["things"].append({"node": f, "phase": i * 0.9})
	var song := SOUNDS.stream("carols")
	if song != null and world.clock_runs:
		var player := AudioStreamPlayer3D.new()
		player.stream = song
		player.unit_size = 6.0
		player.max_distance = 60.0
		player.volume_db = -4.0
		node.add_child(player)
		player.global_position = p["at"] + Vector3.UP * 1.5
		p["song"] = player


## All Souls: little candles on the graves round the place, and a soft light over each knot of them.
func _build_candles(p: Dictionary, r: float) -> void:
	var node: Node3D = p["node"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1102  # the same graves every year
	for i in 34:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var c := _sprite(node, CANDLE, rng.randf_range(0.3, 0.42))
		c.position = _ground_off(p, cos(a) * d, sin(a) * d) - node.global_position + Vector3.UP * 0.35
		p["things"].append({"node": c, "phase": rng.randf() * TAU})
	for i in 3:
		var a := TAU * i / 3.0
		p["lights"].append([_light(node, _ground_off(p, cos(a) * r * 0.5, sin(a) * r * 0.5) - node.global_position
				+ Vector3.UP * 0.8, CANDLE, r * 0.9), 1.4])


## The frost fair: braziers in a ring out on the ice, striped booths between them, and skaters circling.
func _build_fair(p: Dictionary, r: float) -> void:
	var node: Node3D = p["node"]
	var at: Vector3 = p["at"]
	var stripes := [Color(0.7, 0.16, 0.12), Color(0.15, 0.3, 0.55), Color(0.8, 0.65, 0.25)]
	for i in 6:
		var a := TAU * i / 6.0
		var b := at + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var pan := CylinderMesh.new()
		pan.top_radius = 0.35
		pan.bottom_radius = 0.2
		pan.height = 0.5
		_mesh(node, pan, _material(Color(0.12, 0.1, 0.09)), b + Vector3.UP * 0.6)
		p["parts"].append(_flames(node, b + Vector3.UP * 0.85, 0.35))
		p["lights"].append([_light(node, b + Vector3.UP * 1.4, FIRE, 6.0), 1.0])
		var tent := CylinderMesh.new()  # a booth: a cone of striped canvas
		tent.top_radius = 0.02
		tent.bottom_radius = 1.4
		tent.height = 2.4
		tent.radial_segments = 8
		var t_at := at + Vector3(cos(a + PI / 6.0) * (r + 2.5), 1.2, sin(a + PI / 6.0) * (r + 2.5))
		_mesh(node, tent, _material(stripes[i % 3]), t_at)
	var coats := [Color(0.4, 0.15, 0.12), Color(0.2, 0.24, 0.35), Color(0.3, 0.3, 0.2), Color(0.45, 0.35, 0.25)]
	for i in 4:
		var f := _body(node, at - node.global_position, coats[i], i, "Walk")
		p["things"].append({"node": f, "phase": i * TAU / 4.0, "r": r * (0.45 + 0.12 * i), "speed": 0.35 + 0.05 * i})


## The ground at (x, z) in a place's section frame.
func _sec_ground(p: Dictionary, x: float, z: float) -> Vector3:
	var sec: Node3D = p["sec"]
	return sec.to_global(Vector3(x, sec.height_at(x, z), z))


## A point `d` metres along a line of section-frame points, and the line's length.
static func _along2(pts: Array, d: float) -> Vector2:
	for i in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		if d <= seg:
			return pts[i].lerp(pts[i + 1], d / seg)
		d -= seg
	return pts[pts.size() - 1]


static func _length2(pts: Array) -> float:
	var n := 0.0
	for i in pts.size() - 1:
		n += pts[i].distance_to(pts[i + 1])
	return n


## Beating the bounds: the parish in a straggling line, walking round the event's path (a loop), the boys and
## the curate with willow wands to beat the mere stones.
func _build_bounds(p: Dictionary, e: Dictionary) -> void:
	var pts := []
	for q in e["path"]:
		pts.append(Vector2(q[0], q[1]))
	p["pts"] = pts
	p["length"] = _length2(pts)
	var coats := [Color(0.12, 0.12, 0.14), Color(0.42, 0.18, 0.14), Color(0.3, 0.22, 0.16), Color(0.22, 0.28, 0.2),
			Color(0.5, 0.38, 0.22), Color(0.32, 0.3, 0.38), Color(0.25, 0.2, 0.25), Color(0.45, 0.4, 0.32),
			Color(0.2, 0.24, 0.35)]
	var wood := _material(Color(0.55, 0.45, 0.3))
	var wand := CylinderMesh.new()
	wand.top_radius = 0.015
	wand.bottom_radius = 0.025
	wand.height = 1.9
	for i in coats.size():
		var f := _body(p["node"], p["at"] - p["node"].global_position, coats[i], i, "Walk")
		if i == 0 or i % 2 == 1:  # the parson goes first; every other one carries a wand
			var w := _mesh(f, wand, wood, Vector3(0.3, 1.25, 0.1))
			w.rotation.x = -0.35
		if i % 3 == 2:
			f.scale = Vector3.ONE * 0.75  # the boys
		p["things"].append({"node": f, "phase": i * 1.9})


## The cheese rolling: a crowd at the crown and at the foot by the bales, and every so often two cheeses bowled
## down the path with three young men pelting after them, one of them head over heels.
func _build_cheeses(p: Dictionary, e: Dictionary) -> void:
	var node: Node3D = p["node"]
	var a := Vector2(e["path"][0][0], e["path"][0][1])
	var b := Vector2(e["path"][1][0], e["path"][1][1])
	p["pts"] = [a, b]
	p["length"] = a.distance_to(b)
	var dir := (b - a).normalized()
	var side := Vector2(-dir.y, dir.x)
	p["heading"] = atan2(dir.x, dir.y)
	var coats := [Color(0.42, 0.18, 0.14), Color(0.3, 0.22, 0.16), Color(0.22, 0.28, 0.2), Color(0.5, 0.38, 0.22),
			Color(0.32, 0.3, 0.38), Color(0.25, 0.2, 0.25), Color(0.45, 0.4, 0.32), Color(0.2, 0.24, 0.35)]
	for i in 12:  # the crowd: five at the top either side of the start, seven along the foot
		var at: Vector2
		if i < 5:  # beside the start, clear of the run
			at = a - dir * 1.0 + side * [-4.2, -2.8, 2.8, 4.2, 5.6][i]
		else:  # behind the bales, looking up the hill
			at = b + dir * 2.2 + side * ((i - 8) * 1.4) + dir * (0.6 if i % 2 else -0.4)
		var f := _body(node, _sec_ground(p, at.x, at.y) - node.global_position, coats[i % coats.size()], i, "Idle_Talking")
		f.rotation.y = p["heading"] + (0.0 if i < 5 else PI)
		p["things"].append({"node": f, "role": "crowd", "phase": i * 1.1})
	var cheese := CylinderMesh.new()
	cheese.top_radius = 0.26
	cheese.bottom_radius = 0.26
	cheese.height = 0.14
	cheese.radial_segments = 16
	var rind := _material(Color(0.86, 0.68, 0.3), 0.7)
	for k in 2:
		var pivot := Node3D.new()
		node.add_child(pivot)
		var spin := Node3D.new()
		pivot.add_child(spin)
		var m := _mesh(spin, cheese, rind, Vector3.ZERO)
		m.rotation.z = PI / 2.0  # its axis across the slope, so it rolls down it
		p["things"].append({"node": pivot, "spin": spin, "role": "cheese", "lag": k * 0.06, "off": (k - 0.5) * 1.2})
	for k in 3:
		var f := _body(node, Vector3.ZERO, coats[(k + 3) % coats.size()], k + 1, "Jog_Fwd")
		p["things"].append({"node": f, "role": "runner", "lag": 0.1 + k * 0.05, "off": (k - 1) * 1.4, "tumble": k == 1})


func _cheeses(p: Dictionary) -> void:
	var cycle := 11.0  # seconds from one bowling to the next
	var u := fposmod(_t, cycle) / cycle
	var pts: Array = p["pts"]
	var dir: Vector2 = (pts[1] - pts[0]).normalized()
	var side := Vector2(-dir.y, dir.x)
	for th in p["things"]:
		var n: Node3D = th["node"]
		match th["role"]:
			"crowd":  # cheering: swaying, bobbing as the cheeses go
				n.rotation.z = 0.08 * sin(_t * 3.0 + th["phase"])
			"cheese", "runner":
				var run := clampf((u - th["lag"]) / 0.55, 0.0, 1.0)  # gathering speed down the face
				var d: float = p["length"] * run * run
				var l: Vector2 = _along2(pts, d) + side * th["off"] * (1.0 + 0.4 * run)
				var g := _sec_ground(p, l.x, l.y)
				n.visible = u >= th["lag"] and u < 0.9
				n.rotation.y = p["heading"]
				if th["role"] == "cheese":
					n.global_position = g + Vector3.UP * (0.26 + 0.3 * absf(sin(d * 0.9 + th["off"])))
					th["spin"].rotation.x = d / 0.26
				elif th["tumble"] and run > 0.35 and run < 0.8:  # head over heels down the steepest part
					n.global_position = g + Vector3.UP * 0.7
					n.rotation.x = (run - 0.35) * 14.0
				else:
					n.global_position = g + Vector3.UP * 0.12 * absf(sin(_t * 9.0 + th["off"]))
					n.rotation.x = 0.25 + 0.1 * run  # leaning back against the slope, legs going


## Dancing the maypole: dancers in pairs going round the pole opposite ways, weaving in and out past each other,
## each holding a ribbon that runs up to the pole's crown.
func _build_maypole(p: Dictionary, e: Dictionary) -> void:
	var node: Node3D = p["node"]
	var frocks := [Color(0.95, 0.93, 0.86), Color(0.35, 0.5, 0.75), Color(0.92, 0.9, 0.82), Color(0.4, 0.55, 0.3)]
	var ribbons := [Color(0.95, 0.25, 0.3), Color(0.25, 0.55, 0.95), Color(1.0, 0.85, 0.25), Color(0.4, 0.8, 0.4),
			Color(0.95, 0.55, 0.85), Color(1.0, 1.0, 1.0), Color(0.6, 0.4, 0.9), Color(1.0, 0.55, 0.2)]
	var tape := BoxMesh.new()
	tape.size = Vector3(0.06, 0.012, 1.0)
	for i in int(e.get("count", 8)):
		var f := _body(node, Vector3.ZERO, frocks[i % frocks.size()], i, "Walk")
		f.scale = Vector3.ONE * (0.85 if i % 2 else 0.92)
		var hold := Node3D.new()
		node.add_child(hold)
		var m := _mesh(hold, tape, _material(ribbons[i % ribbons.size()], 0.6), Vector3(0, 0, -0.5))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p["things"].append({"node": f, "ribbon": hold, "dir": 1.0 if i % 2 == 0 else -1.0, "slot": TAU * i / int(e.get("count", 8))})
	p["top"] = p["at"] + Vector3.UP * float(e.get("top", 6.2))


func _maypole(p: Dictionary, e: Dictionary) -> void:
	var r: float = e["size"]
	var w := 0.32  # radians a second round the pole
	var top: Vector3 = p["top"]
	for th in p["things"]:
		var dir: float = th["dir"]
		var a: float = th["slot"] + dir * _t * w
		var rr := r + 0.55 * dir * sin(4.0 * _t * w + th["slot"] * 2.0)  # in past one, out past the next
		var g := _ground_off(p, cos(a) * rr, sin(a) * rr)
		var f: Node3D = th["node"]
		f.global_position = g + Vector3.UP * 0.1 * absf(sin(_t * 6.0 + th["slot"]))
		f.rotation.y = atan2(-sin(a) * dir, cos(a) * dir)  # facing along the way round
		var hand := g + Vector3.UP * 1.25
		var rb: Node3D = th["ribbon"]
		rb.global_position = top
		rb.look_at(hand, Vector3.UP)
		rb.scale = Vector3(1.0, 1.0, top.distance_to(hand))


## Folk at work or at play: villagers bending to the crop at their spots, each with a basket at their feet, or
## children running about a yard.
func _build_folk(p: Dictionary, e: Dictionary) -> void:
	var node: Node3D = p["node"]
	var coats := [Color(0.42, 0.18, 0.14), Color(0.88, 0.85, 0.76), Color(0.3, 0.22, 0.16), Color(0.22, 0.28, 0.2),
			Color(0.5, 0.38, 0.22), Color(0.32, 0.3, 0.38), Color(0.82, 0.78, 0.66), Color(0.2, 0.24, 0.35)]
	var basket := CylinderMesh.new()
	basket.top_radius = 0.32
	basket.bottom_radius = 0.24
	basket.height = 0.38
	var wicker := _material(Color(0.62, 0.48, 0.28))
	var spots: Array = e.get("spots", [])
	var work: bool = e.get("mode", "work") == "work"
	for i in int(e.get("count", 6)):
		var person := _person(node, i)
		var f: Node3D = person["node"] if person else _figure(node, Vector3.ZERO, coats[(i * 3) % coats.size()])
		f.scale = Vector3.ONE * float(e.get("scale", 1.0))
		var th := {"node": f, "phase": i * 1.37, "speed": 0.9 + 0.17 * (i % 4), "r": e["size"] * (0.4 + 0.12 * (i % 5))}
		if work and i < spots.size():
			th["spot"] = Vector2(spots[i][0], spots[i][1])
			var g := _ground_off(p, th["spot"].x, th["spot"].y)
			f.global_position = g
			# turned in to the work in the middle (a worker on the middle itself faces any way)
			f.rotation.y = atan2(-th["spot"].x, -th["spot"].y) if th["spot"].length() > 0.3 else i * 2.1
			if e.get("basket", true):
				_mesh(node, basket, wicker, g - node.global_position + Vector3(0.55, 0.19, 0.25))
		if person:
			th["ap"] = person["ap"]
			_loop(person["ap"], str(e.get("anim", "Farm_Harvest")) if th.has("spot") else "Jog_Fwd", th["phase"])
		p["things"].append(th)
	var kites := mini(int(e.get("kites", 0)), p["things"].size())
	if kites > 0:  # each of the first few runs with a kite on a string: a diamond sail and a tail of rag bows
		var cloth := [Color(0.85, 0.22, 0.16), Color(0.95, 0.8, 0.22), Color(0.22, 0.4, 0.8), Color(0.92, 0.9, 0.84)]
		var sail := QuadMesh.new()
		sail.size = Vector2(0.95, 0.95)
		var bow := QuadMesh.new()
		bow.size = Vector2(0.22, 0.14)
		var line := CylinderMesh.new()
		line.top_radius = 0.01
		line.bottom_radius = 0.01
		line.height = 1.0
		line.radial_segments = 4
		line.rings = 1
		var twine := _material(Color(0.86, 0.83, 0.74))
		for i in kites:
			var mat := _material(cloth[i % cloth.size()], 0.7)
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			var kite := Node3D.new()
			node.add_child(kite)
			var s := _mesh(kite, sail, mat, Vector3.ZERO)
			s.rotation.z = PI / 4.0
			for k in 5:
				_mesh(kite, bow, mat, Vector3(0.0, -0.8 - 0.32 * k, 0.0)).rotation.z = 0.5 * (k % 2 * 2 - 1)
			var string := _mesh(node, line, twine, Vector3.ZERO)
			string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p["things"][i]["kite"] = kite
			p["things"][i]["string"] = string


func _folk(p: Dictionary, e: Dictionary) -> void:
	for th in p["things"]:
		var f: Node3D = th["node"]
		if th.has("spot"):  # bent to it a while, then up to drop an armful in the basket
			if th.has("ap"):
				continue  # a villager works by its own animation
			var u := fposmod(_t * 0.2 + th["phase"], 1.0)
			f.rotation.x = 0.85 * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.75, 0.85, u))
		else:  # running round in loops about the yard, now one way, now the other
			var a: float = _t * th["speed"] * (1.0 if int(th["phase"]) % 2 == 0 else -1.0) + th["phase"]
			var r: float = th["r"] * (0.75 + 0.25 * sin(_t * 0.5 + th["phase"]))
			var g := _ground_off(p, cos(a) * r * 1.4, sin(a) * r * 0.6)
			f.global_position = g + (Vector3.ZERO if th.has("ap") else Vector3.UP * 0.12 * absf(sin(_t * 8.0 + th["phase"])))
			var ahead := Vector2(-sin(a) * 1.4, cos(a) * 0.6) * signf(th["speed"] * (1.0 if int(th["phase"]) % 2 == 0 else -1.0))
			f.rotation.y = atan2(ahead.x, ahead.y)
			if th.has("kite"):  # flying down the wind above the runner, dipping and swinging
				var hand := f.global_position + Vector3.UP * 1.1 * f.scale.y
				var ph: float = th["phase"]
				var top := hand + KITE_WIND * (6.5 + ph) + Vector3(0.9 * sin(_t * 0.8 + ph), 7.5 + 0.7 * sin(_t * 1.3 + ph), 0.0)
				var kite: Node3D = th["kite"]
				kite.global_position = top
				kite.look_at(hand, Vector3.UP)
				kite.rotate_object_local(Vector3.FORWARD, 0.3 * sin(_t * 1.7 + ph))
				var run := top - hand
				var string: MeshInstance3D = th["string"]
				string.global_basis = Basis(Quaternion(Vector3.UP, run.normalized())) * Basis.from_scale(Vector3(1.0, run.length(), 1.0))
				string.global_position = (hand + top) / 2.0


## A drove: "count" cattle walking the "path" (section frame) nose to tail, a drover before them and one behind
## with a stick, then nothing for "pause" metres before they come round again (the flitting to the shieling).
func _build_drove(p: Dictionary, e: Dictionary) -> void:
	var pts := []
	for q in e["path"]:
		pts.append(Vector2(q[0], q[1]))
	p["pts"] = pts
	p["length"] = _length2(pts)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.015
	stick.bottom_radius = 0.025
	stick.height = 1.6
	var wood := _material(Color(0.45, 0.34, 0.22))
	var n := int(e.get("count", 6))
	var gap := float(e.get("gap", 3.0))
	for i in n + 2:
		var thing: Node3D
		if i == 0 or i == n + 1:
			thing = _body(p["node"], Vector3.ZERO, Color(0.3, 0.26, 0.2) if i == 0 else Color(0.42, 0.2, 0.15), 2 if i == 0 else 0, "Walk")
			var w := _mesh(thing, stick, wood, Vector3(0.3, 0.95, 0.15))
			w.rotation.x = -0.3
		else:
			thing = Node3D.new()
			p["node"].add_child(thing)
			if ResourceLoader.exists(COW_SCENE):
				var model := (load(COW_SCENE) as PackedScene).instantiate() as Node3D
				for c in model.find_children("*", "CollisionObject3D", true, false):
					c.queue_free()
				model.scale = Vector3.ONE * (0.95 + 0.04 * (i % 3))
				thing.add_child(model)
			else:
				var hide := BoxMesh.new()
				hide.size = Vector3(0.7, 0.8, 1.7)
				_mesh(thing, hide, _material(Color(0.45, 0.27, 0.16)), Vector3(0, 0.9, 0))
		# the drovers walk a little apart from the beasts
		p["things"].append({"node": thing, "back": i * gap + (1.5 if i == n + 1 else 0.0), "phase": i * 1.3,
				"cow": i > 0 and i <= n})


func _drove(p: Dictionary, e: Dictionary) -> void:
	var pause: float = e.get("pause", 25.0)
	var total: float = p["length"] + pause
	for th in p["things"]:
		var d: float = fposmod(_t * float(e.get("speed", 0.8)) - th["back"], total) - pause / 2.0
		var node: Node3D = th["node"]
		var inside: bool = d >= 0.0 and d <= p["length"]
		node.visible = inside
		if not inside:
			continue
		var l := _along2(p["pts"], d)
		var ahead := _along2(p["pts"], minf(d + 0.8, p["length"])) - l
		var sway := 0.25 * sin(th["phase"] * 2.0) if th["cow"] else 0.0  # a beast or two off the line
		var side := Vector2(-ahead.y, ahead.x).normalized() * sway if ahead.length() > 0.01 else Vector2.ZERO
		node.global_position = _sec_ground(p, l.x + side.x, l.y + side.y)
		if ahead.length() > 0.01:
			node.rotation.y = atan2(ahead.x, ahead.y)
		node.rotation.z = (0.03 if th["cow"] else 0.05) * sin(_t * 3.0 + th["phase"])


## Each frame, while under way: flickering fires, the pulsing star, the dancers and the procession moving.
func _animate(b: Dictionary, _delta: float) -> void:
	var e: Dictionary = b["event"]
	var f: float = b["f"]
	for p in b["places"]:
		match e["kind"]:
			"fire", "forge":
				var l: Array = p["lights"][0]
				l[0].light_energy = l[1] * f * (0.8 + 0.2 * sin(_t * 13.0 + p["at"].x) + 0.12 * sin(_t * 23.7))
			"pulse":
				var l: Array = p["lights"][0]
				l[0].light_energy = l[1] * f * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(_t * 0.9), 2.0))
			"dance":
				var r: float = e["size"]
				var n: int = p["sprites"].size()
				for i in n:
					var a := _t * 0.7 + TAU * i / n
					var rr := r * (0.9 + 0.12 * sin(_t * 1.7 + i))
					var y := 1.0 + 0.35 * sin(_t * 2.3 + i * 1.3) + 0.3 * (i % 2)
					var s: MeshInstance3D = p["sprites"][i]
					s.global_position = p["at"] + Vector3(cos(a) * rr, y, sin(a) * rr)
					s.transparency = 1.0 - f * (0.85 + 0.15 * sin(_t * 5.0 + i * 2.1))
				p["lights"][0][0].light_energy = p["lights"][0][1] * f
			"procession":
				var n: int = p["sprites"].size()
				var pause: float = e.get("pause", 30.0)
				for i in n:  # each walks the way, then again
					var d: float = fposmod(_t * float(e.get("speed", 0.9)) - i * float(e.get("gap", 3.2)), p["length"] + pause) - pause / 2.0
					var s: MeshInstance3D = p["sprites"][i]
					var inside: bool = d >= 0.0 and d <= p["length"]
					s.visible = inside
					if inside:
						s.global_position = _along(p["path"], d) + Vector3.UP * 0.05 * sin(_t * 2.0 + i)
						s.transparency = 1.0 - f * (0.8 + 0.15 * sin(_t * 3.1 + i))
				for l in p["lights"]:
					l[0].light_energy = l[1] * f * (0.85 + 0.15 * sin(_t * 4.0 + l[0].get_instance_id() % 7))
			"dawn":
				p["lights"][0][0].light_energy = p["lights"][0][1] * f
			"lambs":
				for th in p["things"]:  # running round in loops, skipping up now and then
					var a: float = _t * th["speed"] + th["phase"]
					var r: float = th["r"] * (0.8 + 0.2 * sin(_t * 0.7 + th["phase"]))
					var g := _ground_off(p, cos(a) * r, sin(a) * r)
					var skip := maxf(0.0, sin(_t * 7.0 + th["phase"] * 3.0)) * 0.25 * float(sin(_t * 0.9 + th["phase"]) > 0.3)
					th["node"].global_position = g + Vector3.UP * skip
					th["node"].rotation.y = -a  # the model faces +z: along the loop
			"hay":
				pass
			"supper", "carols":
				for th in p["things"]:  # leaning in to talk, swaying as they sing
					th["node"].rotation.z = 0.05 * sin(_t * 1.3 + th["phase"])
				for l in p["lights"]:
					l[0].light_energy = l[1] * f * (0.88 + 0.12 * sin(_t * 9.0 + l[0].get_instance_id() % 11))
				if p.has("song"):
					var song: AudioStreamPlayer3D = p["song"]
					if not song.playing and f > 0.5:
						song.play()
			"fireworks":
				var l: Array = p["lights"][0]
				l[0].light_energy = l[1] * f * (0.8 + 0.2 * sin(_t * 13.0 + p["at"].x) + 0.12 * sin(_t * 23.7))
				for th in p["things"]:
					th["wait"] -= _delta
					th["t"] += _delta
					var flash: OmniLight3D = th["flash"]
					flash.light_energy = 4.0 * f * maxf(0.0, 1.0 - th["t"] * 2.5)
					if th["wait"] <= 0.0 and f > 0.5:
						th["wait"] = randf_range(1.6, 4.0)
						th["t"] = 0.0
						var c: Color = SKY_COLOURS[randi() % SKY_COLOURS.size()]
						th["mat"].albedo_color = c
						flash.light_color = c
						var at: Vector3 = p["at"] + Vector3(randf_range(-12.0, 12.0), randf_range(24.0, 36.0), randf_range(-12.0, 12.0))
						var burst: GPUParticles3D = th["burst"]
						burst.global_position = at
						flash.global_position = at
						burst.restart()
			"wisps":
				var r: float = e["size"]
				var n: int = p["sprites"].size()
				for i in n:  # drifting slowly on looping courses, dipping, each going out now and then
					var k := float(i)
					var dx := r * 0.8 * sin(_t * (0.07 + 0.013 * k) + k * 1.9)
					var dz := r * 0.8 * sin(_t * (0.05 + 0.011 * k) + k * 3.7 + 1.0)
					var g := _ground_off(p, dx, dz)
					var s: MeshInstance3D = p["sprites"][i]
					s.global_position = Vector3(g.x, maxf(g.y, p["at"].y + 0.5) + 0.7 + 0.25 * sin(_t * 0.6 + k), g.z)
					var on := clampf(0.5 + 1.5 * sin(_t * (0.11 + 0.02 * k) + k * 2.3), 0.0, 1.0)
					s.transparency = 1.0 - f * on * (0.75 + 0.2 * sin(_t * 3.3 + k))
					p["lights"][i][0].light_energy = p["lights"][i][1] * f * on
			"candles":
				for th in p["things"]:  # each flame flickering on its own
					th["node"].transparency = 1.0 - f * (0.7 + 0.25 * sin(_t * 7.0 + th["phase"]) + 0.05 * sin(_t * 17.0))
				for l in p["lights"]:
					l[0].light_energy = l[1] * f * (0.85 + 0.15 * sin(_t * 8.0 + l[0].get_instance_id() % 13))
			"bounds":
				for th in p["things"]:  # each walking the loop in turn, a little apart
					var d: float = fposmod(_t * 0.85 - th["phase"], p["length"])
					var l := _along2(p["pts"], d)
					var ahead := _along2(p["pts"], fposmod(d + 0.6, p["length"])) - l
					th["node"].global_position = _sec_ground(p, l.x, l.y) + Vector3.UP * 0.04 * absf(sin(_t * 5.0 + th["phase"]))
					if ahead.length() > 0.01:
						th["node"].rotation.y = atan2(ahead.x, ahead.y)
					th["node"].rotation.z = 0.04 * sin(_t * 2.5 + th["phase"])
			"cheeses":
				_cheeses(p)
			"maypole":
				_maypole(p, e)
			"folk":
				_folk(p, e)
			"drove":
				_drove(p, e)
			"fair":
				for th in p["things"]:  # skating round, leaning into the turn
					var a: float = _t * th["speed"] + th["phase"]
					var r: float = th["r"]
					th["node"].global_position = p["at"] + Vector3(cos(a) * r, 0.0, sin(a) * r)
					th["node"].rotation = Vector3(0.0, -a, -0.12)
				for l in p["lights"]:
					l[0].light_energy = l[1] * f * (0.8 + 0.2 * sin(_t * 11.0 + l[0].get_instance_id() % 9))


static func _along(path: PackedVector3Array, d: float) -> Vector3:
	for i in path.size() - 1:
		var seg := path[i].distance_to(path[i + 1])
		if d <= seg:
			return path[i].lerp(path[i + 1], d / seg)
		d -= seg
	return path[path.size() - 1]


func _light(parent: Node3D, at: Vector3, colour: Color, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.omni_range = range_m
	l.omni_attenuation = 1.4
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.position = at
	parent.add_child(l)
	return l


func _sprite(parent: Node3D, colour: Color, size_m: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size_m, size_m)
	q.material = _glow_material(colour)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _glow_material(colour: Color, billboard := BaseMaterial3D.BILLBOARD_ENABLED) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = billboard
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = colour
	mat.albedo_texture = _glow_tex
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	return mat


func _particles(parent: Node3D, at: Vector3, amount: int, life: float, pm: ParticleProcessMaterial,
		mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.randomness = 0.4
	p.local_coords = false
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 30, 40))
	p.position = at
	parent.add_child(p)
	return p


func _quad(size_m: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size_m, size_m)
	q.material = mat
	return q


func _flames(parent: Node3D, at: Vector3, s: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35 * s
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.8 * s
	pm.initial_velocity_max = 1.6 * s
	pm.gravity = Vector3(0, 0.6, 0)
	pm.scale_min = 0.7
	pm.scale_max = 1.1
	pm.scale_curve = _curve([Vector2(0.0, 0.5), Vector2(0.25, 1.0), Vector2(1.0, 0.15)])
	pm.color_ramp = _ramp([0.0, 0.2, 0.6, 1.0], [Color(1.0, 0.9, 0.55, 0.0), Color(1.0, 0.75, 0.3, 0.9),
			Color(1.0, 0.35, 0.08, 0.6), Color(0.5, 0.1, 0.05, 0.0)])
	var mat := _glow_material(Color(1, 1, 1), BaseMaterial3D.BILLBOARD_PARTICLES)
	return _particles(parent, at, int(40 * s) + 10, 0.9, pm, _quad(0.9 * s, mat))


func _sparks(parent: Node3D, at: Vector3, s: float, colour: Color) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3 * s
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 1.5 * s + 1.0
	pm.initial_velocity_max = 3.0 * s + 1.5
	pm.gravity = Vector3(0, -0.4, 0)
	pm.damping_min = 0.3
	pm.damping_max = 0.8
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.5
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.color_ramp = _ramp([0.0, 0.7, 1.0], [Color(1.0, 0.8, 0.4, 1.0), Color(1.0, 0.45, 0.1, 0.8), Color(0.8, 0.2, 0.05, 0.0)])
	var mat := _glow_material(colour.lightened(0.3), BaseMaterial3D.BILLBOARD_PARTICLES)
	return _particles(parent, at, int(18 * s) + 6, 2.2, pm, _quad(0.09, mat))


func _smoke(parent: Node3D, at: Vector3, s: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3 * s
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	var wind: Vector2 = world.WIND_DIR
	pm.gravity = Vector3(wind.x * 0.15, 0.05, wind.y * 0.15)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_curve = _curve([Vector2(0.0, 0.2), Vector2(0.4, 0.7), Vector2(1.0, 1.0)])
	pm.color_ramp = _ramp([0.0, 0.1, 0.5, 1.0], [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.15),
			Color(1, 1, 1, 0.0)])
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.08
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.32, 0.31, 0.3)
	mat.albedo_texture = _radial(Color(1, 1, 1, 0.9))
	mat.disable_receive_shadows = true
	return _particles(parent, at, int(16 * s) + 8, 9.0, pm, _quad(2.0 * s + 0.8, mat))


func _motes(parent: Node3D, at: Vector3, radius: float, colour: Color, amount: int, size_m: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3.UP
	pm.spread = 15.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.12
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.color_ramp = _ramp([0.0, 0.2, 0.8, 1.0], [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.6),
			Color(1, 1, 1, 0.0)])
	var mat := _glow_material(colour, BaseMaterial3D.BILLBOARD_PARTICLES)
	return _particles(parent, at, amount, 6.0, pm, _quad(size_m * 0.3, mat))


static func _curve(points: Array) -> CurveTexture:
	var c := Curve.new()
	for q in points:
		c.add_point(q)
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _ramp(offsets: Array, colours: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(colours)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _radial(centre: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([centre, Color(1, 1, 1, 0.55 * centre.a), Color(1, 1, 1, 0.12 * centre.a), Color(1, 1, 1, 0)])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


# -- the note, and keeping it --------------------------------------------------------------------------------

func _build_note() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_note = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.06, 0.74)
	style.border_color = Color(1, 1, 1, 0.10)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	_note.add_theme_stylebox_override("panel", style)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_note)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_note.add_child(box)
	var head := Label.new()
	head.text = "YOU WITNESSED"
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", Color(0.55, 0.70, 0.58))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	_note_title = Label.new()
	_note_title.add_theme_font_size_override("font_size", 22)
	_note_title.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	_note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note_title)
	_note_text = Label.new()
	_note_text.add_theme_font_size_override("font_size", 13)
	_note_text.add_theme_color_override("font_color", Color(0.72, 0.74, 0.70))
	_note_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note_text)
	_note.visible = false


func _show_note(title: String) -> void:
	if _note == null:
		return
	_note_title.text = title
	_note_text.text = "%d of %d events seen  · Tab for the journal" % [_seen.size(), EVENTS.size()]
	_note.visible = true
	_note.modulate.a = 1.0
	_note.reset_size()
	var view := get_viewport().get_visible_rect().size
	_note.position = Vector2((view.x - _note.size.x) / 2.0, 90.0)
	_note_left = NOTE_S


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary and data.get("seen") is Dictionary:
		for id in data["seen"]:
			if data["seen"][id] is Dictionary:
				_seen[id] = data["seen"][id]


func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"seen": _seen}, "\t"))
