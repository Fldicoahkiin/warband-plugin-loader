-- 玩家自己是外来生物：按攻击键用自己的动作打中人，上场以后再骑上马。同伴的马放回玩家的行囊。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local items, n = {}, 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_[%w_]+)")
		if id then items[id], n = n, n + 1 end
	end
	local swung, hits, man, horse = false, 0, nil, nil
	game.addTrigger(lab.config.template, -28, 0, 0, function()
		if game.store_trigger_param_2(0) == lab.player and game.store_trigger_param_1(0) == man then hits = hits + 1 end
		return false
	end)
	lab.check("the player is a robot", creatures.kind(lab.player) and creatures.kind(lab.player).name == "robot")
	local function carried(item)
		for slot = 0, (game.troop_get_inventory_capacity(0, 0)) - 1 do
			if game.troop_get_inventory_slot(0, 0, slot) == item then return true end
		end
		return false
	end
	lab.check("the horse of the companion is in the inventory", carried(items.itm_hunter) and (game.troop_get_inventory_slot(0, TROOP, 8)) < 0)
	-- 同伴站在面前时，按 F 是交谈
	lab.at(0.3, function()
		for agent in game.agentsI() do
			if agent ~= lab.player and (game.agent_is_human(agent)) and game.agent_get_troop_id(0, agent) == TROOP then game.agent_fade_out(agent) end
		end
	end)
	-- 站在玩家正前方，不动也不死
	lab.at(0.5, function()
		game.team_set_relation(5, (game.agent_get_team(0, lab.player)), -1)
		game.team_set_relation((game.agent_get_team(0, lab.player)), 5, -1)
		game.agent_get_position(61, lab.player)
		local pos = game.preg[61]
		pos:move({ x = 0, y = 1.3, z = 0 })
		pos:rotZ(180)
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(38)
		man = game.reg[0]
		game.agent_set_team(man, 5)
		game.agent_set_no_dynamics(man, 1)
		game.agent_set_wielded_item(lab.player, items.itm_sword_medieval_c)
	end)
	-- 同伴和玩家在同一边，但这个队伍的敌人可能来帮忙，让玩家不死
	lab.frame(function()
		game.agent_set_hit_points(lab.player, 100, 0)
		if man and (game.agent_is_alive(man)) then game.agent_set_hit_points(man, 100, 0) end
		if (creatures.playing(lab.player, 1)) == "robot_punch" and game.agent_get_attack_action(0, lab.player) == 2 then swung = true end
	end)
	for i = 0, 5 do lab.at(1.5 + i, function() lab.click(0.5, 0.5) end) end
	lab.at(2, function() lab.shot("0swing") end)
	lab.at(8, function()
		lab.check("the attack button swings", swung)
		lab.check("and hits", hits > 0, hits)
		game.agent_deliver_damage_to_agent(lab.player, man, 1000)
		man = nil
		game.agent_get_position(61, lab.player)
		local pos = game.preg[61]
		pos:move({ x = 0, y = 1.5, z = 0 })
		pos:rotZ(90)
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_horse(items.itm_saddle_horse, 0)
		horse = game.reg[0]
	end)
	lab.at(9.5, function() game.agent_set_horse(lab.player, horse) end)
	lab.at(8.6, function() lab.shot("2horse") end)
	lab.at(14, function()
		lab.log("player alive %s", tostring((game.agent_is_alive(lab.player))))
		lab.check("mounts a horse", (game.agent_get_horse(0, lab.player)) == horse, (game.agent_get_horse(0, lab.player)))
		lab.log("rides with %s", tostring((creatures.playing(lab.player))))
		lab.shot("1mounted")
	end)
	lab.at(15, function()
		lab.check("and stays alive", (game.agent_is_alive(lab.player)))
		lab.done()
	end)
end
