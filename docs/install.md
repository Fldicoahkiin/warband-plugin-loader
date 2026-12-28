# 安装、卸载和排错

[README](../README.md) · **安装** · [教程](tutorial.md) · [写插件](writing-plugins.md) · [English](en/install.md)

需要 Windows 和 [WSE2](https://www.wse2.com)。每个 WSE2 版本实测到什么程度见[版本实测表](engine.md#版本实测表)。

## 安装

1. 从[发布页](https://github.com/Fldicoahkiin/warband-plugin-loader/releases)下载压缩包并解压。
2. 退出游戏，把战团的游戏文件夹（`mb_warband_wse2_x64.exe` 所在的那个）拖到 `install.cmd` 上。
3. 输入要用插件的模组文件夹名，直接回车是 `Native`。
4. 进游戏，在大地图或战斗里按 F10，看到插件菜单就装好了。

别的插件解压后整个文件夹放进游戏的 `plugins` 里，重启游戏。每个想用插件的模组都要运行一次第 2、3 步，插件本身只需要放一份。

也可以在 PowerShell 里装，一次几个模组，或指定 32 位：

```powershell
.\tools\install.ps1 -GameDir 'D:\Games\MountBlade Warband' -Module Native,Pendor
.\tools\install.ps1 -GameDir 'D:\Games\MountBlade Warband' -Module Native -Dll x86
```

安装脚本改了这些地方，重复运行只会更新，不会重复写：

| 位置 | 内容 |
|---|---|
| `plugins\` | 加载器和自带的三个插件 |
| `winhttp.dll` | DLL 插件用的入口。游戏目录里已经有别的工具的同名文件时不覆盖 |
| `Modules\<模组>\lua\main.lua` | 最前面加一行。模组原有的内容不动 |
| `Modules\<模组>\lua\msfiles\header_operations.py` | 没有时新建，有时只在末尾补上缺少的命令 |

## 卸载

```powershell
.\tools\install.ps1 -GameDir 'D:\Games\MountBlade Warband' -Module Native -Uninstall
```

去掉上面写入的全部内容。还有别的模组在用时，加载器留着。自己装的其他插件和存档里的插件数据不会删。

存档本身从来没有改动，卸载前后都能正常读取。用 oh-my-openbrf 导入过的兵种、物品属于模组的内容，卸载加载器不会去掉它们；外来骨架的生物离开这里的插件会让游戏报错退出，请先在 oh-my-openbrf 里撤销导入。撤销以后，带着导入内容存的档读不了，装回同样的内容才能读。

## 出了问题

先看菜单里插件的状态，红色的那一行写着没有加载的原因。再看模组的 `lua\plugins.log`。

| 现象 | 原因和办法 |
|---|---|
| 按 F10 没有反应 | 确认启动的是 WSE2 而不是原版，模组名没有输错。`lua\plugins.log` 不存在说明加载器没有运行 |
| 提示要放 `winhttp.dll` | 没有装 DLL 部分，或装的是另一种架构。用 `-Dll x64` 或 `-Dll x86` 重新安装 |
| 提示没有配套的 `.pdb` | WSE2 自带的 `mb_warband_wse2_x64.pdb` 被删掉或和程序不是同一版，重装 WSE2 |
| `undefined operation` | 模组的命令表里没有这个命令，重新运行一次安装脚本 |
| 游戏报 `Incorrect skeleton type for anim` 后退出 | 外来生物没有换上自己的动作。确认 creatures 插件是开着的 |
| 杀毒软件报 `winhttp.dll` | 它和系统文件同名，容易被误报。源码在 [native/loader](../native/loader)，可以自己编译 |
| 两个插件功能打架 | `plugins.log` 里“拦下了”的那一行写着是谁。在 `plugins\plugins.txt` 里调整顺序 |

要反馈时，在 F10 菜单里点「导出问题报告」，把模组 `lua` 文件夹里的 `plugins_report.txt` 附到 [issue](https://github.com/Fldicoahkiin/warband-plugin-loader/issues/new/choose)。里面有版本、插件列表、设置和日志，不含存档和个人信息。
