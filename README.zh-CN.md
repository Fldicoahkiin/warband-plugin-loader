# 战团插件加载器

[English](README.md) · **中文** · [安装](docs/zh-CN/install.md) · [从模型到战场的教程](docs/zh-CN/tutorial.md) · [写插件](docs/zh-CN/writing-plugins.md)

《骑马与砍杀：战团》[WSE2](https://www.wse2.com) 的插件系统。插件放进游戏的 `plugins` 文件夹，装一次，所有模组都能用，几个插件改同一处也能同时生效。

![战团竞技场里的机器人、狐狸和骑着狐狸的人](docs/images/creatures.jpg)

上面这些模型用的都是自己的骨架，不是套在人骨架上的：狐狸的模型有 22 根骨头，机器人有 49 根。它们由 [OpenBRF Studio](https://github.com/zhangzhao-gg/openbrf_studio) 从 GLB、FBX 直接导入，由这里的插件驱动。

导入功能目前在 OpenBRF Studio 的 [PR 10](https://github.com/zhangzhao-gg/openbrf_studio/pull/10) 里，它的发布版还没有。要现在用，[自己编译这个分支](docs/zh-CN/tutorial.md#build-editor)。不导入模型的插件不需要它。

## 有什么

- **一次启用多个插件。** 顺序和依赖自动排好，冲突、缺依赖、版本不够都会说明原因。一个插件出错不影响其他插件。
- **游戏里的菜单。** 按 F10 开关插件、改设置、重新加载、导出问题报告。
- **数据跟着存档走，存档本身不改。** 去掉插件，旧存档照常能玩。
- **中英文。** 按游戏语言自动选。

自带六个插件：

| 插件 | 做什么 |
|---|---|
| [creatures](docs/zh-CN/creatures.md) | 外来骨架的怪物、动物和坐骑：自动换上自己的动作，攻击、事件、双人动作、表情 |
| [machines](docs/zh-CN/machines.md) | 坦克、投石机、机关：每个零件有自己的碰撞，按导入的动画运动 |
| [prop_rigs](docs/zh-CN/prop-rigs.md) | 给普通场景物件装上带动画的骨架，不占人物名额 |
| [bridge](docs/zh-CN/ai.md) | 让 AI 程序通过 MCP 看见并操作游戏，用来自动测试模组。你允许以后才打开 |
| [engine](docs/zh-CN/ai.md#engine) | 按名称调用任何引擎函数、读写任何引擎结构体。给开发者用，默认关闭 |
| [limits](docs/zh-CN/limits.md) | 放开引擎的上限：骨架最多 255 根骨头，原来是 64 根 |

## 安装

1. 从[发布页](https://github.com/Fldicoahkiin/warband-plugin-loader/releases)下载压缩包并解压。
2. 退出游戏，把战团的游戏文件夹拖到 `install.cmd` 上，输入要用的模组名。
3. 进游戏，在大地图或战斗里按 F10。

需要 WSE2 1.1.5.7 以上，64 位和 32 位都可以。卸载和排错见[安装说明](docs/zh-CN/install.md)。

## 做点什么

| 想做 | 从这里开始 | 需要会 |
|---|---|---|
| 把一个 GLB、FBX 模型变成能打的怪物或坐骑 | [教程](docs/zh-CN/tutorial.md) | 不用写代码 |
| 写插件 | 复制 [examples/kill_counter](examples/kill_counter)，看[写插件](docs/zh-CN/writing-plugins.md) | Lua |
| 做一个会跟随、会咬人的同伴 | [examples/fox_friend](examples/fox_friend) | Lua |
| 让 AI 玩或测试你的模组 | [AI](docs/zh-CN/ai.md) | 一个 MCP 客户端 |
| Lua 做不到的事 | [DLL 插件](docs/zh-CN/dll-plugins.md) | C++ |
| 改加载器 | [开发](docs/zh-CN/development.md) | Lua、C++ |
| 帮忙但不知道做什么 | [新手小任务](CONTRIBUTING.zh-CN.md#starter-tasks) | |

[引擎能做什么、不能做什么](docs/zh-CN/engine.md)列出了实测过的引擎行为，做模组时也用得上。

## 限制

- 只在单机下实测过，联机没有测。
- 外来骨架的生物要靠 creatures 插件才能活动，去掉它之前先在 OpenBRF Studio 里撤销导入。
- 撤销导入或合并以后，带着那些内容存的档读不了，装回同样的内容才能读。添加以前的存档不受影响。
- 场景物件的骨架没有碰撞，要挡人请用 machines。

## 许可证

[MIT](LICENSE)。截图里的模型：[Fox](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox)（模型 PixelMannen，CC0；骨骼和动画 tomkranis，转换 @AsoboStudio 和 @scurest，CC BY 4.0），[RobotExpressive](https://github.com/mrdoob/three.js/tree/dev/examples/models/gltf/RobotExpressive)（Tomás Laulhé，Don McCurdy 修改，CC0）。`tools/header_operations.py` 只列出引擎命令的名称和编号，对照自 TaleWorlds 的模块系统和 WSE2 的 SDK，Lua 按名称调用命令时要用到。《骑马与砍杀：战团》是 TaleWorlds Entertainment 的游戏，WSE2 由 K700 开发，本项目与它们没有从属关系。
