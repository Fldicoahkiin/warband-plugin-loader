-- 战斗中改兵种的种族，场上已有的人会怎样；再给他换一件装备。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local items, n = {}, 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_[%w_]+)")
		if id then items[id], n = n, n + 1 end
	end
	local function spawn(troop, x, race)
		game.troop_set_type(troop, race)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + 7, lab.origin.z
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(troop)
		return game.reg[0]
	end
	local man, robot
	lab.at(1, function()
		man, robot = spawn(3, -1.5, 0), spawn(4, 1.5, creatures.card("robot").race)
		lab.look({ x = lab.origin.x, y = lab.origin.y + 7, z = lab.origin.z }, 4.5, 1.4, 180)
	end)
	lab.at(2, function()
		for _, troop in ipairs({ 3, 4 }) do game.troop_set_type(troop, creatures.card("fox").race) end
		for i, agent in ipairs({ man, robot }) do
			local pos = game.pos.new()
			pos.o.x, pos.o.y, pos.o.z = lab.origin.x + i * 3 - 4.5, lab.origin.y + 12, lab.origin.z
			game.preg[61] = pos
			game.agent_set_scripted_destination(agent, 61, 1)
		end
	end)
	lab.at(6, function()
		lab.check("both live on after the race of their troop changed", (game.agent_is_alive(man)) and (game.agent_is_alive(robot)))
		game.agent_get_position(61, man)
		lab.look(game.preg[61].o, 5, 1.4, 180)
	end)
	lab.at(6.3, function() lab.shot("0changed") end)
	lab.at(6.5, function()
		for _, agent in ipairs({ man, robot }) do game.agent_equip_item(agent, items.itm_kettle_hat) end
	end)
	lab.at(7.5, function() lab.shot("1equipped") end)
	lab.at(8, function()
		lab.check("and after they got a helmet", (game.agent_is_alive(man)) and (game.agent_is_alive(robot)))
		lab.done()
	end)
end
