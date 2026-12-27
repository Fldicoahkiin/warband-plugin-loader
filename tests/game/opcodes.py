"""把模块系统的 header_operations.py 和 WSE2 SDK 的补充表合成 WSE2 能直接读的一份。

用法：opcodes.py <header_operations.py> <header_operations_addon.py> <输出>
"""

import re
import sys

numbers, lists = {}, {"lhs_operations": [], "global_lhs_operations": [], "can_fail_operations": []}
for path in sys.argv[1:3]:
    text = open(path, encoding="latin-1").read()
    for name, value in re.findall(r"^(\w+)\s*=\s*(\d+)\b", text, re.M):
        numbers[name] = int(value)
    for name, body in re.findall(r"^(\w+operations)\s*\+?=\s*\[(.*?)\]", text, re.M | re.S):
        body = re.sub(r"#.*", "", body)
        lists.setdefault(name, []).extend(re.findall(r"\w+", body))
with open(sys.argv[3], "w", encoding="ascii") as out:
    for name, value in numbers.items():
        out.write(f"{name} = {value}\n")
    for name, body in lists.items():
        out.write(f"\n{name} = [\n")
        for item in dict.fromkeys(body):
            if item in numbers:
                out.write(f"\t{item},\n")
        out.write("]\n")
print(len(numbers), {k: len(v) for k, v in lists.items()})
