-- 外来模型的表情：按形变帧变形，同时照常播放骨骼动作。
local creatures = dofile("creatures.lua")
return function(lab)
	local card = creatures.load("robot")
	local agent
	lab.at(1, function()
		game.troop_set_type(3, card.race)
		local pos = game.preg[61]
		pos.o.x, pos.o.y = lab.origin.x, lab.origin.y + 6
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(3)
		agent = game.reg[0]
		creatures.dress(agent, "robot")
		lab.look(pos.o, 3, 1.6, 0)
	end)
	lab.at(3, function() lab.shot("0rest") end)
	local t = 3.5
	for name, frame in pairs(card.shapes or {}) do
		lab.at(t, function()
			lab.log("shape %s at %d", name, frame)
			for part = 0, 12 do pcall(game.agent_body_meta_mesh_set_vertex_keys_time_point, agent, part, frame) end
		end)
		lab.at(t + 0.6, function() lab.shot("time-" .. name) end)
		t = t + 1
	end
	lab.at(t, function()
		game.agent_body_meta_mesh_deform_in_cycle_loop(agent, 0, 0, 3, 1000)
		lab.log("deform loop started")
	end)
	lab.at(t + 0.5, function()
		lab.log("deform frame %s", tostring(game.agent_body_meta_mesh_get_current_deform_frame(0, agent, 0)))
		lab.shot("loop")
	end)
	lab.at(t + 1, function() lab.check("alive", game.agent_is_alive(agent)); lab.done() end)
end
