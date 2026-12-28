-- 读回 save 用例的存档。中间模组多了新的种族、物品、动作和场景物件。
return function(lab)
	local keeper = LOADER.apis.keeper
	lab.at(1, function()
		lab.log("gold %d companions %d slot %d", (game.store_troop_gold(0, 0)), (game.party_get_num_companions(0, 0)), (game.troop_get_slot(0, 0, 900)))
		local note = io.open("lab_stamp")
		local stamp = note:read("*a")
		note:close()
		lab.check("plugin data", keeper.data().n == 42 and tostring(keeper.data().stamp) == stamp, tostring(keeper.data().stamp) .. " of " .. stamp)
		lab.check("gold", game.store_troop_gold(0, 0) >= 1234)
		lab.check("men", game.party_get_num_companions(0, 0) >= 6)
		lab.check("slot", game.troop_get_slot(0, 0, 900) == 77)
		for _, name in ipairs(LOADER.apis.creatures.list()) do lab.log("creature %s", name) end
		lab.done()
	end)
end
