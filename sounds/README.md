# Your own sounds

A file here replaces the synthesized sound of the same name. Name it `<id>.ogg` or `<id>.wav`, then run
`ag sounds` (or just `ag world`). Delete the file to go back to the synthesized sound.

| id | what | plays |
|---|---|---|
| `brook` | a shallow stream babbling over stones | along every stream, loudest at the water |
| `wind` | wind in the open | everywhere, with the wind setting (G); quieter in the woods |
| `birds_woods` | woodland birdsong | in woods sections, from before first light to dusk |
| `birds_fields` | farmland birdsong | in countryside, street and market sections, from before first light to dusk |
| `dawn_chorus` | the dawn chorus: many birds at once | wherever there are birds, about 4:20 to 7:30; fullest in the woods |
| `crickets` | crickets at night | everywhere from dusk to dawn, quieter in the woods |
| `owl` | one tawny owl call | now and then at night, from the trees, in or near the woods |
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

A footstep file holds several steps, one every 0.6 s, each starting at the beginning of its 0.6 s slot;
one is picked at random for each step. Supply footsteps as 16-bit WAV to get them cut up like that: any
other file is played whole as a single step.

All but `sheep`, `cow`, `owl` and the footsteps loop, so their files must loop seamlessly (the end runs straight
into the start).
Mono is best for `brook`, `sheep` and `cow`, which are placed in the world. Godot plays Ogg Vorbis and WAV.
