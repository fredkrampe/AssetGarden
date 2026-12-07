# Rigging and animation (`ag rig`)

Assets with a `rig:` entry are given a skeleton and animations between the clean and qa stages; every other asset
passes straight through. The import stage then copies the animated GLB into Godot instead of the clean one.

```yaml
- { id: villager_shepherd, category: prop_medium, size_m: 1.75, rig: { kind: humanoid }, prompt: "full body old shepherd standing in an A-pose, ..." }
- { id: sheep_01, category: prop_medium, size_m: 1.3, rig: { kind: quadruped, samples: 6 }, prompt: "..." }
```

- `kind`: `humanoid` (people: the library animations below) or `quadruped` (four-legged animals: a walk, a run
  and a graze made in code).
- `animations`: humanoids only, the library animations to keep (default: `rig.animations` in config.yaml, or
  `HUMANOID_ANIMATIONS` in manifest.py: Idle, Walk, Jog_Fwd, Idle_Talking, Sitting_Idle, Interact, Farm_Harvest,
  Walk_Carry).
- `samples` (1-12, default 4): how many rigs to sample; the first good one is kept.

Changing `rig` on a built asset makes it stale from the rig stage on (the concept, mesh and clean stay).

## Prompting

People: "full body ... standing in an A-pose, arms held straight down and slightly away from the body, legs a
little apart, front view". Arms clear of the body and legs apart let the auto-rigger and the skin weights keep
limbs apart; hands in pockets, long robes or a staff held across the body will not rig well. Animals: standing
square on four legs, side view.

## How it works

1. **SkinTokens** (`workers/skintokens/run.py`, its own venv: `scripts/setup_skintokens_env.sh`) predicts a
   skeleton and skin weights for the cleaned mesh, `samples` times with seeds 1000, 1001, ... Its sampling is
   random, and now and then a rig has no legs or only one arm. All rigged assets go through one worker run
   (the model loads once; a sample takes 30-70 s on the GPU). The collision hull is left out of what
   SkinTokens sees: it rigs every mesh in the file, and a hull round the body hides the legs.
2. **Labelling** (`assetgarden/rigging.py`) names the bones from the skeleton's shape, and lists what is wrong
   with the rig; the first sample with nothing wrong is kept, and the stage fails if none is good.
   - humanoid: the toes are the two lowest leaf joints, the head the joint whose skin sits highest, the spine the
     path from the root to the head, the hands the outermost other leaves. Which way it faces comes from the toes,
     so left and right are right. Bones take the animation library's names.
   - quadruped: the legs are the four leaf joints on the ground that make the best rectangle; the front is the end
     that overhangs its legs more (neck and head); the neck runs from the shoulders to the head. An upright neck
     that rises from behind the front legs (deer_01) is the spine between the joint the front legs hang from and the
     head. It may have no joints (cow_01): the head's joint is then at the neck's base, and the joint behind it
     carries the front legs, so it is left alone. A graze (`graze_dip`) dips a head held up far enough to point it
     45 degrees down from the neck's base, 20 to 90 degrees (cow_01: about 60; deer_01: 85-90); an animal modelled grazing, head down (sheep_01), lifts its
     head 20 degrees and lowers it again. A leg starts below the body: the way to the head, the way to the tail
     and any bone two legs hang from (fox_01's hips hang off its neck with the tail and both hind legs below;
     taken as a leg, they swung the whole fox nose down).
3. **Blender** (`blender/rig_asset.py`) binds the rig to the textured asset (each vertex takes the weights of the
   nearest rigged vertices that carry weight, four bones at most, as SkinTokens can leave some nearly unweighted
   (deer_01's hooves); a quadruped's vertex keeps one leg's weights at most, the leg it leans on most, as SkinTokens
   can also weight a hoof to two legs, and below the knee a vertex SkinTokens puts on a leg follows the nearest leg's
   two nearest bones instead, as it can weight part of one leg to the leg beside it (deer_01's front legs); the collision hull stays as it is) and animates it:
   - humanoid: the library animations are retargeted bone by bone in world space, corrected for the difference
     between the two rest poses (the A-pose takes T-pose animation); the hips' movement is scaled by hip height.
   - quadruped: `Walk` (diagonal pairs of legs together, the lower leg folding as it swings forward, the body
     bobbing), `Run` (a gallop: the front legs together a beat apart and the hind legs half a stride later, a
     30-degree stride, the lower legs folding 40 degrees, the body rocking and rising in the leap, the tail lifted),
     `Hop` (a half-bound for the rabbit and squirrel: the front feet together, then the hind feet together half a
     stride on, a 32-degree stride and a harder rock) and `Graze` (the head dips along the neck by `graze_dip` and
     lifts, the tail flicks). The rigged wild animals (`deer_01`, `fox_01` in beasts.gd, `rabbit_01`,
     `squirrel_01` in critters.gd) play them through critters.gd's `_pose` at their pace (`ANIM_RATE`: the deer's
     walk keeps a planted hoof still, its run is one stride a bound, and the fox trots and runs at a fox's stride
     rate, its short legs slipping a little), or once a hop by the code's beat (a rabbit's hop, a squirrel's
     bound, `SQ_BOUND_S`); folk.gd herds placed quadrupeds but
     those in its `NOT_HERD` (the fox, rabbit and squirrel).
   It measures how far mesh edges stretch and squash in each animation, renders a check sheet and exports
   `rig/<id>.glb` with every animation as its own action.

Output, in `<data_root>/assets/<id>/rig/`: `samples/sample_<k>.npz`, `<id>.glb`, `metrics.json`, `sheet.png`
(the skeleton front and side, then three frames per animation), `renders/`, `rig.log`. The SkinTokens log is
`<data_root>/logs/rig_skintokens.log`.

The stage prints, per asset, which sample it kept, the bone count and the animations, and warns when an animation
stretches the mesh more than 1.6x (or squashes it below 1/1.6; a tunic between walking legs reaches about 1.5) or
when an asked-for animation is not in the library. Look at `sheet.png`: bones in the wrong limb, or a limb that
drags the body with it, show there.

## The animation library

Quaternius' Universal Animation Library 1 and 2 (standard editions, CC0): `rig.library` in config.yaml lists the
two GLBs, kept in `D:/AssetGarden/anim_library/` with their licence. UAL1 uses Rigify bone names (`DEF-thigh.L`),
UAL2 Unreal-style names (`thigh_l`); `rigging.HUMANOID` maps one to the other, and retargeting takes whichever a
library has. Any animation in either library can be listed in `animations` (UAL2 adds Farm_Harvest,
TreeChopping_Loop, Walk_Carry_Loop, sitting and working animations).

## In Godot

An animation whose name ends in `_Loop` imports looping, with the suffix dropped (`Walk_Loop` plays as `Walk`).
The imported scene has an `AnimationPlayer`; play one with `$AnimationPlayer.play("Walk")`. Skinned meshes are
lit as dynamic objects and cast their own shadows (`godot/import/asset_post_import.gd` gives static props a
shadow stand-in, which would not follow the animation). A rigged asset placed in a section stands in its rest
pose until something plays an animation.

## Setting up

1. `bash scripts/setup_skintokens_env.sh`: clones SkinTokens (MIT) at a known commit, builds the venv (Python
   3.11, torch 2.7 cu128) and downloads its weights (about 1.6 GB). flash-attn is not needed: the worker puts a
   stand-in on PyTorch's attention on `PYTHONPATH`, and its Blender helper's rig export (which crashes on
   Windows) is replaced by writing an .npz.
2. Download the two Quaternius libraries (quaternius.com, "Universal Animation Library", standard, CC0) and copy
   their `.glb` files into `D:/AssetGarden/anim_library/`.
3. The `rig:` section of config.yaml points at the venv's python, the clone and the library GLBs.
