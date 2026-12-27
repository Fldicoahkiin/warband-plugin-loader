# DLL plugins

[Write a plugin](writing-plugins.md) · **DLL plugins** · [What the engine can do](engine.md) · [中文](../dll-plugins.md)

Things Lua cannot do, such as giving a scene prop a skeleton or running physics, can be written as a DLL. Use Lua whenever you can: a mistake in a DLL crashes the whole game, and you have to build it twice, for 32-bit and 64-bit.

## Where to put it

```text
plugins/my_plugin/
├── plugin.lua            native = true
├── main.lua
├── my_plugin_x64.dll
└── my_plugin_x86.dll
```

The loader only loads DLLs from here, and the `id` decides the file name. `plugin.lua` still decides whether it loads, in what order and with which dependencies, and it can be turned off in the menu like any other plugin.

## A minimal example

You need only one header file, [plugin_host.h](../../native/include/plugin_host.h). You do not need the Lua development package:

```cpp
#include "plugin_host.h"
static LuaApi lua;

static int __cdecl add(lua_State* L) {
    lua.pushnumber(L, lua.tonumber(L, 1) + lua.tonumber(L, 2));
    return 1;
}

extern "C" __declspec(dllexport) const char* plugin_open(const PluginHost* host, lua_State* L) {
    if (!lua.load(host)) return "Lua 库缺少需要的函数\nthe Lua library lacks a needed function";
    lua.createtable(L, 0, 1);
    lua.pushcclosure(L, add, 0);
    lua.setfield(L, -2, "add");
    return nullptr;
}
```

```lua
-- main.lua
plugin.log("1 + 2 = %d", plugin.native.add(1, 2))
```

The value `plugin_open` leaves on top of the stack is `plugin.native`. Returning a string means failure, and the loader writes it to the menu and the log. If it is written as "中文\nEnglish", one line is picked according to the language of the game. `plugin_open` is called again when the game reloads Lua, but the DLL itself is loaded only once.

A DLL without `plugin_open` also works: the loader only loads it, and it starts itself in `DllMain`. A DLL written for another loading method can be used by adding a `plugin.lua`. [The charge formula plugin](https://github.com/Fldicoahkiin/warband-charge-formula) was tried this way.

## Calling engine functions

Every WSE2 release ships a `.pdb` that matches the program. The loader looks up addresses and member offsets in it by name, so a new WSE2 version usually does not need a rebuild:

```cpp
auto find = reinterpret_cast<void*(__thiscall*)(void*, int)>(host->symbol("mbMission::getMissionObject"));
int entity = host->offset("mbMissionObject", "m_entity");
int size = host->size("mbMissionObject");
```

- `symbol` returns `nullptr` if the name is not found or if several overloads share it; `offset` and `size` return -1. For an overload, use the full decorated name, which starts with `?`. It is written differently in 64-bit and 32-bit.
- Look up every name you need in `plugin_open`. If one is missing, return a message instead of going on with a null pointer. `Engine::load` in [prop_rigs.cpp](../../native/prop_rigs/prop_rigs.cpp) is a ready example.
- The 32-bit program is built with whole-program optimisation, and some functions take arguments in registers. Check the disassembly before you call one, or use another function.
- The engine has its own memory allocator. Memory you hand to the engine to keep must be allocated with it: `??2@YAPEAX_K@Z` in 64-bit, `??2@YAPAXI@Z` in 32-bit.
- Call only on the main thread, that is, while Lua is calling into your DLL.

## Build

```powershell
cmake --preset win-x64
cmake --build --preset win-x64
ctest --preset win-x64
```

The same goes for `win-x86`. Put your plugin in `native/<id>/<id>.cpp` and add the `id` to the list in `native/CMakeLists.txt`. You can also keep it in your own repository and copy only the header.

## How it gets loaded

The loader takes the name `winhttp.dll`. Both the WSE2 client and the dedicated server use this system library. Windows looks in the program's own folder first, so it loads ours. The DLL passes every function of the system library through unchanged and gives Lua one more function, which opens DLL plugins. It does not modify the game programs and does not use the network.

The 64-bit and 32-bit programs share one folder, which can hold only one `winhttp.dll`. Choose the one you normally play when you install. If the architecture does not match, Windows skips the DLL. The other program and the WSE2 launcher run as usual, and only plugins with a DLL do not load.
