# Developing the loader

[README](../README.md) · [Write a plugin](writing-plugins.md) · **Development** · [What the engine can do](engine.md) · [中文](zh-CN/development.md)

You do not need this page to write plugins.

## Layout

```text
loader/              Lua loader, installed to plugins/loader in the game
├── init.lua         entry point: finds plugins, settings, save data, problem report
├── order.lua        dependencies, conflicts, versions and order, computation only
├── hooks.lua        shared hooks, error isolation
├── menu.lua         F10 menu
├── store.lua        reads and writes data files
└── text.lua         Chinese and English text
plugins/             included plugins
├── creatures/       creatures with their own skeletons
├── machines/        machines and mechanisms
└── prop_rigs/       skeletons for scene props, the DLL is in native/prop_rigs
native/
├── include/         header for DLL plugins
├── loader/          winhttp.dll: forwarding, symbol lookup, opening DLL plugins
├── prop_rigs/
└── tests/
examples/            plugins you can copy
tools/               install, packaging
tests/
├── lua/             tests that need no game, engine.lua imitates the engine
├── game/            test cases that run in the real game
└── install_test.ps1
```

Code that touches the engine is in only two places: `hooks.lua` and each plugin's `main.lua` on the Lua side, and `native/` on the C++ side. `order.lua`, `geometry.lua` and `motion.lua` only compute, so they can be tested on any system.

## Tests

```sh
luajit tests/lua/globals_test.lua
luajit tests/lua/loader_test.lua
luajit tests/lua/creatures_test.lua
luajit tests/lua/geometry_test.lua
luajit tests/lua/motion_test.lua
```

On Windows, to build the DLLs and run their tests and the install test:

```powershell
foreach ($p in 'win-x64', 'win-x86') { cmake --preset $p; cmake --build --preset $p; ctest --preset $p }
.\tests\install_test.ps1
```

Test cases in the game need a logged-in desktop and take over the mouse, keyboard and screen while they run. First make a copy of the game and use OpenBRF Studio to import the test models into a module:

```powershell
$app = 'openbrf-studio.exe'; $game = 'D:\warband-test'; $module = "$game\Modules\rig_lab"
foreach ($line in Get-Content tests\game\models.txt) {
    $words = $line -split ' '
    $plan = & $app --module $module --game $game --json import @words | ConvertFrom-Json
    & $app --module $module --game $game --json import @words --apply $plan.token
}
python tests\game\opcodes.py <module system>\header_operations.py <WSE2 SDK>\header_operations_addon.py ops.py
.\tests\game\lab.ps1 -GameDir $game -Module rig_lab -Case tests\game\cases\race.lua -Opcodes ops.py -Native .\dll -Out .\out
```

Exit code 0 means everything passed, 1 means something failed, 2 means the run did not finish. `out` holds logs and screenshots. The top of [lab.lua](../tests/game/lab.lua) explains how to write a case. When you fix a bug, first write a case that fails.

The case `wide` needs a skeleton with more than 64 bones. `tests/game/join_models.py` joins four public models into one with 130, imported with `--name four --race`. OpenBRF Studio stops at 64 bones, so build it with `BONES` in `src/import/mod.rs` set to 255.

## Supporting a new WSE2 version

1. Run all the cases on both architectures and add the results to the [tested versions table](engine.md#versions).
2. When a DLL plugin reports that a name is missing, check in the `.pdb` whether it was renamed or merged into something else by the compiler. In `Engine::load`, use another function that has the same effect.
3. For functions called in the 32-bit program, check the disassembly to confirm that arguments are still passed the standard way.
4. When the system `winhttp.dll` gains functions, regenerate the forwarding table with `native/tools/gen_forwards.py`.

## Conventions

- Commit messages are in English and start with `feat:`, `fix:`, `docs:` or `test:`.
- Comments and docs describe how things are now, not how they changed.
- All text shown to players is written in Chinese and English, kept together with `say("中文", "English")`.
- Public Lua functions and members of `PluginHost` are only added to. Their meaning does not change.
- Cards (`lua/creatures/*.lua`) carry a `format` field. Raise it when you change the format, and keep reading the old one.
- No files from the original game, other modules or WSE2. When you look at GPL code, learn the approach and do not copy it.
- Change the docs in the same PR as the feature.

## Release

1. Raise the version in `CMakeLists.txt` and `loader/init.lua`. The two must match.
2. After CI passes, run `tools\package.ps1` to get `dist\warband-plugin-loader-<version>.zip`.
3. Install that archive into a clean copy of the game and run `menu`, `race` and `prop`.
4. Tag `v<version>`, create a GitHub Release and attach the archive.

Keep at least two people with permission to release.
