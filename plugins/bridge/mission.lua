-- 场景和战场里的工具。大模型想一步要几秒，所以走位、转身、挥砍由这里每帧完成，用的仍是玩家的键盘和鼠标。
return function(bridge, native, json)
	local W, LEFT, RIGHT = 17, 0xE0, 0xE1
	local DEGREES_PER_UNIT = 0.1  -- 默认鼠标灵敏度下的初值，转起来以后按实际转过的角度修正

	local function player()
		local screen, me = native.screen(), game.get_player_agent_no(0)
		return (screen == "Tactical" or screen == "Conversation") and me >= 0 and game.agent_is_active(me) and game.agent_is_alive(me) and me or nil
	end
	local function place(agent)
		game.agent_get_position(1, agent)
		local o = game.preg[1].o
		return { x = o.x, y = o.y, z = o.z }
	end
	local function name(agent)
		game.str_store_agent_name(1, agent)
		return (tostring(game.sreg[1]):gsub("([\227-\239][\128-\191][\128-\191])[ \227\128]*", "%1"))
	end
	local function people()
		local out = {}
		for agent in game.agentsI() do
			if game.agent_is_active(agent) and game.agent_is_human(agent) and game.agent_is_alive(agent) then out[#out + 1] = agent end
		end
		return out
	end
	local function distance(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
	local function hostile(me, other)
		return other ~= me and game.teams_are_enemies(game.agent_get_team(0, me), game.agent_get_team(0, other)) and not game.agent_is_routed(other)
	end
	local function nearest_enemy(me)
		local here, best, far = place(me), nil, math.huge
		for _, agent in ipairs(people()) do
			if hostile(me, agent) then
				local d = distance(here, place(agent))
				if d < far then best, far = agent, d end
			end
		end
		return best, far
	end

	-- 每帧转向目标，返回还差多少度
	local function face(me, target)
		game.agent_get_look_position(2, me)
		local yaw = game.position_get_rotation_around_z(0, 2)
		local here = place(me)
		local wanted = math.deg(math.atan2(-(target.x - here.x), target.y - here.y))
		local off = (wanted - yaw + 540) % 360 - 180
		native.turn(-off / DEGREES_PER_UNIT * 0.25, 0)
		return math.abs(off)
	end

	local function report(me)
		me = me or player()
		if not me then return "the player is not in a scene, or was knocked out" end
		local here, lines = place(me), {}
		lines[1] = string.format("you: %d%% health at (%.0f, %.0f)", game.store_agent_hit_points(0, me, 0), here.x, here.y)
		local list = people()
		table.sort(list, function(a, b) return distance(here, place(a)) < distance(here, place(b)) end)
		for i, agent in ipairs(list) do
			if agent ~= me then
				local at = place(agent)
				lines[#lines + 1] = string.format("%d %s, %s, %d%% health, %.0f m away at (%.0f, %.0f)", agent, name(agent), hostile(me, agent) and "enemy" or "not hostile", game.store_agent_hit_points(0, agent, 0), distance(here, at), at.x, at.y)
			end
			if i > 25 then lines[#lines + 1] = string.format("and %d more", #list - i) break end
		end
		return table.concat(lines, "\n")
	end

	bridge.tool({
		name = "people",
		description = "In a scene or a battle: your health and place, and the people around you with their numbers, nearest first.",
		run = function() return report() end,
	})

	local function release() for _, key in ipairs({ W, LEFT, RIGHT }) do native.hold(key, false) end end

	bridge.tool({
		name = "walk",
		description = "In a scene: walk to a person or a place. Goes straight, so use several steps to get around walls.",
		input = {
			person = { type = "integer", description = "Number from people" },
			x = { type = "number" }, y = { type = "number" },
			stop = { type = "number", description = "How many metres away to stop, 1.5 when left out" },
			seconds = { type = "number", description = "Give up after this long, 20 when left out" },
		},
		run = function(args, done)
			if not player() then return nil, "the player is not in a scene" end
			local finish, stuck, last = getTime() + math.min(args.seconds or 20, 90) * 1000, 0, nil
			bridge.job(function()
				local me = player()
				local target = me and (args.person and game.agent_is_active(args.person) and place(args.person) or args.x and { x = args.x, y = args.y })
				if not target then release() done(nil, "nobody and nowhere to walk to\n" .. report(me)) return true end
				local here = place(me)
				local left = distance(here, target)
				if left <= (args.stop or 1.5) then release() done("arrived\n" .. report(me)) return true end
				if getTime() > finish then release() done(string.format("still %.1f m away\n%s", left, report(me))) return true end
				stuck = last and distance(here, last) < 0.004 and stuck + 1 or 0
				last = here
				if stuck > 120 then release() done(string.format("something is in the way, %.1f m left\n%s", left, report(me))) return true end
				native.hold(W, face(me, target) < 40)
				return false
			end)
		end,
	})

	bridge.tool({
		name = "fight",
		description = "In a battle: go for the nearest enemy, strike and block until no enemy is left, you are knocked out, your health falls below retreat_at, or the time is up.",
		input = {
			seconds = { type = "number", description = "60 when left out, at most 300" },
			retreat_at = { type = "integer", description = "Stop when your health is below this many percent" },
		},
		run = function(args, done)
			if not player() then return nil, "the player is not in a battle" end
			local finish, phase, since = getTime() + math.min(args.seconds or 60, 300) * 1000, "rest", getTime()
			local function set(new) phase, since = new, getTime() end
			local function stop(text) release() done(text .. "\n" .. report()) return true end
			bridge.job(function()
				local me = player()
				if not me then return stop("you were knocked out") end
				if game.store_agent_hit_points(0, me, 0) < (args.retreat_at or 0) then return stop("your health is low") end
				local enemy, far = nearest_enemy(me)
				if not enemy then return stop("no enemy is left") end
				if getTime() > finish then return stop("the time is up") end
				local off, now = face(me, place(enemy)), getTime()
				-- 先举起武器再靠近，进入距离就挥下去，紧接着举起下一次。招架要对上方向，抢先出手更可靠
				native.hold(W, far > 1.3 and off < 50)
				if phase == "rest" then
					if far < 6 and now - since > 60 then native.hold(LEFT, true) set("ready") end
				elseif phase == "ready" then
					if now - since > 350 and far < 2.3 and off < 20 then native.hold(LEFT, false) set("strike") end
				elseif now - since > 450 then
					set("rest")
				end
				return false
			end)
		end,
	})
end
