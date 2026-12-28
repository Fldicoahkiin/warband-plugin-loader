# DLL 插件

[写插件](writing-plugins.md) · **DLL 插件** · [引擎能力](engine.md) · [English](../dll-plugins.md)

Lua 做不到的事，例如给场景物件装骨架、跑物理计算，可以写成 DLL。能用 Lua 就用 Lua：DLL 写错会让整个游戏崩溃，而且 32 位和 64 位要各编译一份。

## 放在哪里

```text
plugins/my_plugin/
├── plugin.lua            native = true
├── main.lua
├── my_plugin_x64.dll
└── my_plugin_x86.dll
```

加载器只从这里载入 DLL，文件名由 `id` 决定。是否加载、先后顺序和依赖仍由 `plugin.lua` 决定，和其他插件一样能在菜单里关掉。

## 最小的例子

只需要一个头文件 [plugin_host.h](../../native/include/plugin_host.h)，不需要 Lua 的开发包：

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

`plugin_open` 在栈顶留下的值就是 `plugin.native`。返回文字表示失败，加载器会写进菜单和日志；写成“中文\nEnglish”时按游戏语言取一行。游戏重新加载 Lua 时会再次调用它，DLL 本身只载入一次。

没有 `plugin_open` 的 DLL 也能用：加载器只负责载入，它在 `DllMain` 里自己开始工作。为别的加载方式写的 DLL，配一份 `plugin.lua` 就能放进来，[撞击公式](https://github.com/Fldicoahkiin/warband-charge-formula)就是这样试过的。

## 调用引擎的函数

WSE2 每次发布都带着和程序配套的 `.pdb`，加载器从里面按名称查地址和成员位置，所以换了 WSE2 版本通常不用重新编译：

```cpp
auto find = reinterpret_cast<void*(__thiscall*)(void*, int)>(host->symbol("mbMission::getMissionObject"));
int entity = host->offset("mbMissionObject", "m_entity");
int size = host->size("mbMissionObject");
```

- 名称找不到，或者有几个同名重载时，`symbol` 返回 `nullptr`，`offset` 和 `size` 返回 -1。重载用编译器修饰过的全名，以 `?` 开头，64 位和 32 位的写法不同。
- 把要用的名称在 `plugin_open` 里一次查完，少一个就返回说明文字，不要带着空指针继续。[prop_rigs.cpp](../../native/prop_rigs/prop_rigs.cpp) 里的 `Engine::load` 是现成的写法。
- 32 位程序经过整体优化，有的函数把参数放在寄存器里。调用前用反汇编确认，或者换一个函数。
- 引擎用自己的内存分配函数，交给引擎保管的内存也要用它分配：64 位是 `??2@YAPEAX_K@Z`，32 位是 `??2@YAPAXI@Z`。
- 只在主线程调用，也就是在 Lua 调用进来的时候。

<a id="hook"></a>
## 换掉引擎函数

`host->hook` 把引擎函数换成你的，一直到游戏退出：

```cpp
using Prepare = void(__fastcall*)(void* self, void* mesh);  // 64 位
Prepare original = nullptr;
void __fastcall prepare(void* self, void* mesh) {
    // 之前
    original(self, mesh);
    // 之后
}

const char* why = host->hook(host->symbol("rglRenderMesh::setMesh"), reinterpret_cast<void*>(&prepare), reinterpret_cast<void**>(&original));
```

- 几个插件可以换同一个函数。后来的先执行，`original` 通往它前面的那一个，所以除非想把别人的也截断，都要调用它。
- 成功返回 `nullptr`，否则返回可以直接交给玩家看的说明。开头的指令不能安全搬走的函数会被拒绝，引擎保持不变。
- 每个函数只换一次：游戏重新加载 Lua 时会再次调用 `plugin_open`。
- 32 位的成员函数用 `ecx` 传 `this`。写成 `__fastcall`，在 `self` 后面多加一个 `int`，做法见 [limits.cpp](../../native/limits/limits.cpp)。
- `host->version` 是 2 以上时才有 `hook`，3 以上时才有列出函数和成员的 `find`、`members`。

<a id="early"></a>
## 在载入资源以前开始

`plugin_open` 在模组的 Lua 启动时运行，那时引擎已经读完了全部模型、骨架和贴图。要改这些的插件在清单里写 `early = true`，再导出一个函数：

```cpp
extern "C" __declspec(dllexport) const char* plugin_early(const PluginHost* host) { return install(host); }
```

它在主线程上只调用一次，引擎还没有初始化，所以只适合用来换函数。这时加载器还不知道是哪个模组、哪个 WSE2 版本，只看 `plugins/plugins.txt`，打开了什么写在 `plugins/early.log`。

## 编译

```powershell
cmake --preset win-x64
cmake --build --preset win-x64
ctest --preset win-x64
```

`win-x86` 同理。自己的插件放进 `native/<id>/<id>.cpp`，在 `native/CMakeLists.txt` 的列表里加上 `id` 即可，也可以放在自己的仓库里，只复制头文件。

## 它是怎样载入的

加载器占用 `winhttp.dll` 这个名字。WSE2 的客户端和专用服务端都会用到这个系统库，Windows 先在程序所在的文件夹里找，于是载入我们的那一个。它把系统库的全部函数原样转发，再给 Lua 增加一个打开 DLL 插件的函数，不修改游戏程序，也不联网。

64 位和 32 位程序在同一个文件夹里，`winhttp.dll` 只能放一个，安装时选平时玩的那种。架构不符时 Windows 会跳过它，另一种程序和 WSE2 启动器照常运行，只是带 DLL 的插件不加载。
