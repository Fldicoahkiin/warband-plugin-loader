# 引擎能做什么、不能做什么

[写插件](writing-plugins.md) · [DLL 插件](dll-plugins.md) · **引擎能力** · [开发](development.md) · [English](../engine.md)

WSE2 里和插件、外来骨架有关的行为。每一条都在真实游戏里试过，写着用哪个用例可以重现；没有写用例的，是从程序和 `.pdb` 里读出来的。主要版本是 WSE2 1.1.5.9 的 64 位客户端，其他版本见[版本实测表](#versions)。

- [骨架和动作](#skeletons)
- [命中和伤害](#damage)
- [场景物件](#scene-props)
- [Lua 和钩子](#lua)
- [内容和存档](#saves)
- [界面](#ui)
- [版本实测表](#versions)

<a id="skeletons"></a>
## 骨架和动作

| 能不能 | 事实 | 用例 |
|---|---|---|
| 能 | 种族和坐骑可以用任意形状的骨架，最多 64 根骨头。22 到 64 根都能站、跑、死亡 | `race` |
| 能 | 有 [limits](limits.md) 插件时，骨架最多 255 根骨头。试过 130 根，40 个这样的角色同场 | `wide` |
| 不能 | 没有它时，网格用到 64 根以上的骨头，引擎载入时报 `Too many bones in mesh` 退出 | `wide` |
| 能 | 外来种族由引擎的 AI 指挥走路，和原版的人一样快；外来坐骑和原版的马一样快 | `walk` |
| 要注意 | 0 号通道上的动作优先级大于 0 时，人物停在原地。站和走跑的动作必须和原版一样是 0，见 `header_animations.py` 的 `amf_priority_mask` | `walk` |
| 要注意 | 战斗中改兵种的种族，场上已有的人照常行动。他们换装备时，引擎按新的种族重建外形，骨架对不上的会变成一团拉长的面片 | `swap` |
| 不能 | 外来种族骑着马生成。引擎在脚本能换动作以前就播放骑乘动作，报 `Incorrect skeleton type for anim 125`。英雄行囊里的马也会自动骑上 | `walk`、`troop` |
| 能 | 引擎自己的近战用外来动作也能打中人。玩家按攻击键也一样。攻击动作的优先级必须和原版挥砍一样是 10，更高时引擎停在预备姿势，永远挥不出去 | `own_attack`、`troop`、`player` |
| 要注意 | 引擎的近战按手和武器判定。用嘴、爪子、尾巴打人要由脚本判定 | `own_attack` |
| 能 | 死亡后由引擎的布娃娃接管，外来骨架也会倒在地上 | `walk` |
| 不能 | 播放骨头数不同的动作会报 `Incorrect skeleton type for anim` 并退出。生成的那一刻用 `agent_set_personal_animation` 换掉全部原版动作就没事，晚一帧就来不及 | `race` |
| 不能 | 骨头只能转动。只有根骨头能移动，其他骨头的位移和缩放会丢掉 | |
| 要注意 | 骨头按编号使用，编号写在程序里：人的 9 号是头，14、19 号是左右手拿的东西，13、18 号是手，2、5 号是小腿。当人用的骨架至少要 20 根 | `armed` |
| 要注意 | 坐骑在坡上时，引擎转动 0、8、13、18、22 号骨头。少于 23 根会写到内存外面，游戏过一会儿才崩溃，看起来像偶发 | `mount` |
| 能 | 两个通道同时播放两个动作。动作头带 `acf_enforce_lowerbody` 时，0 号通道只管 0 到 6 号骨头，其余的归 1 号通道 | `armed` |
| 能 | `agent_get_bone_position` 能读外来骨架任意一根骨头，`agent_set_bone_rotation` 能单独转动 | `engine` |
| 要注意 | 显卡一次只能算 32 根骨头。编号 32 以上的骨头带动的皮肤，要用不在 `wse2_shaders.ini` 替换表里的着色器，由 CPU 计算。OpenBRF Studio 会自动分开 | `race` |
| 能 | 表情这类形变和骨骼动作同时播放 | `shapes` |
| 能 | 骑手的高度写在骑乘动作里。换一套按背高平移过的动作，骑手就能坐在高矮不同的坐骑上 | `mount` |
| 不能 | 种族的发色材质至少要有一个，写 0 个会在生成时崩溃 | `race` |

<a id="damage"></a>
## 命中和伤害

| 能不能 | 事实 | 用例 |
|---|---|---|
| 能 | 引擎的刀剑弓箭按 `Data/skeleton_bodies.xml` 里的胶囊打外来骨架，命中的骨头编号从触发器第 4 个参数得到 | `fight` |
| 要注意 | 胶囊按骨头的先后顺序对应，不看名称 | |
| 能 | `cast_ray_agents` 返回射线打中的 agent 和骨头 | `engine` |
| 要注意 | `agent_deliver_damage_to_agent` 会经过护甲计算，物品参数不能传 -1，不需要时省略 | `fight` |

<a id="scene-props"></a>
## 场景物件

| 能不能 | 事实 | 用例 |
|---|---|---|
| 能 | 每帧移动几百个场景物件。400 个时 Lua 花 0.5 毫秒，仍是 120 帧 | `engine` |
| 不能 | 引擎不给场景物件建骨架。用 DLL 建一个挂上去之后，更新、绘制和销毁都由引擎完成 | `prop` |
| 能 | 射线能打中正在动的零件，返回物件编号 | `machine` |

<a id="lua"></a>
## Lua 和钩子

| 能不能 | 事实 | 用例 |
|---|---|---|
| 不能 | `hookScript`、`hookOperation` 每个只有一个位置，后登记的顶掉先登记的。`game.OnSave` 这类是普通字段，也会互相覆盖 | `engine` |
| 能 | `addTrigger`、`addPrsnt`、`addItemTrigger` 可以登记任意多个 | |
| 不能 | `ffi` 和 `package.loadlib` 被关掉，Lua 自己载入不了 DLL | |
| 能 | 读整个游戏目录，只能写当前模组的 `lua` 文件夹 | |
| 要注意 | 命令要在 `lua/msfiles/header_operations.py` 里有名字才能调用，启动时读取 | |
| 要注意 | `store_wse_version(0, 1)` 把 1.1.5.9 报成 1159 | |

<a id="saves"></a>
## 内容和存档

| 能不能 | 事实 | 用例 |
|---|---|---|
| 能 | 在编译表末尾新增种族、动作、物品、兵种和场景物件，旧存档照常读取 | `save`、`load` |
| 不能 | 去掉这些内容以后，添加期间存的档读不了：引擎发现存档里的物品比模组多，报 `Number of item kinds in file` 后退出。装回同样的内容就能读，添加以前存的档不受影响 | `save_added`、`load_added` |
| 要注意 | 编译后的脚本按编号引用内容，所以已有条目的顺序不能变，新条目只能加在末尾 | |
| 要注意 | 模型名里“基础名加点”开头的都算同一个模型的部件，例如 `Trouser07.Wrapping` | `merged` |
| 要注意 | 模型用到的着色器技术在目标模组的效果文件里不存在时，会发光而且不跟着骨头动 | `merged` |
| 要注意 | 战团格式的网格必须带标志 `0x20000`，缺少时引擎按骑砍 1 读取，启动就报 `Invalid vertex index` | |

<a id="ui"></a>
## 界面

| 能不能 | 事实 | 用例 |
|---|---|---|
| 能 | 战斗中和大地图上都能用 `start_presentation` 打开界面 | `menu` |
| 不能 | Esc 由引擎处理，打开的是暂停菜单，`omit_key_once` 拦不住 | `menu` |
| 要注意 | 中文字库没有留字距，要在每个字后面加一个空格 | `menu` |

<a id="versions"></a>
## 版本实测表

在复制出来的游戏里用[测试用例](../../tests/game/cases)实测，每一格是在那个版本里跑过的全部用例。

| WSE2 | 64 位 | 32 位 |
|---|---|---|
| 1.1.5.9 | 全部通过 | 全部通过 |
| 1.1.5.8 | 全部通过 | `menu`、`race`、`walk`、`armed`、`mount`、`prop` 通过，其余没有跑 |
| 1.1.5.7 | 全部通过 | `menu`、`race`、`walk`、`armed`、`mount`、`prop` 通过，其余没有跑 |
| 1.1.5.0、1.1.4.6 | 不能用。这两版的 Lua 不能运行模组文件夹以外的脚本，加载器不会启动，游戏本身不受影响 | 没有跑 |

“全部”指 `menu`、`race`、`walk`、`armed`、`troop`、`pair`、`fight`、`own_attack`、`mount`、`shapes`、`engine`、`machine`、`prop`。`player`、`swap`、`merged`、`dlls`、`save`、`load`、`save_added`、`load_added` 和 `tutorial` 只在 1.1.5.9 的 64 位上跑过。
