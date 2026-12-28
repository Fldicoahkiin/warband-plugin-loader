-- 外来种族和坐骑自己走路，和原版的人、马同时出发，比谁走了多远。再看脚本按住和交还动作。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local items, n = {}, 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_[%w_]+)")
		if id then items[id], n = n, n + 1 end
	end
	local fox = creatures.card("fox")
	game.item_set_horse_skeleton_model(items[fox.mount], fox.skeleton)
	local function spawn(name, x, y, horse)
		game.troop_clear_inventory(3)
		if horse then game.troop_add_item(3, horse, 0) end
		game.troop_equip_items(3)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + y, lab.origin.z
		game.preg[62] = pos
		game.set_spawn_position(62)
		if name then return creatures.spawn(name, 3) end
		game.spawn_agent(3)
		return game.reg[0]
	end
	-- 位置要取成数字：game.preg 读出的坐标表会被后面的赋值共用
	local function along(agent)
		game.agent_get_position(61, agent)
		return game.preg[61].o.y - lab.origin.y
	end
	local function go(agent, x, y)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + y, lab.origin.z
		game.preg[61] = pos
		game.agent_set_scripted_destination(agent, 61, 1)
	end

	local all = {}
	lab.at(1, function()
		for i, kind in ipairs({
			{ "man" }, { "fox", "fox" }, { "robot", "robot" }, { "soldier", "soldier" }, { "xbot", "xbot" },
			{ "horse", nil, items.itm_saddle_horse }, { "fox mount", nil, items[fox.mount] },
		}) do
			local one = { name = kind[1], x = i * 3 - 12, used = {} }
			one.agent = spawn(kind[2], one.x, 4, kind[3])
			local horse = game.agent_get_horse(0, one.agent)
			one.body = horse >= 0 and horse or one.agent
			all[kind[1]], all[i] = one, one
		end
	end)
	lab.at(2, function()
		for _, one in ipairs(all) do
			go(one.agent, one.x, 60)
		end
	end)
	lab.frame(function()
		if lab.time < 2 or lab.time > 7 then return end
		for _, one in ipairs(all) do
			local action = creatures.kind(one.body) and creatures.playing(one.body)
			if action then one.used[action] = true end
		end
	end)
	lab.at(4.5, function() lab.look({ x = lab.origin.x, y = lab.origin.y + 10, z = lab.origin.z }, 12, 3, 60) end)
	lab.at(5, function() lab.shot("0going") end)
	-- 随机地图上有树和石头，所以比较每个人最快的一秒，不看总共走了多远
	for second = 2, 7 do
		lab.at(second + 0.001, function()
			for _, one in ipairs(all) do
				local now = along(one.body)
				one.best = math.max(one.best or 0, now - (one.last or now))
				one.last = now
			end
		end)
	end
	lab.at(7.1, function()
		for _, one in ipairs(all) do one.gone = one.best end
		for _, one in ipairs(all) do
			local used = {}
			for action in pairs(one.used) do used[#used + 1] = action end
			table.sort(used)
			lab.log("%s ran %.1f m in its best second, %s", one.name, one.gone, table.concat(used, " "))
			local own = one.name == "fox mount" and all.horse or all.man
			if one ~= own and one.name ~= "horse" then
				local card = creatures.kind(one.body)
				lab.check(one.name .. " keeps up with " .. own.name, own.gone > 2 and one.gone > own.gone * 0.8, string.format("%.1f of %.1f", one.gone, own.gone))
				lab.check(one.name .. " uses its own walk", one.used[card.uses.walk] or one.used[card.uses.run], table.concat(used, " "))
			end
		end
	end)

	-- 循环的非走路动作会让它停下，rest 以后接着走
	local robot
	lab.at(7.2, function()
		robot = all.robot.agent
		creatures.play(robot, "robot_wave")
	end)
	local mark
	lab.at(7.9, function() mark = along(robot) end)
	lab.at(8.7, function()
		lab.check("stops to wave", math.abs(along(robot) - mark) < 0.3 and (creatures.playing(robot)) == "robot_wave", along(robot) - mark)
		creatures.rest(robot)
	end)
	lab.at(9.3, function() mark = along(robot) end)
	lab.at(10.3, function() lab.check("walks on after rest", along(robot) - mark > 1, along(robot) - mark) end)

	-- 攻击播完自己回到走路
	lab.at(10.4, function() creatures.strike(all.soldier.agent, { action = "soldier_run", bones = {}, damage = 0, from = 0, to = 0.5 }) end)
	lab.at(11.5, function() mark = along(all.soldier.agent) end)
	lab.at(12.5, function() lab.check("walks on after a strike", along(all.soldier.agent) - mark > 1, along(all.soldier.agent) - mark) end)

	-- 站着的时候按住走路动作，原地走，直到 rest
	local still, seen = nil, {}
	lab.at(12.6, function()
		still = spawn("fox", 4, -6, items[fox.mount])
		game.agent_clear_scripted_mode(still)
		-- 骑兵变成生物时不带马，马还留在兵种身上
		lab.check("a hero comes on foot", (game.agent_get_horse(0, still)) < 0 and (game.troop_get_inventory_slot(0, 3, 8)) == items[fox.mount])
		local knight, n = nil, 0
		for line in io.lines("../troops.txt") do
			local id = line:match("^%s*(trp_[%w_]+)")
			if id == "trp_swadian_knight" then knight = n end
			if id then n = n + 1 end
		end
		game.set_spawn_position(62)
		local walker = creatures.spawn("robot", knight)
		game.set_spawn_position(62)
		game.spawn_agent(knight)
		local rider = game.reg[0]
		lab.check("a horseman comes on foot", (game.agent_get_horse(0, walker)) < 0 and (game.agent_get_horse(0, rider)) >= 0, tostring((game.agent_get_horse(0, rider))))
		for _, agent in ipairs({ walker, rider, (game.agent_get_horse(0, rider)) }) do game.agent_fade_out(agent) end
	end)
	lab.at(13.2, function() creatures.play(still, "fox_walk") end)
	lab.frame(function()
		if still and lab.time > 13.4 and lab.time < 14.6 then seen[tostring((creatures.playing(still)))] = true end
	end)
	lab.at(14.7, function()
		lab.check("keeps the action it was given", seen.fox_walk and next(seen, next(seen)) == nil)
		creatures.rest(still)
	end)
	lab.at(15.4, function() lab.check("stands after rest", (creatures.playing(still)) == fox.uses.stand, tostring((creatures.playing(still)))) end)

	-- 先播死亡动作，随后引擎的布娃娃接管，两只都应当躺在地上
	local function height(agent, bone)
		game.agent_get_position(61, agent)
		local ground = game.preg[61].o.z
		return creatures.bone(agent, bone).o.z - ground
	end
	local tall = {}
	lab.at(15.6, function()
		tall.robot, tall.fox = height(robot, "Head"), height(still, "b_Head_05")
		game.agent_deliver_damage_to_agent(lab.player, robot, 1000)
		game.agent_deliver_damage_to_agent(lab.player, still, 1000)
	end)
	lab.at(15.8, function() lab.check("plays its own death", (creatures.playing(robot)) == "robot_death", tostring((creatures.playing(robot)))) end)
	lab.at(18, function()
		local now = { robot = height(robot, "Head"), fox = height(still, "b_Head_05") }
		for name, before in pairs(tall) do lab.check(name .. " lies down", now[name] < before * 0.6, string.format("%.2f of %.2f", now[name], before)) end
		game.agent_get_position(61, robot)
		lab.look(game.preg[61].o, 4, 1.8, 90)
	end)
	lab.at(18.3, function() lab.shot("1down") end)
	lab.at(18.5, function()
		game.agent_get_position(61, still)
		lab.look(game.preg[61].o, 4, 1.8, 90)
	end)
	lab.at(18.8, function() lab.shot("2down") end)
	lab.at(19, function() lab.done() end)
end
