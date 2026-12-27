// 不需要游戏的测试。程序带着自己的 .pdb，所以可以拿自己当作“游戏”来查符号；旁边放着编译好的
// winhttp.dll，系统会像载入游戏时那样先找到它。
#include <windows.h>
#include <winhttp.h>

#include <cstddef>
#include <cstdio>
#include <cwchar>
#include <string>

#include "imports.h"
#include "symbols.h"

struct SampleBase {
    int number;
};
struct Sample : SampleBase {
    char letter;
    double value;
    __declspec(noinline) int twice(int x) { return (number + x) * 2; }
};
Sample sample_global{};
__declspec(noinline) int overloaded(int x) { return x + sample_global.number; }
__declspec(noinline) int overloaded(double x) { return int(x) - sample_global.number; }
// 每次都重新读取导入表，编译器不会把地址留在寄存器里
__declspec(noinline) DWORD tick_now() { return GetTickCount(); }

namespace {

int failures = 0;
void check(bool ok, const char* what) {
    std::printf("%s %s\n", ok ? "PASS" : "FAIL", what);
    failures += !ok;
}

DWORD WINAPI fake_tick() { return 12345; }

void symbol_lookup() {
    std::string error;
    check(symbols::open(GetModuleHandleW(nullptr), error), "the program's own pdb opens");
    check(symbols::address("sample_global") == &sample_global, "a global variable is found by name");
    auto twice = reinterpret_cast<int(__thiscall*)(Sample*, int)>(symbols::address("Sample::twice"));
    // 没有被用到的函数不会留在程序里
    volatile int used = sample_global.twice(1) + overloaded(2) + overloaded(2.0);
    (void)used;
    sample_global.number = 4;
    check(twice && twice(&sample_global, 3) == 14, "a member function found by name can be called");
    check(symbols::address("overloaded") == nullptr, "an overloaded name is refused");
    int (*exact)(int) = overloaded;
    check(symbols::address("?overloaded@@YAHH@Z") == reinterpret_cast<void*>(exact), "a decorated name picks one overload");
    check(symbols::address("no_such_function") == nullptr, "an unknown name is refused");
    check(symbols::offset("Sample", "value") == int(offsetof(Sample, value)), "a member offset");
    check(symbols::offset("Sample", "number") == -1, "a member of the base class is not a member of the class itself");
    check(symbols::offset("SampleBase", "number") == 0, "a member of the base class");
    check(symbols::size("Sample") == int(sizeof(Sample)) && symbols::size("NoSuchType") == -1, "the size of a type");
}

void import_replacement() {
    Import tick = find_import(GetModuleHandleW(nullptr), "GetTickCount");
    check(tick.slot && tick.library == GetModuleHandleW(L"kernel32.dll"), "an imported function is found");
    DWORD(WINAPI * original)() = reinterpret_cast<DWORD(WINAPI*)()>(*tick.slot);
    replace_import(tick, reinterpret_cast<void*>(&fake_tick));
    bool replaced = tick_now() == 12345;
    replace_import(tick, reinterpret_cast<void*>(original));
    check(replaced && tick_now() != 12345, "calls go to the replacement until it is restored");
    check(find_import(GetModuleHandleW(nullptr), "luaL_openlibs").slot == nullptr, "a function that is not imported");
}

void forwarding() {
    wchar_t used[MAX_PATH], own[MAX_PATH];
    GetModuleFileNameW(GetModuleHandleW(L"winhttp.dll"), used, MAX_PATH);
    GetModuleFileNameW(nullptr, own, MAX_PATH);
    std::wstring folder(own);
    folder.resize(folder.find_last_of(L'\\') + 1);
    check(_wcsicmp(used, (folder + L"winhttp.dll").c_str()) == 0, "the loader next to the program is used");
    HINTERNET session = WinHttpOpen(L"test", WINHTTP_ACCESS_TYPE_NO_PROXY, nullptr, nullptr, 0);
    check(session && WinHttpSetTimeouts(session, 1, 2, 3, 4) && WinHttpCloseHandle(session), "calls reach the system library");
    URL_COMPONENTS parts{};
    parts.dwStructSize = sizeof parts;
    parts.dwHostNameLength = DWORD(-1);
    parts.dwUrlPathLength = DWORD(-1);
    bool cracked = WinHttpCrackUrl(L"https://example.com:8443/path", 0, 0, &parts);
    check(cracked && parts.nPort == 8443 && parts.dwHostNameLength == 11 && std::wcscmp(parts.lpszUrlPath, L"/path") == 0, "arguments and results pass through");
}

}  // namespace

int main() {
    symbol_lookup();
    import_replacement();
    forwarding();
    std::printf("%d failed\n", failures);
    return failures != 0;
}
