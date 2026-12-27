"""检查 Markdown 里的相对链接、锚点和图片，以及文档里的 Lua、JSON 代码能不能读通。

用法：python3 tools/check_docs.py。只依赖标准库；装了 luajit 时才检查 Lua 代码。
"""
import json
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def anchors(text):
    found = set(re.findall(r'<a id="([^"]+)"', text))
    for title in re.findall(r"^#+ (.+)$", text, re.M):
        plain = re.sub(r"[^\w\- ]", "", title.lower()).replace(" ", "-")
        found.add(plain)
    return found


def main():
    pages = [p for p in ROOT.rglob("*.md") if not {"build", "dist", ".git"} & set(p.relative_to(ROOT).parts)]
    texts = {p: p.read_text(encoding="utf-8") for p in pages}
    problems = []
    luajit = shutil.which("luajit")
    for page, text in texts.items():
        name = page.relative_to(ROOT)
        prose = re.sub(r"^```.*?^```", "", text, flags=re.M | re.S)
        for link in re.findall(r"\]\(([^)\s]+)\)", prose) + re.findall(r'src="([^"]+)"', prose):
            if re.match(r"[a-z]+:", link):
                continue
            path, _, anchor = link.partition("#")
            target = (page.parent / path).resolve() if path else page
            if not target.exists():
                problems.append(f"{name}: 没有 {link}")
            elif anchor and target in texts and anchor not in anchors(texts[target]):
                problems.append(f"{name}: 没有锚点 {link}")
        for language, code in re.findall(r"^```(\w+)\n(.*?)^```", text, flags=re.M | re.S):
            if language == "json":
                try:
                    json.loads(code)
                except ValueError as error:
                    problems.append(f"{name}: JSON 例子有错：{error}")
            if language == "lua" and luajit:
                # 例子可以是一段语句，也可以是表里的几行
                tries = [code, "return {" + code + "}"]
                if all(subprocess.run([luajit, "-bl", "-"], input=t.encode(), capture_output=True, timeout=10).returncode for t in tries):
                    problems.append(f"{name}: Lua 例子有错：{code.strip().splitlines()[0]}")
    print("\n".join(problems) or f"{len(pages)} 份文档的链接和例子没有问题")
    sys.exit(bool(problems))


if __name__ == "__main__":
    main()
