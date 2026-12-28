# 参与

[English](CONTRIBUTING.md) · **中文**

不会写代码也能帮上忙。issue 和 PR 用中文或英文写都可以。

## 能做什么

| 你会 | 可以做 | 怎么交 |
|---|---|---|
| 建模、做动画 | 能自由分发的怪物、动物、机械模型 | 开 issue 附上文件和许可证，或做成示例插件提 PR |
| 玩模组 | 在你的 WSE2 版本和模组上试，告诉我们结果 | [实测结果表](https://github.com/Fldicoahkiin/warband-plugin-loader/issues/new?template=tested.yml) |
| 英文或其他语言 | 改进译文，增加语言 | PR |
| Lua | 写插件，改进自带插件 | PR，或自己开仓库，在 issue 里告诉我们 |
| C++ | DLL 插件，适配新的 WSE2 | PR |

反馈问题请用[问题表](https://github.com/Fldicoahkiin/warband-plugin-loader/issues/new?template=bug.yml)，并附上 F10 菜单里导出的报告。

<a id="starter-tasks"></a>
## 新手小任务

这些任务互相独立，不需要先看懂整个项目。动手前在 issue 里说一声，免得两个人做同一件事。

- 在 WSE2 1.1.5.7 以前的版本上跑 `menu` 和 `race` 用例，填进[版本实测表](docs/zh-CN/engine.md#versions)。
- 在一个大模组里装上加载器玩一小时，记下菜单和日志里不对的地方。
- 给 `creatures` 的动作名猜测增加词汇（`plugins/creatures/main.lua` 里的 `HINTS`），例如其他建模软件常用的动作名。
- 菜单里插件很多时加一个搜索框。
- 用 `prop_rigs` 做一面会飘的旗子或一扇门，放进 `examples/`。
- 给 `creatures` 加一个选项：攻击命中时播放声音。
- 把文档译成你的语言。

## 提 PR

1. 从 `main` 开分支。一次只改一件事。
2. 跑[离线测试](docs/zh-CN/development.md#测试)。改了和引擎有关的部分，在真实游戏里试过，写明 WSE2 版本、架构和模组。
3. 修 bug 时加一个原来会失败的测试。
4. 改了功能就在同一个 PR 里改文档。
5. 提交说明用英文，以 `feat:`、`fix:`、`docs:`、`test:` 开头。

代码约定见[开发](docs/zh-CN/development.md#约定)。

## 不能放进来的东西

- 原版战团、WSE2、其他模组的文件，包括从里面提取的模型、贴图、声音和反编译的代码。
- 没有写明许可证，或许可证不允许再分发的素材。Mixamo 的模型和动作不能单独分发。
- 从 GPL 项目复制的代码。看它的做法、自己重写可以。

提交即表示同意以 [MIT](LICENSE) 发布代码；素材按你写明的许可证发布。
