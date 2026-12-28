# From a model to the battlefield

[README](../../README.en.md) · [Install](install.md) · **Tutorial** · [Write a plugin](writing-plugins.md) · [中文](../tutorial.md)

This turns a public fox model into a creature that walks, runs, carries a rider and bites. It uses no skeleton from the original game, and you do not edit any game text file by hand. You need:

| | |
|---|---|
| Game | Warband with WSE2 installed |
| Plugin loader | Installed into a module, see [Install](install.md) |
| [oh-my-openbrf](https://github.com/zhangzhao-gg/openbrf_studio) | The tool that imports the model. Its releases do not have "Import rigged model…" yet, so [build it yourself](#build-editor) |
| Model | [Fox.glb](https://github.com/KhronosGroup/glTF-Sample-Assets/raw/main/Models/Fox/glTF-Binary/Fox.glb), 160 KB, free to use and share with attribution |

- [Get oh-my-openbrf ready](#build-editor)
- [1. Copy a module](#step-1)
- [2. Import the model](#step-2)
- [3. Check the result](#step-3)
- [4. See it in the game](#step-4)
- [5. Cut an attack action](#step-5)
- [6. Make it bite](#step-6)
- [7. Adjust the hit capsules](#step-7)
- [Use your own model](#own-model)
- [Common problems](#faq)

<a id="build-editor"></a>
## Get oh-my-openbrf ready

If "⋯" → "Edit and transfer" has "Import rigged model…", your version works and you can go to step 1. If not, the import is in [pull request 10](https://github.com/zhangzhao-gg/openbrf_studio/pull/10). Build that branch with [Rust](https://rustup.rs):

```powershell
git clone -b rig-import https://github.com/zhangzhao-gg/openbrf_studio
cd openbrf_studio
cargo build --release --locked
```

The program is `target\release\openbrf-studio.exe`. Double-click it for the window, or add arguments to use it as a command-line tool.

<a id="step-1"></a>
## 1. Copy a module

Do not try this on a module you are playing. In `Modules`, copy `Native` to `FoxTest`, or use "Copy this mod…" in oh-my-openbrf. Then install the loader into that module:

```powershell
.\install.cmd 'D:\Games\MountBlade Warband' FoxTest
```

<a id="step-2"></a>
## 2. Import the model

1. Open `Modules\FoxTest` in oh-my-openbrf.
2. Drag `Fox.glb` into the window.
3. Enter `fox` as the name and `1.2` as the height (metres).
4. Check "Register as race". If you want to ride it, pick `itm_saddle_horse` under "Mount". Speed, hit points and other stats are copied from that horse.
5. Click "Preview changes", then "Confirm and save".

![The import dialog](../images/import.png)

The command line does the same. The first command only shows the result. The second one writes it, using the `token` the first one returned:

```sh
openbrf-studio --module "$MOD" --game "$GAME" --json import Fox.glb --name fox --height 1.2 --race --mount itm_saddle_horse
openbrf-studio --module "$MOD" --game "$GAME" --json import Fox.glb --name fox --height 1.2 --race --mount itm_saddle_horse --apply "<token>"
```

Every file is backed up before it is written, and one "Undo asset change…" restores them all.

<a id="step-3"></a>
## 3. Check the result

The lower part of the dialog describes each animation and is checked again whenever you change a setting. Look at two things:

- **Skin error**: bones in Warband can only rotate. They cannot stretch or move. Where the original animation uses stretching, there is some error, and this shows the largest difference in centimetres. For the fox it is 0.
- **Facing**: the model has to face forward. If the dialog says how many more degrees to turn, enter that number under "Turn".

After saving, the new model is shown. Click "Actions" to play them, and press B to show the skeleton.

<a id="step-4"></a>
## 4. See it in the game

No troop is a fox yet. The quickest way is the ready-made example plugin: copy the whole [examples/fox_friend](../../examples/fox_friend) folder into the game's `plugins` folder.

Start WSE2, choose `FoxTest`, enter any battle and press K. A fox appears next to you and follows you.

![The fox on the battlefield](../images/fox.jpg)

Press L to call one you can ride. Walk up to it and press F to mount. In a campaign it is an ordinary mount item with the ID `itm_fox`.

<a id="step-5"></a>
## 5. Cut an attack action

Quit the game first, because actions are only read when it starts.

`Fox.glb` has three animations: Survey (looking around), Walk and Run. There is no attack, so cut the part of Survey where the fox lowers its head.

1. In oh-my-openbrf, select `fox`, click "Actions", choose `fox_survey`, then click "Edit action".
2. Drag the dots at both ends of the timeline to keep frames 10 to 30. Set "Seconds" to `0.6`.
3. Stop at frame 20, add an event and name it `bite`.
4. Under "Save as new action", enter `fox_bite`, then click "Preview changes" and "Confirm and save".

The word `bite` in the name marks it as an attack: it plays once and then returns to standing or walking.

![The timeline](../images/timeline.png)

You can also write this in a settings file, so it is applied again the next time you import. Save it as `fox.json`:

```json
{
  "options": {"height": 1.2},
  "race": true,
  "mount": "itm_saddle_horse",
  "actions": [
    {"name": "fox_survey", "clip": "Survey"},
    {"name": "fox_walk", "clip": "Walk"},
    {"name": "fox_run", "clip": "Run"},
    {"name": "fox_bite", "clip": "Survey", "start": 10, "end": 30, "seconds": 0.6,
     "events": [{"name": "bite", "frame": 20}]}
  ]
}
```

```sh
openbrf-studio --module "$MOD" --game "$GAME" --json import Fox.glb --name fox --settings fox.json --replace
```

`--replace` updates the model in place. The numbers of the race, the item and the existing actions stay the same, so old saves keep working.

<a id="step-6"></a>
## 6. Make it bite

Find `creatures.strike` in `plugins\fox_friend\main.lua` and switch to the action you just cut:

```lua
creatures.strike(fox, {
	action = "fox_bite", bones = { "b_Head_05" }, radius = 0.4,
	damage = plugin.settings.damage, from = 0.2, to = 0.8,
})
```

`bones` are the bones that do the hitting. `from` and `to` set the part of the action during which hits count. Then add a sound:

```lua
creatures.on("fox", "bite", function(agent)
	game.agent_play_sound(agent, 1)
end)
```

Start the game, press K in a battle and walk up to an enemy to see it bite. From now on you do not need to restart when you change only this file: press F10, select "Fox friend" and click "Reload".

<a id="step-7"></a>
## 7. Adjust the hit capsules

Each bone is hit through a capsule, which the import builds from the skin. Select `fox`, press B and click a bone to see its capsule. Drag the dots to adjust it, or type the numbers. You can remove the capsule from parts that should not be hit, such as the tail.

![Hit capsules](../images/capsules.png)

The engine's own swords and arrows use these capsules, and so does `creatures.strike` when it hits another creature.

<a id="own-model"></a>
## Use your own model

- **Format**: GLB is the easiest, because textures and animations are in one file. FBX, glTF and SMD also work. When you export glTF from Blender, choose "glTF Binary (.glb)" and include animations.
- **Polygon count**: many of them can be on the battlefield at once, so a few thousand to ten thousand triangles is a good size.
- **Bones**: 64 at most. If there are more, turn on "Merge extra bones". It starts merging at the tips with the least effect, such as fingers.
- **Control bones**: animations made with IK import directly. Control bones are removed, and only the bones that move the skin are kept.
- **Walk animations**: walking on the spot is best. If the animation moves forward, turn on "Remove travel" and let the game move the character.
- **Humanoids**: the head and both hands are recognised by bone name and are used for helmets and weapons. If the names are unusual, pick them in the import dialog.
- **Tanks, catapults and traps**: choose "Split into parts". Every part then has its own collision, and you control it with [machines](machines.md).
- **Licence**: before you publish, check that the model and its animations may be redistributed. Mixamo assets may not be distributed on their own.

<a id="faq"></a>
## Common problems

**The game quits as soon as a battle starts, with `Incorrect skeleton type for anim`.** Usually the creatures plugin is not running: press F10, see whether it is red, and click it to read why.

**The fox lies on its side, faces backwards or is too big.** Import again under the same name and change "Turn" and "Height".

**The model is all white or glows.** The texture was not found. GLB carries its textures. For FBX, put the textures in the same folder.

**The feet slide on the ground.** This happens when the walk or run action has a fixed length. Import again without `seconds` for these two actions, and the steps follow the movement speed.

**The action stutters.** The first and last pose of a looping action differ. Shorten the range on the timeline to a stretch that starts and ends in the same pose.
