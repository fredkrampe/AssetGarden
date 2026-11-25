# Your own sounds

A file here replaces the synthesized sound of the same name. Name it `<id>.ogg` or `<id>.wav`, then run
`ag sounds` (or just `ag world`). Delete the file to go back to the synthesized sound.

| id | what | plays |
|---|---|---|
| `brook` | a shallow stream babbling over stones | along every stream, loudest at the water |
| `wind` | wind in the open | everywhere, with the wind setting (G); quieter in the woods |
| `birds_woods` | woodland birdsong | in woods sections, by day |
| `birds_fields` | farmland birdsong | in countryside, street and market sections, by day |
| `crickets` | crickets at night | everywhere at night (N), quieter in the woods |
| `sheep` | one sheep's bleat | now and then from each sheep; silent until you supply it |
| `cow` | one cow's moo | now and then from each cow; silent until you supply it |

All but `sheep` and `cow` loop, so their files must loop seamlessly (the end runs straight into the start).
Mono is best for `brook`, `sheep` and `cow`, which are placed in the world. Godot plays Ogg Vorbis and WAV.
