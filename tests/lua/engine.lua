-- 假引擎。只模仿在游戏里实测过的行为：每个脚本和操作只有一个钩子位置，后登记的顶掉先登记的；
-- game.OnSave 一类回调就是普通字段；脚本钩子返回 false 时不执行脚本，返回数字时替换参数。
local M = {}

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
	engine.hooked = function(id) return hooks[id] ~= nil end
	return engine
end

return M
