-- 进战场以前：玩家变成机器人，带一把剑；队伍里有一个变成机器人的同伴，骑着马
local n, m = 0, 0
for line in io.lines("../troops.txt") do
	local id = line:match("^%s*(trp_[%w_]+)")
	if id == "trp_npc1" then TROOP = n end
	if id then n = n + 1 end
end
local items = {}
for line in io.lines("../item_kinds1.txt") do
	local id = line:match("^%s*(itm_[%w_]+)")
	if id then items[id], m = m, m + 1 end
end
local race = LOADER.apis.creatures.card("robot").race
game.troop_set_type(0, race)
game.troop_add_item(0, items.itm_sword_medieval_c, 0)
game.troop_equip_items(0)
game.party_add_members(0, TROOP, 1)
game.troop_set_type(TROOP, race)
game.troop_set_inventory_slot(TROOP, 8, items.itm_hunter)
