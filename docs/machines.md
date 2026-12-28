# machines: machines and mechanisms

[Write a plugin](writing-plugins.md) · [creatures](creatures.md) · **machines** · [prop_rigs](prop-rigs.md) · [中文](zh-CN/machines.md)

For things made of rigid parts: tanks, catapults, gates, lifts. Each part is an ordinary scene prop with its own collision, placed frame by frame following the imported animation. People can stand on it and it blocks arrows. It uses only Lua and needs no DLL.

When you import with OpenBRF Studio, choose "Split into parts" (`--machine` on the command line).

![A robot three metres tall made of solid parts, each one a scene prop with collision: running, falling down](images/machine.jpg)

```lua
local machines = plugin.use("machines")
local pos = game.preg[1]
local tank = machines.spawn("tank", pos)
tank:play("Drive", { loop = true, speed = 1.2 })
```

| Function | What it does |
|---|---|
| `machines.list()`, `machines.card(name)` | The available machines, and the names of their parts and animations |
| `machines.spawn(name, pos)` | Puts one at a position and returns the object used below |
| `tank:play(clip, options)` | Plays an animation. `loop`, `speed`, `from` (starting progress), `done()` (called when it finishes) |
| `tank:pause()`, `tank:resume()`, `tank:seek(progress)` | Pause, resume, jump to a point |
| `tank:adjust(part, { move = {x,y,z}, turn = {x,y,z,w} })` | Moves or turns a part on top of the animation, for example to aim a turret at a target. `turn` is a quaternion. Pass `nil` to undo |
| `tank:move_to(pos)` | Moves the whole machine elsewhere |
| `tank:part_position(part)` | The current position and rotation of a part, as a `game.pos` |
| `tank:set_solid(on, part)` | Turns collision on or off. Without `part`, for all parts |
| `tank:remove()` | Removes it |

`part` is a part name or number. `tank.parts` holds the scene prop numbers of the parts, which you can pass to the engine's `prop_instance_*` operations.

For vehicles that need weight and inertia when driven, use [vehicle physics](https://github.com/Fldicoahkiin/warband-vehicle-physics).

On a machine with 36 parts, part positions differ from the animation by less than 0.1 mm. Moving 400 parts in one scene every frame takes about 0.5 ms per frame.
