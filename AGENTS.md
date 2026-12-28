# Warband plugin loader

A plugin system for Mount & Blade: Warband with WSE2. A Lua loader that lets several plugins share the engine's single-slot hooks, a `winhttp.dll` proxy that opens DLL plugins, and three plugins for content imported by OpenBRF Studio.

## Where to look

| Task | File |
|---|---|
| Writing a plugin: manifest, settings, save data, hooks | [docs/writing-plugins.md](docs/writing-plugins.md) |
| Imported creatures, machines, animated props | [docs/creatures.md](docs/creatures.md), [docs/machines.md](docs/machines.md), [docs/prop-rigs.md](docs/prop-rigs.md) |
| MCP tools for AI clients, calling the engine by name | [docs/ai.md](docs/ai.md) |
| DLL plugins and looking up engine symbols | [docs/dll-plugins.md](docs/dll-plugins.md) |
| What the engine does, with the test that shows it | [docs/engine.md](docs/engine.md) |
| Layout, tests, new WSE2 versions, releasing | [docs/development.md](docs/development.md) |

## Commands

| | |
|---|---|
| Offline tests (any system) | `luajit tests/lua/loader_test.lua`, and `globals_test.lua`, `creatures_test.lua`, `geometry_test.lua`, `motion_test.lua` beside it |
| Documentation links and examples | `python3 tools/check_docs.py` |
| DLLs and their tests (Windows) | `cmake --preset win-x64 && cmake --build --preset win-x64 && ctest --preset win-x64`, then `win-x86` |
| Installer | `tests\install_test.ps1` |
| In the game | `tests\game\lab.ps1 -GameDir <copy> -Module <module> -Case tests\game\cases\<case>.lua ...`. Takes over the screen; needs a desktop session |

## Rules

- Engine facts go into `docs/engine.md` only after they were seen in the game or read from the program, with the case that shows them.
- No addresses or structure offsets in the code. `native/` looks both up by name in the `.pdb` that ships with WSE2 and does nothing when a name is missing.
- `hooks.lua` is the only place that touches the engine's hook slots. Plugins write plain `game.hookScript(...)`.
- Text for players is written in Chinese and English side by side: `say("中文 %s", "English %s", value)`. DLL messages are `"中文\nEnglish"`.
- Files written by OpenBRF Studio (`lua/creatures/*.lua`, `lua/machines/*.lua`) carry `format`. Keep reading old formats.
- Public Lua functions and `PluginHost` members are only added, never changed in meaning.
- PowerShell scripts are UTF-8 with a BOM; Windows PowerShell 5 misreads Chinese text without it.
- Never commit files of the game, WSE2 or other modules, or models whose licence forbids redistribution. `tools/header_operations.py` is a plain list of names and numbers.
- English is the default language of the repository. Every page has a Chinese translation: `README.zh-CN.md`, `CONTRIBUTING.zh-CN.md` and `docs/zh-CN/`. They say the same thing and share their anchors; change both.
