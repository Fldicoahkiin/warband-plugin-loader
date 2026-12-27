-- 拆成零件的机械：播放、单独转动一个零件、碰撞和位置误差。
local machines = LOADER.apis.machines
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local tank
	local pos = game.pos.new()
	pos.o.x, pos.o.y, pos.o.z = lab.origin.x, lab.origin.y + 7, lab.origin.z
	local name = machines.list()[1]
	local card = machines.card(name)
	lab.log("%s: %d parts, first %s", name, #card.parts, card.parts[1].name)
	lab.at(1, function()
		tank = machines.spawn(name, pos)
		lab.look(pos.o, 5, 1.8, 30)
	end)
	lab.at(1.8, function() lab.shot("0rest") end)
	lab.at(2, function() tank:play("Running", { loop = true }) end)
	lab.at(2.4, function() lab.shot("1run") end)
	lab.at(2.6, function() lab.shot("2run") end)
	-- 引擎里的零件位置和说明文件算出来的一致
	lab.at(3, function()
		tank:pause()
		tank:seek(0.37)
	end)
	lab.at(3.3, function()
		local worst = 0
		for i, id in ipairs(tank.parts) do
			game.prop_instance_get_position(63, id)
			local real, want = game.preg[63], tank:part_position(i)
			worst = math.max(worst, real.o:dist(want.o), 1 - real.rot.f:dot(want.rot.f))
		end
		lab.log("worst part error %.4f", worst)
		lab.check("parts are where the file says", worst < 0.002, worst)
	end)
	lab.at(3.5, function()
		local ray = game.pos.new()
		local target = tank:part_position("Head")
		ray.o.x, ray.o.y, ray.o.z = target.o.x, target.o.y - 1.5, target.o.z + 0.2
		game.preg[65] = ray
		local ok, prop = game.cast_ray(0, 66, 65, 20000)
		local hit
		for i, id in ipairs(tank.parts) do if id == prop then hit = card.parts[i].name end end
		lab.log("ray from %.2f %.2f %.2f: %s, prop %s, part %s", ray.o.x, ray.o.y, ray.o.z, tostring(ok), tostring(prop), tostring(hit))
		lab.check("ray hits a part", ok and hit ~= nil, hit)
	end)
	lab.at(4, function() tank:adjust("Head", { turn = { 0, 0, 0.7071, 0.7071 } }) end)
	lab.at(4.4, function() lab.shot("3head-turned") end)
	lab.at(5, function() tank:adjust("Head", nil); tank:play("Death", { loop = false, done = function() lab.finished = true end }) end)
	lab.at(6.5, function()
		lab.shot("4death")
		lab.check("finishes once", lab.finished)
	end)
	lab.at(6.9, function() tank:remove() end)
	lab.at(7.2, function()
		lab.shot("5removed")
		lab.done()
	end)
end
