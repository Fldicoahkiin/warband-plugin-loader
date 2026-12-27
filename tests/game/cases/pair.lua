-- 双人动作、关掉一根骨头的受击，以及示例插件。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local function spawn(troop, x, y)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + y, lab.origin.z
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(troop)
		return game.reg[0]
	end
	local fox, man, finished
	lab.at(1, function()
		game.troop_set_type(3, creatures.card("fox").race)
		fox, man = spawn(3, 0, 7), spawn(38, 6, 12)
		game.agent_set_team(fox, (game.agent_get_team(0, lab.player)))
		game.agent_set_team(man, (game.agent_get_team(0, lab.player)))
	end)
	-- 狐狸面前一米处，两人面对面
	lab.at(2, function()
		creatures.pair(fox, man, {
			actions = { "fox_survey", "stand" }, offset = { 0, 1.2, 0 }, turn = 180, seconds = 2,
			done = function() finished = lab.time end,
		})
		game.agent_get_position(61, fox)
		lab.look(game.preg[61].o, 4, 1.4, 90)
	end)
	lab.at(3, function()
		game.agent_get_position(61, fox)
		game.agent_get_position(62, man)
		local a, b = game.preg[61], game.preg[62]
		local gap, facing = a.o:dist(b.o), a.rot.f:dot(b.rot.f)
		lab.log("gap %.3f, facing %.3f", gap, facing)
		lab.check("held in place face to face", math.abs(gap - 1.2) < 0.1 and facing < -0.99, gap)
		lab.check("plays the shared action", (creatures.playing(fox)) == "fox_survey", tostring((creatures.playing(fox))))
		lab.shot("pair")
	end)
	lab.at(4.5, function() lab.check("ends once the time is over", finished and finished > 3 and finished < 4.3, tostring(finished)) end)

	-- 胶囊的数量随开关变化，关掉以后这根骨头打不中
	lab.at(4.7, function()
		local all = #creatures.capsules(fox)
		creatures.set_hit(fox, "b_Head_05", false)
		local less = creatures.capsules(fox)
		local gone = true
		for _, capsule in ipairs(less) do gone = gone and capsule.id ~= creatures.card("fox").bones.b_Head_05.id end
		lab.check("one capsule off", #less == all - 1 and gone, #less)
		local head = creatures.ends(fox, creatures.card("fox").bones.b_Head_05)
		local span = { head[1], head[2], radius = 0.01 }
		local who, bone = creatures.reach({ span }, { only = function(agent) return agent == fox end })
		lab.log("reach at the head while off: %s bone %s", tostring(who), tostring(bone))
		lab.check("the head cannot be hit", bone ~= creatures.card("fox").bones.b_Head_05.id)
		creatures.set_hit(fox, "b_Head_05", true)
		who, bone = creatures.reach({ span }, { only = function(agent) return agent == fox end })
		lab.check("and can again", bone == creatures.card("fox").bones.b_Head_05.id, tostring(bone))
	end)

	-- 示例：狐狸跟随玩家、扑咬靠近的敌人
	local friend = LOADER.apis.fox_friend
	local enemy, hp
	lab.at(5, function()
		lab.check("examples loaded", friend ~= nil and LOADER.apis.kill_counter ~= nil, (LOADER.why.fox_friend or "") .. (LOADER.why.kill_counter or ""))
		lab.key(0x25)
	end)
	lab.at(5.6, function()
		lab.check("K calls the fox", friend.agent() ~= nil, tostring(friend.agent()))
		local mount = friend.mount()
		lab.check("a mount to ride", mount and not (game.agent_is_human(mount)) and creatures.kind(mount) ~= nil, tostring(mount))
	end)
	lab.at(5.8, function()
		game.agent_get_position(61, friend.agent())
		local pos = game.preg[61]
		pos:move({ x = 0, y = 5, z = 0 })
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(15)
		enemy = game.reg[0]
		game.team_set_relation(6, (game.agent_get_team(0, friend.agent())), -1)
		game.team_set_relation((game.agent_get_team(0, friend.agent())), 6, -1)
		game.agent_set_team(enemy, 6)
		hp = game.store_agent_hit_points(0, enemy, 1)
	end)
	local watch = 6
	lab.frame(function()
		local own = friend and friend.agent()
		if not own or not enemy or lab.time < watch then return end
		watch = lab.time + 0.5
		game.agent_get_position(61, own)
		game.agent_get_position(62, enemy)
		local head = creatures.bone(own, "b_Head_05")
		lab.log("fox %s at %.2f m, head %.2f m, enemy team %d, hostile %s", tostring((creatures.playing(own))), game.preg[61].o:dist(game.preg[62].o),
			head.o:dist(game.preg[62].o), (game.agent_get_team(0, enemy)), tostring((game.teams_are_enemies((game.agent_get_team(0, own)), 6))))
	end)
	lab.at(8, function()
		game.agent_get_position(61, friend.agent() or fox)
		lab.look(game.preg[61].o, 5, 1.6, 60)
	end)
	lab.at(8.5, function() lab.shot("friend") end)
	lab.at(12, function()
		local left = (game.agent_is_alive(enemy)) and game.store_agent_hit_points(0, enemy, 1) or 0
		lab.log("enemy hp %d -> %d", hp, left)
		lab.check("the fox bites the enemy", left < hp, left)
		lab.done()
	end)
end
