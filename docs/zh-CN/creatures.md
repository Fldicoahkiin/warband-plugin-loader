# creatures：外来骨架的生物

[写插件](writing-plugins.md) · **creatures** · [machines](machines.md) · [prop_rigs](prop-rigs.md) · [English](../creatures.md)

让 OpenBRF Studio 导入的生物在游戏里活动。装好以后不用写代码：用这个种族的兵种、这匹坐骑一出现在场景里，就会用自己的动作站、走、跑、攻击、受击和死亡，由引擎的 AI 指挥。用嘴或爪子打人、做双人动作时，在自己的插件里调用下面的函数。

```lua
-- plugin.lua 里写 requires = { creatures = ">=1.0" }
local creatures = plugin.use("creatures")
```

`agent` 是引擎的 agent 编号。名称都以导入时的为准，列在模组的 `lua/creatures/<名称>.lua` 里。

## 让它出现在战场上

临时叫一只：

```lua
game.set_spawn_position(61)
local fox = creatures.spawn("fox", troop)   -- 借用 troop 这个兵种的生命、属性和装备
```

让一个兵种一直是这种生物，在进战场以前改一次它的种族，它就会随部队出现：

```lua
game.troop_set_type(troop, creatures.card("ogre").race)
```

换装备时引擎按兵种现在的种族重建外形。`spawn` 借用完兵种会把种族改回去，所以它生成的生物不要再换装备，否则身体会变成一团拉长的面片。要换装备的生物，按上面的办法单独给一个兵种。

- 生物的兵种不能骑着马上场，引擎会报错退出，所以插件会拿掉它的马。玩家和同伴的马放回玩家的行囊。上场以后可以用 `agent_set_horse` 让它骑上，这时它用站立的动作。
- 盔甲、靴子和手套按人的骨架制作，套在别的骨架上会扭成一团，插件会在它出现时脱掉。武器、盾牌和头盔照常使用。不想脱时在菜单里关掉「脱掉人的盔甲、靴子和手套」。

## 查询

| 函数 | 返回 |
|---|---|
| `list()` | 全部生物的名称 |
| `card(name)` | 说明文件的内容：`race`、`mount`、`bones`、`actions`、`uses` |
| `kind(agent)` | 这个 agent 是哪种生物，普通人和马返回 `nil` |
| `playing(agent, channel)` | 正在播放的动作名和进度（0～1） |
| `bone(agent, bone)` | 骨骼在场景里的位置和朝向，一个 `game.pos`。`bone` 可以是名称或编号，普通人用编号 |
| `capsules(agent)` | 全部受击胶囊，每个有 `id`、`from`、`to`、`radius` |

## 动作

`play(agent, action, channel)` 播放一个动作。`channel` 不写时是 0，全身一起动；人形生物的 1 号通道只动上半身。

- 攻击、受击这类只播一遍的动作，播完自己回到站或走。
- 站、走、跑和其他循环动作会一直播放，直到换动作或调用 `rest`。循环动作里除了站和走跑，播放时人物停在原地。

`rest(agent)` 停下指定的动作，重新由引擎按它在站还是在走来选。

`face(agent, shape)` 换成模型文件里的一种表情，不写 `shape` 恢复原样。表情和动作可以同时播放。

`dress(agent, name)` 换上这种生物的动作。插件会在生成时自动调用，只有自己接管生成过程时才需要。

## 事件

```lua
creatures.on("fox", "bite", function(agent, action)
	game.play_sound_at_position(sound, 1)
end)
```

第二个参数是导入设置里写的事件名，或这三种现成的事件：`动作名:start`、`动作名:loop`（每循环一遍）、`动作名:end`。

## 攻击

拿武器或用拳头的人形不用写代码。引擎的 AI 和玩家的攻击键会直接用它的攻击动作出手，武器的伤害、距离和速度照原版计算。没有攻击动作的生物不会出手。

用嘴、爪子、尾巴打人的，引擎不知道该看哪根骨头，要说明一次：

```lua
creatures.fight("wolf", {
	action = "wolf_bite", bones = { "Head", "Jaw" },
	from = 0.2, to = 0.6, damage = 35,
	reach = 2,       -- 离敌人多近才出手，单位米
	every = 1.5,     -- 两次攻击隔几秒
})
```

以后引擎替它出手、玩家按攻击键时，都按这几根骨头判定，引擎按拳头和近战武器算的那份伤害不再计算，射箭、投掷和坐骑冲撞照旧。敌人走进 `reach` 时它也会自己出手，玩家操纵的除外。可以给一个列表，每次随便挑一种。写 `weapon = true` 时手里的武器也算进判定，没有写 `damage` 时伤害取武器的。

要自己决定什么时候打，用 `strike`：

```lua
creatures.strike(wolf, {
	action = "wolf_bite",
	bones = { "Head", "Jaw" },   -- 用哪几根骨骼打人
	from = 0.2, to = 0.6,        -- 动作进行到哪一段才算数
	damage = 35,
	weapon = false,              -- 为真时手里的武器也算
	radius = 0.1,                -- 加粗多少米，不写是 0
	hit = function(victim, bone, at) return 50 end,   -- 可以不写。返回数字改伤害，返回 0 表示只碰到
})
```

同一次攻击里每人只挨一次。伤害经过护甲计算，所以重甲兵可能一点不掉血。默认只打敌人，`any = true` 时也打自己人。`item` 写物品编号时，击杀记录里显示这件武器。`channel` 指定放在哪个通道，人形生物默认 1，可以边走边打，其他生物默认 0。

| 函数 | 作用 |
|---|---|
| `touch(agent, bones, options)` | 这几根骨骼此刻碰到谁。返回 agent、对方的骨骼编号和位置，没有碰到返回 `nil`。`options` 有 `radius`、`any` 和 `skip`（不再算的 agent 集合） |
| `set_hit(agent, bone, on)` | 关掉或打开一根骨骼的受击，影响这个插件和 prop_rigs 的全部命中判定，不影响引擎自己的武器 |
| `reach(spans, options)` | 任意几个胶囊碰到谁，`spans` 用 `span(pos, bone)` 算出。陷阱、落石这类没有 agent 的东西用它 |

引擎自己的刀剑弓箭打外来生物不需要任何代码，按导入时生成的受击范围计算。

## 双人动作

```lua
creatures.pair(attacker, victim, {
	actions = { "ogre_grab", "ogre_grabbed" },
	offset = { 0, 1.2, 0 },   -- 第二个人在第一个人的哪里：右、前、上，单位米
	turn = 180,               -- 第二个人转多少度，180 是面对面
	seconds = 2.5,
	done = function() end,
})
```

期间两人都固定在原地，不受移动和碰撞影响。动作可以是外来生物的，也可以是原版动作名，例如处决时被处决的一方是普通士兵。

## 自动换动作

引擎让外来骨架播放原版动作会直接报错退出，所以生物一生成，插件就把原版动作全部换成它自己的。换成哪一个由说明文件的 `uses` 决定：`stand`、`walk`、`run`、`jump`、`attack`、`hit`、`death`。导入时没有写的，按动作名里的英文词猜；完全没有对应动作时用最接近的一种代替。

在插件菜单里关掉「生成时自动换上自己的动作」后，要由你的插件在生成的同一刻调用 `dress`，晚一帧游戏就会退出。
