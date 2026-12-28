-- 外来生物和人打起来：引擎自己的攻击算不算数、插件的爪击判定、事件和受击骨骼。
local creatures = LOADER.apis.creatures
return function(lab)
	local fox, robot, man
	local dealt = {}
	local events = {}
	game.set_fixed_point_multiplier(1000)
	game.addTrigger(lab.config.template, -28, 0, 0, function()
		local victim, dealer, damage, bone = game.store_trigger_param_1(0), game.store_trigger_param_2(0), game.store_trigger_param_3(0), game.store_trigger_param(0, 4)
		dealt[#dealt + 1] = { victim = victim, dealer = dealer, damage = damage, bone = bone }
		if #dealt < 25 then lab.log("hit: dealer %d victim %d damage %d bone %d", dealer, victim, damage, bone) end
		return false
	end)
	local function spawn(troop, x, y, team)
		local pos = game.preg[61]
		pos.o.x, pos.o.y = lab.origin.x + x, lab.origin.y + y
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(troop)
		local agent = game.reg[0]
		game.agent_set_team(agent, team)
		return agent
	end
	lab.at(1, function()
		game.team_set_relation(5, 4, -1)
		game.troop_set_type(3, creatures.card("robot").race)
		robot = spawn(3, 0, 8, 4)
		man = spawn(38, 0, 9.4, 5)
		game.agent_ai_set_always_attack_in_melee(man, 1)
		lab.log("robot %d man %d, robot is %s", robot, man, tostring(creatures.kind(robot) and creatures.kind(robot).name))
		lab.check("dressed on spawn", creatures.kind(robot) ~= nil)
		lab.look({ x = lab.origin.x, y = lab.origin.y + 8.7, z = lab.origin.z }, 5, 1.5, 90)
	end)
	creatures.on("robot", "robot_punch:start", function() events[#events + 1] = "start" end)
	creatures.on("robot", "robot_punch:end", function() events[#events + 1] = "end" end)
	local first
	lab.at(1.6, function()
		game.agent_set_hit_points(man, 100, 0)
		creatures.strike(robot, {
			action = "robot_punch", bones = { "Palm2.R", "Palm2.L", "LowerArm.R", "LowerArm.L" }, damage = 70, radius = 0.6, from = 0.1, to = 0.95,
			hit = function(victim, bone)
				first = { victim = victim, bone = bone, hp = (game.store_agent_hit_points(0, victim, 1)) }
			end,
		})
	end)
	lab.at(1.95, function() lab.shot("punch") end)
	lab.at(3, function()
		lab.check("claw hits", first and first.victim == man, first and first.bone)
		local left = game.store_agent_hit_points(0, man, 1)
		lab.log("man hp %d -> %d", first and first.hp or -1, left)
		lab.check("claw hurts", first and left < first.hp)
	end)
	-- 让人自由攻击机器人，看引擎的命中能不能认出外来骨架的骨骼
	lab.at(5, function() lab.shot("melee") end)
	lab.at(12, function()
		local by_man, by_robot, bones = 0, 0, {}
		for _, hit in ipairs(dealt) do
			if hit.dealer == man then by_man = by_man + 1; bones[hit.bone] = true end
			if hit.dealer == robot then by_robot = by_robot + 1 end
		end
		local list = {}
		for bone in pairs(bones) do list[#list + 1] = tostring(creatures.card("robot").names[bone] or bone) end
		lab.log("hits by man %d on bones [%s], by robot %d, robot hp %d", by_man, table.concat(list, " "), by_robot, (game.store_agent_hit_points(0, robot, 1)))
		lab.check("weapons hit the creature", by_man > 0, by_man)
		lab.log("events %s", table.concat(events, " "))
		lab.check("events", table.concat(events, " "):find("start end", 1, true) ~= nil)
		lab.done()
	end)
end
