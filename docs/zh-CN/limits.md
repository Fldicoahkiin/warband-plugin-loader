# limits：放开引擎上限

[写插件](writing-plugins.md) · [DLL 插件](dll-plugins.md) · **limits** · [引擎能力](engine.md) · [English](../limits.md)

WSE2 的骨架最多 64 根骨头，超过就报 `Too many bones in mesh` 退出。有了这个插件，骨架最多可以有 255 根，这是顶点格式能表示的上限。它随加载器一起提供，默认打开。

它是 DLL 插件，需要加载器的 `winhttp.dll`，在游戏载入资源以前就打开。要关掉它，在 `plugins/plugins.txt` 里写 `- limits` 再重启游戏，F10 菜单里的开关对它来说太晚了。有没有打开看 `plugins/early.log`。

## 会怎样

- 编号 32 以后的骨头带动的皮肤由处理器计算。同屏数量多时会掉帧，这类生物的面数要低一些。
- 这样的生物死亡时，布娃娃只带动前 64 根骨头，其余的留在父骨头上原来的位置。手指、脸和布料适合排在后面。
- 没有这个插件时，含有这种骨架的模组打不开。发布模组时要告诉玩家需要它。

## 给别的插件用

```lua
local limits = plugin.use("limits")
plugin.log("骨架最多 %d 根骨头", limits.bones)
```

在清单的 `requires` 里写上 `limits`。`limits.guarded()` 是引擎差点写出 64 格以外、被拦下来的次数。

每一处上限怎样放开，写在 [limits.cpp](../../native/limits/limits.cpp) 开头。它也是[换掉引擎函数](dll-plugins.md#hook)的例子。
