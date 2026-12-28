#include "symbols.h"

#include <dbghelp.h>

#include <algorithm>
#include <cctype>
#include <string>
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

struct Search {
    std::string text;
    EachSymbol each;
    void* context;
    int count = 0;
};

std::string lower(std::string text) {
    std::transform(text.begin(), text.end(), text.begin(), [](unsigned char c) { return char(std::tolower(c)); });
    return text;
}

BOOL CALLBACK visit(SYMBOL_INFO* info, ULONG, void* context) {
    auto* search = static_cast<Search*>(context);
    char name[1024], signature[2048];
    if (!UnDecorateSymbolName(info->Name, name, sizeof name, UNDNAME_NAME_ONLY)) return TRUE;
    if (lower(name).find(search->text) == std::string::npos) return TRUE;
    if (!UnDecorateSymbolName(info->Name, signature, sizeof signature, UNDNAME_COMPLETE | UNDNAME_NO_ACCESS_SPECIFIERS)) signature[0] = 0;
    search->each(search->context, name, signature, reinterpret_cast<void*>(static_cast<std::uintptr_t>(info->Address)));
    ++search->count;
    return TRUE;
}

template <class T>
bool info_of(ULONG index, IMAGEHLP_SYMBOL_TYPE_INFO what, T& value) {
    return SymGetTypeInfo(session, base, index, what, &value) != 0;
}

std::string wide_name(ULONG index) {
    wchar_t* text = nullptr;
    if (!info_of(index, TI_GET_SYMNAME, text) || !text) return {};
    std::string out;
    for (const wchar_t* c = text; *c; ++c) out += *c < 128 ? char(*c) : '?';
    LocalFree(text);
    return out;
}

// cvconst.h 里的编号，Windows SDK 不带这个文件
enum : DWORD { kTagData = 7, kTagType = 11, kTagEnum = 12, kTagPointer = 14, kTagArray = 15, kTagBasic = 16, kTagBase = 18 };

void describe(ULONG index, std::string& name, char& kind) {
    DWORD tag = 0, basic = 0;
    ULONG64 length = 0;
    ULONG inner = 0;
    info_of(index, TI_GET_SYMTAG, tag);
    info_of(index, TI_GET_LENGTH, length);
    const std::string bits = std::to_string(length * 8);
    if (tag == kTagPointer && info_of(index, TI_GET_TYPEID, inner)) {
        char ignored;
        describe(inner, name, ignored);
        name += '*';
        kind = 'p';
    } else if (tag == kTagArray && info_of(index, TI_GET_TYPEID, inner)) {
        ULONG64 each = 0;
        char ignored;
        describe(inner, name, ignored);
        info_of(inner, TI_GET_LENGTH, each);
        name += "[" + std::to_string(each ? length / each : 0) + "]";
        kind = 'a';
    } else if (tag == kTagBasic && info_of(index, TI_GET_BASETYPE, basic)) {
        constexpr DWORD kFloat = 8, kBool = 10, kUnsigned = 7, kUnsignedLong = 14;
        kind = basic == kFloat ? 'f' : basic == kBool ? 'b' : basic == kUnsigned || basic == kUnsignedLong ? 'u' : 'i';
        name = kind == 'f' ? "float" + bits : kind == 'b' ? "bool" : (kind == 'u' ? "uint" : "int") + bits;
    } else if (tag == kTagEnum) {
        name = wide_name(index);
        kind = 'i';
    } else {
        name = tag == kTagType ? wide_name(index) : "?";
        kind = 's';
    }
}

int walk(ULONG index, int start, EachMember each, void* context) {
    DWORD count = 0;
    if (!info_of(index, TI_GET_CHILDRENCOUNT, count) || !count) return 0;
    std::vector<ULONG> buffer(count + 2);
    auto* children = reinterpret_cast<TI_FINDCHILDREN_PARAMS*>(buffer.data());
    children->Count = count;
    children->Start = 0;
    if (!SymGetTypeInfo(session, base, index, TI_FINDCHILDREN, children)) return 0;
    int found = 0;
    for (DWORD i = 0; i < count; ++i) {
        const ULONG child = children->ChildId[i];
        DWORD tag = 0, at = 0;
        ULONG type = 0;
        if (!info_of(child, TI_GET_SYMTAG, tag) || (tag != kTagData && tag != kTagBase)) continue;
        // 静态成员没有位置
        if (!info_of(child, TI_GET_OFFSET, at) || !info_of(child, TI_GET_TYPEID, type)) continue;
        if (tag == kTagBase) {
            found += walk(type, start + int(at), each, context);
            continue;
        }
        std::string name;
        char kind = 's';
        ULONG64 length = 0;
        describe(type, name, kind);
        info_of(type, TI_GET_LENGTH, length);
        each(context, wide_name(child).c_str(), name.c_str(), kind, start + int(at), int(length));
        ++found;
    }
    return found;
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

int find(const char* text, EachSymbol each, void* context) {
    if (!base) return 0;
    Options options(kDecorated);
    Search search{lower(text), each, context};
    SymEnumSymbols(session, base, "*", visit, &search);
    return search.count;
}

int members(const char* type, EachMember each, void* context) {
    ULONG index;
    return base && type_index(type, index) ? walk(index, 0, each, context) : 0;
}

}  // namespace symbols
