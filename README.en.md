# Warband plugin loader

[中文](README.md) · **English** · [Install](docs/en/install.md) · [Tutorial: from a model to the battlefield](docs/en/tutorial.md) · [Write a plugin](docs/en/writing-plugins.md)

A plugin system for *Mount & Blade: Warband* with [WSE2](https://www.wse2.com). Plugins go into the game's `plugins` folder once and work in every module, and several plugins can change the same thing at the same time.

![A robot, a fox and a man riding a fox in a Warband arena](docs/images/creatures.jpg)

These models use their own skeletons instead of the human one: the fox model has 22 bones, the robot 49. They were imported straight from GLB and FBX files with [oh-my-openbrf](https://github.com/zhangzhao-gg/openbrf_studio) and are driven by the plugins here.

The import is in [pull request 10](https://github.com/zhangzhao-gg/openbrf_studio/pull/10) of oh-my-openbrf and not in its releases yet. To use it now, [build that branch yourself](docs/en/tutorial.md#build-editor). Plugins that import no models do not need it.

## What you get

- **Many plugins at once.** Order and dependencies are worked out for you. Conflicts, missing dependencies and wrong versions are explained. One failing plugin does not take the others down.
- **A menu in the game.** Press F10 to turn plugins on and off, change settings, reload a plugin or export a problem report.
- **Data that follows your saves without touching them.** Remove a plugin and old saves still load.
- **English and Chinese**, picked from the language of the game.

Three plugins are included:

| Plugin | What it does |
|---|---|
| [creatures](docs/en/creatures.md) | Monsters, animals and mounts with skeletons of their own: own actions, attacks, events, paired animations, facial shapes |
| [machines](docs/en/machines.md) | Tanks, catapults, gates: every part collides and follows the imported animation |
| [prop_rigs](docs/en/prop-rigs.md) | Gives ordinary scene props an animated skeleton without using up an agent |

## Install

1. Download the archive from the [releases page](https://github.com/Fldicoahkiin/warband-plugin-loader/releases) and unpack it.
2. Quit the game, drag your Warband folder onto `install.cmd` and type the name of the module.
3. Start the game and press F10 on the map or in battle.

Needs WSE2 1.1.5.7 or later, 64-bit or 32-bit. See the [install page](docs/en/install.md) for removal and troubleshooting.

## Make something

| You want to | Start here | You need |
|---|---|---|
| Turn a GLB or FBX model into a monster or mount that fights | [Tutorial](docs/en/tutorial.md) | no code |
| Write a plugin | Copy [examples/kill_counter](examples/kill_counter), read [Write a plugin](docs/en/writing-plugins.md) | Lua |
| Make a companion that follows and bites | [examples/fox_friend](examples/fox_friend) | Lua |
| Do what Lua cannot | [DLL plugins](docs/en/dll-plugins.md) | C++ |
| Change the loader | [Development](docs/en/development.md) | Lua, C++ |
| Help, but not sure how | [Starter tasks](CONTRIBUTING.md#新手小任务) | |

[What the engine can and cannot do](docs/en/engine.md) lists engine behaviour that was seen in the real game. It is useful for any module.

## Limits

- Tested in single player only.
- Imported creatures need the creatures plugin. Undo their import in oh-my-openbrf before you remove it.
- After you undo an import or a merge, saves made with that content do not load until the same content is back. Saves from before it was added are not affected.
- Skeletons of scene props do not collide. Use machines when something has to block people.

## Licence

[MIT](LICENSE). Models in the pictures: [Fox](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox) (model by PixelMannen, CC0; rigging and animation by tomkranis, conversion by @AsoboStudio and @scurest, CC BY 4.0) and [RobotExpressive](https://github.com/mrdoob/three.js/tree/dev/examples/models/gltf/RobotExpressive) (Tomás Laulhé, modifications by Don McCurdy, CC0). `tools/header_operations.py` lists only the names and numbers of the engine's operations, following the TaleWorlds module system and the WSE2 SDK, so that Lua can call them by name. *Mount & Blade: Warband* is a game by TaleWorlds Entertainment and WSE2 is developed by K700. This project is not affiliated with either.
