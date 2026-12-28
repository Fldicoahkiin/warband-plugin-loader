-- creatures 插件的离线测试，战场是假的，只模仿它用到的命令。用法：luajit tests/lua/creatures_test.lua（在仓库根目录）
local passed, failed = 0, 0
local function test(name, call)
	local ok, why = xpcall(call, debug.traceback)
	if ok then passed = passed + 1 else failed = failed + 1; print("失败 " .. name .. "\n  " .. tostring(why)) end
end
local function equal(actual, expected, what)
	if actual ~= expected then error(string.format("%s：得到 %s，应为 %s", what, tostring(actual), tostring(expected)), 2) end
end

-- 编号从 0 开始：站、走、跑、挥拳预备，原版骑乘，再往后是狼自己的动作和给骑手用的一份
local ACTIONS = { "stand_unarmed", "walk_forward", "run_forward", "ready_swingright_fist", "ride_1", "wolf_idle", "wolf_walk", "wolf_run", "wolf_bite", "wolf_ride_1" }
local ID = {}
for i, name in ipairs(ACTIONS) do ID[name] = i - 1 end
local WOLF = [[return { format = 1, name = "wolf", skeleton = "skel_wolf", race = 2, mount = "itm_wolf",
	bones = { Head = { id = 9, from = { 0, 0, 0 }, to = { 0, 0.3, 0 }, radius = 0.2 } },
	actions = { wolf_idle = {}, wolf_walk = {}, wolf_run = {}, wolf_bite = {} },
	riders = { ride_1 = "wolf_ride_1" } }]]

local function battlefield()
	local agents, triggers, calls = {}, {}, {}
	local troops = { [0] = { race = 0, hero = true, items = {} }, { race = 0, items = {} }, { race = 2, items = {} } }
	local game = { preg = {}, reg = {}, hits = {} }
	local function vector(t) return t end
	local pos = {}
	pos.__index = pos
	function pos:move(d) self.o = { x = self.o.x + d.x, y = self.o.y + d.y, z = self.o.z + d.z } end
	function pos:rotZ() end
	game.pos = { new = function(from) return setmetatable({ o = from and from.o or { x = 0, y = 0, z = 0 }, rot = { f = { x = 0, y = 1, z = 0 } } }, pos) end }
	local function here(agent, up) return game.pos.new({ o = { x = agent.x, y = agent.y, z = up or 0 } }) end
	local function count(name) calls[name] = (calls[name] or 0) + 1 end
	function game.getNumTemplates() return 1 end
	function game.addTrigger(_, check, _, _, call) triggers[check] = triggers[check] or {} table.insert(triggers[check], call) end
	function game.agentsI() return pairs(agents) end
	local function yes(field) return function(id) count(field) return agents[id] and agents[id][field] or false end end
	game.agent_is_active = function(id) return agents[id] ~= nil end
	game.agent_is_alive, game.agent_is_human, game.agent_is_non_player = yes("alive"), yes("human"), yes("npc")
	local function get(field, none) return function(_, id) return agents[id][field] or none end end
	game.agent_get_team, game.agent_get_troop_id, game.agent_get_horse, game.agent_get_rider = get("team", 0), get("troop", -1), get("horse", -1), get("rider", -1)
	game.agent_get_wielded_item, game.agent_get_attack_action = function() return -1 end, get("attack", 0)
	game.agent_get_item_slot = function() return -1 end
	game.agent_get_item_id = get("item", -1)
	game.teams_are_enemies = function(a, b) return a ~= b end
	game.agent_get_position = function(n, id) count("position") game.preg[n] = here(agents[id]) end
	game.agent_get_bone_position = function(n, id) count("bone") game.preg[n] = here(agents[id], 1) end
	game.agent_set_personal_animation = function(id, from, to) agents[id].personal[from] = to end
	game.agent_set_animation = function(id, action, channel) agents[id].anim[channel], agents[id].progress[channel] = action, 0 end
	game.agent_get_animation = function(_, id, channel) return agents[id].anim[channel] or -1 end
	game.agent_get_animation_progress = function(_, id, channel) return agents[id].progress[channel] or 0 end
	game.agent_set_no_dynamics, game.agent_set_position = function() end, function() end
	game.agent_deliver_damage_to_agent = function(from, to, damage) table.insert(game.hits, { from = from, to = to, damage = damage }) end
	game.agent_ai_get_num_cached_enemies = function() return 0 end
	game.item_set_horse_skeleton_model = function() end
	game.item_get_type = function(_, item) return item == 1 and 1 or 2 end
	game.troop_get_type, game.troop_set_type = function(_, id) return troops[id].race end, function(id, race) troops[id].race = race end
	game.troop_is_hero = function(id) return troops[id].hero or false end
	game.main_party_has_troop = function() return false end
	game.troop_get_inventory_capacity = function() return 20 end
	game.troop_get_inventory_slot = function(_, id, slot) return troops[id].items[slot] or -1 end
	game.troop_set_inventory_slot = function(id, slot, item) troops[id].items[slot] = item >= 0 and item or nil end
	game.troop_get_inventory_slot_modifier, game.troop_set_inventory_slot_modifier = function() return 0 end, function() end
	local field = { game = game, agents = agents, troops = troops, calls = calls }
	local function fire(check, ...)
		local params = { ... }
		for i = 1, 3 do game["store_trigger_param_" .. i] = function() return params[i] or 0 end end
		for _, call in ipairs(triggers[check] or {}) do call() end
	end
	field.fire = fire
	function field.add(id, fields)
		fields.alive, fields.npc, fields.personal, fields.anim, fields.progress = true, true, {}, { [0] = 0 }, {}
		if fields.human == nil then fields.human = true end
		agents[id] = fields
		fire(-25, id)
		return fields
	end
	function game.spawn_agent(troop)
		game.reg[0] = #agents + 1
		field.spawned = { race = troops[troop].race, horses = troops[troop].items[8] }
		field.add(game.reg[0], { troop = troop, team = 1, x = 0, y = 0 })
	end

	local files = { ["../actions.txt"] = #ACTIONS .. "\n", ["../item_kinds1.txt"] = "v\n2\n itm_sword\n itm_wolf\n", ["../troops.txt"] = "v\n3\ntrp_player\ntrp_man\ntrp_wolf\n" }
	for _, name in ipairs(ACTIONS) do files["../actions.txt"] = files["../actions.txt"] .. " " .. name .. " 0 0  1\n  1.0 " .. name .. " 0 10 0 0 0 0 0 0\n" end
	local plugin = { settings = { automatic = true, strip = true }, log = function() end, say = function(zh, _, ...) return string.format(zh, ...) end }
	function plugin.callback(call) return call end
	function plugin.on_mission_frame(call) field.frame = call end
	function plugin.provide(api) field.creatures = api end
	local env = setmetatable({ game = game, plugin = plugin, vector3 = { new = vector }, getTime = function() return (field.time or 0) * 1000 end }, { __index = _G })
	env.lsdir = function()
		local names = { "wolf.lua" }
		return function() return table.remove(names) end
	end
	env.io = { open = function(path)
		local text = files[path]
		if not text then return nil end
		local lines = text:gmatch("([^\n]*)\n")
		return { lines = function() return lines end, read = function() return lines() end, close = function() end }
	end }
	env.dofile = function(path)
		if path == "creatures/wolf.lua" then return loadstring(WOLF)() end
		return dofile("plugins/creatures/" .. path)
	end
	setfenv(assert(loadfile("plugins/creatures/main.lua")), env)()
	fire(-19)
	return field, field.creatures
end

-- 一只狼和面前的敌人，正在咬
local function biting(options)
	local field, creatures = battlefield()
	local wolf = field.add(1, { troop = 2, team = 1, x = 0, y = 0 })
	field.add(2, { troop = 1, team = 2, x = 0, y = 0.2 })
	-- 普通人的胶囊取自本体文件，这里没有，所以让敌人也是狼
	field.add(3, { troop = 2, team = 2, x = 0, y = 0.2 })
	options = options or {}
	options.action, options.bones = "wolf_bite", { "Head" }
	creatures.strike(1, options)
	return field, creatures, wolf
end

test("咬到面前的敌人一次，不咬自己人", function()
	local field, _, wolf = biting({ damage = 7 })
	field.add(4, { troop = 2, team = 1, x = 0, y = 0.2 })
	for step = 1, 5 do wolf.progress[0] = step * 15 field.frame() end
	equal(#field.game.hits, 1, "次数")
	equal(field.game.hits[1].to, 3, "打中谁")
	equal(field.game.hits[1].damage, 7, "伤害")
end)
test("说明过打法以后，只去掉引擎算的近战伤害", function()
	local field, creatures = battlefield()
	field.add(1, { troop = 2, team = 1, x = 0, y = 0 })
	field.add(2, { human = false, item = 1, team = 1, x = 0, y = 0 })
	local result
	field.game.set_trigger_result = function(value) result = value end
	local function hit(dealer, item, kind)
		result, field.game.reg[0] = nil, item
		field.game.item_get_type = function() return kind end
		field.fire(-28, 9, dealer, 30)
		return result
	end
	equal(hit(1, -1), nil, "没有说明打法时照原版")
	creatures.fight("wolf", { action = "wolf_bite", bones = { "Head" } })
	equal(hit(1, -1), 0, "拳头")
	equal(hit(1, 5, 2), 0, "单手武器")
	equal(hit(1, 5, 8), nil, "弓")
	equal(hit(1, 5, 10), nil, "投掷")
	equal(hit(2, -1), nil, "坐骑冲撞")
end)
test("死了的生物不再打人", function()
	local field, _, wolf = biting()
	wolf.alive, wolf.progress[0] = false, 30
	field.frame()
	equal(#field.game.hits, 0, "次数")
end)
test("出手时死了，也会收到动作结束", function()
	local field, creatures, seen = battlefield()
	seen = {}
	local wolf = field.add(1, { troop = 2, team = 1, x = 0, y = 0 })
	for _, event in ipairs({ "start", "end" }) do creatures.on("wolf", "wolf_bite:" .. event, function() seen[#seen + 1] = event end) end
	creatures.strike(1, { action = "wolf_bite", channel = 1 })
	field.frame()
	wolf.alive = false
	field.frame()
	field.frame()
	equal(table.concat(seen, " "), "start end", "事件")
end)
test("写错动作或骨骼时在调用的地方报错", function()
	local field, creatures = battlefield()
	field.add(1, { troop = 2, team = 1, x = 0, y = 0 })
	for what, options in pairs({ ["没有动作 wolf_bitte"] = { action = "wolf_bitte" }, ["没有骨骼 Haed"] = { action = "wolf_bite", bones = { "Haed" } } }) do
		for _, call in ipairs({ function() creatures.strike(1, options) end, function() creatures.fight("wolf", options) end }) do
			local ok, why = pcall(call)
			equal(ok, false, what)
			equal(why:find("creatures_test.lua", 1, true) ~= nil and why:find(what, 1, true) ~= nil, true, why)
		end
	end
end)
test("自己也是外来生物的骑手，不换成给人用的骑乘动作", function()
	local field = battlefield()
	local man = field.add(1, { troop = 1, team = 1, x = 0, y = 0 })
	local wolf = field.add(2, { troop = 2, team = 1, x = 0, y = 0 })
	field.add(3, { human = false, item = 1, team = 1, x = 0, y = 0 })
	local own = wolf.personal[ID.ride_1]
	field.fire(-55, 1, 3)
	field.fire(-55, 2, 3)
	equal(man.personal[ID.ride_1], ID.wolf_ride_1, "人换上")
	equal(wolf.personal[ID.ride_1], own, "狼不变")
	field.fire(-56, 1, 3)
	field.fire(-56, 2, 3)
	equal(man.personal[ID.ride_1], ID.ride_1, "人换回来")
	equal(wolf.personal[ID.ride_1], own, "狼还是不变")
end)
test("上半身出手不打断脚本按住的走路", function()
	local field, creatures = battlefield()
	local wolf = field.add(1, { troop = 2, team = 1, x = 0, y = 0 })
	creatures.play(1, "wolf_walk")
	creatures.strike(1, { action = "wolf_bite", channel = 1, to = 0.5 })
	wolf.progress[1] = 80
	field.frame()
	equal(wolf.personal[ID.stand_unarmed], ID.wolf_walk, "还按着走路")
	creatures.rest(1)
	equal(wolf.personal[ID.stand_unarmed], ID.wolf_idle, "交还以后站着")
end)
test("生成时不带马，兵种和马随后恢复原样", function()
	local field, creatures = battlefield()
	field.troops[1].items = { [8] = 1, [12] = 1, [3] = 0 }
	creatures.spawn("wolf", 1)
	equal(field.spawned.race, 2, "生成时是狼")
	equal(field.spawned.horses, nil, "生成时没有马")
	equal(field.troops[1].race, 0, "兵种改回人")
	equal(field.troops[1].items[8] == 1 and field.troops[1].items[12] == 1 and field.troops[1].items[3] == 0, true, "东西都在")
end)
test("一百只同时出手时，每个人的位置一帧只查一次", function()
	local field, creatures = battlefield()
	for i = 1, 200 do
		local wolf = field.add(i, { troop = 2, team = i % 2, x = i % 20, y = math.floor(i / 20) })
		creatures.strike(i, { action = "wolf_bite", bones = { "Head" } })
		wolf.progress[0] = 30
	end
	for key in pairs(field.calls) do field.calls[key] = nil end
	field.frame()
	equal(field.calls.position, 200, "查位置的次数")
	equal(field.calls.bone <= 400, true, "查骨骼的次数 " .. field.calls.bone)
end)

print(string.format("%d 项通过，%d 项失败", passed, failed))
os.exit(failed == 0 and 0 or 1)
