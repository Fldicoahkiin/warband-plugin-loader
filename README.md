# Warband plugin loader

**English** · [中文](README.zh-CN.md) · [Install](docs/install.md) · [Tutorial: from a model to the battlefield](docs/tutorial.md) · [Write a plugin](docs/writing-plugins.md)

A plugin system for *Mount & Blade: Warband* with [WSE2](https://www.wse2.com). Plugins go into the game's `plugins` folder once and work in every module, and several plugins can change the same thing at the same time.

![A robot, a fox and a man riding a fox in a Warband arena](docs/images/creatures.jpg)

These models use their own skeletons instead of the human one: the fox model has 22 bones, the robot 49. They were imported straight from GLB and FBX files with [OpenBRF Studio](https://github.com/zhangzhao-gg/openbrf_studio) and are driven by the plugins here.

The import is in [pull request 10](https://github.com/zhangzhao-gg/openbrf_studio/pull/10) of OpenBRF Studio and not in its releases yet. To use it now, [build that branch yourself](docs/tutorial.md#build-editor). Plugins that import no models do not need it.

## What you get

- **Many plugins at once.** Order and dependencies are worked out for you. Conflicts, missing dependencies and wrong versions are explained. One failing plugin does not take the others down.
- **A menu in the game.** Press F10 to turn plugins on and off, change settings, reload a plugin or export a problem report.
- **Data that follows your saves without touching them.** Remove a plugin and old saves still load.
- **English and Chinese**, picked from the language of the game.

Six plugins are included:

| Plugin | What it does |
|---|---|
| [creatures](docs/creatures.md) | Monsters, animals and mounts with skeletons of their own: own actions, attacks, events, paired animations, facial shapes |
| [machines](docs/machines.md) | Tanks, catapults, gates: every part collides and follows the imported animation |
| [prop_rigs](docs/prop-rigs.md) | Gives ordinary scene props an animated skeleton without using up an agent |
| [bridge](docs/ai.md) | Lets AI programs see and play the game over MCP, to test modules automatically. Off until you allow it |
| [engine](docs/ai.md#engine) | Calls any engine function and reads any engine structure by name. For developers, off by default |
| [limits](docs/limits.md) | Raises limits of the engine: skeletons with up to 255 bones instead of 64 |

## Install

1. Download the archive from the [releases page](https://github.com/Fldicoahkiin/warband-plugin-loader/releases) and unpack it.
2. Quit the game, drag your Warband folder onto `install.cmd` and type the name of the module.
3. Start the game and press F10 on the map or in battle.

Needs WSE2 1.1.5.7 or later, 64-bit or 32-bit. See the [install page](docs/install.md) for removal and troubleshooting.

## Make something

| You want to | Start here | You need |
|---|---|---|
| Turn a GLB or FBX model into a monster or mount that fights | [Tutorial](docs/tutorial.md) | no code |
| Write a plugin | Copy [examples/kill_counter](examples/kill_counter), read [Write a plugin](docs/writing-plugins.md) | Lua |
| Make a companion that follows and bites | [examples/fox_friend](examples/fox_friend) | Lua |
| Let an AI play or test your module | [AI](docs/ai.md) | an MCP client |
| Do what Lua cannot | [DLL plugins](docs/dll-plugins.md) | C++ |
| Change the loader | [Development](docs/development.md) | Lua, C++ |
| Help, but not sure how | [Starter tasks](CONTRIBUTING.md#starter-tasks) | |

[What the engine can and cannot do](docs/engine.md) lists engine behaviour that was seen in the real game. It is useful for any module.

## Limits

- Tested in single player only.
- Imported creatures need the creatures plugin. Undo their import in OpenBRF Studio before you remove it.
- After you undo an import or a merge, saves made with that content do not load until the same content is back. Saves from before it was added are not affected.
- Skeletons of scene props do not collide. Use machines when something has to block people.

## Licence

[MIT](LICENSE). Models in the pictures: [Fox](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox) (model by PixelMannen, CC0; rigging and animation by tomkranis, conversion by @AsoboStudio and @scurest, CC BY 4.0) and [RobotExpressive](https://github.com/mrdoob/three.js/tree/dev/examples/models/gltf/RobotExpressive) (Tomás Laulhé, modifications by Don McCurdy, CC0). `tools/header_operations.py` lists only the names and numbers of the engine's operations, following the TaleWorlds module system and the WSE2 SDK, so that Lua can call them by name. *Mount & Blade: Warband* is a game by TaleWorlds Entertainment and WSE2 is developed by K700. This project is not affiliated with either.
