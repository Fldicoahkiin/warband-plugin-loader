-- 一副 130 根骨头的骨架：四个模型拼成一个，每一部分都跟着自己的骨头动。
-- 模型由 join_models.py 拼出来，做法见 docs/development.md。每根骨头的位置写进日志，可以和原始模型对照。
local creatures, limits = LOADER.apis.creatures, LOADER.apis.limits
return function(lab)
	local card = creatures.card("four")
	local count, last = 0, 0
	for _, bone in pairs(card.bones) do count, last = count + 1, math.max(last, bone.id) end
	lab.check("the skeleton has more than 64 bones", count > 64 and last == count - 1, count)
	lab.check("the limits plugin is on", limits ~= nil)

	local function place(agent, bone)
		game.agent_get_bone_position(62, agent, bone, 1)
		local at = game.preg[62].o
		return { x = at.x, y = at.y, z = at.z }
	end
	local first
	local crowd = {}
	local function spawn(dx, dy)
		local pos = game.preg[61]
		pos.o.x, pos.o.y = lab.origin.x + dx, lab.origin.y + dy
		game.preg[61] = pos
		game.set_spawn_position(61)
		return creatures.spawn("four", 3)
	end
	lab.at(1, function()
		first = spawn(0, 8)
		lab.look({ x = lab.origin.x, y = lab.origin.y + 8, z = lab.origin.z }, 5, 1.6, 180)
	end)
	lab.at(2, function() creatures.play(first, card.uses.walk) end)
	for i = 1, 4 do
		lab.at(2.2 + i * 0.37, function()
			local wrong = 0
			for name, bone in pairs(card.bones) do
				local at = place(first, bone.id)
				if at.x ~= at.x or math.abs(at.x - lab.origin.x) > 8 or math.abs(at.z - lab.origin.z) > 5 then wrong = wrong + 1 end
				lab.log("BONE %d %d %d %.5f %.5f %.5f %s", i, bone.id, bone.parent, at.x, at.y, at.z, name)
			end
			lab.check("every bone is near the body, sample " .. i, wrong == 0, wrong)
		end)
	end
	lab.at(4, function() lab.shot("1walk") end)
	lab.at(4.4, function() lab.shot("2walk") end)
	lab.at(5, function()
		for i = 0, 39 do crowd[#crowd + 1] = spawn((i % 8 - 3.5) * 4, 12 + math.floor(i / 8) * 4) end
		for _, agent in ipairs(crowd) do creatures.play(agent, card.uses.walk) end
	end)
	local frames, since
	lab.at(7, function()
		frames, since = 0, getTime()
		lab.look({ x = lab.origin.x, y = lab.origin.y + 14, z = lab.origin.z }, 16, 6, 180)
	end)
	lab.frame(function() if frames then frames = frames + 1 end end)
	lab.at(17, function()
		lab.log("forty of them: %.0f frames per second", frames * 1000 / (getTime() - since))
		lab.shot("3crowd")
	end)
	lab.at(18, function()
		for _, agent in ipairs(crowd) do game.agent_deliver_damage_to_agent(agent, agent, 500) end
	end)
	lab.at(21, function()
		lab.check("the engine tried to copy more than 64 bones and was stopped", limits and limits.guarded() > 0, limits and limits.guarded())
		lab.shot("4dead")
		lab.done()
	end)
end
