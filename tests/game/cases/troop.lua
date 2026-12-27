-- 一个原版骑兵兵种长期换成外来种族：不带马上场，穿戴自己的装备，按引擎的 AI 走过去打人。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local hits, robot, man, from = 0, nil, nil, nil
	game.addTrigger(lab.config.template, -28, 0, 0, function()
		local victim, dealer = game.store_trigger_param_1(0), game.store_trigger_param_2(0)
		if robot and dealer == robot then
			hits = hits + 1
			lab.log("hits agent %d for %d", victim, (game.store_trigger_param_3(0)))
		end
		return false
	end)
	local function spawn(troop, y, team)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x, lab.origin.y + y, lab.origin.z
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(troop)
		local agent = game.reg[0]
		game.agent_set_team(agent, team)
		return agent
	end
	local function place(agent)
		game.agent_get_position(61, agent)
		return game.preg[61].o.x, game.preg[61].o.y
	end
	creatures.fight("robot", { action = "robot_punch", bones = { "Palm2.R" }, weapon = true, radius = 0.2, from = 0.1, to = 0.9 })
	lab.at(1, function()
		game.team_set_relation(5, 4, -1)
		game.team_set_relation(4, 5, -1)
		robot, man = spawn(TROOP, 8, 4), spawn(38, 22, 5)
		lab.check("comes as a robot", creatures.kind(robot) and creatures.kind(robot).name == "robot")
		lab.check("comes on foot", (game.agent_get_horse(0, robot)) < 0)
		local worn = 0
		for slot = 5, 7 do if (game.agent_get_item_slot(0, robot, slot)) >= 0 then worn = worn + 1 end end
		lab.check("comes without human armour", worn == 0, worn)
		from = { place(robot) }
	end)
	lab.at(1.2, function() game.agent_set_hit_points(man, 100, 0) end)
	lab.at(2, function() lab.check("comes armed", (game.agent_get_wielded_item(0, robot, 0)) >= 0, (game.agent_get_wielded_item(0, robot, 0))) end)
	lab.at(3, function()
		game.agent_get_position(61, robot)
		lab.look(game.preg[61].o, 5, 1.6, 120)
	end)
	lab.at(3.3, function() lab.shot("0walks") end)
	lab.at(5, function()
		local x, y = place(robot)
		local gone = math.sqrt((x - from[1]) ^ 2 + (y - from[2]) ^ 2)
		lab.check("goes for an enemy by itself", gone > 4, gone)
	end)
	lab.frame(function()
		if hits > 0 and not lab.struck then
			lab.struck = true
			game.agent_get_position(61, robot)
			lab.look(game.preg[61].o, 4, 1.6, 90)
			lab.shot("1strikes")
		end
	end)
	local watch = 5
	lab.frame(function()
		if robot and lab.time > watch then
			watch = watch + 1
			game.agent_get_position(61, robot)
			game.agent_get_position(62, man)
			lab.log("%.2f m apart, %s %s, %d hits", game.preg[61].o:dist(game.preg[62].o), tostring((creatures.playing(robot, 0))), tostring((creatures.playing(robot, 1))), hits)
		end
	end)
	lab.at(16, function()
		lab.check("strikes by itself", hits > 0, hits)
		lab.done()
	end)
end
