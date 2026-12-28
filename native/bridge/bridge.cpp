// 让游戏外面的程序看见并操作游戏。协议和工具都在 plugins/bridge/main.lua 里，这里只提供 Lua 做不到的四件事：
//   1. 一个只接受本机连接的命名管道，收发一行一条的文字
//   2. 读引擎的界面控件：每个窗口、按钮、文字的位置和内容
//   3. 替玩家按键、移动鼠标。改的是引擎读到的输入，不动真实的鼠标键盘，游戏在后台时也有效
//   4. 每一帧调用一次 Lua，主菜单、对话、存档界面里也不停；AI 思考时让场景停住
#include <windows.h>

#include <sddl.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cstdint>
#include <cstring>
#include <deque>
#include <map>
#include <mutex>
#include <string>
#include <thread>
#include <utility>
#include <vector>

#include "../loader/imports.h"
#include "plugin_host.h"

namespace {

LuaApi lua;
int(__cdecl* lua_call)(lua_State*, int, int, int) = nullptr;
int(__cdecl* lua_ref)(lua_State*, int) = nullptr;
constexpr int kRegistry = -10000;

template <class T>
T& at(void* object, int offset) {
    return *reinterpret_cast<T*>(static_cast<char*>(object) + offset);
}

// ---------------------------------------------------------------- 管道

constexpr int kClients = 4;
constexpr std::size_t kLongestLine = 4 << 20, kMostLines = 256;
struct Line {
    int client;
    std::string text;
};
std::mutex lock;
std::deque<Line> incoming;
std::map<int, HANDLE> clients;
std::string pipe_name;
std::atomic<bool> listening = false;
HANDLE stopping = nullptr;  // 关掉开关时让所有线程停下

bool finish(HANDLE pipe, OVERLAPPED& work, BOOL started, DWORD& bytes, DWORD timeout) {
    if (!started && GetLastError() != ERROR_IO_PENDING) return false;
    const HANDLE events[] = {work.hEvent, stopping};
    if (WaitForMultipleObjects(2, events, FALSE, timeout) != WAIT_OBJECT_0) {
        CancelIoEx(pipe, &work);
        GetOverlappedResult(pipe, &work, &bytes, TRUE);
        return false;
    }
    return GetOverlappedResult(pipe, &work, &bytes, FALSE) != 0;
}

// 只有启动游戏的账户、管理员和系统能连接
SECURITY_ATTRIBUTES access{sizeof access, nullptr, FALSE};

// 每个线程照看一个连接，断开后等下一个
void serve(HANDLE first) {
    static int last_client = 0;
    OVERLAPPED work{};
    work.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    while (listening) {
        HANDLE pipe = std::exchange(first, INVALID_HANDLE_VALUE);
        if (pipe == INVALID_HANDLE_VALUE) pipe = CreateNamedPipeA(pipe_name.c_str(), PIPE_ACCESS_DUPLEX | FILE_FLAG_OVERLAPPED, PIPE_TYPE_BYTE | PIPE_READMODE_BYTE | PIPE_WAIT | PIPE_REJECT_REMOTE_CLIENTS, kClients, 1 << 16, 1 << 16, 0, &access);
        if (pipe == INVALID_HANDLE_VALUE) break;
        DWORD bytes = 0;
        ResetEvent(work.hEvent);
        BOOL connected = ConnectNamedPipe(pipe, &work);
        if (!connected && GetLastError() == ERROR_PIPE_CONNECTED) connected = TRUE;
        else connected = finish(pipe, work, connected, bytes, INFINITE);
        int id = 0;
        if (connected) {
            std::lock_guard guard(lock);
            id = ++last_client;
            clients[id] = pipe;
        }
        std::string buffer;
        std::array<char, 1 << 16> chunk;
        while (connected) {
            ResetEvent(work.hEvent);
            BOOL started = ReadFile(pipe, chunk.data(), DWORD(chunk.size()), nullptr, &work);
            if (!finish(pipe, work, started, bytes, INFINITE) || !bytes) break;
            buffer.append(chunk.data(), bytes);
            std::size_t from = 0, end;
            std::lock_guard guard(lock);
            while ((end = buffer.find('\n', from)) != std::string::npos) {
                if (end > from && incoming.size() < kMostLines) incoming.push_back({id, buffer.substr(from, end - from)});
                from = end + 1;
            }
            buffer.erase(0, from);
            if (buffer.size() > kLongestLine) break;
        }
        {
            std::lock_guard guard(lock);
            clients.erase(id);
            // 没有人等回答了，还没执行的也不再执行
            incoming.erase(std::remove_if(incoming.begin(), incoming.end(), [id](const Line& line) { return line.client == id; }), incoming.end());
        }
        DisconnectNamedPipe(pipe);
        CloseHandle(pipe);
    }
    CloseHandle(work.hEvent);
}

// open()，返回管道的名称，建不了时什么也不返回
int __cdecl open_pipe(lua_State* L) {
    if (!stopping) stopping = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    if (pipe_name.empty()) pipe_name = "\\\\.\\pipe\\warband-bridge-" + std::to_string(GetCurrentProcessId());
    if (!listening.exchange(true)) {
        ResetEvent(stopping);
        if (!access.lpSecurityDescriptor) ConvertStringSecurityDescriptorToSecurityDescriptorA("D:P(A;;GA;;;OW)(A;;GA;;;BA)(A;;GA;;;SY)", SDDL_REVISION_1, &access.lpSecurityDescriptor, nullptr);
        // 第一个由主线程建，别的程序已经占了这个名字时就不监听
        HANDLE first = !access.lpSecurityDescriptor ? INVALID_HANDLE_VALUE
                                                    : CreateNamedPipeA(pipe_name.c_str(), PIPE_ACCESS_DUPLEX | FILE_FLAG_OVERLAPPED | FILE_FLAG_FIRST_PIPE_INSTANCE, PIPE_TYPE_BYTE | PIPE_READMODE_BYTE | PIPE_WAIT | PIPE_REJECT_REMOTE_CLIENTS, kClients, 1 << 16, 1 << 16, 0, &access);
        if (first == INVALID_HANDLE_VALUE) {
            listening = false;
            return 0;
        }
        for (int i = 0; i < kClients; ++i) std::thread(serve, i ? INVALID_HANDLE_VALUE : first).detach();
    }
    lua.pushstring(L, pipe_name.c_str());
    return 1;
}

// receive()，返回连接编号和一行文字，没有时什么也不返回
int __cdecl receive(lua_State* L) {
    Line line;
    {
        std::lock_guard guard(lock);
        if (incoming.empty()) return 0;
        line = std::move(incoming.front());
        incoming.pop_front();
    }
    lua.pushnumber(L, line.client);
    lua.pushstring(L, line.text.c_str());
    return 2;
}

// send(连接编号, 文字)，返回有没有送到
int __cdecl send(lua_State* L) {
    const int client = int(lua.tonumber(L, 1));
    std::size_t size = 0;
    const char* text = lua.type(L, 2) == kLuaString ? lua.tolstring(L, 2, &size) : nullptr;
    bool sent = false;
    if (text) {
        std::string line(text, size);
        line += '\n';
        OVERLAPPED work{};
        work.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
        std::lock_guard guard(lock);
        if (auto found = clients.find(client); found != clients.end()) {
            DWORD bytes = 0;
            BOOL started = WriteFile(found->second, line.data(), DWORD(line.size()), nullptr, &work);
            sent = finish(found->second, work, started, bytes, 2000) && bytes == line.size();
        }
        CloseHandle(work.hEvent);
    }
    lua.pushboolean(L, sent);
    return 1;
}

// ---------------------------------------------------------------- 界面控件

struct Vector2 {
    float x, y;
};
struct Pointers {
    void **first, **last, **end;
};
void* windows = nullptr;
struct { int popups, cursor; } windows_at;
struct { int flags, state, text, position, scale, low, high, value; } widget_at;
struct { int children, plate; } container_at;
struct { int buffer; } string_at;
struct Kind {
    const char* name;
    bool container;
};
std::map<void*, Kind> kinds;  // 虚函数表的地址 -> 控件种类
constexpr Kind kKinds[] = {
    {"Widget", false}, {"Container", true}, {"Popup", true}, {"Board", true}, {"Scrollable", true}, {"VerticalScrollable", true},
    {"ListBox", true}, {"ComboLabel", true}, {"NumberBox", true}, {"CheckBox", true}, {"InventoryMenu", true}, {"MenuBar", true},
    {"Tab", true}, {"Table", true}, {"TableRow", true}, {"SimpleButton", false}, {"GameButton", false}, {"ImageButton", false},
    {"ComboButton", false}, {"TextBox", false}, {"SimpleTextBox", false}, {"Slider", false}, {"FillSlider", false}, {"Scrollbar", false},
    {"ProgressBar", false}, {"Image", false}, {"HyperlinkText", false}, {"InventorySlot", false}, {"MetaMesh", false}, {"Scene", false},
    {"TableStringCell", false}, {"TableIntCell", false}, {"TableCountCell", false}, {"TableBoolCell", false}, {"TableUInt64Cell", false},
};

void set_number(lua_State* L, const char* name, double value) {
    lua.pushnumber(L, value);
    lua.setfield(L, -2, name);
}

void add_widget(lua_State* L, void* widget, int parent, int depth, int& count) {
    if (!widget || depth > 24 || count >= 4000) return;
    auto kind = kinds.find(at<void*>(widget, 0));
    const int flags = at<int>(widget, widget_at.flags);
    if (flags & 1) return;  // 隐藏的控件连同里面的都不显示
    lua.createtable(L, 0, 12);
    lua.pushstring(L, kind == kinds.end() ? "?" : kind->second.name);
    lua.setfield(L, -2, "type");
    char id[24];
    sprintf_s(id, "%p", widget);
    lua.pushstring(L, id);
    lua.setfield(L, -2, "id");
    if (const char* text = at<const char*>(widget, widget_at.text + string_at.buffer); text && *text) {
        lua.pushstring(L, text);
        lua.setfield(L, -2, "text");
    }
    const auto place = at<Vector2>(widget, widget_at.position), scale = at<Vector2>(widget, widget_at.scale);
    const auto low = at<Vector2>(widget, widget_at.low), high = at<Vector2>(widget, widget_at.high);
    set_number(L, "x", place.x);
    set_number(L, "y", place.y);
    set_number(L, "scale_x", scale.x);
    set_number(L, "scale_y", scale.y);
    set_number(L, "left", low.x);
    set_number(L, "bottom", low.y);
    set_number(L, "right", high.x);
    set_number(L, "top", high.y);
    set_number(L, "flags", flags);
    set_number(L, "state", at<int>(widget, widget_at.state));
    set_number(L, "value", at<int>(widget, widget_at.value));
    set_number(L, "parent", parent);
    lua.rawseti(L, -2, ++count);
    if (kind == kinds.end() || !kind->second.container) return;
    const int own = count;
    const auto& children = at<Pointers>(widget, container_at.children);
    if (std::strstr(kind->second.name, "Scrollable")) add_widget(L, at<void*>(widget, container_at.plate), own, depth + 1, count);
    for (void** child = children.first; child < children.last; ++child) add_widget(L, *child, own, depth + 1, count);
}

// widgets()，按从下到上的顺序列出看得见的控件
int __cdecl widgets(lua_State* L) {
    lua.createtable(L, 128, 0);
    int count = 0;
    const auto& popups = at<Pointers>(windows, windows_at.popups);
    for (void** popup = popups.first; popup < popups.last; ++popup) add_widget(L, *popup, 0, 0, count);
    return 1;
}

void* screens = nullptr;
struct { int windows, open; } screens_at;
std::map<void*, const char*> screen_names;
constexpr const char* kScreens[] = {
    "BannerSelection", "BattleOptions", "CampaignOptions", "Character", "Controls", "Conversation", "Credits", "EditModeOptions", "Escape", "FaceGen",
    "GameLog", "GraphicsOptions", "Group", "Initial", "InputOptions", "Inventory", "LoadSave", "Loading", "Map", "Menu",
    "MissionDebug", "MultiplayerClient", "MultiplayerOptions", "MultiplayerServer", "Notes", "Party", "Presentation", "Profile", "QuickBattle", "SceneEditor",
    "Selection", "SoundOptions", "Starting", "Stats", "Tactical", "TerrainGen", "YesNo",
};

// screen()，最上面的窗口是哪一种，例如 Map、Menu、Conversation，场景和战场是 Tactical
int __cdecl screen(lua_State* L) {
    struct Numbers {
        int *first, *last, *end;
    };
    const auto& open = at<Numbers>(screens, screens_at.open);
    void* window = open.last > open.first ? (&at<void*>(screens, screens_at.windows))[open.last[-1]] : nullptr;
    auto found = window ? screen_names.find(at<void*>(window, 0)) : screen_names.end();
    lua.pushstring(L, found == screen_names.end() ? "?" : found->second);
    return 1;
}

// ---------------------------------------------------------------- 输入

void* input = nullptr;
struct { int keys, move_x, move_y; } input_at;
std::array<bool, 256> held{};
bool pointing = false;
Vector2 pointer{};   // 鼠标在窗口里的位置，左上角是 0,0，右下角是 1,1
Vector2 position{};  // 同一个位置，用控件的坐标
int turn_x = 0, turn_y = 0;
BOOL(WINAPI* cursor_original)(POINT*) = nullptr;

HWND game_window() {
    static HWND window = nullptr;
    if (!window) {
        EnumWindows([](HWND found, LPARAM result) -> BOOL {
            DWORD process = 0;
            GetWindowThreadProcessId(found, &process);
            if (process != GetCurrentProcessId() || !IsWindowVisible(found) || GetWindow(found, GW_OWNER)) return TRUE;
            *reinterpret_cast<HWND*>(result) = found;
            return FALSE;
        }, reinterpret_cast<LPARAM>(&window));
    }
    return window;
}

BOOL WINAPI cursor_position(POINT* point) {
    RECT area;
    HWND window = pointing ? game_window() : nullptr;
    if (!window || !GetClientRect(window, &area)) return cursor_original(point);
    *point = {LONG(pointer.x * float(area.right)), LONG(pointer.y * float(area.bottom))};
    return ClientToScreen(window, point);
}

// 引擎自己把鼠标按键交给窗口和按钮的函数
#ifdef _WIN64
using Trigger = void(__fastcall*)(void* self, unsigned event);
#else
using Trigger = void(__fastcall*)(void* self, int, unsigned event);
#endif
Trigger trigger = nullptr;

// 战场和大地图直接看按键数组。窗口和按钮等引擎通知，文字框和快捷键看 Windows 消息，所以都给
void post_key(int key, bool down) {
    constexpr int kLeft = 0xE0, kRight = 0xE1;
    if (key == kLeft || key == kRight) {
        const unsigned event = key == kLeft ? (down ? 0x10 : 0x08) : (down ? 0x40 : 0x20);
#ifdef _WIN64
        trigger(windows, event);
#else
        trigger(windows, 0, event);
#endif
        return;
    }
    HWND window = game_window();
    if (!window) return;
    // DirectInput 的编号就是扫描码，0x80 以上是扩展键
    const UINT scan = UINT(key) & 0x7F, extended = key & 0x80 ? 1u : 0u;
    const UINT code = MapVirtualKeyW(scan | (extended ? 0xE000 : 0), MAPVK_VSC_TO_VK_EX);
    const LPARAM details = LPARAM(1 | scan << 16 | extended << 24 | (down ? 0u : 0xC0000000u));
    if (code) PostMessageW(window, down ? WM_KEYDOWN : WM_KEYUP, code, details);
}

// hold(编号, 是否按住)
int __cdecl hold(lua_State* L) {
    const int key = int(lua.tonumber(L, 1));
    const bool down = lua.toboolean(L, 2) != 0;
    if (key < 0 || key >= int(held.size()) || held[key] == down) return 0;
    held[key] = down;
    post_key(key, down);
    return 0;
}
// type(文字)，像在文字框里打字一样
int __cdecl type_text(lua_State* L) {
    const char* text = lua.type(L, 1) == kLuaString ? lua.tolstring(L, 1, nullptr) : "";
    std::array<wchar_t, 512> wide{};
    const int count = MultiByteToWideChar(CP_UTF8, 0, text, -1, wide.data(), int(wide.size()));
    for (int i = 0; i + 1 < count; ++i) PostMessageW(game_window(), WM_CHAR, wide[i], 1);
    return 0;
}
// point(窗口 x, 窗口 y, 控件 x, 控件 y)，不带参数时把鼠标还给玩家。窗口在前台时引擎从系统读鼠标，用前两个；
// 在后台时引擎不读，直接写进后两个
int __cdecl point(lua_State* L) {
    pointing = lua.type(L, 1) == kLuaNumber;
    if (pointing) {
        pointer = {float(lua.tonumber(L, 1)), float(lua.tonumber(L, 2))};
        position = {float(lua.tonumber(L, 3)), float(lua.tonumber(L, 4))};
    }
    return 0;
}
// turn(左右, 上下)，下一帧鼠标移动这么多
int __cdecl turn(lua_State* L) {
    turn_x += int(lua.tonumber(L, 1));
    turn_y += int(lua.tonumber(L, 2));
    return 0;
}
// cursor()，引擎里鼠标的位置，和控件的位置用同一种坐标
int __cdecl cursor(lua_State* L) {
    const auto now = at<Vector2>(windows, windows_at.cursor);
    lua.pushnumber(L, now.x);
    lua.pushnumber(L, now.y);
    return 2;
}

// ---------------------------------------------------------------- 每一帧

lua_State* state = nullptr;
int callback = 0;
bool frozen = false, touched = false;

// 引擎打开选项窗口时也是这样停住场景的：照常更新，只是时间不走
#ifdef _WIN64
using Mission = void(__fastcall*)(void* self, float seconds, bool flag);
Mission mission_original = nullptr;
void __fastcall mission(void* self, float seconds, bool flag) { mission_original(self, frozen ? 0.f : seconds, flag); }
#else
// 32 位的程序整体优化过，小数参数放在 xmm1 里。__vectorcall 依次使用 ecx、edx 和 xmm0、xmm1，多写的两个
// 参数用来占位
using Mission = void(__vectorcall*)(void* self, int, float, float seconds, bool flag);
Mission mission_original = nullptr;
void __vectorcall mission(void* self, int, float, float seconds, bool flag) { mission_original(self, 0, 0.f, frozen ? 0.f : seconds, flag); }
#endif
// freeze(是否停住)
int __cdecl freeze(lua_State* L) {
    frozen = lua.toboolean(L, 1) != 0;
    return 0;
}
// player_acted()，上次问过以后玩家有没有自己按过键
int __cdecl player_acted(lua_State* L) {
    lua.pushboolean(L, touched);
    touched = false;
    return 1;
}

#ifdef _WIN64
using Frame = void(__fastcall*)(void* self, float seconds);
Frame frame_original = nullptr;
void __fastcall frame(void* self, float seconds) {
    frame_original(self, seconds);
#else
using Frame = void(__vectorcall*)(void* self, int, float, float seconds);
Frame frame_original = nullptr;
void __vectorcall frame(void* self, int, float, float seconds) {
    frame_original(self, 0, 0.f, seconds);
#endif
    if (state && callback) {
        const int top = lua.gettop(state);
        lua.rawgeti(state, kRegistry, callback);
        lua_call(state, 0, 0, 0);
        lua.settop(state, top);
    }
    if (pointing) at<Vector2>(windows, windows_at.cursor) = position;
    int* keys = &at<int>(input, input_at.keys);
    for (std::size_t i = 0; i < held.size(); ++i) touched = touched || (keys[i] && !held[i]);
    for (std::size_t i = 0; i < held.size(); ++i) {
        if (held[i]) keys[i] = 0x80;
    }
    at<int>(input, input_at.move_x) += turn_x;
    at<int>(input, input_at.move_y) += turn_y;
    turn_x = turn_y = 0;
}

// on_frame(函数)
int __cdecl on_frame(lua_State* L) {
    lua.settop(L, 1);
    callback = lua.type(L, 1) == kLuaNil ? 0 : lua_ref(L, kRegistry);
    return 0;
}

// release(悄悄地)，松开所有按键，把鼠标还给玩家。悄悄地松开时不通知窗口
int __cdecl release_all(lua_State* L) {
    const bool silent = lua.toboolean(L, 1) != 0;
    for (std::size_t i = 0; i < held.size(); ++i) {
        if (held[i] && !silent) post_key(int(i), false);
    }
    held.fill(false);
    pointing = false;
    return 0;
}

// close()，断开所有连接
int __cdecl close_pipe(lua_State* L) {
    if (listening.exchange(false)) SetEvent(stopping);
    {
        std::lock_guard guard(lock);
        incoming.clear();
    }
    frozen = false;
    return release_all(L);
}

const char* install(const PluginHost* host) {
    static bool installed = false;
    if (installed) return nullptr;
    bool found = true;
    auto symbol = [&](const char* name) {
        void* address = host->symbol(name);
        found = found && address;
        return address;
    };
    auto offset = [&](const char* type, const char* member) {
        const int value = host->offset(type, member);
        found = found && value >= 0;
        return value;
    };
    windows = symbol("g_windowManager");
    input = symbol("g_inputManager");
    windows_at = {offset("rglWindowManager", "m_popups"), offset("rglWindowManager", "m_cursorPosition")};
    widget_at = {offset("rglWidget", "m_flags"), offset("rglWidget", "m_stateFlags"), offset("rglWidget", "m_text"), offset("rglWidget", "m_absolutePosition"), offset("rglWidget", "m_scale"),
                 offset("rglWidget", "m_lowerLeft"), offset("rglWidget", "m_upperRight"), offset("rglWidget", "m_intValue")};
    container_at = {offset("rglContainerWidget", "m_childWigets"), offset("rglScrollableWidget", "m_scrollPlate")};
    string_at = {offset("rglString", "m_buffer")};
    input_at = {offset("rglInputManager", "m_curKeys"), offset("rglInputManager", "m_mouseMovementX"), offset("rglInputManager", "m_mouseMovementY")};
    for (const Kind& kind : kKinds) {
        if (void* table = host->symbol(("??_7rgl" + std::string(kind.name) + "Widget@@6B@").c_str())) kinds[table] = kind;
    }
    screens = symbol("g_gameScreen");
    screens_at = {offset("mbGameScreen", "m_windows"), offset("mbGameScreen", "m_openWindows")};
    for (const char* name : kScreens) {
        if (void* table = host->symbol(("??_7mb" + std::string(name) + "Window@@6B@").c_str())) screen_names[table] = name;
    }
    void* scene = symbol("mbMission::frameMove");
    trigger = reinterpret_cast<Trigger>(symbol("rglWindowManager::triggerState"));
    void* target = symbol("rglInputManager::frameMove");
    Import mouse = find_import(GetModuleHandleW(nullptr), "GetCursorPos");
    if (!found || !mouse.slot || kinds.empty()) return "这个 WSE2 版本里找不到需要的函数\na needed function was not found in this WSE2";
    if (const char* why = host->hook(target, reinterpret_cast<void*>(&frame), reinterpret_cast<void**>(&frame_original))) return why;
    if (const char* why = host->hook(scene, reinterpret_cast<void*>(&mission), reinterpret_cast<void**>(&mission_original))) return why;
    cursor_original = reinterpret_cast<decltype(cursor_original)>(*mouse.slot);
    replace_import(mouse, reinterpret_cast<void*>(&cursor_position));
    installed = true;
    return nullptr;
}

}  // namespace

extern "C" __declspec(dllexport) const char* plugin_open(const PluginHost* host, lua_State* L) {
    lua_call = reinterpret_cast<decltype(lua_call)>(host->lua("lua_pcall"));
    lua_ref = reinterpret_cast<decltype(lua_ref)>(host->lua("luaL_ref"));
    if (!lua.load(host) || !lua_call || !lua_ref) return "Lua 库缺少需要的函数\nthe Lua library lacks a needed function";
    if (host->version < 2) return "需要新版加载器\na newer loader is needed";
    if (const char* why = install(host)) return why;
    // 游戏重新加载 Lua 以后，旧的函数已经不在了
    state = L;
    callback = 0;
    held.fill(false);
    pointing = frozen = false;
    constexpr struct { const char* name; int(__cdecl* function)(lua_State*); } kFunctions[] = {
        {"open", open_pipe}, {"close", close_pipe}, {"release", release_all}, {"receive", receive}, {"send", send}, {"widgets", widgets}, {"screen", screen}, {"hold", hold}, {"type", type_text}, {"point", point}, {"turn", turn}, {"cursor", cursor}, {"on_frame", on_frame}, {"freeze", freeze}, {"player_acted", player_acted},
    };
    lua.createtable(L, 0, int(std::size(kFunctions)));
    for (const auto& entry : kFunctions) {
        lua.pushcclosure(L, entry.function, 0);
        lua.setfield(L, -2, entry.name);
    }
    return nullptr;
}
