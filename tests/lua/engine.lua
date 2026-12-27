-- 假引擎。只模仿在游戏里实测过的行为：每个脚本和操作只有一个钩子位置，后登记的顶掉先登记的；
-- game.OnSave 一类回调就是普通字段；脚本钩子返回 false 时不执行脚本，返回数字时替换参数。
local M = { strings = { "是" } }

function M.new()
	local hooks, operations, triggers = {}, {}, {}
	local game = { script = setmetatable({}, { __index = function(_, name) return name end }) }
	function game.hookScript(id, call) hooks[id] = call end
	function game.hookOperation(id, call) operations[id] = call end
	function game.addTrigger(template, check, delay, rearm, condition, ...)
		-- 引擎不接受显式传入的 nil
		assert(select("#", ...) == 0 or type(...) == "function", "arg 6 must have type LUA_TFUNCTION")
		local consequence = ...
		triggers[#triggers + 1] = { template = template, condition = condition, consequence = consequence }
		return #triggers - 1
	end
	function game.getNumTemplates() return 2 end
	game.store_wse_version = function() return 1159, 0 end
	game.store_current_hours = function() return M.hours or 0, 0 end
	game.display_message = function() end
	-- 字符串表：模组的文字已经按玩家的语言翻译过
	function game.getString(id) return assert(M.strings[id + 1], "out of range") end
	-- 界面只记下建了哪些控件，engine.overlays 里能看到文字和值
	local overlays, prsnts, active = {}, {}, nil
	local function overlay(kind)
		return function(_, words, ...)
			-- 记下去掉字距以后的文字
			overlays[#overlays + 1] = { kind = kind, text = type(words) == "string" and words:gsub("([\227-\239][\128-\191][\128-\191]) ", "%1") or words, items = {} }
			return #overlays
		end
	end
	for _, kind in ipairs({ "text", "button", "check_box", "combo_button", "slider" }) do game["create_" .. kind .. "_overlay"] = overlay(kind) end
	for _, name in ipairs({ "set_position", "set_size", "set_color", "set_area_size" }) do game["overlay_" .. name] = function() end end
	game.set_container_overlay, game.set_fixed_point_multiplier = function() end, function() end
	function game.overlay_set_val(id, value) overlays[id].value = value end
	function game.overlay_set_text(id, words) overlays[id].text = words end
	function game.overlay_add_item(id, words) table.insert(overlays[id].items, words) end
	game.pos = { new = function() return { o = {} } end }
	function game.addPrsnt(prsnt) prsnts[#prsnts + 1] = prsnt return #prsnts - 1 end
	function game.start_presentation(index)
		overlays, active = {}, prsnts[index + 1]
		active.triggers[-60]()
	end
	function game.presentation_set_duration(time) if time == 0 then active = nil end end
	function game.is_presentation_active() return active ~= nil end
	local pressed
	function game.key_clicked(key) return pressed == key end
	function game.key_is_down(key) return pressed == key end
	local engine = { game = game }
	-- 引擎执行一个脚本：返回实际执行时的参数，被拦下时返回 nil
	function engine.script(id, ...)
		if not hooks[id] then return { ... } end
		local result = { hooks[id](...) }
		if result[1] == false then return nil end
		if type(result[1]) == "number" then return result end
		return { ... }
	end
	function engine.operation(id, ...)
		if not operations[id] then return true end
		return operations[id](...)
	end
	function engine.frame(template)
		for _, trigger in ipairs(triggers) do
			if trigger.template == template and trigger.condition() ~= false and trigger.consequence then trigger.consequence() end
		end
	end
	function engine.call(name, ...)
		local call = rawget(game, name)
		if call then return call(...) end
	end
	-- 按下一帧，再松开一帧。打开菜单的那一帧，菜单自己的每帧触发器也会运行
	function engine.press(key)
		pressed = key
		if not active then engine.call("OnWorldTrigger", 0) end
		if active then active.triggers[-61]() end
		pressed = nil
		if active then active.triggers[-61]() end
	end
	function engine.overlays() return active and overlays end
	-- 玩家点了某个控件，value 是复选框、下拉框或滑块的新值
	function engine.click(kind, words, value)
		for id, item in ipairs(overlays) do
			if item.kind == kind and (item.text == words or words == nil) then
				game.store_trigger_param_1, game.store_trigger_param_2 = function() return id end, function() return value or 0 end
				return active.triggers[-62]()
			end
		end
		error("没有控件 " .. tostring(words), 2)
	end
	engine.hooked = function(id) return hooks[id] ~= nil end
	return engine
end

return M
