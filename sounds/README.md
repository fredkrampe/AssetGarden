# Your own sounds

A file here replaces the synthesized sound of the same name. Name it `<id>.ogg` or `<id>.wav`, then run
`ag sounds` (or just `ag world`). Delete the file to go back to the synthesized sound.

You can give a sound several takes by numbering them: `dog_1.ogg`, `dog_2.ogg`, `dog_3.wav` and so on (a
plain `dog.ogg` beside them counts as one more). Any numbers will do; they needn't start at 1 or run
without gaps. A sound that plays now and then (a bark, a bleat, a crow) picks a different take each time,
never the same one twice running. A looping sound (the market, the tavern) gives each place its own take,
so two market stalls don't murmur in step. Footsteps put every take's steps together.

| id | what | plays |
|---|---|---|
| `brook` | a shallow stream babbling over stones | along every stream, loudest at the water |
| `wind` | wind in the open | everywhere, with the wind setting (G); quieter in the woods |
| `birds_woods` | woodland birdsong | in woods sections, from before first light to dusk |
| `birds_fields` | farmland birdsong | in countryside, street and market sections, from before first light to dusk |
| `dawn_chorus` | the dawn chorus: many birds at once | wherever there are birds, about 4:20 to 7:30; fullest in the woods |
| `crickets` | crickets at night | everywhere from dusk to dawn, quieter in the woods |
| `rain` | steady rain | everywhere when it rains (R, or `ag world --weather rain`) |
| `owl` | one tawny owl call | now and then at night, from the trees, in or near the woods |
| `geese` | a skein of geese honking as it passes over | with each skein of wild geese, in autumn (and a few in winter and early spring) |
| `redwing` | redwings' thin "tseep" calls | with each flock of redwings flying over, late autumn and winter |
| `thunder_near` | thunder close by: a crack and a heavy roll | after a lightning strike within 1.5 km, in a thunderstorm |
| `thunder_far` | thunder far off: a low roll | after a lightning strike farther off, in a thunderstorm |
| `fountain` | a fountain splashing into its basin | at a fountain, always |
| `bees` | bees buzzing round a hive | at a beehive, 09:00 to 19:00 |
| `burner` | a hot-air balloon's burner roaring, close overhead (a loop, faded in and out) | in the balloon, as the burner blasts (flight.gd) |
| `wisp` | a faint glassy shimmer over an airy whisper (a loop) | flying as a will-o'-the-wisp (flight.gd) |
| `anvil` | one bout of a smith hammering | now and then at an anvil, 08:00 to 17:30 |
| `bell` | one stroke of a distant church bell | the clock strikes the hour with it, 07:00 to 21:00 |
| `market` | a market's murmur of voices and clatter | at a market stall, 08:00 to 18:00; silent until you supply it |
| `tavern` | voices and laughter inside a tavern | at a tavern's door, 18:00 to 00:30; silent until you supply it |
| `dog` | a dog barking a few times | now and then at a farmhouse, 07:00 to 22:00; silent until you supply it |
| `rooster` | a rooster crowing | now and then at a farmhouse at dawn; silent until you supply it |
| `carols` | carol singers | round the lamp on the green at Clock Cross on winter evenings; silent until you supply it |
| `sheep` | one sheep's bleat | now and then from each sheep; silent until you supply it |
| `cow` | one cow's moo | now and then from each cow; silent until you supply it |

Footsteps, one file per surface, heard as your own steps:

| id | underfoot |
|---|---|
| `step_grass` | grass, grass paths, a hay bale |
| `step_dirt` | dirt roads and tracks, a dry stream bed |
| `step_stone` | cobbles, stepping stones, walls, other stone props |
| `step_leaves` | the woods floor, a hedge |
| `step_wood` | the jetty, benches, fences and gates, other wooden props |
| `step_splash` | shallow water: a brook, the ford, a lake's edge |
| `step_wade` | deeper water, out in a lake |
| `step_wet` | laid quietly over the other land steps while the ground is wet (after rain) |

A footstep file holds several steps, one every 0.6 s, each starting at the beginning of its 0.6 s slot;
one is picked at random for each step. Supply footsteps as 16-bit WAV to get them cut up like that: any
other file is played whole as a single step.

All but `sheep`, `cow`, `owl`, `geese`, `redwing`, `anvil`, `bell`, `dog`, `rooster`, `thunder_near`, `thunder_far` and the footsteps loop, so their files must loop seamlessly (the end runs straight
into the start).
Mono is best for everything placed in the world (all but `wind`, `rain`, the birds, `dawn_chorus` and `crickets`). Godot plays Ogg Vorbis and WAV.
