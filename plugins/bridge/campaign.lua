-- 大地图上的工具。引擎只在鼠标点中地图时才让玩家的队伍出发，所以先把鼠标移到目标在屏幕上的位置。
return function(bridge, native, json)
	local LEFT = 0xE0
	-- 先直接点目的地，引擎会绕开水和山。看不见或走不过去时，改点路上越来越近的地方
	local REACH = { math.huge, 12, 6, 3, 1.5 }

	local function place(party)
		game.party_get_position(1, party)
		local o = game.preg[1].o
		return { x = o.x, y = o.y }
	end
	local function name(party)
		game.str_store_party_name(1, party)
		return (tostring(game.sreg[1]):gsub("([\227-\239][\128-\191][\128-\191])[ \227\128]*", "%1"))
	end
	local function distance(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
	local function window()
		local first
		for _, w in ipairs(native.widgets()) do if w.parent == 0 then first = w.id end end
		return first
	end
	local function on_map() return native.screen() == "Map" end

	local function report()
		local here = place(0)
		local list = {}
		for party in game.partiesI() do
			if party ~= 0 and game.party_is_active(party) then
				local d = distance(here, place(party))
				if d > 0 then list[#list + 1] = { party = party, far = d } end
			end
		end
		table.sort(list, function(a, b) return a.far < b.far end)
		local lines = { string.format("you are at (%.1f, %.1f), day %d hour %d, %d denars, %d in your party", here.x, here.y, math.floor(game.store_current_hours(0) / 24), game.store_current_hours(0) % 24, game.store_troop_gold(0, 0), game.party_get_num_companions(0, 0)) }
		local mine = game.store_faction_of_party(0, 0)
		for i = 1, math.min(#list, 30) do
			local p = list[i]
			local relation = game.store_relation(0, game.store_faction_of_party(0, p.party), mine)
			lines[#lines + 1] = string.format("%d %s, %.1f away, %d people, relation %d", p.party, name(p.party), p.far, game.party_get_num_companions(0, p.party), relation)
		end
		return table.concat(lines, "\n")
	end

	bridge.tool({
		name = "places",
		description = "On the world map: where you are, the time and your money, and the towns, villages and parties around you with their numbers, nearest first.",
		run = function()
			if not on_map() then return nil, "you are not on the world map" end
			return report()
		end,
	})

	-- 移动鼠标，直到它指着地图上的 target。每一步先看两个方向各移一点时地图坐标怎样变，再解出该移多少
	local function aim(target, call)
		local at, stage, tries, edge, m0, m1 = { x = 0.5, y = 0.35 }, 0, 0, 0, nil, nil
		local STEP = 0.03
		local function mouse(x, y) native.point(x, 1 - y / 0.75, x, y) end
		local function under()
			game.get_mouse_map_coordinates(3)
			local o = game.preg[3].o
			return { x = o.x, y = o.y }
		end
		mouse(at.x, at.y)
		local wait = 3
		bridge.job(function()
			wait = wait - 1
			if wait > 0 then return false end
			wait = 3
			if stage == 0 then
				m0 = under()
				if distance(m0, target) < 0.12 then call(true) return true end
				tries = tries + 1
				if tries > 7 or edge > 1 then call(distance(m0, target) < 0.5) return true end
				mouse(at.x + STEP, at.y)
				stage = 1
			elseif stage == 1 then
				m1 = under()
				mouse(at.x, at.y + STEP)
				stage = 2
			else
				local m2 = under()
				local a, b = (m1.x - m0.x) / STEP, (m2.x - m0.x) / STEP
				local c, d = (m1.y - m0.y) / STEP, (m2.y - m0.y) / STEP
				local det = a * d - b * c
				if math.abs(det) < 1e-9 then call(false) return true end
				local ex, ey = target.x - m0.x, target.y - m0.y
				local dx, dy = (ex * d - b * ey) / det, (a * ey - ex * c) / det
				local size = math.max(math.abs(dx), math.abs(dy), 0.25) / 0.25
				local x, y = at.x + dx / size, at.y + dy / size
				at.x, at.y = math.max(0.02, math.min(0.98, x)), math.max(0.07, math.min(0.72, y))
				edge = (x ~= at.x or y ~= at.y) and edge + 1 or 0
				mouse(at.x, at.y)
				stage = 0
			end
			return false
		end)
	end

	bridge.tool({
		name = "travel",
		description = "On the world map: ride to a town, village or party, or to a place. Time passes on the way. Stops when you arrive, when something else opens a menu, or when the time is up.",
		input = {
			party = { type = "integer", description = "Number from places" },
			x = { type = "number" }, y = { type = "number" },
			seconds = { type = "number", description = "Real seconds, 60 when left out, at most 300" },
		},
		run = function(args, done)
			if not on_map() then return nil, "you are not on the world map" end
			local map, finish = window(), getTime() + math.min(args.seconds or 60, 300) * 1000
			local function target() return args.party and place(args.party) or { x = args.x, y = args.y } end
			if not args.party and not args.x then return nil, "say where: party, or x and y" end
			local function stop(text)
				native.point()
				bridge.after(20, function() done(text .. "\n" .. bridge.look()) end)
			end
			local step
			function step(try)
				try = try or 1
				local reach = REACH[try]
				if not reach then return stop(string.format("no way found, %.1f left. Try a place in between with x and y", distance(place(0), target()))) end
				local here, goal = place(0), target()
				local far = distance(here, goal)
				local spot = goal
				if far > reach then spot = { x = here.x + (goal.x - here.x) / far * reach, y = here.y + (goal.y - here.y) / far * reach } end
				aim(spot, function(found)
					if not found then
						return step(try + 1)
					end
					native.hold(LEFT, true)
					bridge.after(3, function()
						native.hold(LEFT, false)
						local began, from, last, still = getTime(), place(0), place(0), 0
						bridge.job(function()
							if window() ~= map then stop("something came up on the way") return true end
							local now = place(0)
							still = distance(now, last) < 1e-4 and still + 1 or 0
							last = now
							local left = distance(now, target())
							if getTime() > finish then stop(string.format("the time is up, %.1f left", left)) return true end
							if not args.party and left < 0.3 then stop("arrived") return true end
							if still > 60 then
								step(distance(now, from) < 0.05 and try + 1 or 1)
								return true
							end
							if distance(now, spot) < 0.4 and far > reach or getTime() - began > 15000 then step() return true end
							return false
						end)
					end)
				end)
			end
			step()
		end,
	})
end
