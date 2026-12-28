# prop_rigs：会动的场景物件

[写插件](writing-plugins.md) · [creatures](creatures.md) · [machines](machines.md) · **prop_rigs** · [English](../prop-rigs.md)

给一个普通场景物件装上导入的骨架、模型和动作：飘动的旗帜、藤蔓、吊桥的铁链、捕兽夹、笼子里的动物。不占人物名额，也没有人物的走路和战斗逻辑。引擎本身没有这个功能，由 `prop_rigs_x64.dll` 提供，所以要装加载器的 DLL 部分。

```lua
-- plugin.lua 里写 requires = { prop_rigs = ">=1.0" }
local rigs = plugin.use("prop_rigs")
game.set_spawn_position(1)
game.spawn_scene_prop(kind)
local rig = rigs.attach(game.reg[0], "fox")
rig:play("fox_walk")
```

![竞技场里一百只会跑的狐狸，每只都是场景物件](../images/crowd.jpg)

模型和动作用 [creatures](creatures.md) 的说明文件，同一次导入的内容两边都能用。

| 函数 | 作用 |
|---|---|
| `rigs.attach(prop, name, options)` | 装上骨架和模型。物件自己的模型默认隐藏，`keep = true` 时保留。`meshes = { ... }` 换用别的模型 |
| `rigs.get(prop)` | 已经装上的对象，没有时是 `nil` |
| `rig:play(action, options)` | 播放。`speed`、`blend`（过渡秒数）、`loop`、`done()`。`channel = 1` 时叠在 0 号通道上面 |
| `rig:stop(channel, blend)` | 停掉一个通道 |
| `rig:playing(channel)`、`rig:seek(progress, channel)` | 正在播放的动作和进度，跳到某个进度 |
| `rig:turn(bone, { x, y, z, w })` | 在动作之外再转动一根骨头，传 `nil` 还原 |
| `rig:bone(bone)` | 骨头在场景里的位置和朝向，一个 `game.pos` |
| `rig:touch(bones, { radius, skip })` | 这几根骨头此刻碰到谁，返回值和 `creatures.touch` 相同 |
| `rig:remove()` | 拿掉骨架，物件恢复原样 |

骨架没有碰撞，人能穿过去。要挡人时保留物件自己的碰撞，或用 [machines](machines.md)。

骨头位置和同一只生物播放同一帧时相差 1 毫米。100 个同时播放时，1.1.5.9 的 64 位客户端是 112 帧（上限 120）。
