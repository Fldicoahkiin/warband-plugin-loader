// DLL 插件与加载器之间的接口。写一个 DLL 插件只需要这一个头文件。
//
// 插件是 plugins/<id>/<id>_x64.dll 和 <id>_x86.dll，导出一个函数：
//
//   extern "C" __declspec(dllexport) const char* plugin_open(const PluginHost* host, lua_State* L);
//
// 成功时在 Lua 栈顶留下一个值并返回 nullptr，这个值就是 Lua 里的 plugin.native。
// 失败时返回说明文字，加载器会写进 plugins.log，并且不再加载这个插件。
// 游戏重新加载 Lua 时会再次调用，DLL 本身只载入一次。
//
// 要在游戏载入资源以前就开始工作的插件，在清单里写 early = true，再导出一个函数：
//
//   extern "C" __declspec(dllexport) const char* plugin_early(const PluginHost* host);
//
// 它在主线程上只调用一次，这时引擎还没有初始化，只适合用 hook 换函数。失败时返回说明文字。
//
// 没有导出 plugin_open 的 DLL 也能用，加载器只负责载入它，plugin.native 是 true。
#pragma once
#include <cstddef>
#include <cstdint>
#include <type_traits>

struct lua_State;

extern "C" {
struct PluginHost {
    std::uint32_t version;  // 只会在末尾增加成员，每次增加时加一
    // 引擎函数或全局变量的地址。名称写成 "rglSkeleton::setModel"，有同名重载时写编译器修饰过的
    // 全名（以 ? 开头）。找不到或不止一个时返回 nullptr。
    void* (*symbol)(const char* name);
    // 引擎类型里一个成员的偏移，没有时返回 -1
    int (*offset)(const char* type, const char* member);
    // 引擎类型的大小，没有时返回 -1
    int (*size)(const char* type);
    // 游戏正在使用的 Lua 库里的函数，例如 "lua_pushnumber"
    void* (*lua)(const char* name);
    // version >= 2：把引擎函数 target 换成 replacement。几个插件可以换同一个，后来的先执行。
    // 成功返回 nullptr，这时 *original 是排在前面的那一个，要继续执行原来的功能就调用它。
    // 失败返回说明文字，引擎保持不变。换上以后到游戏退出都有效，每个函数只换一次。
    const char* (*hook)(void* target, void* replacement, void** original);
    // version >= 3：列出名称里含有 text 的引擎函数和全局变量，返回个数
    int (*find)(const char* text, void(__cdecl* each)(void* context, const char* name, const char* signature, void* address), void* context);
    // version >= 3：列出引擎类型的成员，返回个数。kind：f 小数，i u 整数，b 布尔，p 指针，s 结构体，a 数组
    int (*members)(const char* type, void(__cdecl* each)(void* context, const char* name, const char* type, char kind, int offset, int size), void* context);
};
typedef const char* (*PluginOpen)(const PluginHost*, lua_State*);
typedef const char* (*PluginEarly)(const PluginHost*);
}
constexpr std::uint32_t kPluginHostVersion = 3;

// 从 host 取出常用的 Lua 函数。用法：LuaApi lua; if (!lua.load(host)) return "...";
struct LuaApi {
    int(__cdecl* gettop)(lua_State*);
    void(__cdecl* settop)(lua_State*, int);
    int(__cdecl* type)(lua_State*, int);
    double(__cdecl* tonumber)(lua_State*, int);
    int(__cdecl* toboolean)(lua_State*, int);
    const char*(__cdecl* tolstring)(lua_State*, int, std::size_t*);
    void(__cdecl* pushnil)(lua_State*);
    void(__cdecl* pushnumber)(lua_State*, double);
    void(__cdecl* pushboolean)(lua_State*, int);
    void(__cdecl* pushstring)(lua_State*, const char*);
    void(__cdecl* pushcclosure)(lua_State*, int(__cdecl*)(lua_State*), int);
    void(__cdecl* createtable)(lua_State*, int, int);
    void(__cdecl* setfield)(lua_State*, int, const char*);
    void(__cdecl* rawseti)(lua_State*, int, int);
    void(__cdecl* rawgeti)(lua_State*, int, int);
    std::size_t(__cdecl* objlen)(lua_State*, int);

    bool load(const PluginHost* host) {
        bool ok = true;
        auto get = [&](auto& slot, const char* name) {
            slot = reinterpret_cast<std::remove_reference_t<decltype(slot)>>(host->lua(name));
            ok = ok && slot;
        };
        get(gettop, "lua_gettop");
        get(settop, "lua_settop");
        get(type, "lua_type");
        get(tonumber, "lua_tonumber");
        get(toboolean, "lua_toboolean");
        get(tolstring, "lua_tolstring");
        get(pushnil, "lua_pushnil");
        get(pushnumber, "lua_pushnumber");
        get(pushboolean, "lua_pushboolean");
        get(pushstring, "lua_pushstring");
        get(pushcclosure, "lua_pushcclosure");
        get(createtable, "lua_createtable");
        get(setfield, "lua_setfield");
        get(rawseti, "lua_rawseti");
        get(rawgeti, "lua_rawgeti");
        get(objlen, "lua_objlen");
        return ok;
    }
};
enum : int { kLuaGlobals = -10002, kLuaNil = 0, kLuaNumber = 3, kLuaString = 4, kLuaTable = 5 };
