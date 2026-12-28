# limits: higher engine limits

[Write a plugin](writing-plugins.md) · [DLL plugins](dll-plugins.md) · **limits** · [What the engine can do](engine.md) · [中文](zh-CN/limits.md)

WSE2 stops at 64 bones per skeleton and quits with `Too many bones in mesh`. With this plugin a skeleton can have up to 255, the most that the vertex format can address. It comes with the loader and is on by default.

It is a DLL plugin, so the game needs the loader's `winhttp.dll`. It opens before the game loads any resource. To turn it off, write `- limits` in `plugins/plugins.txt` and restart the game: the switch in the F10 menu comes too late for it. `plugins/early.log` says whether it opened.

## What to expect

- Skin on bones numbered 32 and up is computed by the processor. That costs frames when many such creatures are on screen: keep their triangle count low.
- When such a creature dies, the ragdoll moves its first 64 bones. The others keep their place on their parent bone, so put fingers, faces and cloth last.
- Without the plugin the game does not start with a module that contains such a skeleton. Tell players that your module needs it.

## For other plugins

```lua
local limits = plugin.use("limits")
plugin.log("a skeleton may have %d bones", limits.bones)
```

List `limits` under `requires` in your manifest. `limits.guarded()` counts how often the plugin kept the engine from writing past its 64 slots.

How each limit is lifted is described at the top of [limits.cpp](../native/limits/limits.cpp). It is also an example of [replacing engine functions](dll-plugins.md#hook).
