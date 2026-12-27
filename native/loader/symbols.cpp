#include "symbols.h"

#include <dbghelp.h>

#include <vector>

namespace symbols {
namespace {

// 游戏崩溃时用进程句柄作会话名写日志，这里用自己的地址，两边互不影响
char session_name;
const HANDLE session = &session_name;
DWORD64 base = 0;

// 选项是整个进程共用的，用完要还原
class Options {
public:
    explicit Options(DWORD flags) : saved_(SymGetOptions()) { SymSetOptions(flags); }
    ~Options() { SymSetOptions(saved_); }
    Options(const Options&) = delete;
    Options& operator=(const Options&) = delete;

private:
    DWORD saved_;
};

constexpr DWORD kPlain = SYMOPT_UNDNAME | SYMOPT_FAIL_CRITICAL_ERRORS | SYMOPT_NO_PROMPTS;
constexpr DWORD kDecorated = SYMOPT_PUBLICS_ONLY | SYMOPT_FAIL_CRITICAL_ERRORS | SYMOPT_NO_PROMPTS;

struct Found {
    DWORD64 address = 0;
    bool several = false;
};

BOOL CALLBACK collect(SYMBOL_INFO* info, ULONG, void* context) {
    auto* found = static_cast<Found*>(context);
    if (found->address && found->address != info->Address) found->several = true;
    found->address = info->Address;
    return TRUE;
}

bool type_index(const char* type, ULONG& index) {
    SYMBOL_INFO info{};
    info.SizeOfStruct = sizeof info;
    if (!SymGetTypeFromName(session, base, type, &info)) return false;
    index = info.TypeIndex;
    return true;
}

}  // namespace

bool open(HMODULE game, std::string& error) {
    if (base) return true;
    wchar_t path[MAX_PATH];
    DWORD length = GetModuleFileNameW(game, path, MAX_PATH);
    if (!length || length == MAX_PATH) {
        error = "拿不到游戏程序的路径\ncould not get the path of the game";
        return false;
    }
    std::wstring folder(path, length);
    folder.resize(folder.find_last_of(L'\\'));
    Options options(kPlain);
    if (!SymInitializeW(session, folder.c_str(), FALSE)) {
        std::string code = std::to_string(GetLastError());
        error = "dbghelp 初始化失败，错误 " + code + "\ndbghelp failed to start, error " + code;
        return false;
    }
    DWORD64 loaded = SymLoadModuleExW(session, nullptr, path, nullptr, reinterpret_cast<DWORD_PTR>(game), 0, nullptr, 0);
    IMAGEHLP_MODULEW64 module{};
    module.SizeOfStruct = sizeof module;
    // .pdb 和程序不是同一次编译时，dbghelp 会拒绝它，只留下导出表
    if (!loaded || !SymGetModuleInfoW64(session, loaded, &module) || module.SymType != SymPdb) {
        SymCleanup(session);
        error = "游戏目录里没有和 WSE2 程序配套的 .pdb 文件，请重新安装 WSE2\nthe .pdb file that belongs to this WSE2 is missing, please reinstall WSE2";
        return false;
    }
    base = loaded;
    return true;
}

void* address(const char* name) {
    if (!base) return nullptr;
    Options options(name[0] == '?' ? kDecorated : kPlain);
    Found found;
    if (!SymEnumSymbols(session, base, name, collect, &found) || found.several) return nullptr;
    return reinterpret_cast<void*>(static_cast<std::uintptr_t>(found.address));
}

int size(const char* type) {
    ULONG index;
    ULONG64 bytes;
    if (!base || !type_index(type, index) || !SymGetTypeInfo(session, base, index, TI_GET_LENGTH, &bytes)) return -1;
    return static_cast<int>(bytes);
}

int offset(const char* type, const char* member) {
    ULONG index;
    DWORD count = 0;
    if (!base || !type_index(type, index) || !SymGetTypeInfo(session, base, index, TI_GET_CHILDRENCOUNT, &count) || !count) return -1;
    std::vector<ULONG> buffer(count + 2);
    auto* children = reinterpret_cast<TI_FINDCHILDREN_PARAMS*>(buffer.data());
    children->Count = count;
    children->Start = 0;
    if (!SymGetTypeInfo(session, base, index, TI_FINDCHILDREN, children)) return -1;
    std::wstring wanted(member, member + std::char_traits<char>::length(member));
    for (DWORD i = 0; i < count; ++i) {
        wchar_t* name = nullptr;
        if (!SymGetTypeInfo(session, base, children->ChildId[i], TI_GET_SYMNAME, &name) || !name) continue;
        bool same = wanted == name;
        LocalFree(name);
        DWORD at;
        if (same && SymGetTypeInfo(session, base, children->ChildId[i], TI_GET_OFFSET, &at)) return static_cast<int>(at);
    }
    return -1;
}

}  // namespace symbols
