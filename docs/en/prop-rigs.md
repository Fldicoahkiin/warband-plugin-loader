# prop_rigs: animated scene props

[Write a plugin](writing-plugins.md) · [creatures](creatures.md) · [machines](machines.md) · **prop_rigs** · [中文](../prop-rigs.md)

Gives an ordinary scene prop an imported skeleton, model and actions: waving flags, vines, drawbridge chains, animal traps, a caged animal. It does not use up an agent, and it has none of an agent's walking or combat logic. The engine cannot do this by itself. `prop_rigs_x64.dll` provides it, so you need the DLL part of the loader installed.

```lua
-- with requires = { prop_rigs = ">=1.0" } in plugin.lua
local rigs = plugin.use("prop_rigs")
game.set_spawn_position(1)
game.spawn_scene_prop(kind)
local rig = rigs.attach(game.reg[0], "fox")
rig:play("fox_walk")
```

![A hundred running foxes in an arena, each one a scene prop](../images/crowd.jpg)

Models and actions come from the [creatures](creatures.md) cards, so one import serves both.

| Function | What it does |
|---|---|
| `rigs.attach(prop, name, options)` | Adds the skeleton and model. The prop's own model is hidden, or kept with `keep = true`. `meshes = { ... }` uses other models |
| `rigs.get(prop)` | The rig already attached, or `nil` |
| `rig:play(action, options)` | Plays an action. `speed`, `blend` (transition time in seconds), `loop`, `done()`. With `channel = 1` it is layered over channel 0 |
| `rig:stop(channel, blend)` | Stops a channel |
| `rig:playing(channel)`, `rig:seek(progress, channel)` | The action being played and its progress, jump to a point |
| `rig:turn(bone, { x, y, z, w })` | Turns a bone on top of the action. Pass `nil` to undo |
| `rig:bone(bone)` | The position and rotation of a bone in the scene, as a `game.pos` |
| `rig:touch(bones, { radius, skip })` | Who these bones are touching right now. Returns the same as `creatures.touch` |
| `rig:remove()` | Removes the skeleton and restores the prop |

The skeleton has no collision, so people walk through it. To block people, keep the prop's own collision or use [machines](machines.md).

Bone positions differ by 1 mm from the same creature playing the same frame. With 100 playing at once, the 64-bit client of 1.1.5.9 runs at 112 frames per second (the cap is 120).
