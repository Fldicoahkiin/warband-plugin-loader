# 写插件

[README](../../README.zh-CN.md) · **写插件** · [creatures](creatures.md) · [machines](machines.md) · [prop_rigs](prop-rigs.md) · [DLL 插件](dll-plugins.md) · [引擎能力](engine.md) · [English](../writing-plugins.md)

一个插件是一个文件夹，放在游戏根目录的 `plugins` 里，所有模组都能用。最快的开始方式是复制 [examples/kill_counter](../../examples/kill_counter)，改文件夹名和 `id`。

```text
plugins/
└── kill_counter/
    ├── plugin.lua     清单
    └── main.lua       代码，游戏启动时运行一次
```

- [清单](#manifest)
- [代码](#code)
- [和别的插件共用钩子](#shared-hooks)
- [跟着存档走的数据](#save-data)
- [设置](#settings)
- [给别的插件用的接口](#api)
- [两种语言](#languages)
- [改完马上看](#reload)
- [容易出错的地方](#pitfalls)
- [发布前的检查清单](#checklist)

<a id="manifest"></a>
## 清单

`plugin.lua` 返回一张表。只有 `id` 和 `version` 建议总是写上，其余都可以省略。

| 字段 | 含义 |
|---|---|
| `id` | 和文件夹同名，小写字母、数字、下划线或短横线 |
| `name`、`description` | 菜单里显示的名称和一句说明。可以写成 `{ zh = "…", en = "…" }` |
| `version` | 例如 `"1.2"` |
| `loader`、`wse2` | 需要的加载器和 WSE2 版本，例如 `">=1.0"`、`">=1.1.5.7 <2"` |
| `modules` | 只用于这些模组，例如 `{ "Native", "Pendor" }`。不写时所有模组都用 |
| `requires` | 依赖的插件，`{ "creatures" }` 或 `{ creatures = ">=1.0" }`。缺少或版本不够时这个插件不加载，菜单里会写明原因 |
| `conflicts` | 不能同时用的插件。两个都装了时，保留玩家排在前面的 |
| `before`、`after` | 只调整先后，对方没装也没关系 |
| `settings` | 玩家能改的设置，见[下文](#settings) |
| `native` | 带有 DLL 时写 `true`，见 [DLL 插件](dll-plugins.md) |
| `main` | 入口文件，默认 `main.lua` |
| `vital` | 写 `true` 时连续出错也不停用。只用于停下来会让游戏崩溃的插件 |

加载顺序由依赖决定，其余按玩家在 `plugins/plugins.txt` 里排的顺序：

```text
+ creatures
+ fox_friend
- kill_counter
key F9
```

`+` 是开，`-` 是关，没列出的排在后面。`key` 换掉打开菜单的按键。

<a id="code"></a>
## 代码

`main.lua` 在游戏启动时运行，这时还没有战役和场景。在这里登记触发器和钩子，之后由引擎调用。写法和 WSE2 自带的 Lua 完全相同，参见 WSE2 安装包里的 `WSE2 SDK/luaGuide.html`：

```lua
for template = 0, game.getNumTemplates() - 1 do
	game.addTrigger(template, 0, 0, 0, function()
		-- 每一帧
		return false
	end)
end
```

加载器另外给每个插件一个 `plugin` 对象：

| | |
|---|---|
| `plugin.settings.名称` | 设置现在的值 |
| `plugin.data()` | 跟着存档走的一张表 |
| `plugin.on_mission_frame(function() … end)` | 任何战斗和场景里每一帧调用 |
| `plugin.on_mission_start(function() … end)` | 每次进战斗或场景之前调用。记下的 agent 编号在这里清掉，下一场会从头编 |
| `plugin.on_load = function() … end` | 读档之后调用 |
| `plugin.on_setting = function(key, value) … end` | 玩家改了设置之后调用 |
| `plugin.provide(接口)`、`plugin.use(id)` | 给别的插件用，用别的插件的 |
| `plugin.callback(函数)` | 接口收到别的插件交来的函数时，包一层再存下来 |
| `plugin.log(文字, ...)` | 写进 `lua/plugins.log`，和 `string.format` 一样用 `%s` |
| `plugin.say(中文, English, ...)` | 按游戏语言取一种 |
| `plugin.folder` | 插件文件夹的相对路径，可以用 `io.open` 读自己带的文件 |

每个插件有自己的全局变量，不会和别的插件互相改到。`dofile("other.lua")` 先在自己的文件夹里找。

<a id="shared-hooks"></a>
## 和别的插件共用钩子

WSE2 里每个脚本只有一个钩子位置，后登记的会顶掉先登记的。加载器在中间分发，所以照常写就行：

```lua
game.hookScript(game.script.game_get_item_buy_price_factor, function(item, price)
	return item, price * 0.9
end)
```

- 几个插件挂同一个脚本时按加载顺序依次运行，前一个返回的新参数交给下一个。
- 返回 `false` 会拦下脚本，后面的插件也看不到这次调用。加载器会在日志里写明是谁拦下的。能不拦就不拦。
- `game.hookOperation` 同样共用，第一个给出结果的插件说了算。
- `game.OnSave`、`game.OnWorldTrigger` 这类回调直接赋值，每个插件各有一份。
- 一个插件出错不影响其他插件。同一个函数连续出错五次后停用整个插件，游戏里会提示。

<a id="save-data"></a>
## 跟着存档走的数据

```lua
local data = plugin.data()
data.kills = (data.kills or 0) + 1
```

表里可以放数字、文字、布尔值和由它们组成的表。存档时自动写到模组的 `lua/plugin_data/saves/`，读档时换回来，新游戏从空表开始。玩家关掉插件再打开，数据还在。存档本身不会改动，所以去掉插件不影响存档。

不要把 `plugin.data()` 的结果长期存在变量里，读档之后它会换成另一张表。

<a id="settings"></a>
## 设置

```lua
settings = {
	speed = { order = 1, name = { zh = "速度", en = "Speed" }, default = 1.5, min = 0.5, max = 3, step = 0.25 },
	mode = { order = 2, name = "Mode", default = "slow", choices = { "slow", "fast" }, labels = { "Slow", "Fast" } },
	loud = { order = 3, default = false },
}
```

默认值是数字的显示成滑块，有 `choices` 的显示成下拉框，布尔值显示成复选框。玩家在 F10 菜单里改了立刻生效，并且记住。每个模组各存一份。

<a id="api"></a>
## 给别的插件用的接口

```lua
-- 提供的一方
plugin.provide({ version = 1, count = function() return plugin.data().count or 0 end })

-- 使用的一方，plugin.lua 里写 requires = { "kill_counter" }
local counter = plugin.use("kill_counter")
```

已经公开的函数，以后只增加，不改含义。非改不可时换一个新名字，并提高 `version`。

<a id="languages"></a>
## 两种语言

```lua
game.display_message(plugin.spaced(plugin.say("还剩 %d 个敌人", "%d enemies left", count)))
```

`plugin.spaced` 在汉字之间加空格。游戏的中文字库没有留字距，官方译文也是这样写的，不加会挤在一起。写进日志的文字不需要。只写一种语言也可以。

<a id="reload"></a>
## 改完马上看

在 F10 菜单里选中插件，点「重新加载」，会重新运行 `plugin.lua` 和 `main.lua`，用到它的插件也一起重新运行，不用重启游戏。旧代码登记的钩子和触发器同时失效。`game.addPrsnt`、`game.addTrigger` 登记的东西由引擎保留到退出，反复重新加载几十次后重启一次。

出错信息在模组的 `lua/plugins.log`，带文件名和行号。把 `rgl_config.ini` 里的 `bSuppressScriptErrors` 和 `bSuppressWarnings` 改成 `false`，引擎自己的报错也会显示出来。

<a id="pitfalls"></a>
## 容易出错的地方

- **坐标的单位。** `game.pos` 里是米。位置命令的数值参数要除以 `game.set_fixed_point_multiplier` 设的倍数，建议在每个用到它的函数里先设成 1000。
- **`game.preg[1]` 每次读出来都是一份副本。** 先放进变量，改完再写回去：`local pos = game.preg[1]; pos:move({ x = 1, y = 0, z = 0 }); game.preg[1] = pos`。
- **能成立或不成立的命令**（`agent_is_alive`、`key_clicked` 等）返回布尔值，后面可能还跟着别的值。放进函数参数或表里时多加一层括号：`f((game.agent_is_alive(agent)))`。
- **取值的命令**第一个参数写 0，结果从返回值拿：`local hp = game.store_agent_hit_points(0, agent, 1)`。
- **编号不要写死。** 不同模组里同一件物品的编号不同，从 `../item_kinds1.txt` 这样的编译表按名称找，写法见 [plugins/creatures/main.lua](../../plugins/creatures/main.lua) 开头。
- **命令没有定义**（`undefined operation`）说明模组的 `lua/msfiles/header_operations.py` 里没有它，重新运行一次安装脚本会补上。
- **只能写当前模组的 `lua` 文件夹。** 这是 WSE2 的限制。读可以读整个游戏目录。
- **联机。** 引擎不会同步 Lua 做的事，除非自己用 `multiplayer_send_*` 发消息。没有测过联机的插件，请在开头用 `game.game_in_multiplayer_mode()` 判断后退出。

<a id="checklist"></a>
## 发布前的检查清单

- [ ] 文件夹名和 `id` 相同，`version` 提高了
- [ ] 在 Native 和另一个模组里各玩过一场战斗，`plugins.log` 里没有报错
- [ ] 存档、退出、读档之后数据还在
- [ ] 关掉插件后旧存档能照常打开
- [ ] 写明需要的 WSE2 版本，和别的插件一起开过
- [ ] 用到的模型、贴图、声音写明作者和许可证。原版和其他模组里的文件不能放进来
- [ ] README 里有一张截图和安装方法
