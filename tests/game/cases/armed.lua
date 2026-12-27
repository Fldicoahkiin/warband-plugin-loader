-- 人形的外来骨架拿引擎发的武器、戴头盔，边走边挥手；坐骑在坡上走。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local items, n = {}, 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_[%w_]+)")
		if id then items[id], n = n, n + 1 end
	end
	local names, agents = { "robot", "soldier", "xbot" }, {}
	-- 换装备时引擎按兵种的种族重建外形，所以每种生物单独用一个兵种，种族不再改回去
	local function spawn(name, troop, x, y)
		game.troop_set_type(troop, creatures.card(name).race)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + y, lab.origin.z
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(troop)
		local agent = game.reg[0]
		game.agent_set_team(agent, (game.agent_get_team(0, lab.player)))
		return agent
	end
	lab.at(1, function()
		for i, name in ipairs(names) do
			local agent = spawn(name, i + 2, i * 2.2 - 4.4, 8)
			agents[name] = agent
			for slot = 0, 5 do
				local own = game.agent_get_item_slot(0, agent, slot)
				if own >= 0 then game.agent_unequip_item(agent, own) end
			end
			game.agent_equip_item(agent, items.itm_sword_medieval_c)
			game.agent_set_wielded_item(agent, items.itm_sword_medieval_c)
			game.agent_equip_item(agent, items.itm_guard_helmet or items.itm_kettle_hat)
			local card = creatures.card(name)
			lab.log("%s: split %s, right point %s", name, tostring(card.split), tostring(card.bones.point_right and card.bones.point_right.id))
			lab.check(name .. " has the engine's bone numbers", (card.bones.point_right or {}).id == 19 and (card.bones.point_left or {}).id == 14)
		end
		lab.look({ x = lab.origin.x, y = lab.origin.y + 8, z = lab.origin.z }, 5.5, 1.4, 0)
	end)
	lab.at(2.5, function() lab.shot("0stand") end)
	lab.at(2.8, function()
		game.agent_get_position(61, agents.soldier)
		lab.look(game.preg[61].o, 2.6, 1.5, 35)
	end)
	lab.at(3.2, function() lab.shot("1close") end)

	-- 上半身换一个动作，腿继续走
	lab.at(3.5, function()
		game.agent_get_position(61, agents.robot)
		local pos = game.preg[61]
		pos:move({ x = 0, y = 12, z = 0 })
		game.preg[62] = pos
		game.agent_set_scripted_destination(agents.robot, 62, 1)
		creatures.play(agents.robot, "robot_walking", 0)
	end)
	local before
	lab.at(4, function()
		before = (creatures.playing(agents.robot, 0))
		creatures.strike(agents.robot, { action = "robot_punch", bones = { "Palm2.R" }, damage = 0, from = 0.1, to = 0.9 })
	end)
	lab.at(4.35, function()
		local legs, arms = (creatures.playing(agents.robot, 0)), (creatures.playing(agents.robot, 1))
		lab.log("legs %s, arms %s", tostring(legs), tostring(arms))
		lab.check("walks and punches at once", arms == "robot_punch" and legs ~= "robot_punch", tostring(legs))
		game.agent_get_position(61, agents.robot)
		lab.look(game.preg[61].o, 4, 1.4, 90)
	end)
	lab.at(4.5, function() lab.shot("2both") end)

	-- 坐骑沿坡走一段
	local horse, rider
	lab.at(6, function()
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + 8, lab.origin.y + 6, lab.origin.z
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_horse(creatures.card("fox").mount and items[creatures.card("fox").mount], 0)
		horse = game.reg[0]
	end)
	local low, high = math.huge, -math.huge
	lab.at(6.5, function()
		game.agent_get_position(61, horse)
		local pos = game.preg[61]
		pos.o.y = pos.o.y + 25
		game.preg[62] = pos
		game.agent_set_scripted_destination(horse, 62, 1)
	end)
	lab.frame(function()
		if horse and lab.time > 6.5 and lab.time < 14 and (game.agent_is_active(horse)) then
			game.agent_get_position(61, horse)
			low, high = math.min(low, game.preg[61].o.z), math.max(high, game.preg[61].o.z)
			if math.floor(lab.time * 10) % 5 == 0 then lab.look(game.preg[61].o, 5, 1.6, 90) end
		end
	end)
	lab.at(10, function() lab.shot("3slope") end)
	lab.at(14, function()
		lab.log("walked over %.1f m of height", high - low)
		for _, name in ipairs(names) do lab.check(name .. " alive", (game.agent_is_alive(agents[name]))) end
		lab.check("mount alive", (game.agent_is_alive(horse)))
		lab.done()
	end)
end
