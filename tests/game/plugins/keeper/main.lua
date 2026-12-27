-- 测试用插件：记一个数，看它能不能跟着存档走。
plugin.on_load = function() plugin.log("读档后 n=%s", tostring(plugin.data().n)) end
plugin.provide({ data = plugin.data })
