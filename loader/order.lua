-- 决定加载哪些插件、按什么顺序。只做计算，不碰游戏。
local M = {}

-- "1.2.10" 拆成数字比较，缺的位当作 0
function M.compare(a, b)
	local left, right = {}, {}
	for n in tostring(a):gmatch("%d+") do left[#left + 1] = tonumber(n) end
	for n in tostring(b):gmatch("%d+") do right[#right + 1] = tonumber(n) end
	for i = 1, math.max(#left, #right) do
		local x, y = left[i] or 0, right[i] or 0
		if x ~= y then return x < y and -1 or 1 end
	end
	return 0
end

-- 条件写成 ">=1.2"、"<2"、"=1.0"，用空格连接表示同时满足。空字符串表示任意版本。
function M.satisfies(version, wanted)
	for op, value in tostring(wanted or ""):gmatch("([<>=]*)%s*([%d%.]+)") do
		local order = M.compare(version, value)
		local ok = op == ">=" and order >= 0 or op == ">" and order > 0 or op == "<=" and order <= 0
			or op == "<" and order < 0 or (op == "=" or op == "") and order == 0
		if not ok then return false end
	end
	return true
end

-- 清单里写错种类的项目，返回它的名称
function M.mistake(manifest)
	for _, key in ipairs({ "requires", "conflicts", "after", "before", "modules", "settings" }) do
		if manifest[key] ~= nil and type(manifest[key]) ~= "table" then return key end
	end
	for key, option in pairs(manifest.settings or {}) do
		if type(option) ~= "table" or option.default == nil then return "settings." .. tostring(key) end
	end
end

-- 依赖可以写成列表 { "a" } 或带版本 { a = ">=1.0" }
local function each(list)
	local out = {}
	for key, value in pairs(list or {}) do
		if type(key) == "number" then out[value] = "" else out[key] = value end
	end
	return out
end

local function sorted(set)
	local out = {}
	for key in pairs(set) do out[#out + 1] = key end
	table.sort(out)
	return out
end

-- plugins.txt 每行一个插件，+ 开 - 关，从上到下是玩家想要的顺序。“key F9”换掉打开插件菜单的按键
function M.wanted(text)
	local list, seen, key = {}, {}, nil
	for line in text:gmatch("[^\r\n]+") do
		key = line:match("^%s*key%s+(%w+)") or key
		local sign, id = line:match("^%s*([%+%-])%s*([%w_%-]+)")
		if id and not seen[id] then
			seen[id] = true
			list[#list + 1] = { id = id, on = sign == "+" }
		end
	end
	return list, key
end

-- 清单里依赖的全部插件
function M.needs(manifest) return sorted(each(manifest.requires)) end

-- plugins: id -> 清单。wanted: 玩家排的顺序 { { id=, on= }, ... }，没有列出的排在后面。
-- host: { wse2 = 版本, module = 模组名, loader = 加载器版本, say = 取文字的函数 }
-- 返回加载顺序，和没有加载的原因 id -> 文字。
function M.resolve(plugins, wanted, host)
	local rank, off, why = {}, {}, {}
	local say = host.say
	for i, entry in ipairs(wanted or {}) do
		rank[entry.id] = rank[entry.id] or i
		off[entry.id] = entry.on == false
	end
	local alive = {}
	for id, plugin in pairs(plugins) do
		if off[id] then
			why[id] = say("已关闭", "turned off")
		elseif plugin.error then
			why[id] = plugin.error
		elseif not M.satisfies(host.loader, plugin.loader) then
			why[id] = say("需要加载器 %s，当前是 %s", "needs loader %s, this is %s", plugin.loader, host.loader)
		elseif plugin.wse2 and not M.satisfies(host.wse2, plugin.wse2) then
			why[id] = say("需要 WSE2 %s，当前是 %s", "needs WSE2 %s, this is %s", plugin.wse2, host.wse2)
		else
			local fits = plugin.modules == nil
			for _, name in ipairs(plugin.modules or {}) do fits = fits or name:lower() == host.module:lower() end
			if fits then alive[id] = plugin else why[id] = say("不用于模组 %s", "not made for the module %s", host.module) end
		end
	end
	-- 冲突时保留玩家排在前面的一个
	local function before(a, b)
		local x, y = rank[a] or math.huge, rank[b] or math.huge
		if x ~= y then return x < y end
		return a < b
	end
	local ids = sorted(alive)
	table.sort(ids, before)
	for _, id in ipairs(ids) do
		if alive[id] then
			for _, other in ipairs(sorted(each(plugins[id].conflicts))) do
				if alive[other] and M.satisfies(alive[other].version, each(plugins[id].conflicts)[other]) then
					local loser, winner = other, id
					if before(other, id) then loser, winner = id, other end
					alive[loser] = nil
					why[loser] = say("与 %s 冲突", "conflicts with %s", winner)
					if loser == id then break end
				end
			end
		end
	end
	-- 去掉一个插件可能让依赖它的也不能用，重复到不再变化
	local changed = true
	while changed do
		changed = false
		for _, id in ipairs(sorted(alive)) do
			local needs = each(alive[id].requires)
			for _, other in ipairs(sorted(needs)) do
				local found = plugins[other]
				local text
				if not found then
					text = say("缺少依赖 %s", "requires %s, which is not installed", other)
				elseif not alive[other] then
					text = say("依赖的 %s 没有加载", "requires %s, which did not load", other)
				elseif not M.satisfies(found.version, needs[other]) then
					text = say("需要 %s %s，当前是 %s", "requires %s %s, found %s", other, needs[other], tostring(found.version))
				end
				if text then
					alive[id], why[id], changed = nil, text, true
					break
				end
			end
		end
	end
	-- 拓扑排序：没有未满足前置的插件里，取玩家排得最靠前的
	local waits = {}
	for id, plugin in pairs(alive) do
		waits[id] = waits[id] or {}
		for other in pairs(each(plugin.requires)) do waits[id][other] = true end
		for other in pairs(each(plugin.after)) do if alive[other] then waits[id][other] = true end end
		for other in pairs(each(plugin.before)) do
			if alive[other] then
				waits[other] = waits[other] or {}
				waits[other][id] = true
			end
		end
	end
	local order, left = {}, sorted(alive)
	table.sort(left, before)
	while #left > 0 do
		local at
		for i, id in ipairs(left) do
			if not next(waits[id]) then at = i break end
		end
		if not at then
			for _, id in ipairs(left) do why[id] = say("加载顺序互相等待：%s", "load order goes in a circle: %s", table.concat(left, " ")) end
			break
		end
		local id = table.remove(left, at)
		order[#order + 1] = id
		for _, set in pairs(waits) do set[id] = nil end
	end
	return order, why
end

return M
