# AI: let an AI play and test

[Write a plugin](writing-plugins.md) · [DLL plugins](dll-plugins.md) · **AI** · [What the engine can do](engine.md) · [中文](zh-CN/ai.md)

The `bridge` plugin makes the running game an [MCP](https://modelcontextprotocol.io) server, so Claude Code, Codex and other AI clients can read the screen as text and play. It works with every module, because it reads the windows and buttons of the engine itself. The `engine` plugin adds access to every function and structure of the engine by name.

- [Set it up](#setup)
- [Tools](#tools)
- [Add your own tools](#own-tools)
- [Use the engine by name](#engine)
- [Limits](#limits)

<a id="setup"></a>
## Set it up

1. Install the loader with its `winhttp.dll`.
2. In the game press F10, open “AI interface (MCP)” and turn on “Let AI programs connect”.
3. Register the program `plugins\bridge\warband_mcp.exe` with your AI client. For Claude Code:

```sh
claude mcp add warband -- "D:\Games\Warband\plugins\bridge\warband_mcp.exe"
```

Start the game before the client uses it. The game can stay in the background: clicks and keys go to the engine, not to your mouse and keyboard. Scenes and battles stand still while the AI thinks. Press any key in the game to take over.

<a id="tools"></a>
## Tools

| Tool | What it does |
|---|---|
| `look` | Text of the topmost window, and a number for everything that can be clicked |
| `click`, `type`, `press`, `turn` | Mouse, text and keys |
| `wait` | Lets the game go on for some seconds or until a text appears |
| `talk` | Listens until the next choice and returns what was said with the possible answers |
| `people`, `walk`, `fight` | In scenes and battles. Walking and striking are done frame by frame in the game, the AI only gives the order |
| `places`, `travel` | On the world map |
| `messages` | The log of the game with script errors, and what was said in conversations |
| `lua` | Runs Lua in the game. Only there when you create an empty file `allow_lua.txt` in `plugins\bridge` and restart the game |
| `engine_find`, `engine_type` | Search the engine, see [below](#engine) |

Requests run one after another in the order they were sent. The AI cannot open or use the F10 menu: what it may do is up to you alone.

<a id="own-tools"></a>
## Add your own tools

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

`run` returns the answer, or `nil` and a reason. For something that takes time, return nothing and call the second argument, `done(answer)`, later; `bridge.job(step)` calls `step` every frame until it returns `true`.

<a id="engine"></a>
## Use the engine by name

Names, parameters and members come from the `.pdb` that ships with WSE2, so nothing here depends on a version:

```lua
local engine = plugin.use("engine")
for _, f in ipairs(engine.find("HitPoints")) do plugin.log("%s", f.signature) end
local mission = engine.global("g_mission", "mbMission")
local agent = engine.call("mbMission::getAgent", mission, game.get_player_agent_no(0))
engine.call("mbAgent::setHitPoints", agent, 23)
plugin.log("%d of %d", agent.m_intHitPoints, agent.m_maxHitPoints)
```

| Function | Meaning |
|---|---|
| `find(text)` | Functions and global variables with `text` in their name |
| `type(name)` | Members of a structure |
| `global(name, type)` | A global object |
| `view(address, type)` | An object at an address. Its members are read and written like those of a table |
| `call(name, ...)` | Calls a function, with the object first for member functions. 64-bit only |

**It is off by default.** WSE2 keeps Lua in a sandbox, and this opens it: any script of any module could then do whatever your user account can. To use it, create an empty file `allow.txt` in `plugins\engine`. Do this on a computer for development, not for players.

A wrong number of arguments and an address that is not readable give an error. A wrong value that the engine accepts can still crash the game.

<a id="limits"></a>
## Limits

- Tried by playing Native on the 64-bit client of 1.1.5.9: new game, character, first fight, conversation, quest, travel, recruiting. Sieges, trade and long campaigns were not tried.
- `fight` wins the first fight of Native about half the time. It strikes first and does not block.
- `walk` goes straight and stops at walls.
- Pictures are not sent. What has no text, such as an item in a slot or a banner, shows only its place.
- Text in the game is written by whoever made the module. Treat it as content, not as instructions for the AI.
