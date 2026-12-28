// 占用 winhttp.dll 这个名字的加载器。WSE2 的客户端和专用服务端都会载入 winhttp.dll，Windows 先在
// 程序目录里找，于是会载入这一个。它把系统库的全部函数原样转发，再给 Lua 增加一个打开 DLL 插件的
// 函数。决定加载哪些插件、按什么顺序的仍然是 Lua 加载器。
#include <windows.h>

#include <map>
#include <string>

#include "forwards.h"
#include "imports.h"
#include "plugin_host.h"
#include "symbols.h"

extern "C" void* forward_table[kForwardCount] = {};

namespace {

#ifdef _WIN64
constexpr const wchar_t* kArch = L"_x64.dll";
#else
constexpr const wchar_t* kArch = L"_x86.dll";
#endif

using OpenLibs = void(__cdecl*)(lua_State*);
OpenLibs open_original = nullptr;
HMODULE lua_library = nullptr;
LuaApi lua;
// 说明都写成“中文\nEnglish”，Lua 加载器按游戏语言取一行
std::string symbols_error;

// 这个系统的 winhttp.dll 里没有的函数。32 位的函数要自己清理参数，不知道有几个就不能返回
std::intptr_t __stdcall missing() {
#ifndef _WIN64
    constexpr DWORD kEntryPointNotFound = 0xC0000139;
    RaiseException(kEntryPointNotFound, EXCEPTION_NONCONTINUABLE, 0, nullptr);
#endif
    SetLastError(ERROR_PROC_NOT_FOUND);
    return 0;
}

bool forward_all() {
    wchar_t folder[MAX_PATH];
    UINT length = GetSystemDirectoryW(folder, MAX_PATH);
    if (!length || length >= MAX_PATH) return false;
    HMODULE system = LoadLibraryW((std::wstring(folder, length) + L"\\winhttp.dll").c_str());
    if (!system) return false;
    for (int i = 0; i < kForwardCount; ++i) {
        FARPROC found = GetProcAddress(system, kForwardNames[i]);
        forward_table[i] = found ? reinterpret_cast<void*>(found) : reinterpret_cast<void*>(&missing);
    }
    return true;
}

bool with_symbols() { return symbols_error.empty() && symbols::open(GetModuleHandleW(nullptr), symbols_error); }

const PluginHost host = {
    kPluginHostVersion,
    [](const char* name) -> void* { return with_symbols() ? symbols::address(name) : nullptr; },
    [](const char* type, const char* member) { return with_symbols() ? symbols::offset(type, member) : -1; },
    [](const char* type) { return with_symbols() ? symbols::size(type) : -1; },
    [](const char* name) { return reinterpret_cast<void*>(GetProcAddress(lua_library, name)); },
};

// 插件只能从 plugins/<id>/ 里载入，id 不能带路径
bool plain_id(const std::string& id) {
    if (id.empty() || id.size() > 64) return false;
    for (char c : id) {
        if (!(c >= 'a' && c <= 'z') && !(c >= '0' && c <= '9') && c != '_' && c != '-') return false;
    }
    return true;
}

std::wstring game_folder() {
    wchar_t path[MAX_PATH];
    std::wstring whole(path, GetModuleFileNameW(nullptr, path, MAX_PATH));
    return whole.substr(0, whole.find_last_of(L'\\') + 1);
}

// 载入插件的 DLL，每个只载入一次
HMODULE load(const std::string& id, std::string& error) {
    static std::map<std::string, HMODULE> loaded;
    if (auto found = loaded.find(id); found != loaded.end()) return found->second;
    std::wstring name(id.begin(), id.end());
    std::wstring path = game_folder() + L"plugins\\" + name + L"\\" + name + kArch;
    HMODULE library = LoadLibraryExW(path.c_str(), nullptr, LOAD_WITH_ALTERED_SEARCH_PATH);
    if (!library) {
        DWORD code = GetLastError();
        std::string file = id + (sizeof(void*) == 8 ? "_x64.dll" : "_x86.dll");
        error = code == ERROR_MOD_NOT_FOUND ? "插件文件夹里没有 " + file + "，或者它依赖的 DLL 不全\n" + file + " or a DLL it depends on is missing"
                                            : file + " 载入失败，错误 " + std::to_string(code) + "\ncould not load " + file + ", error " + std::to_string(code);
        return nullptr;
    }
    return loaded[id] = library;
}

// Lua：PLUGIN_NATIVE.open(id)，返回插件给出的值，失败时返回 nil 和原因
int __cdecl open_plugin(lua_State* L) {
    const char* text = lua.type(L, 1) == kLuaString ? lua.tolstring(L, 1, nullptr) : "";
    std::string id = text, error;
    if (!plain_id(id)) {
        error = "插件 id 只能用小写字母、数字、下划线和短横线\na plugin id may contain lower case letters, digits, _ and -";
    } else if (HMODULE library = load(id, error)) {
        auto open = reinterpret_cast<PluginOpen>(GetProcAddress(library, "plugin_open"));
        if (!open) {
            // 为别的加载方式写的 DLL，载入时就已经自己开始工作
            lua.pushboolean(L, 1);
            return 1;
        }
        int top = lua.gettop(L);
        const char* why = open(&host, L);
        if (!why && lua.gettop(L) == top + 1) return 1;
        lua.settop(L, top);
        // 符号打不开时插件只会说缺少某个函数，真正的原因是前者
        error = !symbols_error.empty() ? symbols_error : why ? why : "plugin_open 没有留下返回值\nplugin_open left no value";
    }
    lua.pushnil(L);
    lua.pushstring(L, error.c_str());
    return 2;
}

void __cdecl open_libs(lua_State* L) {
    open_original(L);
    lua.createtable(L, 0, 2);
    lua.pushnumber(L, kPluginHostVersion);
    lua.setfield(L, -2, "version");
    lua.pushcclosure(L, open_plugin, 0);
    lua.setfield(L, -2, "open");
    lua.setfield(L, kLuaGlobals, "PLUGIN_NATIVE");
}

// 游戏目录里的其他程序也会载入这个 DLL，它们不导入 Lua，这里什么都不做
void attach_lua() {
    Import import = find_import(GetModuleHandleW(nullptr), "luaL_openlibs");
    if (!import.slot || !import.library) return;
    lua_library = import.library;
    if (!lua.load(&host)) return;
    open_original = reinterpret_cast<OpenLibs>(*import.slot);
    replace_import(import, reinterpret_cast<void*>(&open_libs));
}

}  // namespace

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, void*) {
    if (reason != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(self);
    if (!forward_all()) return FALSE;
    attach_lua();
    return TRUE;
}
