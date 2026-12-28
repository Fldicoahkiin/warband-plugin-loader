# 从一个模型到战场

[README](../../README.zh-CN.md) · [安装](install.md) · **教程** · [写插件](writing-plugins.md) · [English](../tutorial.md)

把一个公开的狐狸模型做成能走能跑、能骑、会咬人的生物。全程不用原版骨架，也不用手改文本文件。照着做一遍大约需要这些东西：

| | |
|---|---|
| 游戏 | 装好 WSE2 的战团 |
| 插件加载器 | 按[安装说明](install.md)装到一个模组里 |
| [OpenBRF Studio](https://github.com/zhangzhao-gg/openbrf_studio) | 导入模型的工具。发布版还没有「导入带骨骼的模型」，要[自己编译](#build-editor) |
| 模型 | [Fox.glb](https://github.com/KhronosGroup/glTF-Sample-Assets/raw/main/Models/Fox/glTF-Binary/Fox.glb)，160 KB，可以自由使用和分发，需要署名 |

- [准备 OpenBRF Studio](#build-editor)
- [1. 复制一份模组](#step-1)
- [2. 导入模型](#step-2)
- [3. 检查导入结果](#step-3)
- [4. 进游戏看](#step-4)
- [5. 切出攻击动作](#step-5)
- [6. 让它咬人](#step-6)
- [7. 调受击范围](#step-7)
- [换成自己的模型](#own-model)
- [常见问题](#faq)

<a id="build-editor"></a>
## 准备 OpenBRF Studio

「⋯」→「编辑与迁移」里有「导入带骨骼的模型…」的版本就能用，直接看第 1 步。没有的话，导入功能在 [PR 10](https://github.com/zhangzhao-gg/openbrf_studio/pull/10) 里，用 [Rust](https://rustup.rs) 编译这个分支：

```powershell
git clone -b rig-import https://github.com/zhangzhao-gg/openbrf_studio
cd openbrf_studio
cargo build --release --locked
```

程序是 `target\release\openbrf-studio.exe`，双击打开窗口，加参数就是命令行。

<a id="step-1"></a>
## 1. 复制一份模组

不要在正在玩的模组上试。在 `Modules` 里把 `Native` 复制成 `FoxTest`，或用 OpenBRF Studio 的「复制这个 MOD…」。然后把加载器装到这个模组：

```powershell
.\install.cmd 'D:\Games\MountBlade Warband' FoxTest
```

<a id="step-2"></a>
## 2. 导入模型

1. 用 OpenBRF Studio 打开 `Modules\FoxTest`。
2. 把 `Fox.glb` 拖进窗口。
3. 名称填 `fox`，高度填 `1.2`（米）。
4. 勾选「登记成种族」。想骑它的话，「坐骑」选 `itm_saddle_horse`，速度、血量等属性会从这匹马复制。
5. 点「预览变更」，再点「确认并保存」。

![导入对话框](../images/import.png)

命令行做同样的事，第一条只看结果，第二条带上返回的 `token` 才写入：

```sh
openbrf-studio --module "$MOD" --game "$GAME" --json import Fox.glb --name fox --height 1.2 --race --mount itm_saddle_horse
openbrf-studio --module "$MOD" --game "$GAME" --json import Fox.glb --name fox --height 1.2 --race --mount itm_saddle_horse --apply "<token>"
```

写入前每个文件都有备份，选一次「撤销资源操作…」全部还原。

<a id="step-3"></a>
## 3. 检查导入结果

对话框下半部分写着每段动画的情况，改了设置立刻重新检查。主要看两项：

- **皮肤误差**：战团的骨头只能转动，不能伸缩和平移。原动画里用到伸缩的部分会有误差，这里写着最多差几厘米。狐狸是 0。
- **朝向**：模型要面朝前方。提示还要转多少度时，把那个数填进「转动角度」。

保存后停在新模型上。点「动作」播放，按 B 显示骨架。

<a id="step-4"></a>
## 4. 进游戏看

现在还没有哪个兵种是狐狸。最快的办法是用现成的示例插件：把 [examples/fox_friend](../../examples/fox_friend) 整个文件夹复制到游戏的 `plugins` 里。

启动 WSE2，选 `FoxTest`，随便进一场战斗，按 K，一只狐狸会出现在身边，跟着你跑。

![战场上的狐狸](../images/fox.jpg)

按 L 叫来一只可以骑的，走过去按 F 骑上。在战役里它是一件普通的坐骑物品，内部编号 `itm_fox`。

<a id="step-5"></a>
## 5. 切出攻击动作

先退出游戏，动作表只在启动时读取。

`Fox.glb` 里有三段动画：Survey（张望）、Walk、Run。没有专门的攻击，从张望里截一段低头的动作来用。

1. 在 OpenBRF Studio 里选中 `fox`，点「动作」，选 `fox_survey`，再点「编辑动作」。
2. 拖动时间轴两端的圆点，留下第 10 到 30 帧，时长填 `0.6` 秒。
3. 停在第 20 帧，添加事件，名称填 `bite`。
4. 「存成新动作」填 `fox_bite`，再点「预览变更」和「确认并保存」。

名称里的 `bite` 说明它是攻击：只播一遍，播完回到站或走。

![时间轴](../images/timeline.png)

也可以写成设置文件，以后重新导入时一起带上，存成 `fox.json`：

```json
{
  "options": {"height": 1.2},
  "race": true,
  "mount": "itm_saddle_horse",
  "actions": [
    {"name": "fox_survey", "clip": "Survey"},
    {"name": "fox_walk", "clip": "Walk"},
    {"name": "fox_run", "clip": "Run"},
    {"name": "fox_bite", "clip": "Survey", "start": 10, "end": 30, "seconds": 0.6,
     "events": [{"name": "bite", "frame": 20}]}
  ]
}
```

```sh
openbrf-studio --module "$MOD" --game "$GAME" --json import Fox.glb --name fox --settings fox.json --replace
```

`--replace` 在原位更新，种族、物品和已有动作的编号都不变，旧存档照常能用。

<a id="step-6"></a>
## 6. 让它咬人

在 `plugins\fox_friend\main.lua` 里找到 `creatures.strike`，把动作换成刚切出来的：

```lua
creatures.strike(fox, {
	action = "fox_bite", bones = { "b_Head_05" }, radius = 0.4,
	damage = plugin.settings.damage, from = 0.2, to = 0.8,
})
```

`bones` 是用来打人的骨头，`from` 到 `to` 是动作进行到哪一段才算数。再加一个声音：

```lua
creatures.on("fox", "bite", function(agent)
	game.agent_play_sound(agent, 1)
end)
```

启动游戏，进战斗按 K，走到敌人旁边看它咬。以后只改这个文件时不用重启：按 F10，选「狐狸同伴」，点「重新加载」。

<a id="step-7"></a>
## 7. 调受击范围

每根骨头的受击范围是一个胶囊，导入时按皮肤自动生成。选中 `fox` 按 B，点一根骨头就能看到它的胶囊，拖动圆点调整，或直接填数。尾巴这类不想被打中的部位可以去掉。

![受击范围](../images/capsules.png)

引擎自己的刀剑弓箭按这个范围判定，`creatures.strike` 打到别的生物时也用它。

<a id="own-model"></a>
## 换成自己的模型

- **格式**：GLB 最省事，贴图和动画都在一个文件里。FBX、glTF、SMD 也可以。Blender 导出 glTF 时选「glTF 二进制 (.glb)」，勾上动画。
- **面数**：战场上会同时出现很多个，几千到一万个三角面比较合适。
- **骨头**：最多 64 根。超过时打开「合并多余骨骼」，会从手指这类影响最小的末端开始合并。
- **控制骨骼**：用 IK 做的动画可以直接导入，控制骨会自动去掉，只留下带动皮肤的骨头。
- **走路动画**：原地走的最好。会往前移动的，打开「去掉前进」，由游戏来移动。
- **人形**：头和双手按骨头名称自动认出，用来戴头盔、拿武器。名称太特别时在导入页里指定。
- **坦克、投石机、机关**：选「拆成零件」，每个零件有自己的碰撞，用 [machines](machines.md) 控制。
- **许可证**：发布前确认模型和动画允许再分发。Mixamo 的不能单独分发。

<a id="faq"></a>
## 常见问题

**一进战斗游戏就退出，提示 `Incorrect skeleton type for anim`。** 多半是 creatures 插件没有运行，按 F10 看它是不是红色的，点开看原因。

**狐狸躺着、背对着，或者太大。** 用同一个名称重新导入，改「转动角度」和「高度」。

**模型是全白或发光的。** 贴图没有找到。GLB 自带贴图；FBX 要把贴图放在同一个文件夹里。

**脚在地上滑。** 走或跑的动作写了固定时长才会这样。重新导入时去掉这两个动作的 `seconds`，步子就会跟着移动速度。

**动作一卡一卡的。** 循环动作的首尾姿势不同。在时间轴上把区间缩到首尾相同的一段。
