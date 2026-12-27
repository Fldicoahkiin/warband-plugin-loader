-- 插件菜单：用真的键盘和鼠标打开、选插件、改设置、关掉插件、关闭菜单，再写一份问题报告。
local F10 = 0x44
return function(lab)
	local keeper = LOADER.plugins.keeper.object
	local changed = {}
	keeper.on_setting = function(key, value) changed[key] = value end
	lab.check("plugins loaded", #LOADER.order >= 4, table.concat(LOADER.order, " "))
	lab.at(1, function() lab.key(F10) end)
	lab.at(1.6, function() lab.shot("0open") end)
	-- 列表里 keeper 那一行，每行高 34，从 0.198 开始
	local row = 0
	for i, id in ipairs(LOADER.order) do if id == "keeper" then row = i end end
	local y = 0.198 + (row - 1) * 0.0453
	lab.at(1.8, function() lab.click(0.13, y) end)
	lab.at(2.4, function() lab.shot("1picked") end)
	-- “提示音”前面的复选框
	lab.at(2.6, function() lab.click(0.513, 0.5425) end)
	lab.at(3.2, function()
		lab.check("setting reaches the plugin", changed.loud == true, tostring(changed.loud))
		lab.shot("2changed")
	end)
	lab.at(3.4, function() lab.click(0.073, y - 0.006) end)
	lab.at(4, function()
		lab.check("switch is remembered", LOADER.switches.keeper == false, tostring(LOADER.switches.keeper))
		lab.shot("3off")
	end)
	lab.at(4.2, function() lab.key(F10) end)
	lab.at(4.8, function()
		lab.shot("4closed")
		-- 还原，后面的用例还要用这个插件
		LOADER.switch("keeper", true)
		LOADER.set("keeper", "loud", false)
	end)
	lab.at(5, function() LOADER.open_menu("broken") end)
	lab.at(5.5, function() lab.shot("5broken") end)
	lab.at(5.8, function()
		game.presentation_set_duration(0)
		local path, why = LOADER.report()
		lab.check("report written", path ~= nil, path or why)
		local file = io.open("plugins_report.txt")
		local text = file:read("*a")
		file:close()
		lab.check("report has the engine log", text:find("[rgl_log.txt]", 1, true) ~= nil and #text > 2000, #text)
		lab.done()
	end)
end
