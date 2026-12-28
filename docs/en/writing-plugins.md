# Write a plugin

[README](../../README.en.md) · **Write a plugin** · [creatures](creatures.md) · [machines](machines.md) · [prop_rigs](prop-rigs.md) · [DLL plugins](dll-plugins.md) · [What the engine can do](engine.md) · [中文](../writing-plugins.md)

A plugin is a folder in `plugins` inside the game folder, and every module can use it. The quickest start is to copy [examples/kill_counter](../../examples/kill_counter) and change the folder name and the `id`.

```text
plugins/
└── kill_counter/
    ├── plugin.lua     manifest
    └── main.lua       code, runs once when the game starts
```

- [Manifest](#manifest)
- [Code](#code)
- [Sharing hooks with other plugins](#shared-hooks)
- [Data that follows the save](#save-data)
- [Settings](#settings)
- [An interface for other plugins](#api)
- [Two languages](#languages)
- [See changes at once](#reload)
- [Easy mistakes](#pitfalls)
- [Checklist before release](#checklist)

<a id="manifest"></a>
## Manifest

`plugin.lua` returns a table. It is best to always write `id` and `version`. Everything else can be left out.

| Field | Meaning |
|---|---|
| `id` | Same as the folder name: lowercase letters, digits, underscores or hyphens |
| `name`, `description` | The name and one-sentence description shown in the menu. Can be written as `{ zh = "…", en = "…" }` |
| `version` | For example `"1.2"` |
| `loader`, `wse2` | Required loader and WSE2 versions, for example `">=1.0"`, `">=1.1.5.7 <2"` |
| `modules` | Only use the plugin in these modules, for example `{ "Native", "Pendor" }`. If left out, every module uses it |
| `requires` | Plugins this one needs: `{ "creatures" }` or `{ creatures = ">=1.0" }`. If one is missing or too old, this plugin does not load and the menu says why |
| `conflicts` | Plugins that cannot be used together with this one. If both are installed, the one the player put first is kept |
| `before`, `after` | Only change the order. It does not matter if the other plugin is not installed |
| `settings` | Settings the player can change, see [below](#settings) |
| `native` | Write `true` if the plugin has a DLL, see [DLL plugins](dll-plugins.md) |
| `main` | Entry file, `main.lua` by default |
| `vital` | With `true`, repeated errors do not stop the plugin. Only for plugins whose absence would crash the game |

Dependencies decide the load order. The rest follows the order the player set in `plugins/plugins.txt`:

```text
+ creatures
+ fox_friend
- kill_counter
key F9
```

`+` is on, `-` is off, and plugins that are not listed come last. `key` changes the key that opens the menu.

<a id="code"></a>
## Code

`main.lua` runs when the game starts, before there is any campaign or scene. Register triggers and hooks here, and the engine calls them later. The syntax is exactly the same as the Lua that comes with WSE2, see `WSE2 SDK/luaGuide.html` in the WSE2 package:

```lua
for template = 0, game.getNumTemplates() - 1 do
	game.addTrigger(template, 0, 0, 0, function()
		-- every frame
		return false
	end)
end
```

The loader also gives each plugin a `plugin` object:

| | |
|---|---|
| `plugin.settings.name` | The current value of the setting `name` |
| `plugin.data()` | A table that follows the save |
| `plugin.on_mission_frame(function() … end)` | Called every frame in any battle or scene |
| `plugin.on_mission_start(function() … end)` | Called before every battle or scene. Clear the agent numbers you kept here, because the next one starts counting again |
| `plugin.on_load = function() … end` | Called after a save is loaded |
| `plugin.on_setting = function(key, value) … end` | Called after the player changes a setting |
| `plugin.provide(api)`, `plugin.use(id)` | Offer an interface to other plugins, use theirs |
| `plugin.callback(f)` | When your interface receives a function from another plugin, wrap it with this before you store it |
| `plugin.log(text, ...)` | Write to `lua/plugins.log`, with `%s` as in `string.format` |
| `plugin.say(chinese, english, ...)` | Pick one according to the language of the game |
| `plugin.folder` | Relative path of the plugin folder. Use `io.open` to read files you ship with it |

Each plugin has its own global variables, so plugins cannot change each other's. `dofile("other.lua")` looks in the plugin's own folder first.

<a id="shared-hooks"></a>
## Sharing hooks with other plugins

In WSE2 each script has only one hook slot, and a later hook replaces an earlier one. The loader sits in the middle and passes calls on, so you write hooks as usual:

```lua
game.hookScript(game.script.game_get_item_buy_price_factor, function(item, price)
	return item, price * 0.9
end)
```

- When several plugins hook the same script, they run in load order. New arguments returned by one are passed to the next.
- Returning `false` stops the script, and later plugins do not see the call either. The loader writes to the log who stopped it. Avoid stopping a script if you can.
- `game.hookOperation` is shared the same way. The first plugin that gives a result decides.
- Callbacks such as `game.OnSave` and `game.OnWorldTrigger` are assigned directly, and each plugin has its own.
- An error in one plugin does not affect the others. After five errors in a row in the same function, the plugin is stopped and the game says so.

<a id="save-data"></a>
## Data that follows the save

```lua
local data = plugin.data()
data.kills = (data.kills or 0) + 1
```

The table can hold numbers, strings, booleans and tables made of these. It is written to `lua/plugin_data/saves/` in the module when the game is saved and read back when the save is loaded. A new game starts with an empty table. The data is still there if the player turns the plugin off and on again. The save itself is not changed, so removing the plugin does not affect it.

Do not keep the result of `plugin.data()` in a variable for long. After a save is loaded it is a different table.

<a id="settings"></a>
## Settings

```lua
settings = {
	speed = { order = 1, name = { zh = "速度", en = "Speed" }, default = 1.5, min = 0.5, max = 3, step = 0.25 },
	mode = { order = 2, name = "Mode", default = "slow", choices = { "slow", "fast" }, labels = { "Slow", "Fast" } },
	loud = { order = 3, default = false },
}
```

A numeric default is shown as a slider, a setting with `choices` as a drop-down list, and a boolean as a check box. Changes made in the F10 menu take effect at once and are remembered. Each module keeps its own copy.

<a id="api"></a>
## An interface for other plugins

```lua
-- the plugin that offers it
plugin.provide({ version = 1, count = function() return plugin.data().count or 0 end })

-- the plugin that uses it, with requires = { "kill_counter" } in its plugin.lua
local counter = plugin.use("kill_counter")
```

Once functions are public, only add new ones and do not change what the existing ones mean. If you must change one, give it a new name and raise `version`.

<a id="languages"></a>
## Two languages

```lua
game.display_message(plugin.spaced(plugin.say("还剩 %d 个敌人", "%d enemies left", count)))
```

`plugin.spaced` adds spaces between Chinese characters. The game's Chinese font has no letter spacing, so the official translation is written this way too, and without the spaces the characters crowd together. Text written to the log does not need it. A plugin can also use just one language.

<a id="reload"></a>
## See changes at once

Select the plugin in the F10 menu and click "Reload". This runs `plugin.lua` and `main.lua` again, also for the plugins that use this one, without restarting the game. Hooks and triggers registered by the old code stop working at the same moment. The engine keeps what was registered with `game.addPrsnt` and `game.addTrigger` until you quit, so restart once after reloading a few dozen times.

Errors are in `lua/plugins.log` in the module, with file names and line numbers. Set `bSuppressScriptErrors` and `bSuppressWarnings` to `false` in `rgl_config.ini` to see the engine's own errors too.

<a id="pitfalls"></a>
## Easy mistakes

- **Coordinate units.** A `game.pos` is in metres. Numeric arguments of position operations are divided by the factor set with `game.set_fixed_point_multiplier`. Set it to 1000 first in every function that uses them.
- **`game.preg[1]` gives you a copy every time you read it.** Put it in a variable, change that and write it back: `local pos = game.preg[1]; pos:move({ x = 1, y = 0, z = 0 }); game.preg[1] = pos`.
- **Operations that succeed or fail** (`agent_is_alive`, `key_clicked` and so on) return a boolean, which may be followed by other values. Add an extra pair of parentheses when you put one in function arguments or a table: `f((game.agent_is_alive(agent)))`.
- **Operations that fetch a value** take 0 as the first argument and give the result as a return value: `local hp = game.store_agent_hit_points(0, agent, 1)`.
- **Do not hard-code IDs.** The same item has different numbers in different modules. Look it up by name in compiled files such as `../item_kinds1.txt`, as at the top of [plugins/creatures/main.lua](../../plugins/creatures/main.lua).
- **`undefined operation`** means the module's `lua/msfiles/header_operations.py` does not have it. Run the install script again to add it.
- **You can only write to the current module's `lua` folder.** This is a WSE2 limit. You can read the whole game folder.
- **Multiplayer.** The engine does not sync anything Lua does unless you send messages yourself with `multiplayer_send_*`. A plugin that has not been tested in multiplayer should check `game.game_in_multiplayer_mode()` at the start and exit.

<a id="checklist"></a>
## Checklist before release

- [ ] The folder name matches the `id`, and `version` is raised
- [ ] You played a battle in Native and in one other module, with no errors in `plugins.log`
- [ ] The data is still there after saving, quitting and loading
- [ ] Old saves open normally after the plugin is turned off
- [ ] The required WSE2 version is stated, and you have run it together with other plugins
- [ ] Authors and licences are listed for the models, textures and sounds you use. No files from the original game or from other modules
- [ ] The README has a screenshot and install steps
