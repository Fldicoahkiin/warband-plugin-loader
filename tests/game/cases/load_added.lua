-- 读回 save_added 的存档。去掉新增的内容后引擎会在读档时退出，装回同样的内容后本用例应当通过。
return function(lab)
	lab.at(1, function()
		lab.log("companions %d gold %d", (game.party_get_num_companions(0, 0)), (game.store_troop_gold(0, 0)))
		for i = 0, (game.party_get_num_companion_stacks(0, 0)) - 1 do
			lab.log("stack %d: troop %d x %d", i, (game.party_stack_get_troop_id(0, 0, i)), (game.party_stack_get_size(0, 0, i)))
		end
		for slot = 0, (game.troop_get_inventory_capacity(0, 0)) - 1 do
			local item = game.troop_get_inventory_slot(0, 0, slot)
			if item >= 0 then lab.log("slot %d: item %d", slot, item) end
		end
		lab.check("gold", game.store_troop_gold(0, 0) >= 1234)
		lab.done()
	end)
end
