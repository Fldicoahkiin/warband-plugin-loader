# What the engine can and cannot do

[Write a plugin](writing-plugins.md) · [DLL plugins](dll-plugins.md) · **What the engine can do** · [Development](development.md) · [中文](zh-CN/engine.md)

WSE2 behaviour that matters for plugins and custom skeletons. Every row with a test case was tried in the real game, and the case reproduces it. Rows without one were read from the program and the `.pdb`. The main version is the 64-bit client of WSE2 1.1.5.9. For other versions see the [tested versions table](#versions).

- [Skeletons and actions](#skeletons)
- [Hits and damage](#damage)
- [Scene props](#scene-props)
- [Lua and hooks](#lua)
- [Content and saves](#saves)
- [Interface](#ui)
- [Tested versions](#versions)

<a id="skeletons"></a>
## Skeletons and actions

| Possible? | Fact | Case |
|---|---|---|
| Yes | Races and mounts can use a skeleton of any shape with up to 64 bones. With 22 to 64 bones they stand, run and die | `race` |
| Yes | With the [limits](limits.md) plugin, skeletons can have up to 255 bones. 130 bones were tried, with 40 such characters at once | `wide` |
| No | Without it, a mesh weighted to more than 64 bones makes the engine quit with `Too many bones in mesh` while loading | `wide` |
| Yes | The AI of the engine walks custom races around as fast as ordinary people, and custom mounts as fast as ordinary horses | `walk` |
| Watch out | A character stays where it is while the action on channel 0 has a priority above 0. Actions for standing and moving must have priority 0 like the original ones, see `amf_priority_mask` in `header_animations.py` | `walk` |
| Yes | The melee of the engine hits people with imported actions, and so does the attack button of the player. The attack action must have priority 10 like the original swings. With a higher one the engine stays in the ready pose and never swings | `own_attack`, `troop`, `player` |
| Watch out | The melee of the engine looks at the hands and the weapon. Bites, claws and tails need a script | `own_attack` |
| Watch out | When the race of a troop changes during a battle, its people on the field carry on. When one of them changes equipment, the engine rebuilds the body from the new race, and with a different skeleton it turns into stretched faces | `swap` |
| No | Custom races cannot spawn on a horse. The engine plays the riding action before a script can replace it and reports `Incorrect skeleton type for anim 125`. Heroes also mount horses from their inventory by themselves | `walk`, `troop` |
| Yes | After death the ragdoll of the engine takes over, and custom skeletons lie on the ground too | `walk` |
| No | Playing an action with a different bone count reports `Incorrect skeleton type for anim` and quits. Replacing all the original actions with `agent_set_personal_animation` at the moment of spawning avoids this. One frame later is too late | `race` |
| No | Bones can only rotate. Only the root bone can move. Movement and scaling of other bones are lost | |
| Watch out | Bones are used by number, and the numbers are written into the program: on a person, 9 is the head, 14 and 19 are the things held in the left and right hands, 13 and 18 are the hands, 2 and 5 are the calves. A skeleton used as a person needs at least 20 bones | `armed` |
| Watch out | When a mount is on a slope, the engine rotates bones 0, 8, 13, 18 and 22. With fewer than 23 bones it writes outside its memory, and the game crashes some time later, which looks random | `mount` |
| Yes | Two channels play two actions at once. When the action header has `acf_enforce_lowerbody`, channel 0 controls only bones 0 to 6 and channel 1 gets the rest | `armed` |
| Yes | `agent_get_bone_position` can read any bone of a custom skeleton, and `agent_set_bone_rotation` can rotate a single bone | `engine` |
| Watch out | The graphics card can only process 32 bones at a time. Skin moved by bones numbered 32 and up needs a shader that is not in the replacement table of `wse2_shaders.ini`, so the CPU does the work. OpenBRF Studio separates these automatically | `race` |
| Yes | Morphs such as facial shapes play at the same time as skeletal actions | `shapes` |
| Yes | The rider's height is written into the riding actions. With a set of actions shifted by the height of the mount's back, a rider sits correctly on mounts of different heights | `mount` |
| No | A race needs at least one hair colour material. With 0 the game crashes at spawn | `race` |

<a id="damage"></a>
## Hits and damage

| Possible? | Fact | Case |
|---|---|---|
| Yes | The engine's swords and arrows hit custom skeletons through the capsules in `Data/skeleton_bodies.xml`. The 4th trigger parameter gives the number of the bone that was hit | `fight` |
| Watch out | Capsules are matched to bones by their order, not by name | |
| Yes | `cast_ray_agents` returns the agent and the bone hit by the ray | `engine` |
| Watch out | `agent_deliver_damage_to_agent` goes through the armour calculation. Do not pass -1 as the item argument. Leave it out if you do not need it | `fight` |

<a id="scene-props"></a>
## Scene props

| Possible? | Fact | Case |
|---|---|---|
| Yes | Move several hundred scene props every frame. With 400, Lua takes 0.5 ms and the game stays at 120 frames per second | `engine` |
| No | The engine does not create skeletons for scene props. Once a DLL creates one and attaches it, the engine handles updating, drawing and destroying it | `prop` |
| Yes | A ray can hit a moving part and returns the prop number | `machine` |

<a id="lua"></a>
## Lua and hooks

| Possible? | Fact | Case |
|---|---|---|
| No | `hookScript` and `hookOperation` have only one slot each, and a later hook replaces an earlier one. `game.OnSave` and the like are ordinary fields and also overwrite each other | `engine` |
| Yes | `addTrigger`, `addPrsnt` and `addItemTrigger` can register any number | |
| No | `ffi` and `package.loadlib` are disabled, so Lua cannot load a DLL by itself | |
| Yes | Read the whole game folder. Only the current module's `lua` folder can be written | |
| Watch out | An operation can only be called if it is named in `lua/msfiles/header_operations.py`, which is read at startup | |
| Watch out | `store_wse_version(0, 1)` reports 1.1.5.9 as 1159 | |

<a id="saves"></a>
## Content and saves

| Possible? | Fact | Case |
|---|---|---|
| Yes | Add races, actions, items, troops and scene props at the end of the compiled files. Old saves load normally | `save`, `load` |
| No | Once the content is removed, saves made while it was there do not load: the engine finds more items in the save than in the module, reports `Number of item kinds in file` and quits. They load again after the same content is put back, and saves from before it was added are not affected | `save_added`, `load_added` |
| Watch out | Compiled scripts refer to content by number, so existing entries must keep their order and new entries can only go at the end | |
| Watch out | Models whose names start with "base name plus a dot" count as parts of the same model, for example `Trouser07.Wrapping` | `merged` |
| Watch out | If a shader technique used by a model is missing from the effect file of the target module, the model glows and does not follow the bones | `merged` |
| Watch out | Meshes in Warband format must have the flag `0x20000`. Without it the engine reads them in the format of the first Mount & Blade and reports `Invalid vertex index` at startup | |

<a id="ui"></a>
## Interface

| Possible? | Fact | Case |
|---|---|---|
| Yes | `start_presentation` can open an interface both in battle and on the map | `menu` |
| No | The engine handles Esc, and it opens the pause menu. `omit_key_once` does not block it | `menu` |
| Watch out | The Chinese font has no letter spacing, so add a space after every character | `menu` |

<a id="versions"></a>
## Tested versions

Measured in a copy of the game with the [test cases](../tests/game/cases). Each cell covers the cases that were run on that version.

| WSE2 | 64-bit | 32-bit |
|---|---|---|
| 1.1.5.9 | All passed | All passed |
| 1.1.5.8 | All passed | `menu`, `race`, `walk`, `armed`, `mount` and `prop` passed, the others were not run |
| 1.1.5.7 | All passed | `menu`, `race`, `walk`, `armed`, `mount` and `prop` passed, the others were not run |
| 1.1.5.0, 1.1.4.6 | Not usable. Lua in these versions cannot run scripts outside the module folder, so the loader does not start. The game itself is not affected | Not run |

"All" means `menu`, `race`, `walk`, `armed`, `troop`, `pair`, `fight`, `own_attack`, `mount`, `shapes`, `engine`, `machine` and `prop`. `player`, `swap`, `merged`, `dlls`, `save`, `load`, `save_added`, `load_added` and `tutorial` were run only on 1.1.5.9, 64-bit.
