-- 合并进来的兵种和装备：能不能生成，穿的是不是包里的东西。
return function(lab)
	local ids, names, list = {}, {}, {}
	local n = 0
	for line in io.lines("../troops.txt") do
		local id = line:match("^(trp_%S+)")
		if id then ids[n], n = id, n + 1 end
	end
	local items, m = {}, 0
	for line in io.lines("../item_kinds1.txt") do
		local id = line:match("^%s*(itm_%S+)")
		if id then items[m], m = id, m + 1 end
	end
	lab.log("%d troops, %d items, last troop %s", n, m, ids[n - 1])
	for i = n - 4, n - 1 do
		lab.at(1 + (i - n + 5) * 0.2, function()
			local pos = game.preg[61]
			pos.o.x, pos.o.y = lab.origin.x + (i - n + 2.5) * 1.6, lab.origin.y + 6
			game.preg[62] = pos
			game.set_spawn_position(62)
			game.spawn_agent(i)
			local agent, worn = game.reg[0], {}
			for slot = 0, 7 do
				local item = game.agent_get_item_slot(0, agent, slot)
				if item >= 0 then worn[#worn + 1] = items[item] end
			end
			lab.log("%s: %s", ids[i], table.concat(worn, " "))
			list[#list + 1] = agent
		end)
	end
	lab.at(3, function() lab.look({ x = lab.origin.x, y = lab.origin.y + 6, z = lab.origin.z }, 5, 1.4, 180) end)
	lab.at(4, function() lab.shot("back") lab.look({ x = lab.origin.x, y = lab.origin.y + 6, z = lab.origin.z }, 5, 1.4, 0) end)
	lab.at(5, function()
		lab.shot("front")
		-- 运行中换一份多一件物品的表
		local before = 0
		for id in pairs(items) do before = before + 1 end
		local ok, why = pcall(game.reload_item_kinds)
		lab.log("reload_item_kinds: %s %s", tostring(ok), tostring(why))
	end)
	lab.at(6, function()
		for _, agent in ipairs(list) do lab.check("alive", game.agent_is_alive(agent)) end
		lab.done()
	end)
end
