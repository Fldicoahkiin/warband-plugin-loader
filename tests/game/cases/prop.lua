-- 场景物件骨架：装上、播放、单独转骨头、读取骨头位置、碰到人、移除，以及和同一动作的人物逐根骨头对照。
local rigs = LOADER.apis.prop_rigs
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	if not rigs then
		lab.check("plugin loaded", false, LOADER.why.prop_rigs)
		return lab.done()
	end
	local card = creatures.card("fox")
	local kind = 0
	for line in io.lines("../scene_props.txt") do
		local id = line:match("^%s*(spr_[%w_]+)%s")
		if id == "spr_barrier_4m" or id == "spr_barrel_a" then break end
		if id then kind = kind + 1 end
	end
	local rig, prop, fox
	local function at(x, y)
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x + x, lab.origin.y + y, lab.origin.z
		return pos
	end
	lab.at(1, function()
		game.preg[62] = at(0, 6)
		game.set_spawn_position(62)
		game.spawn_scene_prop(kind)
		prop = game.reg[0]
		lab.look(at(0.8, 6).o, 4.5, 1.6, 40)
	end)
	lab.at(1.6, function() lab.shot("0plain") end)
	lab.at(1.8, function()
		local clock = getTime()
		rig = rigs.attach(prop, "fox")
		lab.log("attach took %.2f ms", getTime() - clock)
		lab.check("skeleton attached", rig ~= nil)
	end)
	lab.at(2.1, function() lab.shot("1rest") end)
	lab.at(2.3, function() rig:play(card.uses.walk) end)
	lab.at(2.8, function() lab.shot("2walk") end)
	lab.at(3.0, function() lab.shot("3walk") end)
	local first
	lab.at(3.1, function() first = select(2, rig:playing()) end)
	lab.at(3.25, function()
		local action, now = rig:playing()
		lab.check("animation advances", action == card.uses.walk and now ~= first, string.format("%.3f -> %.3f", first, now))
	end)

	-- 同一只狐狸作为人物站在旁边，两边播放同一个动作，骨头位置应当一致
	lab.at(3.4, function()
		game.troop_set_type(3, card.race)
		game.preg[62] = at(1.6, 6)
		game.set_spawn_position(62)
		game.spawn_agent(3)
		fox = game.reg[0]
		game.agent_set_team(fox, (game.agent_get_team(0, lab.player)))
	end)
	lab.at(4, function()
		creatures.play(fox, card.uses.stand)
		rig:play(card.uses.stand, { blend = 0 })
	end)
	lab.at(4.8, function()
		local _, progress = creatures.playing(fox)
		rig:seek(progress)
	end)
	lab.at(4.85, function()
		game.agent_get_position(61, fox)
		local base = game.preg[61]
		game.prop_instance_get_position(63, prop)
		local own = game.preg[63]
		local worst, name = 0
		for bone, info in pairs(card.bones) do
			local a, b = creatures.bone(fox, bone), rig:bone(bone)
			local pa = { a.o.x - base.o.x, a.o.y - base.o.y, a.o.z - base.o.z }
			local pb = { b.o.x - own.o.x, b.o.y - own.o.y, b.o.z - own.o.z }
			-- 人物可能朝向不同，比较到自己原点的距离和高度
			local ra, rb = math.sqrt(pa[1] ^ 2 + pa[2] ^ 2), math.sqrt(pb[1] ^ 2 + pb[2] ^ 2)
			local gap = math.max(math.abs(ra - rb), math.abs(pa[3] - pb[3]))
			if gap > worst then worst, name = gap, bone end
		end
		lab.log("worst bone %s differs by %.4f m", tostring(name), worst)
		lab.check("bones match the same creature", worst < 0.03, worst)
		lab.shot("4both")
	end)

	lab.at(5, function() rig:turn("b_Head_05", { 0, 0, 0.7071, 0.7071 }) end)
	local before
	lab.at(4.95, function() before = rig:bone("b_Head_05") end)
	lab.at(5.4, function()
		local after = rig:bone("b_Head_05")
		lab.log("head axis moved: s %.2f f %.2f u %.2f", before.rot.s:dot(after.rot.s), before.rot.f:dot(after.rot.f), before.rot.u:dot(after.rot.u))
		lab.check("one bone turns", before.rot.s:dot(after.rot.s) < 0.6 or before.rot.f:dot(after.rot.f) < 0.6)
		lab.shot("5turned")
		rig:turn("b_Head_05", nil)
	end)

	-- 播完一次，只通知一次
	local finished = 0
	lab.at(5.6, function() rig:play(card.uses.walk, { loop = false, speed = 2, done = function() finished = finished + 1 end }) end)
	lab.at(6.8, function()
		lab.check("finishes once", finished == 1, finished)
		rig:play(card.uses.stand)
	end)

	-- 把物件移到玩家身上，骨头应当碰到玩家
	lab.at(7, function()
		game.agent_get_position(61, lab.player)
		game.prop_instance_set_position(prop, 61)
	end)
	lab.at(7.3, function()
		local who = rig:touch({ "b_Spine01_02", "b_Spine02_03", "b_Head_05" }, { radius = 0.5 })
		lab.check("bones touch the player", who == lab.player, tostring(who))
		game.preg[62] = at(0, 6)
		game.prop_instance_set_position(prop, 62)
	end)
	lab.at(7.7, function() lab.shot("6back") end)

	-- 出错时给出原因，不影响游戏
	lab.at(7.8, function()
		local ok, why = pcall(rigs.attach, 99999, "fox")
		lab.check("missing prop is reported", not ok, why)
		ok, why = pcall(rigs.attach, prop, "fox", { meshes = { "no_such_mesh" } })
		lab.check("missing mesh is reported", not ok, why)
		ok, why = pcall(rig.play, rig, "nothing")
		lab.check("missing action is reported", not ok, why)
	end)
	lab.at(8, function() rig:remove() end)
	lab.at(8.4, function()
		lab.shot("7removed")
		-- 原来的模型回来，物件仍然有效
		lab.check("prop survives", (game.prop_instance_is_valid(prop)))
	end)

	-- 大量物件一起播放
	local crowd = {}
	lab.at(8.6, function()
		for i = 0, 99 do
			game.preg[62] = at((i % 10) * 1.6 - 8, 8 + math.floor(i / 10) * 1.6)
			game.set_spawn_position(62)
			game.spawn_scene_prop(kind)
			local r = rigs.attach(game.reg[0], "fox")
			r:play(card.uses.walk, { blend = 0, speed = 0.8 + i % 5 * 0.1 })
			crowd[#crowd + 1] = r
		end
		lab.look(at(0, 14).o, 16, 5, 180)
	end)
	local frames, began = 0
	lab.at(9.2, function() began = lab.time end)
	lab.frame(function() if began then frames = frames + 1 end end)
	lab.at(10, function() lab.shot("8crowd") end)
	lab.at(11.2, function()
		lab.log("100 rigs: %.0f fps", frames / (lab.time - began))
		lab.done()
	end)
end
