-- 进战场以前把一个骑兵兵种的种族改成机器人，以后一直是机器人
local n = 0
for line in io.lines("../troops.txt") do
	local id = line:match("^%s*(trp_[%w_]+)")
	if id == "trp_swadian_knight" then TROOP = n end
	if id then n = n + 1 end
end
game.troop_set_type(TROOP, LOADER.apis.creatures.card("robot").race)
