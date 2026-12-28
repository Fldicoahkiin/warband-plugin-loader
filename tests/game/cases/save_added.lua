-- 存档里带上表尾新增的坐骑和兵种，再由 load_added 用例读回。
return function(lab)
	local function find(path, prefix, wanted)
		local n, last = 0
		for line in io.lines(path) do
			local id = line:match("^%s*(" .. prefix .. "[%w_]+)")
			if id then
				if id == wanted then return n end
				n, last = n + 1, n
			end
		end
		return last
	end
	lab.at(1, function()
		local mount, troop = find("../item_kinds1.txt", "itm_", "itm_fox"), find("../troops.txt", "trp_")
		game.troop_add_gold(0, 1234)
		game.troop_add_item(0, mount, 0)
		game.party_add_members(0, troop, 5)
		lab.log("item %d troop %d companions %d", mount, troop, (game.party_get_num_companions(0, 0)))
		lab.check("ready", true)
		lab.finish_on_map = true
		game.finish_mission(0)
	end)
end
