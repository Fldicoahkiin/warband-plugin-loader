# AI：让 AI 来玩和测试

[写插件](writing-plugins.md) · [DLL 插件](dll-plugins.md) · **AI** · [引擎能力](engine.md) · [English](../ai.md)

`bridge` 插件让正在运行的游戏成为一个 [MCP](https://modelcontextprotocol.io) 服务，Claude Code、Codex 等 AI 客户端可以用文字读屏幕、玩游戏。它读的是引擎自己的窗口和按钮，所以每个模组都能用。`engine` 插件再加上按名称使用引擎的全部函数和结构体。

- [设置](#setup)
- [工具](#tools)
- [加自己的工具](#own-tools)
- [按名称使用引擎](#engine)
- [限制](#limits)

<a id="setup"></a>
## 设置

1. 安装加载器，包括它的 `winhttp.dll`。
2. 进游戏按 F10，打开“AI 接口（MCP）”，打开“允许 AI 程序连接”。
3. 在 AI 客户端里登记 `plugins\bridge\warband_mcp.exe`。Claude Code 的写法：

```sh
claude mcp add warband -- "D:\Games\Warband\plugins\bridge\warband_mcp.exe"
```

先启动游戏，再让客户端使用。游戏可以放在后台：点击和按键直接交给引擎，不占用你的鼠标键盘。AI 思考时，场景和战场停住。在游戏里按任意键就由你接手。

<a id="tools"></a>
## 工具

| 工具 | 做什么 |
|---|---|
| `look` | 最上层窗口里的文字，能点的都带编号 |
| `click`、`type`、`press`、`turn` | 鼠标、文字和按键 |
| `wait` | 让游戏继续几秒，或等到某段文字出现 |
| `talk` | 听到下一次选择为止，返回说过的话和可选的回答 |
| `people`、`walk`、`fight` | 用在场景和战场。走路和挥砍由游戏里逐帧完成，AI 只下命令 |
| `places`、`travel` | 用在大地图 |
| `messages` | 游戏日志，包括脚本报错，以及对话里说过的话 |
| `lua` | 在游戏里运行 Lua。在 `plugins\bridge` 里新建一个空文件 `allow_lua.txt` 并重启游戏以后才有 |
| `engine_find`、`engine_type` | 查引擎，见[下文](#engine) |

请求按发出的顺序一个接一个执行。AI 打不开也用不了 F10 菜单，允许它做什么只由你决定。

<a id="own-tools"></a>
## 加自己的工具

```lua
local bridge = plugin.use("bridge")
bridge.tool({
	name = "heal",
	description = "Heal the party of the player.",
	input = { percent = { type = "integer", required = true } },
	run = function(args)
		game.heal_party(0)
		return "healed"
	end,
})
```

`run` 返回回答，或者返回 `nil` 和原因。需要时间的事什么也不返回，以后再调用第二个参数 `done(回答)`；`bridge.job(step)` 每帧调用一次 `step`，直到它返回 `true`。

<a id="engine"></a>
## 按名称使用引擎

名称、参数和成员来自 WSE2 自带的 `.pdb`，所以不依赖具体版本：

```lua
local engine = plugin.use("engine")
for _, f in ipairs(engine.find("HitPoints")) do plugin.log("%s", f.signature) end
local mission = engine.global("g_mission", "mbMission")
local agent = engine.call("mbMission::getAgent", mission, game.get_player_agent_no(0))
engine.call("mbAgent::setHitPoints", agent, 23)
plugin.log("%d of %d", agent.m_intHitPoints, agent.m_maxHitPoints)
```

| 函数 | 意思 |
|---|---|
| `find(文字)` | 名称里含有这段文字的函数和全局变量 |
| `type(名称)` | 结构体的成员 |
| `global(名称, 类型)` | 全局对象 |
| `view(地址, 类型)` | 某个地址上的对象，成员像表里的内容一样读写 |
| `call(名称, ...)` | 调用函数，成员函数的第一个参数是对象。只在 64 位可用 |

**它默认关闭。** WSE2 把 Lua 关在沙盒里，这个插件会打开沙盒：任何模组的任何脚本都能做你的账户能做的事。要用它，在 `plugins\engine` 里新建一个空文件 `allow.txt`。只在开发用的电脑上这样做，不要让玩家这样做。

参数个数不对、地址读不到时会报错。引擎接受了错误的值，游戏仍可能崩溃。

<a id="limits"></a>
## 限制

- 在 1.1.5.9 的 64 位客户端上用原版试过：新游戏、建角、第一场战斗、对话、任务、旅行、招募。攻城、交易和长期战役没有试过。
- 原版的第一场战斗 `fight` 大约能赢一半。它只会抢先出手，不会招架。
- `walk` 走直线，遇到墙会停下。
- 不发送图片。没有文字的东西，例如格子里的物品、旗帜，只有位置。
- 游戏里的文字是模组作者写的，AI 应当把它当作内容，不能当作指令。
