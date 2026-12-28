-- 在游戏载入资源以前，由 winhttp.dll 在一个单独的 Lua 里运行。打开清单里写了 early = true 的 DLL 插件，
-- 它们要改的东西等模组的 Lua 启动时已经来不及了。这时还没有 game，也不知道玩的是哪个模组。
-- 单独的 Lua 不能读写文件，内容由 winhttp.dll 读好交过来，返回的文字写进 plugins/early.log。
local order_text, wanted_text, manifests, open = ...
local order = assert(loadstring(order_text, "=order.lua"))()

local plugins, log = {}, {}
for name, text in pairs(manifests) do
	local ok, manifest = pcall(function() return assert(loadstring(text, "=plugin.lua"))() end)
	if ok and type(manifest) == "table" and not order.mistake(manifest) and (manifest.id or name) == name then
		-- 版本和模组是否合适，等模组的 Lua 启动以后再判断
		manifest.loader, manifest.wse2, manifest.modules = nil, nil, nil
		manifest.version = tostring(manifest.version or "0")
		plugins[name] = manifest
	end
end
local host = { loader = "0", wse2 = "0", module = "", say = function(zh) return zh end }
for _, id in ipairs((order.resolve(plugins, order.wanted(wanted_text), host))) do
	if plugins[id].early and plugins[id].native then
		local why = open(id)
		log[#log + 1] = why and id .. " failed: " .. why or id .. " opened"
	end
end
return table.concat(log, "\n")
