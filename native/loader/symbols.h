#pragma once
#include <windows.h>

#include <string>

// 游戏程序的符号。WSE2 发布时带着与程序同一次编译的 .pdb，引擎函数和成员的位置都从里面按名称查，
// 所以换了 WSE2 版本也不用改插件。
namespace symbols {
bool open(HMODULE game, std::string& error);
void* address(const char* name);
int offset(const char* type, const char* member);
int size(const char* type);
}  // namespace symbols
