// 让 Lua 按名称查找、调用引擎的函数，读写引擎的结构体。名称、参数类型和成员位置都来自游戏目录里 WSE2 自带的
// .pdb，这里没有任何地址。参数怎样换算、怎样检查在 plugins/engine/main.lua 里。
#include <windows.h>

#include <array>
#include <cstdint>
#include <cstring>
#include <iterator>
#include <string>

#include "plugin_host.h"

#ifdef _WIN64
extern "C" std::uint64_t engine_invoke(void* function, const std::uint64_t* arguments, int count, double* float_result);
#endif

namespace {

LuaApi lua;
const PluginHost* host = nullptr;
constexpr int kArguments = 16;

void* address(lua_State* L, int index) { return reinterpret_cast<void*>(static_cast<std::uintptr_t>(lua.tonumber(L, index))); }
void push_address(lua_State* L, const void* value) { lua.pushnumber(L, double(reinterpret_cast<std::uintptr_t>(value))); }

struct List {
    lua_State* L;
    int count = 0;
};

// find(文字)，返回 { { name =, signature =, address = }, ... }
int __cdecl find(lua_State* L) {
    const char* text = lua.type(L, 1) == kLuaString ? lua.tolstring(L, 1, nullptr) : "";
    lua.createtable(L, 16, 0);
    List list{L};
    host->find(text, [](void* context, const char* name, const char* signature, void* at) {
        auto* out = static_cast<List*>(context);
        lua.createtable(out->L, 0, 3);
        lua.pushstring(out->L, name);
        lua.setfield(out->L, -2, "name");
        lua.pushstring(out->L, signature);
        lua.setfield(out->L, -2, "signature");
        push_address(out->L, at);
        lua.setfield(out->L, -2, "address");
        lua.rawseti(out->L, -2, ++out->count);
    }, &list);
    return 1;
}

// members(类型)，返回 { { name =, type =, kind =, offset =, size = }, ... } 和整个类型的大小
int __cdecl members(lua_State* L) {
    const char* type = lua.type(L, 1) == kLuaString ? lua.tolstring(L, 1, nullptr) : "";
    lua.createtable(L, 32, 0);
    List list{L};
    host->members(type, [](void* context, const char* name, const char* member, char kind, int offset, int size) {
        auto* out = static_cast<List*>(context);
        const char letter[2] = {kind, 0};
        lua.createtable(out->L, 0, 5);
        lua.pushstring(out->L, name);
        lua.setfield(out->L, -2, "name");
        lua.pushstring(out->L, member);
        lua.setfield(out->L, -2, "type");
        lua.pushstring(out->L, letter);
        lua.setfield(out->L, -2, "kind");
        lua.pushnumber(out->L, offset);
        lua.setfield(out->L, -2, "offset");
        lua.pushnumber(out->L, size);
        lua.setfield(out->L, -2, "size");
        lua.rawseti(out->L, -2, ++out->count);
    }, &list);
    lua.pushnumber(L, host->size(type));
    return 2;
}

// 地址不对时返回 false，游戏不会退出
bool copy_memory(void* to, const void* from, std::size_t size) {
    __try {
        std::memcpy(to, from, size);
        return true;
    } __except (GetExceptionCode() == EXCEPTION_ACCESS_VIOLATION ? EXCEPTION_EXECUTE_HANDLER : EXCEPTION_CONTINUE_SEARCH) {
        return false;
    }
}

template <class T>
double number(const std::uint64_t& bits) {
    T value;
    std::memcpy(&value, &bits, sizeof value);
    return double(value);
}
template <class T>
std::uint64_t bits_of(double value) {
    std::uint64_t bits = 0;
    const T typed = T(value);
    std::memcpy(&bits, &typed, sizeof typed);
    return bits;
}

double decode(char kind, int size, std::uint64_t bits) {
    if (kind == 'f') return size == 8 ? number<double>(bits) : number<float>(bits);
    if (kind == 'i') return size == 1 ? number<std::int8_t>(bits) : size == 2 ? number<std::int16_t>(bits) : size == 8 ? number<std::int64_t>(bits) : number<std::int32_t>(bits);
    return size == 1 ? number<std::uint8_t>(bits) : size == 2 ? number<std::uint16_t>(bits) : size == 8 ? number<std::uint64_t>(bits) : number<std::uint32_t>(bits);
}
std::uint64_t encode(char kind, int size, double value) {
    if (kind == 'f') return size == 8 ? bits_of<double>(value) : bits_of<float>(value);
    if (size == 8) return value < 0 ? bits_of<std::int64_t>(value) : bits_of<std::uint64_t>(value);
    const std::uint64_t whole = bits_of<std::int64_t>(value);
    return size == 1 ? whole & 0xFF : size == 2 ? whole & 0xFFFF : whole & 0xFFFFFFFF;
}
char kind_at(lua_State* L, int index) { return lua.type(L, index) == kLuaString ? *lua.tolstring(L, index, nullptr) : 'i'; }

// read(地址, 种类, 字节数)，读不到时返回 nil
int __cdecl read(lua_State* L) {
    const int size = int(lua.tonumber(L, 3));
    std::uint64_t bits = 0;
    if (size < 1 || size > 8 || !copy_memory(&bits, address(L, 1), size)) return 0;
    lua.pushnumber(L, decode(kind_at(L, 2), size, bits));
    return 1;
}
// write(地址, 种类, 字节数, 值)，返回是否成功
int __cdecl write(lua_State* L) {
    const int size = int(lua.tonumber(L, 3));
    const std::uint64_t bits = encode(kind_at(L, 2), size, lua.tonumber(L, 4));
    lua.pushboolean(L, size >= 1 && size <= 8 && copy_memory(address(L, 1), &bits, size));
    return 1;
}
// text(地址)，读以 0 结尾的文字，最长 4095 字节
int __cdecl text(lua_State* L) {
    static std::array<char, 4096> buffer;
    const char* from = static_cast<const char*>(address(L, 1));
    std::size_t length = 0;
    while (length + 1 < buffer.size() && copy_memory(&buffer[length], from + length, 1) && buffer[length]) ++length;
    buffer[length] = 0;
    lua.pushstring(L, buffer.data());
    return 1;
}
// buffer(字节数)，一块清零的内存，游戏退出时才释放
int __cdecl buffer(lua_State* L) {
    const double size = lua.tonumber(L, 1);
    if (size < 1 || size > 1 << 24) return 0;
    push_address(L, HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, std::size_t(size)));
    return 1;
}

#ifdef _WIN64
bool guarded_invoke(void* function, const std::uint64_t* arguments, int count, std::uint64_t& result, double& float_result) {
    __try {
        result = engine_invoke(function, arguments, count, &float_result);
        return true;
    } __except (GetExceptionCode() == EXCEPTION_ACCESS_VIOLATION ? EXCEPTION_EXECUTE_HANDLER : EXCEPTION_CONTINUE_SEARCH) {
        return false;
    }
}

// call(地址, 返回值种类, 返回值字节数, 种类, 字节数, 值, 种类, 字节数, 值, ...)
// 返回是否成功和返回值。种类 t 是文字，传它的地址
int __cdecl call(lua_State* L) {
    std::array<std::uint64_t, kArguments> arguments{};
    int count = 0;
    for (int i = 4; i + 2 <= lua.gettop(L) && count < kArguments; i += 3, ++count) {
        const char kind = kind_at(L, i);
        if (kind == 't') arguments[count] = reinterpret_cast<std::uintptr_t>(lua.tolstring(L, i + 2, nullptr));
        else arguments[count] = encode(kind, int(lua.tonumber(L, i + 1)), lua.type(L, i + 2) == 1 ? lua.toboolean(L, i + 2) : lua.tonumber(L, i + 2));
    }
    std::uint64_t result = 0;
    double float_result = 0;
    const bool fine = guarded_invoke(address(L, 1), arguments.data(), count, result, float_result);
    lua.pushboolean(L, fine);
    const char kind = kind_at(L, 2);
    if (kind == 'f') std::memcpy(&result, &float_result, sizeof result);
    lua.pushnumber(L, decode(kind, int(lua.tonumber(L, 3)), result));
    return 2;
}
#endif

// WSE2 把 Lua 关在沙盒里，下载来的脚本只能碰模组的 lua 文件夹。这个插件能读写任意内存，等于打开沙盒，所以要
// 玩家自己放一个文件才能用。文件放在 Lua 写不到的地方，脚本不能替玩家同意
bool allowed() {
    wchar_t path[MAX_PATH];
    const DWORD length = GetModuleFileNameW(nullptr, path, MAX_PATH);
    if (!length || length == MAX_PATH) return false;
    std::wstring file(path, length);
    file.resize(file.find_last_of(L'\\') + 1);
    return GetFileAttributesW((file + L"plugins\\engine\\allow.txt").c_str()) != INVALID_FILE_ATTRIBUTES;
}

}  // namespace

extern "C" __declspec(dllexport) const char* plugin_open(const PluginHost* given, lua_State* L) {
    host = given;
    if (host->version < 3) return "需要新版加载器\na newer loader is needed";
    if (!allowed()) {
        return "默认关闭：它让 Lua 脚本能做你的账户能做的任何事。确定要用时，在 plugins/engine 里新建一个空文件 allow.txt\n"
               "off by default: it lets Lua scripts do anything your user account can do. To use it, create an empty file allow.txt in plugins/engine";
    }
    if (!lua.load(host)) return "Lua 库缺少需要的函数\nthe Lua library lacks a needed function";
    constexpr struct { const char* name; int(__cdecl* function)(lua_State*); } kFunctions[] = {
        {"find", find}, {"members", members}, {"read", read}, {"write", write}, {"text", text}, {"buffer", buffer},
#ifdef _WIN64
        {"call", call},
#endif
    };
    lua.createtable(L, 0, int(std::size(kFunctions)));
    for (const auto& entry : kFunctions) {
        lua.pushcclosure(L, entry.function, 0);
        lua.setfield(L, -2, entry.name);
    }
    return nullptr;
}
