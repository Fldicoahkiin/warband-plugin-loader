-- 引擎自己的近战用外来动作能不能打中人。原版的人做对照，每个对手是一个站着不动、不会死的靶子。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local items, n = {}, 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_[%w_]+)")
		if id then items[id], n = n, n + 1 end
	end
	local list, troop = {}, 2
	game.addTrigger(lab.config.template, -28, 0, 0, function()
		local victim, dealer, damage = game.store_trigger_param_1(0), game.store_trigger_param_2(0), game.store_trigger_param_3(0)
		for _, one in ipairs(list) do
			if one.agent == dealer and victim ~= dealer then one.hits, one.damage = one.hits + 1, one.damage + damage end
		end
		return false
	end)
	local function spawn(race, x, y, turn, team)
		troop = troop + 1
		game.troop_set_type(troop, race)
		game.troop_clear_inventory(troop)
		game.troop_equip_items(troop)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + y, lab.origin.z
		pos:rotZ(turn)
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(troop)
		local agent = game.reg[0]
		game.agent_set_team(agent, team)
		for slot = 0, 3 do
			local item = game.agent_get_item_slot(0, agent, slot)
			if item >= 0 then game.agent_unequip_item(agent, item) end
		end
		return agent
	end
	lab.at(1, function()
		local all = {}
		for _, name in ipairs(creatures.list()) do all[name] = creatures.card(name).race end
		local kinds = { { "man with a sword", 0, true }, { "man", 0 } }
		if all.robot then kinds[#kinds + 1] = { "robot with a sword", all.robot, true }; kinds[#kinds + 1] = { "robot", all.robot } end
		if all.fox then kinds[#kinds + 1] = { "fox", all.fox } end
		-- 没有设过关系的队伍互相为敌，所以和玩家两边都设成友好
		local own, other = 4, 5
		for _, team in ipairs({ own, other }) do
			for player = 0, 3 do
				game.team_set_relation(team, player, 1)
				game.team_set_relation(player, team, 1)
			end
		end
		game.team_set_relation(own, other, -1)
		game.team_set_relation(other, own, -1)
		for i, kind in ipairs(kinds) do
			local x = i * 7 - 21
			local one = { name = kind[1], hits = 0, damage = 0, swings = 0 }
			one.agent, one.post = spawn(kind[2], x, 6, 0, own), spawn(0, x, 7.6, 180, other)
			if kind[3] then
				game.agent_equip_item(one.agent, items.itm_sword_medieval_c)
				game.agent_set_wielded_item(one.agent, items.itm_sword_medieval_c)
			end
			game.agent_ai_set_always_attack_in_melee(one.agent, 1)
			game.agent_set_no_dynamics(one.post, 1)
			one.home = x
			list[i] = one
		end
	end)
	-- 后半段用 fight 说明打法，靶子掉血的次数应当等于脚本判定的次数
	local script, drops = {}, {}
	local function count(attacker) script[attacker] = (script[attacker] or 0) + 1 end
	lab.at(20.5, function()
		local function fight(name, action, bones)
			local known = pcall(creatures.card, name)
			if not known or not creatures.card(name).ids[action] then return end
			creatures.fight(name, { action = action, bones = bones, radius = 0.4, damage = 15, every = 1, from = 0.1, to = 0.9, hit = function(victim)
				for _, one in ipairs(list) do if one.post == victim then count(one.agent) end end
			end })
		end
		fight("robot", "robot_punch", { "Palm2.R", "Palm2.L", "LowerArm.R", "LowerArm.L" })
		fight("fox", "fox_bite", { "b_Head_05" })
	end)
	lab.frame(function()
		for _, one in ipairs(list) do
			if (game.agent_is_alive(one.post)) then
				if lab.time > 20.5 and game.store_agent_hit_points(0, one.post, 0) < 100 then drops[one.agent] = (drops[one.agent] or 0) + 1 end
				game.agent_set_hit_points(one.post, 100, 0)
			end
			local now = game.agent_get_attack_action(0, one.agent)
			if now == 2 and one.last ~= 2 then one.swings = one.swings + 1 end
			one.last = now
		end
	end)
	local watch = 21
	lab.frame(function()
		if lab.time < watch or lab.over then return end
		watch = watch + 0.5
		local out = {}
		for _, one in ipairs(list) do
			if creatures.kind(one.agent) then
				game.agent_get_position(61, one.agent)
				game.agent_get_position(62, one.post)
				local a, b = game.preg[61], game.preg[62]
				local x, y = b.o.x - a.o.x, b.o.y - a.o.y
				local away = math.sqrt(x * x + y * y)
				local action, progress = creatures.playing(one.agent, creatures.kind(one.agent).split and 1 or 0)
				out[#out + 1] = string.format("%s %.2f m facing %.2f %s %.2f, %d near", one.name, away, (x * a.rot.f.x + y * a.rot.f.y) / away, tostring(action), progress, (game.agent_ai_get_num_cached_enemies(0, one.agent)))
			end
		end
		lab.log("%s", table.concat(out, " | "))
	end)
	lab.at(20, function()
		for _, one in ipairs(list) do lab.log("%s: %d swings, %d hits, %d damage", one.name, one.swings, one.hits, one.damage) end
		-- 引擎的近战按手判定，狐狸用嘴咬，要用 fight 说明
		for _, one in ipairs(list) do if one.name ~= "fox" then lab.check(one.name .. " attacks by itself", one.swings > 0, one.swings) end end
	end)
	lab.at(35, function()
		for _, one in ipairs(list) do
			if creatures.kind(one.agent) and script[one.agent] then
				local wounds = drops[one.agent] or 0
				lab.check(one.name .. " hurts only through its own bones", wounds > 0 and wounds == script[one.agent], wounds .. " of " .. script[one.agent])
			end
		end
		if pcall(creatures.card, "fox") and creatures.card("fox").ids.fox_bite then lab.check("the fox bites", script[list[#list].agent] ~= nil, tostring(script[list[#list].agent])) end
		lab.done()
	end)
end
