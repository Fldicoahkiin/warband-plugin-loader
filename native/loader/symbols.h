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

// 列出名称里含有 text 的函数和全局变量，不分大小写。signature 是带参数类型的完整写法
using EachSymbol = void(__cdecl*)(void* context, const char* name, const char* signature, void* address);
int find(const char* text, EachSymbol each, void* context);
// 列出一个类型的成员，包括从基类继承的。kind：f 小数，i 有符号整数，u 无符号整数，b 布尔，p 指针，s 结构体，a 数组
using EachMember = void(__cdecl*)(void* context, const char* name, const char* type, char kind, int offset, int size);
int members(const char* type, EachMember each, void* context);
}  // namespace symbols
