# 开发加载器

[README](../../README.zh-CN.md) · [写插件](writing-plugins.md) · **开发** · [引擎能力](engine.md) · [English](../development.md)

写插件不需要看这一页。

## 目录

```text
loader/              Lua 加载器，装到游戏的 plugins/loader
├── init.lua         入口：找到插件、设置、存档数据、问题报告
├── order.lua        依赖、冲突、版本和顺序，只做计算
├── hooks.lua        共用钩子、隔离出错
├── menu.lua         F10 菜单
├── store.lua        读写数据文件
└── text.lua         中英文文字
plugins/             自带插件
├── creatures/       外来骨架的生物
├── machines/        机械和机关
└── prop_rigs/       场景物件骨架，DLL 在 native/prop_rigs
native/
├── include/         给 DLL 插件用的头文件
├── loader/          winhttp.dll：转发、查符号、打开 DLL 插件
├── prop_rigs/
└── tests/
examples/            可以照抄的插件
tools/               安装、打包
tests/
├── lua/             不需要游戏的测试，引擎由 engine.lua 模仿
├── game/            在真实游戏里跑的用例
└── install_test.ps1
```

碰引擎的代码只在两处：Lua 这边是 `hooks.lua` 和各插件的 `main.lua`，C++ 这边是 `native/`。`order.lua`、`geometry.lua`、`motion.lua` 只做计算，可以在任何系统上测试。

## 测试

```sh
luajit tests/lua/globals_test.lua
luajit tests/lua/loader_test.lua
luajit tests/lua/creatures_test.lua
luajit tests/lua/geometry_test.lua
luajit tests/lua/motion_test.lua
```

Windows 上编译 DLL、跑它的测试和安装测试：

```powershell
foreach ($p in 'win-x64', 'win-x86') { cmake --preset $p; cmake --build --preset $p; ctest --preset $p }
.\tests\install_test.ps1
```

在游戏里跑用例需要登录的桌面，运行期间占用鼠标、键盘和屏幕。先复制一份游戏，用 OpenBRF Studio 往一个模组里导入测试用的模型：

```powershell
$app = 'openbrf-studio.exe'; $game = 'D:\warband-test'; $module = "$game\Modules\rig_lab"
foreach ($line in Get-Content tests\game\models.txt) {
    $words = $line -split ' '
    $plan = & $app --module $module --game $game --json import @words | ConvertFrom-Json
    & $app --module $module --game $game --json import @words --apply $plan.token
}
python tests\game\opcodes.py <模块系统>\header_operations.py <WSE2 SDK>\header_operations_addon.py ops.py
.\tests\game\lab.ps1 -GameDir $game -Module rig_lab -Case tests\game\cases\race.lua -Opcodes ops.py -Native .\dll -Out .\out
```

退出码 0 是全部通过，1 是有失败，2 是没有跑完。`out` 里有日志和截图。用例写法见 [lab.lua](../../tests/game/lab.lua) 开头。修 bug 时先写一个会失败的用例。

用例 `wide` 需要一副超过 64 根骨头的骨架。`tests/game/join_models.py` 把四个公开模型拼成一个 130 根骨头的，用 `--name four --race` 导入。OpenBRF Studio 的上限是 64 根，所以要把 `src/import/mod.rs` 里的 `BONES` 改成 255 自己编译。

## 适配新的 WSE2 版本

1. 两种架构各跑一遍全部用例，把结果写进[版本实测表](engine.md#versions)。
2. DLL 插件报告缺少某个名称时，用 `.pdb` 看它是改名了还是被编译器合并进了别处，在 `Engine::load` 里换一个能达到同样效果的函数。
3. 32 位程序里要调用的函数，反汇编确认参数仍按标准方式传递。
4. 系统的 `winhttp.dll` 增加了函数时，用 `native/tools/gen_forwards.py` 重新生成转发表。

## 约定

- 提交说明用英文，`feat:`、`fix:`、`docs:`、`test:` 开头。
- 注释和文档写现在是什么样，不写改动经过。
- 给玩家看的文字都写中英两种，用 `say("中文", "English")` 放在一起。
- 已经公开的 Lua 函数和 `PluginHost` 的成员只增加，不改含义。
- 说明文件（`lua/creatures/*.lua`）带 `format`，改格式时提高它，旧格式继续能读。
- 不放原版游戏、其他模组和 WSE2 的文件。参考 GPL 代码时只看做法，不复制。
- 改功能的同一个 PR 里改文档。

## 发布

1. 在 `CMakeLists.txt` 和 `loader/init.lua` 里提高版本，两处要相同。
2. CI 通过后运行 `tools\package.ps1`，得到 `dist\warband-plugin-loader-<版本>.zip`。
3. 用这个压缩包在一份干净的游戏里装一遍，跑 `menu`、`race`、`prop`。
4. 打标签 `v<版本>`，新建 GitHub Release，附上压缩包。

有发布权限的人至少保持两个。
