#include "imports.h"

#include <cstring>

Import find_import(HMODULE program, const char* function) {
    auto* base = reinterpret_cast<BYTE*>(program);
    auto* nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew);
    const auto& directory = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    if (!directory.VirtualAddress) return {};
    for (auto* library = reinterpret_cast<IMAGE_IMPORT_DESCRIPTOR*>(base + directory.VirtualAddress); library->Name; ++library) {
        if (!library->OriginalFirstThunk) continue;
        auto* name = reinterpret_cast<IMAGE_THUNK_DATA*>(base + library->OriginalFirstThunk);
        auto* slot = reinterpret_cast<IMAGE_THUNK_DATA*>(base + library->FirstThunk);
        for (; name->u1.AddressOfData; ++name, ++slot) {
            if (IMAGE_SNAP_BY_ORDINAL(name->u1.Ordinal)) continue;
            auto* entry = reinterpret_cast<IMAGE_IMPORT_BY_NAME*>(base + name->u1.AddressOfData);
            if (std::strcmp(entry->Name, function) == 0) {
                return {GetModuleHandleA(reinterpret_cast<char*>(base + library->Name)), reinterpret_cast<void**>(&slot->u1.Function)};
            }
        }
    }
    return {};
}

bool replace_import(const Import& import, void* function) {
    DWORD old;
    if (!VirtualProtect(import.slot, sizeof(void*), PAGE_READWRITE, &old)) return false;
    *import.slot = function;
    return VirtualProtect(import.slot, sizeof(void*), old, &old) != 0;
}
