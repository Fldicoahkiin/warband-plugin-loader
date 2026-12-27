-- 文档用的画面：狐狸和机器人站在一起，机器人拿剑，骑狐狸，一百只狐狸做场景物件。
local creatures, rigs = LOADER.apis.creatures, LOADER.apis.prop_rigs
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local items, n = {}, 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_[%w_]+)")
		if id then items[id], n = n, n + 1 end
	end
	local function ground(x, y)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + y, lab.origin.z
		game.preg[62] = pos
		game.position_set_z_to_ground_level(62)
		return game.preg[62]
	end
	local troops = { robot = 3, fox = 4 }
	local function spawn(name, x, y, turn)
		local troop = troops[name] or 5
		if name then game.troop_set_type(troop, creatures.card(name).race) end
		local pos = ground(x, y)
		pos:rotZ(turn or 0)
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(troop)
		local agent = game.reg[0]
		game.agent_set_team(agent, (game.agent_get_team(0, lab.player)))
		for slot = 0, 7 do
			local own = game.agent_get_item_slot(0, agent, slot)
			if name and own >= 0 then game.agent_unequip_item(agent, own) end
		end
		return agent
	end
	-- 镜头比地面高，斜着看
	local function frame(x, y, distance, height, angle)
		local at = ground(x, y).o
		lab.look(at, distance, height, angle)
		local a = math.rad(angle)
		local under = ground(at.x - lab.origin.x + math.sin(a) * distance, at.y - lab.origin.y + math.cos(a) * distance).o.z
		if lab.camera.o.z < under + 0.6 then lab.look(at, distance, under + height - at.z, angle) end
	end
	local robot, fox
	lab.at(1, function()
		robot = spawn("robot", 0, 9, 180)
		fox = spawn("fox", 1.7, 9.3, 200)
		game.agent_equip_item(robot, items.itm_sword_medieval_c)
		game.agent_set_wielded_item(robot, items.itm_sword_medieval_c)
	end)
	lab.at(2.5, function() frame(0.8, 9, 4.2, 1.5, 190) end)
	lab.at(3, function() lab.shot("0pair") end)
	lab.at(3.2, function()
		creatures.play(fox, "fox_walk")
		creatures.play(robot, "robot_walking")
	end)
	lab.at(3.6, function() lab.shot("1walk") end)
	lab.at(3.8, function() creatures.strike(robot, { action = "robot_punch", bones = { "Palm2.R" }, damage = 0 }) end)
	lab.at(4.1, function() lab.shot("2punch") end)
	lab.at(5, function()
		spawn(nil, 8, 9, 90)
		game.preg[62] = ground(8, 10.5)
		game.set_spawn_position(62)
		game.spawn_horse(items.itm_fox, 0)
		creatures.play(game.reg[0], "fox_walk")
		frame(8, 10.5, 4, 1.5, 120)
	end)
	lab.at(6, function() lab.shot("3mount") end)
	lab.at(6.5, function()
		local kind = 0
		for line in io.lines("../scene_props.txt") do
			local id = line:match("^%s*(spr_[%w_]+)%s")
			if id == "spr_barrier_4m" then break end
			if id then kind = kind + 1 end
		end
		for i = 0, 99 do
			game.preg[62] = ground((i % 10) * 1.8 - 9, 22 + math.floor(i / 10) * 1.8)
			game.set_spawn_position(62)
			game.spawn_scene_prop(kind)
			local rig = rigs.attach(game.reg[0], "fox")
			rig:play("fox_run", { blend = 0, speed = 0.8 + i % 5 * 0.1 })
			rig:seek(i % 7 / 7)
		end
		frame(0, 28, 15, 5, 200)
	end)
	lab.at(7.5, function() lab.shot("4crowd") end)
	lab.at(8, function() lab.done() end)
end
