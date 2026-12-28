// 不需要游戏的测试。程序带着自己的 .pdb，所以可以拿自己当作“游戏”来查符号；旁边放着编译好的
// winhttp.dll，系统会像载入游戏时那样先找到它。
#include <windows.h>
#include <winhttp.h>

#include <cstddef>
#include <cstdio>
#include <cwchar>
#include <string>

#include "hooks.h"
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
// 被挂钩的函数。volatile 让编译器保留完整的函数体
volatile int hundred[] = {10, 20, 30};
__declspec(noinline) int __cdecl plus_three(int x) { volatile int y = x; y = y + 1; y = y + 2; return y; }
__declspec(noinline) int __cdecl from_table(int x) { return hundred[1] + hundred[0] * (x - 1); }
__declspec(noinline) int __cdecl busy_target(int x) { volatile int y = x; y = y + 5; return y; }
// 每次都重新读取导入表，编译器不会把地址留在寄存器里
__declspec(noinline) DWORD tick_now() { return GetTickCount(); }

namespace {

int failures = 0;
void check(bool ok, const char* what) {
    std::printf("%s %s\n", ok ? "PASS" : "FAIL", what);
    failures += !ok;
}

DWORD WINAPI fake_tick() { return 12345; }

using Number = int(__cdecl*)(int);
Number before_first = nullptr, before_second = nullptr, before_table = nullptr;
int __cdecl first_hook(int x) { return before_first(x) * 10; }
int __cdecl second_hook(int x) { return before_second(x) + 1; }
int __cdecl table_hook(int x) { return -before_table(x); }
Number before_busy = nullptr;
int __cdecl busy_hook(int x) { return -before_busy(x); }

void symbol_lookup() {
    std::string error;
    bool matched = false;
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
    int found = symbols::find("sample::TWICE", [](void* context, const char* name, const char* signature, void* address) {
        const bool right = std::string(name) == "Sample::twice" && std::string(signature).find("(int)") != std::string::npos && address;
        *static_cast<bool*>(context) = right;
    }, &matched);
    check(found == 1 && matched, "functions are searched by a part of the name, with their signature");
    std::string all;
    symbols::members("Sample", [](void* context, const char* name, const char* type, char kind, int offset, int size) {
        *static_cast<std::string*>(context) += std::string(name) + " " + type + " " + kind + " " + std::to_string(offset) + " " + std::to_string(size) + ";";
    }, &all);
    check(all == "number int32 i 0 4;letter int8 i 4 1;value float64 f 8 8;", "members are listed with their types, those of the base class too");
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

void function_hooks() {
    Number volatile plus = plus_three, table = from_table;
    check(plus(4) == 7 && table(2) == 30, "the functions work before the hook");
    check(!hooks::add(reinterpret_cast<void*>(plus), reinterpret_cast<void*>(&first_hook), reinterpret_cast<void**>(&before_first)), "a function is hooked");
    check(plus(4) == 70, "the hook runs and reaches the original");
    check(!hooks::add(reinterpret_cast<void*>(plus), reinterpret_cast<void*>(&second_hook), reinterpret_cast<void**>(&before_second)), "a second plugin hooks the same function");
    check(plus(4) == 71, "the later hook runs first and reaches the earlier one");
    check(!hooks::add(reinterpret_cast<void*>(table), reinterpret_cast<void*>(&table_hook), reinterpret_cast<void**>(&before_table)) && table(2) == -30,
          "instructions that refer to nearby data still work after they were moved");

    const unsigned char too_short[] = {0x33, 0xC0, 0xC3, 0xCC, 0xCC, 0xCC};       // xor eax, eax; ret
    const unsigned char branches[] = {0x85, 0xC9, 0x74, 0x05, 0x33, 0xC0, 0xC3};  // test ecx, ecx; je
    check(hooks::whole_instructions(too_short, 5) == 0 && hooks::whole_instructions(branches, 5) == 0, "functions that cannot be moved are refused");
    void* unused = nullptr;
    check(hooks::add(const_cast<unsigned char*>(too_short), reinterpret_cast<void*>(&first_hook), &unused) != nullptr && !unused, "a refusal gives a reason and changes nothing");

    // 别的线程正在执行时换掉它
    HANDLE worker = CreateThread(nullptr, 0, [](void*) -> DWORD {
        Number volatile call = busy_target;
        for (int i = 0; i < 20'000'000; ++i) {
            int got = call(i);
            if (got != i + 5 && got != -(i + 5)) return 1;
        }
        return 0;
    }, nullptr, 0, nullptr);
    Number volatile busy = busy_target;
    const char* why = hooks::add(reinterpret_cast<void*>(busy), reinterpret_cast<void*>(&busy_hook), reinterpret_cast<void**>(&before_busy));
    DWORD bad = 1;
    WaitForSingleObject(worker, 60'000);
    GetExitCodeThread(worker, &bad);
    CloseHandle(worker);
    check(!why && !bad && busy(1) == -6, "a function can be hooked while another thread runs it");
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
    function_hooks();
    forwarding();
    std::printf("%d failed\n", failures);
    return failures != 0;
}
