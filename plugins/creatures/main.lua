-- 外来骨架的生物：动作替换、事件、骨骼坐标、命中判定和双人动作。
--
-- 引擎里每个动作只能用于骨骼数相同的骨架，用错会直接报错退出。外来骨架的人一生成，引擎就会
-- 让他播放原版的站立动作，所以要在生成的同一刻把原版动作全部换成他自己的。
--
-- 接口见 docs/creatures.md。所有函数都接受引擎的 agent 编号，生物由它的种族或坐骑物品认出来。
local geometry = dofile("geometry.lua")
local say = plugin.say
local M = { version = 1 }
local CARDS = "creatures"

---------------------------------------------------------------- 编译表

-- 每行第一个词以 prefix 开头的记录，编号按出现顺序
local function numbered(path, prefix)
	local ids, n = {}, 0
	local file = io.open(path)
	if not file then return ids, n end
	for line in file:lines() do
		local id = line:match("^%s*(" .. prefix .. "[%w_]+)")
		if id then ids[id], n = n, n + 1 end
	end
	file:close()
	return ids, n
end

-- 动作表里每个动作有一行动作头和若干行变体
local function read_actions()
	local ids, names, n, left = {}, {}, 0, 0
	local file = assert(io.open("../actions.txt"))
	file:read("*l")
	for line in file:lines() do
		if left > 0 then
			if line:find("%S") then left = left - 1 end
		else
			local name, count = line:match("^%s*(%S+)%s.-(%d+)%s*$")
			if name then
				ids[name], names[n] = n, name
				n, left = n + 1, tonumber(count)
			end
		end
	end
	file:close()
	return ids, names
end
local actions, names = read_actions()
local items = numbered("../item_kinds1.txt", "itm_")
local troops = numbered("../troops.txt", "trp_")

function M.action(name) return actions[name] or error(say("动作表里没有 %s", "no action %s in actions.txt", tostring(name)), 2) end

---------------------------------------------------------------- 生物说明

-- 原版动作按名称归到几种用途，先匹配的优先
local USES = {
	{ "death", "^fall_" }, { "death", "^death" }, { "death", "^rider_fall" }, { "death", "^horse_fall" },
	{ "hit", "^strike" }, { "hit", "^blocked" }, { "hit", "^parried" }, { "hit", "_stop$" },
	{ "attack", "^ready_" }, { "attack", "^release_" }, { "attack", "^quick_" }, { "attack", "^kick" },
	{ "run", "^run_" }, { "run", "^sprint" }, { "run", "^horse_pace_[3-5]" }, { "run", "^horse_gallop" },
	{ "walk", "^walk_" }, { "walk", "^turn_" }, { "walk", "^crouch_walk" }, { "walk", "^horse_pace" }, { "walk", "^horse_turn" },
	{ "jump", "^jump" }, { "jump", "^horse_jump" },
}
local IDLE = { stand = true, walk = true, run = true }
-- 生物没有某种动作时用哪一种代替
local INSTEAD = { run = "walk", walk = "run", jump = "stand", hit = "stand", attack = "stand", death = "hit" }
-- 说明文件没有写用途时，按动作名猜
local HINTS = {
	stand = { "idle", "stand", "survey", "breath" }, walk = { "walk" }, run = { "run", "gallop", "sprint", "trot" },
	attack = { "attack", "bite", "punch", "claw", "slash", "strike" }, hit = { "hit", "hurt", "react", "damage" },
	death = { "death", "die", "dead" }, jump = { "jump", "leap" },
}

local function use_of(name)
	for _, rule in ipairs(USES) do
		if name:find(rule[2]) then return rule[1] end
	end
	return "stand"
end
M.use_of = use_of

local function guess(card)
	local uses, sorted = {}, {}
	for name in pairs(card.actions) do sorted[#sorted + 1] = name end
	table.sort(sorted)
	for use, words in pairs(HINTS) do
		for _, word in ipairs(words) do
			for _, name in ipairs(sorted) do
				if not uses[use] and name:sub(#card.name + 2):find(word, 1, true) == 1 then uses[use] = name end
			end
		end
	end
	uses.stand = uses.stand or sorted[1]
	return uses
end

local cards, races, mounts = {}, {}, {}
local function replacement(card, use)
	local seen = {}
	while not card.uses[use] and not seen[use] do
		seen[use] = true
		use = INSTEAD[use] or "stand"
	end
	return card.ids[card.uses[use] or card.uses.stand]
end

local function prepare(card)
	assert(card.format == 1, say("不认识的说明文件版本 %s", "unknown file version %s", tostring(card.format)))
	card.uses = card.uses or {}
	for use, action in pairs(guess(card)) do card.uses[use] = card.uses[use] or action end
	card.ids, card.at = {}, {}
	for action in pairs(card.actions) do
		card.ids[action] = M.action(action)
		card.at[card.ids[action]] = action
	end
	card.map, card.idle, card.waits = {}, {}, {}
	for id, action in pairs(names) do
		if not card.actions[action] then
			local use = use_of(action)
			card.map[id] = replacement(card, use)
			if IDLE[use] then
				card.idle[#card.idle + 1] = id
				card.waits[id] = true
			end
		end
	end
	-- 引擎用来站和走跑的动作优先级是 0，随时会被它换掉
	card.low = {}
	for use in pairs(IDLE) do if card.uses[use] then card.low[card.uses[use]] = true end end
	card.names = {}
	for name, bone in pairs(card.bones) do
		card.names[bone.id] = name
		bone.name = name
	end
	card.ride = {}
	for from, to in pairs(card.riders or {}) do card.ride[M.action(from)] = M.action(to) end
	cards[card.name] = card
	if card.race then races[card.race] = card end
	if card.mount and items[card.mount] then
		card.item = items[card.mount]
		mounts[card.item] = card
	end
	return card
end

for name in lsdir(CARDS) or function() end do
	local id = name:match("^([%w_]+)%.lua$")
	if id then prepare(dofile(CARDS .. "/" .. name)) end
end

function M.card(name) return cards[name] or error(say("没有生物 %s", "no creature %s", tostring(name)), 2) end
function M.list()
	local out = {}
	for name in pairs(cards) do out[#out + 1] = name end
	table.sort(out)
	return out
end

---------------------------------------------------------------- 场上的生物

local dressed = {}
-- 一帧里很多生物同时打人，场上每个人的位置和胶囊只算一次
local field, shells = nil, {}
-- 一个 agent 是哪种生物，普通人和马返回 nil
function M.kind(agent) return dressed[agent] and dressed[agent].card end

-- 换上自己的动作。生成后必须立刻调用，晚一帧就会报错退出。插件会自动调用。
function M.dress(agent, name)
	local card = M.card(name)
	for id, own in pairs(card.map) do game.agent_set_personal_animation(agent, id, own) end
	game.agent_set_animation(agent, card.ids[card.uses.stand], 0)
	dressed[agent] = { card = card, last = {} }
	return card
end

-- 骑着马生成时，引擎抢在插件之前播放骑乘动作，骨架不符就报错退出，所以生物的兵种不能带马。
-- 行囊里的也要拿掉，引擎会给英雄自动换上。玩家自己不会，只拿正骑着的。返回拿掉的马
local PLAYER, HORSE, SADDLE = 0, 1, 8
local function unhorse(troop)
	local taken = {}
	for slot = 0, (game.troop_get_inventory_capacity(0, troop)) - 1 do
		local item = game.troop_get_inventory_slot(0, troop, slot)
		if item >= 0 and (slot == SADDLE or troop ~= PLAYER) and (game.item_get_type(0, item)) == HORSE then
			taken[#taken + 1] = { slot = slot, item = item, modifier = (game.troop_get_inventory_slot_modifier(0, troop, slot)) }
			game.troop_set_inventory_slot(troop, slot, -1)
		end
	end
	return taken
end

-- 在 set_spawn_position 设好的位置生成一只，借用 troop 的属性和装备，返回 agent。
-- 生成后立刻把种族改回去，这个兵种以后生成的还是人
function M.spawn(name, troop)
	local card = M.card(name)
	if not card.race then error(say("%s 没有登记成种族", "%s is not registered as a race", name), 2) end
	local race, taken = game.troop_get_type(0, troop), unhorse(troop)
	game.troop_set_type(troop, card.race)
	game.spawn_agent(troop)
	local agent = game.reg[0]
	game.troop_set_type(troop, race)
	for _, horse in ipairs(taken) do
		game.troop_set_inventory_slot(troop, horse.slot, horse.item)
		game.troop_set_inventory_slot_modifier(troop, horse.slot, horse.modifier)
	end
	if not dressed[agent] then M.dress(agent, name) end
	return agent
end

-- 骑上高矮不同的坐骑时换一套骑乘动作，下来时换回去
local function seat(rider, horse)
	-- 骑手自己也是外来生物时，用的是它自己的动作
	if dressed[rider] then return end
	local card = M.kind(horse)
	for from, to in pairs(card and card.ride or {}) do game.agent_set_personal_animation(rider, from, to) end
end
local function unseat(rider, horse)
	if dressed[rider] then return end
	local card = M.kind(horse)
	for from in pairs(card and card.ride or {}) do game.agent_set_personal_animation(rider, from, from) end
end

-- 盔甲、靴子和手套按人的骨架蒙皮，套在别的骨架上会扭成一团
local function strip(agent)
	for slot = 5, 7 do
		local item = game.agent_get_item_slot(0, agent, slot)
		if item >= 0 then game.agent_unequip_item(agent, item, slot + 1) end
	end
end

local function recognise(agent)
	if (game.agent_is_human(agent)) then
		local troop = game.agent_get_troop_id(0, agent)
		local card = troop >= 0 and races[(game.troop_get_type(0, troop))]
		if card then
			M.dress(agent, card.name)
			if plugin.settings.strip then strip(agent) end
		end
	else
		local card = mounts[(game.agent_get_item_id(0, agent))]
		if card then
			M.dress(agent, card.name)
			local rider = game.agent_get_rider(0, agent)
			if rider >= 0 then seat(rider, agent) end
		end
	end
end

-- 正在播放哪个自己的动作和进度 0～1
function M.playing(agent, channel)
	local who = dressed[agent]
	if not who then return nil end
	local id = game.agent_get_animation(0, agent, channel or 0)
	-- 引擎报的是原版动作的编号，换成实际播放的
	return who.card.at[id] or who.card.at[who.held and who.card.waits[id] and who.held or who.card.map[id]], game.agent_get_animation_progress(0, agent, channel or 0) / 100
end

-- 让引擎的站、走、跑都播放同一个动作，id 为 nil 时恢复
local function hold(agent, id)
	local who = dressed[agent]
	if not id and not who.held then return end
	who.held = id
	for _, own in ipairs(who.card.idle) do game.agent_set_personal_animation(agent, own, id or who.card.map[own]) end
end

-- 播放一个动作。站、走、跑和循环动作一直播放，直到换动作或调用 rest；其他动作播完自己回到站或走
function M.play(agent, action, channel)
	local card = M.kind(agent) or error(say("agent %s 不是外来生物", "agent %s is not an imported creature", tostring(agent)), 2)
	local id = card.ids[action] or error(say("%s 没有动作 %s", "%s has no action %s", card.name, tostring(action)), 2)
	if (channel or 0) == 0 then hold(agent, card.low[action] and id) end
	game.agent_set_animation(agent, id, channel or 0)
end

-- 不再播放指定的动作，由引擎按它在站还是在走选动作
function M.rest(agent)
	local card = M.kind(agent)
	if not card then return end
	hold(agent)
	game.agent_set_animation(agent, card.ids[card.uses.stand], 0)
end

-- 骨骼在场景里的位置和朝向，返回 game.pos
function M.bone(agent, bone)
	if type(bone) == "string" then
		local card = M.kind(agent)
		local info = card and card.bones[bone]
		bone = info and info.id or error(say("没有骨骼 %s", "no bone %s", bone), 2)
	end
	game.agent_get_bone_position(64, agent, bone, 1)
	return game.preg[64]
end

-- 表情。name 是模型文件里的形变名，nil 恢复原样
function M.face(agent, name)
	local card = M.kind(agent)
	local at = name and (card.shapes or {})[name] or 0
	if name and at == 0 then error(say("%s 没有表情 %s", "%s has no shape %s", card.name, name), 2) end
	for part = 0, 15 do game.agent_body_meta_mesh_set_vertex_keys_time_point(agent, part, at) end
end

---------------------------------------------------------------- 事件

local listeners = {}
-- event 是说明文件里写的事件名，也可以是 "动作名:start"、"动作名:loop" 和 "动作名:end"
function M.on(creature, event, call)
	local key = creature .. "\0" .. event
	listeners[key] = listeners[key] or {}
	table.insert(listeners[key], plugin.callback(call))
end
local function tell(agent, card, event, action)
	for _, call in ipairs(listeners[card.name .. "\0" .. event] or {}) do call(agent, action) end
end

-- 从上一帧的进度走到这一帧，经过了哪些事件。循环动作绕回开头时分两段看。
local function crossed(events, from, to, call)
	for _, event in ipairs(events or {}) do
		local at = event[1]
		local hit
		if to >= from then hit = at > from and at <= to else hit = at > from or at <= to end
		if hit then call(event[2]) end
	end
end
M.crossed = crossed

-- 两个通道分开看：人形生物的攻击在 1 号通道，腿在 0 号
local function follow(agent, who, channel)
	local action, progress = M.playing(agent, channel)
	local last = who.last[channel]
	who.last[channel] = action and { action = action, progress = progress }
	local card = who.card
	if last and last.action ~= action then tell(agent, card, last.action .. ":end", last.action) end
	if not action then return end
	local events = (card.actions[action] or {}).events
	if not last or last.action ~= action then
		tell(agent, card, action .. ":start", action)
		crossed(events, -1, progress, function(event) tell(agent, card, event, action) end)
		return
	end
	if progress < last.progress then tell(agent, card, action .. ":loop", action) end
	crossed(events, last.progress, progress, function(event) tell(agent, card, event, action) end)
end

---------------------------------------------------------------- 命中

local shared = {}
local function standard(skeleton)
	if shared[skeleton] == nil then
		shared[skeleton] = false
		for _, path in ipairs({ "../Data/skeleton_bodies.xml", "../../../Data/skeleton_bodies.xml" }) do
			local file = not shared[skeleton] and io.open(path)
			if file then
				shared[skeleton] = geometry.bodies(file:read("*a"), skeleton) or false
				file:close()
			end
		end
	end
	return shared[skeleton] or {}
end

local muted = {}
-- 关掉或打开一根骨骼的受击，不影响引擎自己的武器
function M.set_hit(agent, bone, on)
	local card = M.kind(agent)
	local id = type(bone) == "string" and card.bones[bone].id or bone
	muted[agent] = muted[agent] or {}
	muted[agent][id] = not on or nil
	shells[agent] = nil
end

-- 一个 agent 的全部受击胶囊，算到场景坐标
local function capsules(agent)
	local card = M.kind(agent)
	local all = {}
	local source
	if card then
		source = {}
		for _, bone in pairs(card.bones) do if bone.radius then source[bone.id] = bone end end
	else
		source = standard((game.agent_is_human(agent)) and "skel_human" or "skel_horse")
	end
	local off = muted[agent] or {}
	for id, bone in pairs(source) do
		if not off[id] then
			local ends = M.ends(agent, bone)
			all[#all + 1] = { id = id, from = ends[1], to = ends[2], radius = bone.radius }
		end
	end
	return all
end
M.capsules = capsules

-- 胶囊的两端。pos 是骨骼在场景里的位置，bone 是说明文件里的一根骨骼
function M.span(pos, bone)
	local out = { radius = bone.radius or 0.05 }
	for i, at in ipairs({ bone.from or { 0, 0, 0 }, bone.to or { 0, 0, 0 } }) do
		local p = game.pos.new({ o = vector3.new({ x = pos.o.x, y = pos.o.y, z = pos.o.z }), rot = pos.rot })
		p:move({ x = at[1], y = at[2], z = at[3] })
		out[i] = { p.o.x, p.o.y, p.o.z }
	end
	return out
end
function M.ends(agent, bone) return M.span(M.bone(agent, bone.id), bone) end

local function crowd()
	if field then return field end
	field = {}
	for agent in game.agentsI() do
		if (game.agent_is_alive(agent)) then
			game.agent_get_position(62, agent)
			local o = game.preg[62].o
			field[#field + 1] = { agent = agent, x = o.x, y = o.y }
		end
	end
	return field
end

-- 几个胶囊碰到谁，取最深的一个。返回 agent、对方的骨骼编号和位置，没有碰到返回 nil。
-- options: radius 加粗多少米，skip 是不再算的 agent 集合，only(agent) 返回假时不算
function M.reach(spans, options)
	options = options or {}
	local best
	for _, one in ipairs(crowd()) do
		local victim, allowed = one.agent, nil
		if not (options.skip and options.skip[victim]) then
			local targets
			for _, span in ipairs(spans) do
				local dx, dy = one.x - span[1][1], one.y - span[1][2]
				if dx * dx + dy * dy < 25 then
					if allowed == nil then allowed = not options.only or options.only(victim) and true or false end
					if not allowed then break end
					shells[victim] = shells[victim] or capsules(victim)
					targets = shells[victim]
					for _, target in ipairs(targets) do
						local gap, at = geometry.nearest(span[1], span[2], target.from, target.to)
						gap = gap - span.radius - (options.radius or 0) - target.radius
						if gap <= 0 and (not best or gap < best.gap) then best = { gap = gap, victim = victim, bone = target.id, at = at } end
					end
				end
			end
		end
	end
	if best then return best.victim, best.bone, best.at end
end

-- 自己的骨骼扫过的地方打到谁，返回值和 reach 相同。默认只打敌人，any 为真时也打自己人
function M.touch(agent, bones, options)
	options = options or {}
	local card = M.kind(agent)
	local spans = {}
	for i, bone in ipairs(bones) do
		if type(bone) == "string" then bone = card.bones[bone] or error(say("%s 没有骨骼 %s", "%s has no bone %s", card.name, bone), 2) end
		spans[i] = M.ends(agent, bone)
	end
	local rider = game.agent_get_rider(0, agent)
	local horse = (game.agent_is_human(agent)) and game.agent_get_horse(0, agent) or -1
	local team = game.agent_get_team(0, agent)
	return M.reach(spans, {
		radius = options.radius, skip = options.skip,
		only = function(victim)
			if victim == agent or victim == rider or victim == horse then return false end
			return options.any or (game.teams_are_enemies(team, (game.agent_get_team(0, victim))))
		end,
	})
end

-- 右手拿的近战武器，当作装在手上的一根骨骼，没有时返回 nil。刀身沿物品骨骼的 Y 轴
local MELEE = { [2] = true, [3] = true, [4] = true }
local function blade(agent, card)
	local item, hand = game.agent_get_wielded_item(0, agent, 0), card.bones.point_right
	if item < 0 or not hand or not MELEE[(game.item_get_type(0, item))] then return end
	local length = game.item_get_weapon_length(0, item) / 100
	return { id = hand.id, from = { 0, 0, 0 }, to = { 0, length, 0 }, radius = 0.03, length = length, item = item }
end

-- 写错名称时在调用的地方报错，不留到打起来以后
local function review(card, options, level)
	if not card.ids[options.action] then error(say("%s 没有动作 %s", "%s has no action %s", card.name, tostring(options.action)), level + 1) end
	for _, bone in ipairs(options.bones or {}) do
		if type(bone) == "string" and not card.bones[bone] then error(say("%s 没有骨骼 %s", "%s has no bone %s", card.name, bone), level + 1) end
	end
	local checked = {}
	for key, value in pairs(options) do checked[key] = value end
	checked.hit = plugin.callback(options.hit)
	return checked
end

local strikes = {}
local function begin(agent, options, channel)
	local bones = { unpack(options.bones or {}) }
	local weapon = options.weapon and blade(agent, M.kind(agent))
	bones[#bones + 1] = weapon
	strikes[agent] = { options = options, bones = bones, weapon = weapon, skip = {}, started = false, channel = channel }
end

-- 播放一个动作，在进度 from～to 之间用指定骨骼打人，每人只挨一次。weapon 为真时手里的武器也算，伤害取武器的。
-- options: action, bones, damage, from, to, radius, item, any, hit(victim, bone, at) 返回数字可以改伤害
-- channel 是放在哪个通道。人形生物默认用 1，只动上半身，可以边走边打；其他生物用 0，全身一起动。
function M.strike(agent, options)
	local card = M.kind(agent) or error(say("agent %s 不是外来生物", "agent %s is not an imported creature", tostring(agent)), 2)
	options = review(card, options, 2)
	local channel = options.channel or card.split and 1 or 0
	M.play(agent, options.action, channel)
	begin(agent, options, channel)
end
-- 用站、走、跑的动作打人时，打完要交还给引擎。脚本另外按住的动作不动
local function finish(agent, options)
	strikes[agent] = nil
	local who = dressed[agent]
	if who.held and who.held == who.card.ids[options.action] then M.rest(agent) end
end

local delivering = false
local function swing(agent, strike)
	local options = strike.options
	if not (game.agent_is_alive(agent)) then
		strikes[agent] = nil
		return
	end
	local action, progress = M.playing(agent, strike.channel)
	if action ~= options.action then
		if strike.started or strike.waited then finish(agent, options) end
		strike.waited = true
		return
	end
	strike.started = true
	if progress < (options.from or 0) then return end
	if progress > (options.to or 1) then return finish(agent, options) end
	local victim, bone, at = M.touch(agent, strike.bones, { radius = options.radius, any = options.any, skip = strike.skip })
	if not victim then return end
	strike.skip[victim] = true
	local item = options.item or strike.weapon and strike.weapon.item
	local damage = options.damage or item and math.max((game.item_get_swing_damage(0, item)), (game.item_get_thrust_damage(0, item))) or 10
	if options.hit then damage = options.hit(victim, bone, at) or damage end
	if damage > 0 then
		delivering = true
		if item then
			game.agent_deliver_damage_to_agent(agent, victim, damage, item)
		else
			game.agent_deliver_damage_to_agent(agent, victim, damage)
		end
		delivering = false
	end
end

---------------------------------------------------------------- 自己攻击

local fights = {}
-- 说明这种生物用哪几根骨骼打人，代替引擎按手判定的近战。options 和 strike 相同，也可以是几种攻击的列表。
-- 引擎替它出手、玩家按攻击键时照此判定，走到敌人跟前也会自己出手，每次随便挑一种。
-- 另有 reach 多近才出手，单位米，默认 2，用武器时至少是武器够得到的距离；every 两次攻击隔几秒，默认 1.5。options 为 nil 时取消
function M.fight(name, options)
	local card = M.card(name)
	if not options then
		fights[name] = nil
		return
	end
	local list = {}
	for i, one in ipairs(options.action and { options } or options) do list[i] = review(card, one, 2) end
	fights[name] = #list > 0 and list or nil
end

-- 引擎替 AI 记着最近的几个敌人，只在它们里面找站在面前的
local function foe(agent, reach)
	game.agent_get_position(61, agent)
	local own = game.preg[61]
	for i = 0, (game.agent_ai_get_num_cached_enemies(0, agent)) - 1 do
		local enemy = game.agent_ai_get_cached_enemy(0, agent, i)
		if enemy >= 0 and (game.agent_is_active(enemy)) and (game.agent_is_alive(enemy)) then
			game.agent_get_position(62, enemy)
			local x, y = game.preg[62].o.x - own.o.x, game.preg[62].o.y - own.o.y
			local away = math.sqrt(x * x + y * y)
			if away < reach and x * own.rot.f.x + y * own.rot.f.y > 0.5 * away then return enemy end
		end
	end
end

-- 引擎替它挥出的攻击，预备姿势不算
local RELEASING = 2
local function adopt(agent, list)
	if (game.agent_get_attack_action(0, agent)) ~= RELEASING then return false end
	for channel = 0, 1 do
		local action, progress = M.playing(agent, channel)
		for _, options in ipairs(list) do
			if options.action == action and progress <= (options.to or 1) then
				begin(agent, options, channel)
				return options
			end
		end
	end
end

local function brawl(agent, who, now)
	local list = fights[who.card.name]
	if not list or strikes[agent] then return end
	local swung = adopt(agent, list)
	if swung then who.ready = now + (swung.every or 1.5) end
	if now < (who.ready or 0) then return end
	who.ready = now + 0.2
	if not (game.agent_is_non_player(agent)) or not (game.agent_is_alive(agent)) then return end
	local options = list[math.random(#list)]
	local reach, weapon = options.reach or 2, options.weapon and blade(agent, who.card)
	if weapon then reach = math.max(reach, weapon.length + 0.8) end
	if foe(agent, reach) then
		local channel = options.channel or who.card.split and 1 or 0
		M.play(agent, options.action, channel)
		begin(agent, options, channel)
		who.ready = now + (options.every or 1.5)
	end
end

---------------------------------------------------------------- 双人动作

local pairs_playing = {}
-- 处决、摔跤、拥抱：把 b 摆到 a 面前的固定位置，两人同时播放，期间不受移动影响。
-- options: actions = { a 的动作, b 的动作 }，动作可以是外来生物的，也可以是原版动作名
--          offset = { x, y, z } b 相对 a 的位置，turn 转多少度，seconds 持续多久，done() 结束时调用
function M.pair(a, b, options)
	game.agent_get_position(61, a)
	local base = game.preg[61]
	local other = game.pos.new({ o = vector3.new({ x = base.o.x, y = base.o.y, z = base.o.z }), rot = game.rotation.new(base.rot) })
	local offset = options.offset or { 0, 1, 0 }
	other:move({ x = offset[1], y = offset[2], z = offset[3] })
	other:rotZ(options.turn or 180)
	local entry = { a = a, b = b, at = { base, other }, done = plugin.callback(options.done), ends = getTime() / 1000 + (options.seconds or 3) }
	for i, agent in ipairs({ a, b }) do
		game.agent_set_no_dynamics(agent, 1)
		game.preg[61] = entry.at[i]
		game.agent_set_position(agent, 61)
		local action = options.actions[i]
		local card = M.kind(agent)
		if card and card.ids[action] then M.play(agent, action) else game.agent_set_animation(agent, M.action(action), 0) end
	end
	pairs_playing[#pairs_playing + 1] = entry
	return entry
end

local function keep(entry)
	local over = getTime() / 1000 >= entry.ends
	for i, agent in ipairs({ entry.a, entry.b }) do
		over = over or not (game.agent_is_active(agent)) or not (game.agent_is_alive(agent))
	end
	for i, agent in ipairs({ entry.a, entry.b }) do
		if (game.agent_is_active(agent)) then
			if over then
				game.agent_set_no_dynamics(agent, 0)
				if (game.agent_is_alive(agent)) then M.rest(agent) end
			else
				game.preg[61] = entry.at[i]
				game.agent_set_position(agent, 61)
			end
		end
	end
	return over
end

---------------------------------------------------------------- 接到引擎

local SPAWN, BEFORE, HIT, MOUNT, DISMOUNT = -25, -19, -28, -55, -56
for template = 0, game.getNumTemplates() - 1 do
	game.addTrigger(template, BEFORE, 0, 0, function()
		dressed, strikes, pairs_playing, muted = {}, {}, {}, {}
		field, shells = nil, {}
		for item, card in pairs(mounts) do game.item_set_horse_skeleton_model(item, card.skeleton) end
		for id, troop in pairs(troops) do
			if races[(game.troop_get_type(0, troop))] then
				local taken = unhorse(troop)
				-- 玩家自己和同伴的马放进玩家的行囊
				if troop == PLAYER or (game.troop_is_hero(troop)) and (game.main_party_has_troop(troop)) then
					for _, horse in ipairs(taken) do game.troop_add_item(PLAYER, horse.item, horse.modifier) end
				end
				if #taken > 0 then plugin.log(say("%s 是外来生物，不能骑着马上场，已经拿掉它的马", "%s is an imported creature and cannot spawn on a horse, its horse was removed", id)) end
			end
		end
		return false
	end)
	game.addTrigger(template, SPAWN, 0, 0, function()
		if plugin.settings.automatic then recognise((game.store_trigger_param_1(0))) end
		return false
	end)
	-- 用 fight 说明过打法的生物，引擎按拳头和近战武器判定的伤害不再算。射箭、投掷和坐骑冲撞照旧
	game.addTrigger(template, HIT, 0, 0, function()
		local dealer, item = game.store_trigger_param_2(0), game.reg[0]
		if delivering or not dressed[dealer] or not fights[dressed[dealer].card.name] then return false end
		if (game.agent_is_human(dealer)) and (item < 0 or MELEE[(game.item_get_type(0, item))]) then game.set_trigger_result(0) end
		return false
	end)
	game.addTrigger(template, MOUNT, 0, 0, function()
		seat(game.store_trigger_param_1(0), game.store_trigger_param_2(0))
		return false
	end)
	game.addTrigger(template, DISMOUNT, 0, 0, function()
		unseat(game.store_trigger_param_1(0), game.store_trigger_param_2(0))
		return false
	end)
end
plugin.on_mission_frame(function()
	local now = getTime() / 1000
	field, shells = nil, {}
	for agent, who in pairs(dressed) do
		if (game.agent_is_active(agent)) then
			brawl(agent, who, now)
			if next(listeners) then
				follow(agent, who, 0)
				-- 死后 1 号通道停在原处，不会再换动作，在这里补上结束
				if (game.agent_is_alive(agent)) then
					follow(agent, who, 1)
				elseif who.last[1] then
					local action = who.last[1].action
					who.last[1] = nil
					tell(agent, who.card, action .. ":end", action)
				end
			end
		else
			dressed[agent], strikes[agent], muted[agent] = nil, nil, nil
		end
	end
	for agent, strike in pairs(strikes) do swing(agent, strike) end
	for i = #pairs_playing, 1, -1 do
		if keep(pairs_playing[i]) then
			local done = table.remove(pairs_playing, i).done
			if done then done() end
		end
	end
end)

plugin.provide(M)
plugin.log(say("%d 种生物：%s", "%d creatures: %s", #M.list(), table.concat(M.list(), " ")))
