#pragma once

// 把引擎函数换成插件自己的。几个插件可以换同一个函数，后来的先执行。
namespace hooks {
// 成功返回 nullptr，这时 *original 指向排在前面的那一个：先来的插件的函数，或者引擎原来的函数。
// 失败返回写成“中文\nEnglish”的说明，引擎保持不变。
const char* add(void* target, void* replacement, void** original);

// 从 code 开始至少 needed 个字节、由完整指令组成的长度。遇到不能搬走的指令时返回 0
int whole_instructions(const unsigned char* code, int needed);
}  // namespace hooks
