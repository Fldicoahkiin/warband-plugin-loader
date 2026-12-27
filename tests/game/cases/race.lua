-- 外来骨架的种族能不能生成、显示、播放动作、取到骨骼坐标。
local creatures = dofile("creatures.lua")
return function(lab)
	local names = { "fox", "robot", "xbot", "soldier" }
	local agents = {}
	local function spot(i) return { x = lab.origin.x + (i - 2.5) * 6, y = lab.origin.y + 8, z = lab.origin.z } end
	for i, name in ipairs(names) do
		lab.at(1 + i * 0.3, function()
			local card = creatures.load(name)
			game.troop_set_type(3, card.race)
			local pos = game.preg[61]
			pos.o.x, pos.o.y = spot(i).x, spot(i).y
			game.preg[62] = pos
			game.set_spawn_position(62)
			game.spawn_agent(3)
			agents[name] = game.reg[0]
			creatures.dress(agents[name], name)
			lab.log("%s: race %d, agent %d", name, card.race, agents[name])
		end)
		local start = 3 + i * 2
		lab.at(start, function()
			game.agent_get_position(61, agents[name])
			lab.look(game.preg[61].o, 4, 1.5, 150)
		end)
		lab.at(start + 0.7, function() lab.shot(name .. "-1stand") end)
		lab.at(start + 0.9, function() creatures.play(agents[name], name, creatures.load(name).uses.run or creatures.load(name).uses.walk) end)
		lab.at(start + 1.3, function() lab.shot(name .. "-2run") end)
	end
	lab.at(13, function()
		for _, name in ipairs(names) do lab.check(name .. " alive", game.agent_is_alive(agents[name])) end
		lab.done()
	end)
end
