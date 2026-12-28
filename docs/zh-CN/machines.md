# machines：机械和机关

[写插件](writing-plugins.md) · [creatures](creatures.md) · **machines** · [prop_rigs](prop-rigs.md) · [English](../machines.md)

由硬零件组成的东西：坦克、投石机、闸门、升降台。每个零件是一个普通场景物件，有自己的碰撞，按导入的动画逐帧摆放，能站人、能挡箭。只用 Lua，不需要 DLL。

用 OpenBRF Studio 导入时选「拆成零件」（命令行加 `--machine`）。

![三米高的机器人由硬零件组成，每个零件都是有碰撞的场景物件：奔跑，倒下](../images/machine.jpg)

```lua
local machines = plugin.use("machines")
local pos = game.preg[1]
local tank = machines.spawn("tank", pos)
tank:play("Drive", { loop = true, speed = 1.2 })
```

| 函数 | 作用 |
|---|---|
| `machines.list()`、`machines.card(name)` | 有哪些机械，零件和动画的名称 |
| `machines.spawn(name, pos)` | 在一个位置放出来，返回下面用的对象 |
| `tank:play(clip, options)` | 播放。`loop`、`speed`、`from`（起始进度）、`done()`（播完时调用） |
| `tank:pause()`、`tank:resume()`、`tank:seek(progress)` | 暂停、继续、跳到某个进度 |
| `tank:adjust(part, { move = {x,y,z}, turn = {x,y,z,w} })` | 在动画之外再移动或转动一个零件，例如让炮塔对准目标。`turn` 是四元数。传 `nil` 还原 |
| `tank:move_to(pos)` | 整个移到另一个位置 |
| `tank:part_position(part)` | 一个零件此刻的位置和朝向，一个 `game.pos` |
| `tank:set_solid(on, part)` | 打开或关掉碰撞，不写 `part` 时是全部零件 |
| `tank:remove()` | 拿掉 |

`part` 是零件名或编号。`tank.parts` 是各零件的场景物件编号，可以交给引擎的 `prop_instance_*` 命令。

开起来要有重量和惯性的载具，用[载具物理](https://github.com/Fldicoahkiin/warband-vehicle-physics)。

36 个零件的机械，零件位置和动画相差不到 0.1 毫米。同一个场景里 400 个零件逐帧移动时，每帧大约花 0.5 毫秒。
