// 引擎函数开头的几条指令被搬到别处，原位置写一条跳转：
//
//   引擎函数 ──跳转──> 转发 ──读槽位──> 最后一个插件的函数 ──original──> …… ──> 搬走的指令 ──跳转──> 引擎函数的其余部分
//
// 只认识编译器常放在函数开头的指令。遇到别的就拒绝，不猜。
#include "hooks.h"

#include <windows.h>

#include <tlhelp32.h>

#include <cstdint>
#include <cstring>
#include <map>
#include <mutex>
#include <vector>

namespace hooks {
namespace {

using Byte = unsigned char;
constexpr bool k64 = sizeof(void*) == 8;
constexpr int kJump = 5;        // E9 加 32 位距离
constexpr int kLongest = 32;    // 搬走的指令最多这么长
constexpr int kEntry = 64;      // 每个函数占用的代码空间
constexpr std::size_t kPage = 4096;

struct Instruction {
    int length = 0;    // 0 表示不认识
    int relative = 0;  // 以指令地址为基准的 32 位距离在第几个字节，没有时为 0
};

Instruction decode(const Byte* start) {
    const Byte* p = start;
    bool wide = false, short_operand = false;
    for (;; ++p) {
        if (*p == 0x66) short_operand = true;
        else if (*p != 0xF2 && *p != 0xF3) break;
    }
    if constexpr (k64) {
        if ((*p & 0xF0) == 0x40) wide = (*p++ & 8) != 0;
    }
    const Byte op = *p++;
    const int full = short_operand ? 2 : 4;
    int immediate = 0;
    bool operands = true;
    if ((op >= 0x50 && op <= 0x5F) || op == 0x90) operands = false;             // push、pop、nop
    else if (op == 0x68) operands = false, immediate = full;                    // push 数
    else if (op == 0x6A) operands = false, immediate = 1;
    else if (op >= 0xB8 && op <= 0xBF) operands = false, immediate = wide ? 8 : full;  // mov 寄存器, 数
    else if (op == 0xA1) operands = false, immediate = sizeof(void*);           // mov eax, [地址]
    else if (op < 0x40 && (op & 7) < 4) {}                                      // add or adc sbb and sub xor cmp
    else if (op == 0x63 && k64) {}                                              // movsxd
    else if ((op >= 0x84 && op <= 0x8B) || op == 0x8D) {}                       // test xchg mov lea
    else if (op == 0x80 || op == 0x83 || op == 0xC6 || op == 0x6B) immediate = 1;
    else if (op == 0x81 || op == 0xC7 || op == 0x69) immediate = full;
    else if (op == 0xFF && ((*p >> 3) & 7) != 6 && ((*p >> 3) & 7) > 1) return {};     // 只收 inc、dec、push
    else if (op == 0xFF) {}
    else if (op == 0x0F) {
        const Byte second = *p++;
        switch (second) {
            case 0x10: case 0x11: case 0x14: case 0x1F: case 0x28: case 0x29: case 0x2E: case 0x2F:
            case 0x51: case 0x54: case 0x57: case 0x58: case 0x59: case 0x5A: case 0x5C: case 0x5E:
            case 0x6E: case 0x6F: case 0x7E: case 0x7F: case 0xAF: case 0xB6: case 0xB7: case 0xBE: case 0xBF: case 0xD6:
                break;
            default: return {};
        }
    } else return {};

    int relative = 0;
    if (operands) {
        const Byte modrm = *p++;
        const int mode = modrm >> 6, base = modrm & 7;
        if (mode != 3) {
            int displacement = mode == 1 ? 1 : mode == 2 ? 4 : 0;
            if (base == 4 && (*p++ & 7) == 5 && mode == 0) displacement = 4;
            if (base == 5 && mode == 0) {
                displacement = 4;
                if (k64) relative = int(p - start);
            }
            p += displacement;
        }
    }
    return {int(p - start) + immediate, relative};
}

bool fits(std::intptr_t distance) { return distance == std::int32_t(distance); }

void write_distance(Byte* at, std::intptr_t distance) {
    const auto value = std::int32_t(distance);
    std::memcpy(at, &value, sizeof value);
}

void write_jump(Byte* at, const Byte* to) {
    at[0] = 0xE9;
    write_distance(at + 1, to - (at + kJump));
}

// 一页代码和一页槽位。64 位的跳转只能到 2 GB 以内，所以要放在引擎附近
struct Block {
    Byte* code = nullptr;
    void** slots = nullptr;
    int used = 0;
};

Block allocate(const Byte* near_to) {
    constexpr std::uintptr_t kGrain = 0x10000, kReach = 0x40000000;
    const auto center = reinterpret_cast<std::uintptr_t>(near_to) & ~(kGrain - 1);
    auto reserve = [](std::uintptr_t at) {
        return static_cast<Byte*>(VirtualAlloc(reinterpret_cast<void*>(at), 2 * kPage, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE));
    };
    Byte* memory = nullptr;
    if constexpr (k64) {
        for (std::uintptr_t step = kGrain; step < kReach && !memory; step += kGrain) {
            memory = reserve(center + step);
            if (!memory && center > step) memory = reserve(center - step);
        }
    } else {
        memory = reserve(0);
    }
    if (!memory) return {};
    DWORD old;
    if (!VirtualProtect(memory, kPage, PAGE_EXECUTE_READ, &old)) return {};
    return {memory, reinterpret_cast<void**>(memory + kPage), 0};
}

// 改写期间停住其他线程，并确认没有线程正好停在要改写的几个字节里。停住以后不能申请内存，
// 被停住的线程可能正拿着堆的锁
class Paused {
public:
    Paused(const Byte* begin, int length) {
        std::vector<DWORD> ids;
        HANDLE list = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
        if (list == INVALID_HANDLE_VALUE) return;
        THREADENTRY32 entry{};
        entry.dwSize = sizeof entry;
        for (BOOL more = Thread32First(list, &entry); more; more = Thread32Next(list, &entry)) {
            if (entry.th32OwnerProcessID == GetCurrentProcessId() && entry.th32ThreadID != GetCurrentThreadId()) ids.push_back(entry.th32ThreadID);
        }
        CloseHandle(list);
        for (DWORD id : ids) {
            if (HANDLE thread = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT, FALSE, id)) threads_.push_back(thread);
        }
        for (int attempt = 0; attempt < 100 && !ready_; ++attempt) {
            ready_ = true;
            for (HANDLE thread : threads_) SuspendThread(thread);
            suspended_ = true;
            for (HANDLE thread : threads_) {
                CONTEXT context;
                context.ContextFlags = CONTEXT_CONTROL;
                if (!GetThreadContext(thread, &context)) continue;  // 线程刚刚结束
#ifdef _WIN64
                const auto at = reinterpret_cast<const Byte*>(context.Rip);
#else
                const auto at = reinterpret_cast<const Byte*>(context.Eip);
#endif
                if (at > begin && at < begin + length) ready_ = false;
            }
            if (!ready_) resume(), Sleep(1);
        }
    }
    ~Paused() {
        resume();
        for (HANDLE thread : threads_) CloseHandle(thread);
    }
    Paused(const Paused&) = delete;
    Paused& operator=(const Paused&) = delete;
    explicit operator bool() const { return ready_; }

private:
    void resume() {
        if (suspended_) for (HANDLE thread : threads_) ResumeThread(thread);
        suspended_ = false;
    }
    std::vector<HANDLE> threads_;
    bool ready_ = false, suspended_ = false;
};

std::mutex lock;
std::map<void*, void**> slots;  // 换过的引擎函数和它的槽位
Block block;

}  // namespace

int whole_instructions(const Byte* code, int needed) {
    int length = 0;
    while (length < needed) {
        const int next = decode(code + length).length;
        if (!next) return 0;
        length += next;
    }
    return length;
}

const char* add(void* target, void* replacement, void** original) {
    if (!target || !replacement || !original) return "hook 的参数不能是空的\nhook needs a target, a replacement and a place for the original";
    std::lock_guard guard(lock);
    if (auto found = slots.find(target); found != slots.end()) {
        *original = *found->second;
        InterlockedExchangePointer(found->second, replacement);
        return nullptr;
    }

    auto* function = static_cast<Byte*>(target);
    const int length = whole_instructions(function, kJump);
    if (!length || length > kLongest) return "这个引擎函数的开头不能安全地改写\nthe beginning of this engine function cannot be replaced safely";
    if (!block.code || (block.used + 1) * kEntry > int(kPage)) block = allocate(function);
    if (!block.code) return "引擎附近没有空闲的内存\nno free memory near the engine";
    Byte* entry = block.code + block.used * kEntry;
    Byte* moved = entry + 8;
    void** slot = block.slots + block.used;
    if (!fits(moved - function) || !fits(entry - function)) return "引擎附近没有空闲的内存\nno free memory near the engine";

    // 先在旁边拼好，再写进代码页
    Byte code[kEntry];
    std::memset(code, 0xCC, sizeof code);
    code[0] = 0xFF, code[1] = 0x25;  // jmp [槽位]
    write_distance(code + 2, k64 ? reinterpret_cast<Byte*>(slot) - (entry + 6) : reinterpret_cast<std::intptr_t>(slot));
    std::memcpy(code + 8, function, length);
    for (int at = 0; at < length;) {
        const Instruction one = decode(function + at);
        if (one.relative) {
            std::int32_t distance;
            std::memcpy(&distance, function + at + one.relative, sizeof distance);
            const std::intptr_t shifted = std::intptr_t(distance) + (function - moved);
            if (!fits(shifted)) return "引擎附近没有空闲的内存\nno free memory near the engine";
            write_distance(code + 8 + at + one.relative, shifted);
        }
        at += one.length;
    }
    code[8 + length] = 0xE9;
    write_distance(code + 8 + length + 1, (function + length) - (moved + length + kJump));

    DWORD old, ignored;
    // 已经换过的函数随时可能执行到这一页，所以写的时候也要能执行
    if (!VirtualProtect(block.code, kPage, PAGE_EXECUTE_READWRITE, &old)) return "改不了代码页的权限\ncould not make the code writable";
    std::memcpy(entry, code, sizeof code);
    VirtualProtect(block.code, kPage, PAGE_EXECUTE_READ, &ignored);
    FlushInstructionCache(GetCurrentProcess(), entry, kEntry);
    *slot = replacement;
    *original = moved;

    if (!VirtualProtect(function, length, PAGE_EXECUTE_READWRITE, &old)) return "改不了代码页的权限\ncould not make the code writable";
    bool written = false;
    {
        Paused others(function, length);
        if (others) {
            write_jump(function, entry);
            std::memset(function + kJump, 0xCC, length - kJump);
            written = true;
        }
    }
    VirtualProtect(function, length, old, &ignored);
    FlushInstructionCache(GetCurrentProcess(), function, length);
    if (!written) return "引擎正忙，没能换上\nthe engine was busy, nothing was replaced";
    ++block.used;
    slots[target] = slot;
    return nullptr;
}

}  // namespace hooks
