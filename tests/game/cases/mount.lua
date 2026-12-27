-- 外来骨架的坐骑：换骨架、骑手的位置、能不能跑。
local creatures = dofile("creatures.lua")
return function(lab)
	local card = creatures.load("fox")
	local rider, horse
	local items = {}
	local n = 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_[%w_]+)")
		if id then items[id], n = n, n + 1 end
	end
	local item = items[card.mount]
	lab.log("mount item %d of %d", item, n)
	game.item_set_horse_skeleton_model(item, card.skeleton)
	lab.at(1, function()
		game.troop_set_type(3, 0)
		game.troop_clear_inventory(3)
		game.troop_add_item(3, item, 0)
		game.troop_equip_items(3)
		local pos = game.preg[61]
		pos.o.x, pos.o.y = lab.origin.x, lab.origin.y + 6
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(3)
		rider = game.reg[0]
		horse = game.agent_get_horse(0, rider)
		lab.log("rider %d horse %d", rider, horse)
		if horse >= 0 then creatures.dress(horse, "fox") end
	end)
	lab.at(3, function() game.agent_get_position(61, rider); lab.look(game.preg[61].o, 5, 1.5, 90) end)
	lab.at(3.6, function()
		lab.check("has a mount", horse >= 0)
		lab.shot("stand")
		game.agent_get_position(61, horse)
		local ground = game.preg[61].o.z
		game.agent_get_bone_position(63, rider, 0, 1)
		lab.log("rider pelvis %.2f m above the ground", game.preg[63].o.z - ground)
	end)
	lab.at(4, function()
		game.agent_get_position(61, horse)
		local pos = game.preg[61]
		lab.start = pos.o
		pos.o.x = pos.o.x + 25
		game.preg[66] = pos
		game.agent_set_scripted_destination(rider, 66, 1)
	end)
	lab.at(5.6, function() game.agent_get_position(61, rider); lab.look(game.preg[61].o, 6, 1.5, 0) end)
	lab.at(5.8, function() lab.shot("ride") end)
	lab.at(8, function()
		game.agent_get_position(61, horse)
		local moved = game.preg[61].o:dist(lab.start)
		lab.log("rode %.2f m in 4 s", moved)
		lab.check("rides", moved > 3, moved)
		lab.done()
	end)
end
