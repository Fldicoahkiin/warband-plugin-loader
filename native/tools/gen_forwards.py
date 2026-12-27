"""由系统的 winhttp.dll 生成转发表：loader/forwards.{def,inc,h}。

用法：python tools/gen_forwards.py loader <winhttp.dll>...
给出多个文件（64 位、32 位、不同的 Windows 版本）时取导出名称的并集。游戏里的其他库也会用到
这个 DLL，所以要转发全部名称。某个系统缺少的名称只在被调用时才有影响。只依赖标准库。
"""
import pathlib
import struct
import sys

EXPORT_DIRECTORY = {0x014C: 96, 0x8664: 112}  # 机器类型 -> 导出目录项在可选头里的偏移


def exports(path):
    data = pathlib.Path(path).read_bytes()
    pe = struct.unpack_from("<I", data, 0x3C)[0]
    machine, count = struct.unpack_from("<HH", data, pe + 4)
    if machine not in EXPORT_DIRECTORY:
        sys.exit(f"{path}: unsupported machine 0x{machine:04X}")
    optional = pe + 24
    table = optional + struct.unpack_from("<H", data, pe + 20)[0]
    sections = [struct.unpack_from("<4I", data, table + 40 * i + 8) for i in range(count)]

    def offset(rva):
        for virtual_size, address, raw_size, raw in sections:
            if address <= rva < address + max(virtual_size, raw_size):
                return rva - address + raw
        sys.exit(f"{path}: RVA 0x{rva:X} is outside every section")

    directory = offset(struct.unpack_from("<I", data, optional + EXPORT_DIRECTORY[machine])[0])
    names, _, table = struct.unpack_from("<3I", data, directory + 24)
    for i in range(names):
        start = offset(struct.unpack_from("<I", data, offset(table) + 4 * i)[0])
        yield data[start : data.index(b"\0", start)].decode("ascii")


def main():
    folder, sources = pathlib.Path(sys.argv[1]), sys.argv[2:]
    names = sorted({name for path in sources for name in exports(path)})

    def write(name, comment, lines):
        text = "\n".join([f"{comment} 由 tools/gen_forwards.py 生成", *lines]) + "\n"
        (folder / name).write_text(text, encoding="utf-8", newline="\n")

    write("forwards.inc", ";", [f"FORWARD_COUNT = {len(names)}"])
    write("forwards.def", ";", ["EXPORTS", *(f"    {name}=forward_{i}{' PRIVATE' if name.startswith('Dll') else ''}" for i, name in enumerate(names))])
    write("forwards.h", "//", ["#pragma once", f"constexpr int kForwardCount = {len(names)};",
                               "constexpr const char* kForwardNames[kForwardCount] = {", *(f'    "{name}",' for name in names), "};"])


if __name__ == "__main__":
    main()
