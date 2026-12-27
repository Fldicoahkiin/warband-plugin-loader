-- 引擎行为：钩子单槽、播放进度、受击胶囊、骨骼转动、寻路走动、死亡，以及逐帧移动场景物件的耗时。
local creatures = LOADER.apis.creatures
local geometry = dofile("../../../plugins/creatures/geometry.lua")
return function(lab)
	local card = creatures.card("fox")
	local fox
	game.set_fixed_point_multiplier(1000)

	-- 同一个脚本登记两次，看谁被调用
	local first, second = 0, 0
	local script = game.script.game_get_money_text
	game.hookScript(script, function() first = first + 1 end)
	game.hookScript(script, function() second = second + 1 end)
	game.call_script(script, 5)
	lab.log("hookScript twice: first=%d second=%d", first, second)
	game.hookScript(script, nil)
	local a, b = 0, 0
	game.hookOperation("str_store_string", function() a = a + 1 end)
	game.hookOperation("str_store_string", function() b = b + 1 end)
	game.call_script(script, 5)
	lab.log("hookOperation twice: first=%d second=%d", a, b)
	game.hookOperation("str_store_string", nil)

	lab.at(1, function()
		local pos = game.preg[61]
		pos.o.x, pos.o.y = lab.origin.x, lab.origin.y + 6
		game.preg[62] = pos
		game.set_spawn_position(62)
		fox = creatures.spawn("fox", 3)
	end)

	lab.at(2, function() creatures.play(fox, card.uses.walk) end)
	local samples = {}
	lab.frame(function()
		if fox and lab.time > 2.2 and lab.time < 4.2 then
			samples[#samples + 1] = { lab.time, (game.agent_get_animation_progress(0, fox, 0)), (game.agent_get_animation(0, fox, 0)) }
		end
	end)
	lab.at(4.3, function()
		local wraps, low, high = 0, math.huge, -math.huge
		for i, s in ipairs(samples) do
			low, high = math.min(low, s[2]), math.max(high, s[2])
			if i > 1 and s[2] < samples[i - 1][2] then wraps = wraps + 1 end
		end
		lab.log("progress %d samples %.0f..%.0f wraps %d, action %d want %d", #samples, low, high, wraps, samples[1][3], card.ids[card.uses.walk])
		lab.check("progress runs", high > 80 and low < 20 and wraps >= 2, wraps)
	end)

	-- 从四周朝每个胶囊的中心发射线。引擎说打中了哪根骨骼，射线就应当真的穿过那根的胶囊
	lab.at(5.2, function()
		local spans, wanted, seen, hits, wrong = {}, 0, {}, 0, {}
		for _, capsule in ipairs(creatures.capsules(fox)) do spans[capsule.id] = capsule end
		for id, capsule in pairs(spans) do
			wanted = wanted + 1
			local mid = {}
			for axis = 1, 3 do mid[axis] = (capsule.from[axis] + capsule.to[axis]) / 2 end
			for angle = 0, 330, 30 do
				local ray = game.pos.new()
				ray.o.x, ray.o.y, ray.o.z = mid[1], mid[2], mid[3]
				ray:rotZ(angle)
				ray:moveY(-0.8)
				game.preg[65] = ray
				local ok, agent = game.cast_ray_agents(0, 66, 65, 1600)
				local bone = game.reg[0]
				if ok and agent == fox then
					hits = hits + 1
					seen[bone] = true
					local tip = game.pos.new({ o = vector3.new({ x = ray.o.x, y = ray.o.y, z = ray.o.z }), rot = ray.rot })
					tip:moveY(1.6)
					local target = spans[bone]
					local gap = target and geometry.nearest({ ray.o.x, ray.o.y, ray.o.z }, { tip.o.x, tip.o.y, tip.o.z }, target.from, target.to) - target.radius
					if not gap or gap > 0.03 then wrong[#wrong + 1] = string.format("%d:%.2f", bone, gap or -1) end
				end
			end
		end
		local covered = 0
		for _ in pairs(seen) do covered = covered + 1 end
		lab.log("%d hits on %d of %d capsules, wrong %s", hits, covered, wanted, table.concat(wrong, " "))
		lab.check("rays reach the capsules", covered >= wanted * 0.6, covered)
		lab.check("the engine names the right bone", hits > 50 and #wrong <= hits * 0.02, #wrong)
	end)

	lab.at(5.5, function()
		local before = creatures.bone(fox, "b_Head_05").o
		local turn = game.pos.new()
		turn:rotZ(60)
		game.preg[65] = turn
		game.agent_set_bone_rotation(fox, card.bones.b_Neck_04.id, 65, 0)
		lab.before = before
	end)
	lab.at(5.8, function()
		creatures.rest(fox)
		local after = creatures.bone(fox, "b_Head_05").o
		local moved = after:dist(lab.before)
		lab.log("bone rotation moved the head %.3f m", moved)
		lab.check("bone rotation", moved > 0.03)
		game.agent_clear_bone_rotations(fox, 0)
	end)

	lab.at(6, function()
		game.agent_get_position(61, fox)
		local pos = game.preg[61]
		lab.start = pos.o.x
		pos.o.x = pos.o.x + 30
		game.preg[66] = pos
		game.agent_set_scripted_destination(fox, 66, 1)
	end)
	local used = {}
	lab.frame(function()
		if fox and lab.time > 6 and lab.time < 9 then used[(game.agent_get_animation(0, fox, 0))] = true end
	end)
	lab.at(7.5, function() game.agent_get_position(61, fox); lab.look(game.preg[61].o, 5, 1.5, 90) end)
	lab.at(8, function() lab.shot("walking") end)
	lab.at(9, function()
		game.agent_get_position(61, fox)
		local moved = game.preg[61].o.x - lab.start
		local list = {}
		for id in pairs(used) do list[#list + 1] = id end
		lab.log("walked %.2f m in 3 s, actions %s", moved, table.concat(list, " "))
		lab.check("walks to a point", moved > 4, moved)
	end)

	lab.at(9.5, function()
		game.agent_deliver_damage_to_agent(lab.player, fox, 1000)
	end)
	lab.at(10.2, function() game.agent_get_position(61, fox); lab.look(game.preg[61].o, 4, 1.5, 90) end)
	lab.at(11.5, function()
		lab.shot("dead")
		lab.check("dies without a crash", not game.agent_is_alive(fox))
	end)

	-- 逐帧移动场景物件
	local props, frames, began = {}, 0, 0
	local function measure(count, start)
		lab.at(start, function()
			while #props < count do
				local pos = game.preg[61]
				pos.o.x, pos.o.y = lab.origin.x + (#props % 20) * 1, lab.origin.y + 12 + math.floor(#props / 20)
				game.preg[62] = pos
				game.set_spawn_position(62)
				game.spawn_scene_prop(lab.config.prop or 100)
				props[#props + 1] = { id = game.reg[0], pos = pos }
			end
		end)
		local spent = 0
		lab.at(start + 0.5, function() frames, began, lab.moving, spent = 0, getTime(), true, 0 end)
		lab.at(start + 2.5, function()
			lab.moving = false
			lab.log("props %d: %.1f fps, %.2f ms per frame in Lua", count, frames / ((getTime() - began) / 1000), lab.spent / math.max(frames, 1))
			lab.spent = 0
		end)
	end
	lab.spent = 0
	lab.frame(function()
		if not lab.moving then return end
		frames = frames + 1
		local t = getTime()
		for i, prop in ipairs(props) do
			prop.pos.o.z = lab.origin.z + 1 + math.sin(lab.time * 3 + i)
			prop.pos:rotZ(3)
			game.preg[62] = prop.pos
			game.prop_instance_set_position(prop.id, 62)
		end
		lab.spent = lab.spent + getTime() - t
	end)
	lab.at(12, function() frames, began = 0, getTime(); lab.idle = true end)
	lab.frame(function() if lab.idle then frames = frames + 1 end end)
	lab.at(13.5, function()
		lab.idle = false
		lab.log("props 0: %.1f fps", frames / ((getTime() - began) / 1000))
	end)
	measure(40, 14)
	measure(120, 17)
	measure(400, 20)
	lab.at(23.5, function() lab.done() end)
end
