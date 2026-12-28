-- 让多个插件共用引擎的钩子。
--
-- WSE2 的 hookScript、hookOperation 和 game.OnSave 一类回调都只有一个位置，后登记的顶掉先登记的。
-- 这里占住这个位置，再按加载顺序依次调用每个插件登记的函数。插件照常写 game.hookScript(...)，
-- 不需要知道别的插件存在。
local M = {}

local CALLBACKS = {
	"OnWorldTrigger", "OnGameLoad", "OnSave", "OnLoadSave", "OnRglLogWrite", "OnChatMessageReceived",
	"OnConversationStart", "OnConversationLine", "OnConversationEnd",
}
-- 同一个函数连续出错这么多次，就停用登记它的插件
local LIMIT = 5

-- options: rank(拥有者) 返回先后，vital(拥有者) 说明它不能停用，failed(拥有者, 说明) 通知停用，
-- log(文字)，say(中文, 英文, ...) 取文字
function M.new(game, options)
	local self = { owner = "module", stopped = {}, clashes = {} }
	local errors = setmetatable({}, { __mode = "k" })
	local raw = {
		script = game.hookScript, operation = game.hookOperation, trigger = game.addTrigger,
		item = game.addItemTrigger, prop = game.addScenePropTrigger,
	}

	-- 以某个插件的身份运行。出错只影响它自己。
	function self.run(owner, call, ...)
		local previous = self.owner
		-- 上一次运行以后才写的 game.OnSave = 函数，属于当时的拥有者
		self.adopt(previous)
		self.owner = owner
		local result = { xpcall(call, debug.traceback, ...) }
		self.owner = previous
		self.adopt(owner)
		if result[1] then
			errors[call] = nil
			return unpack(result, 1, table.maxn(result))
		end
		errors[call] = (errors[call] or 0) + 1
		if errors[call] <= LIMIT then options.log(options.say("%s 出错：%s", "%s failed: %s", owner, tostring(result[2]))) end
		if errors[call] == LIMIT and not (options.vital and options.vital(owner)) then
			self.stop(owner)
			options.failed(owner, tostring(result[2]):match("^[^\n]*"))
		end
		return false
	end

	local function sort(list)
		table.sort(list, function(a, b)
			local x, y = options.rank(a.owner), options.rank(b.owner)
			if x ~= y then return x < y end
			return a.serial < b.serial
		end)
	end
	local serial = 0
	-- 每个插件在同一个钩子上只占一个位置，与引擎原来的规则一致
	local function set(list, owner, call)
		for i = #list, 1, -1 do
			if list[i].owner == owner then table.remove(list, i) end
		end
		if call then
			serial = serial + 1
			list[#list + 1] = { owner = owner, call = call, serial = serial }
			sort(list)
		end
	end

	-- 复制一份再调用，回调里可以登记或取消钩子
	local function snapshot(list)
		local out = {}
		for i, entry in ipairs(list) do out[i] = entry end
		return out
	end

	local function clash(kind, name, blocker, list, at)
		for i = at + 1, #list do
			local key = kind .. " " .. tostring(name) .. " " .. blocker .. " " .. list[i].owner
			if not self.clashes[key] then
				self.clashes[key] = { kind = kind, name = name, by = blocker, hidden = list[i].owner }
				options.log(options.say("%s 拦下了%s %s，%s 的改动这次没有生效", "%s stopped the %s %s, so %s had no effect on it", blocker, kind, tostring(name), list[i].owner))
			end
		end
	end

	-- 前一个返回的新参数交给下一个。返回 false 就不再往下传，脚本也不执行。
	local scripts = {}
	self.scripts = scripts
	local function call_script(id, ...)
		local list = snapshot(scripts[id])
		local args, count, changed = { ... }, select("#", ...), false
		for i, entry in ipairs(list) do
			local result = { self.run(entry.owner, entry.call, unpack(args, 1, count)) }
			if result[1] then
				if result[2] == false then
					clash(options.say("脚本", "script"), id, entry.owner, list, i)
					return false
				end
				if type(result[2]) == "number" then
					args, count, changed = {}, table.maxn(result) - 1, true
					for n = 1, count do args[n] = result[n + 1] end
				end
			end
		end
		if changed then return unpack(args, 1, count) end
	end
	function game.hookScript(id, call)
		if not scripts[id] then
			if not call then return end
			scripts[id] = {}
			raw.script(id, function(...) return call_script(id, ...) end)
		end
		set(scripts[id], self.owner, call)
		if #scripts[id] == 0 then
			scripts[id] = nil
			raw.script(id, nil)
		end
	end

	-- 操作的返回值含义由引擎规定，第一个不让它照常执行的插件说了算
	local operations = {}
	self.operations = operations
	local function call_operation(id, ...)
		local list = snapshot(operations[id])
		for i, entry in ipairs(list) do
			local result = { self.run(entry.owner, entry.call, ...) }
			local size = table.maxn(result)
			if result[1] and size > 1 and not (size == 2 and result[2] ~= false) then
				if result[2] == false then clash(options.say("操作", "operation"), id, entry.owner, list, i) end
				return unpack(result, 2, size)
			end
		end
	end
	function game.hookOperation(id, call)
		if not operations[id] then
			if not call then return end
			operations[id] = {}
			raw.operation(id, function(...) return call_operation(id, ...) end)
		end
		set(operations[id], self.owner, call)
		if #operations[id] == 0 then
			operations[id] = nil
			raw.operation(id, nil)
		end
	end

	-- 触发器本来就能有多个，只补上出错隔离和停用
	local function guard(call, otherwise)
		if not call then return nil end
		local owner = self.owner
		local born = self.generation and self.generation(owner)
		return function(...)
			if self.stopped[owner] or (self.generation and self.generation(owner) ~= born) then return otherwise end
			local result = { self.run(owner, call, ...) }
			if not result[1] then return otherwise end
			return unpack(result, 2, table.maxn(result))
		end
	end
	function game.addTrigger(template, check, delay, rearm, condition, consequence)
		-- 引擎不接受显式传入的 nil
		if not consequence then return raw.trigger(template, check, delay, rearm, guard(condition, false)) end
		return raw.trigger(template, check, delay, rearm, guard(condition, false), guard(consequence))
	end
	if raw.item then
		function game.addItemTrigger(item, interval, call) return raw.item(item, interval, guard(call)) end
	end
	if raw.prop then
		function game.addScenePropTrigger(prop, interval, call) return raw.prop(prop, interval, guard(call)) end
	end

	-- game.OnSave = 函数 这种写法会直接盖掉分发函数，所以每次运行完插件都检查一遍并收回来
	local callbacks, front = {}, {}
	self.callbacks = callbacks
	for _, name in ipairs(CALLBACKS) do
		callbacks[name] = {}
		front[name] = function(...)
			self.adopt(self.owner)
			local answer
			for _, entry in ipairs(snapshot(callbacks[name])) do
				local result = { self.run(entry.owner, entry.call, ...) }
				if result[1] and answer == nil then answer = result[2] end
			end
			return answer
		end
		local existing = rawget(game, name)
		if existing then set(callbacks[name], "module", existing) end
		rawset(game, name, front[name])
	end
	function self.adopt(owner)
		for name, own in pairs(front) do
			local now = rawget(game, name)
			if now ~= own then
				set(callbacks[name], owner, now)
				rawset(game, name, own)
			end
		end
	end

	-- 去掉一个插件登记的全部钩子
	function self.clear(owner)
		local previous = self.owner
		self.owner = owner
		local ids = {}
		for id in pairs(scripts) do ids[#ids + 1] = id end
		for _, id in ipairs(ids) do game.hookScript(id, nil) end
		ids = {}
		for id in pairs(operations) do ids[#ids + 1] = id end
		for _, id in ipairs(ids) do game.hookOperation(id, nil) end
		for _, list in pairs(callbacks) do set(list, owner, nil) end
		self.owner = previous
	end
	function self.stop(owner)
		self.stopped[owner] = true
		self.clear(owner)
	end

	-- 两个以上插件都登记了的脚本和操作
	function self.shared()
		local out = {}
		for kind, all in pairs({ [options.say("脚本", "script")] = scripts, [options.say("操作", "operation")] = operations }) do
			for id, list in pairs(all) do
				if #list > 1 then
					local owners = {}
					for i, entry in ipairs(list) do owners[i] = entry.owner end
					out[#out + 1] = { kind = kind, id = id, owners = owners }
				end
			end
		end
		table.sort(out, function(a, b) return a.kind .. tostring(a.id) < b.kind .. tostring(b.id) end)
		return out
	end
	return self
end

return M
