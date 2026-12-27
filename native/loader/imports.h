#pragma once
#include <windows.h>

// 程序导入表里的一项
struct Import {
    HMODULE library = nullptr;  // 提供它的 DLL
    void** slot = nullptr;      // 存放函数地址的位置
};
Import find_import(HMODULE program, const char* function);
bool replace_import(const Import& import, void* function);
