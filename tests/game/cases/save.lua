-- 存档：先记下玩家的东西，自动存档，再由 load 用例读回。
return function(lab)
	local keeper = LOADER.apis.keeper
	keeper.data().n = 41
	keeper.data().n = keeper.data().n + 1
	-- 每次存档的记号不同，读档时认得出数据是不是这一次写的
	keeper.data().stamp = os.time()
	local note = io.open("lab_stamp", "w")
	note:write(tostring(keeper.data().stamp))
	note:close()
	lab.at(1, function()
		game.troop_add_gold(0, 1234)
		game.troop_add_item(0, 100, 0)
		game.troop_set_slot(0, 900, 77)
		game.party_add_members(0, 35, 5)
		lab.log("gold %d companions %d", (game.store_troop_gold(0, 0)), (game.party_get_num_companions(0, 0)))
		lab.check("ready", true)
		lab.finish_on_map = true
		game.finish_mission(0)
	end)
end
