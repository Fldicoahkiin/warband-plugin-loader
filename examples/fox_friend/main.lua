-- 用外来骨架的生物做一个会跟随、会咬人的同伴。
-- 需要先按 docs/tutorial.md 把 Fox.glb 导入模组，名称用 fox。
local creatures = plugin.use("creatures")
local KEY_K, KEY_L = 0x25, 0x26
local fox, resting

local function there()
	return fox and (game.agent_is_active(fox)) and (game.agent_is_alive(fox))
end

-- 把 61 号位置放到玩家旁边，x 向右，y 向前
local function beside(player, x, y)
	game.agent_get_position(61, player)
	local pos = game.preg[61]
	pos:move({ x = x, y = y, z = 0 })
	game.preg[61] = pos
end

local function call_fox()
	local player = game.get_player_agent_no(0)
	if player < 0 or there() then return end
	-- 借一个兵种的位置，把它的种族换成狐狸，生成后再换回来
	local troop = 3
	local race = game.troop_get_type(0, troop)
	game.troop_set_type(troop, creatures.card("fox").race)
	beside(player, 1.5, 1)
	game.set_spawn_position(61)
	game.spawn_agent(troop)
	fox = game.reg[0]
	game.troop_set_type(troop, race)
	game.agent_set_team(fox, (game.agent_get_team(0, player)))
	resting = 0
end

-- 导入时登记过坐骑的话，在身边放一匹没有人骑的
local function call_mount()
	local player, item = game.get_player_agent_no(0), creatures.card("fox").item
	if player < 0 or not item then return end
	beside(player, -1.5, 1)
	game.set_spawn_position(61)
	game.spawn_horse(item, 0)
	return game.reg[0]
end

-- 事件写在说明文件里，也可以用“动作名:end”这样的现成事件
creatures.on("fox", "fox_run:end", function() resting = getTime() + 400 end)

local function nearest_enemy(within)
	game.agent_get_position(61, fox)
	local at, team, best = game.preg[61].o, game.agent_get_team(0, fox), nil
	for agent in game.agentsI() do
		if agent ~= fox and (game.agent_is_alive(agent)) and (game.teams_are_enemies(team, (game.agent_get_team(0, agent)))) then
			game.agent_get_position(62, agent)
			local away = at:dist(game.preg[62].o)
			if away < (best and best.away or within) then best = { agent = agent, away = away } end
		end
	end
	return best
end

local last = 0
plugin.on_mission_frame(function()
	if (game.key_clicked(KEY_K)) then call_fox() end
	if (game.key_clicked(KEY_L)) then call_mount() end
	if not there() or getTime() - last < 200 then return end
	last = getTime()
	local enemy = nearest_enemy(12)
	-- 有敌人就追敌人，没有就跟着玩家
	local goal = enemy and enemy.agent or game.get_player_agent_no(0)
	game.agent_get_position(61, goal)
	game.agent_set_scripted_destination(fox, 61, 1)
	game.agent_set_look_target_agent(fox, goal)
	if enemy and enemy.away < 2 and last > resting then
		resting = last + 1500
		-- 播放扑咬的动作，嘴碰到谁谁受伤，同一次只伤一次
		creatures.strike(fox, { action = "fox_survey", bones = { "b_Head_05" }, radius = 0.5, damage = plugin.settings.damage, from = 0.05, to = 0.6 })
	end
end)

plugin.provide({ call = call_fox, mount = call_mount, agent = function() return there() and fox or nil end })
