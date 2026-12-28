-- bridge 插件的离线测试：哪些事只有玩家能做。用法：luajit tests/lua/bridge_test.lua（在仓库根目录）
local json = dofile("plugins/bridge/json.lua")
local passed, failed = 0, 0
local function check(name, ok, note)
	if ok then passed = passed + 1 else failed = failed + 1 print("失败 " .. name .. " " .. tostring(note or "")) end
end

-- 只有这里用到的那一点引擎。consent：玩家放了 allow_lua.txt
local function start(consent)
	local world = { time = 0, sent = {}, incoming = {}, held = {}, menu = false }
	local frame
	local native = setmetatable({
		open = function() return "pipe" end,
		on_frame = function(call) frame = call end,
		receive = function()
			local line = table.remove(world.incoming, 1)
			if line then return 1, line end
		end,
		send = function(_, line) world.sent[#world.sent + 1] = json.decode(line) end,
		widgets = function() return {} end,
		screen = function() return "Map" end,
		hold = function(key, down) world.held[key] = down or nil end,
		release = function() world.held = {} end,
		player_acted = function() return false end,
	}, { __index = function() return function() end end })
	local env = setmetatable({}, { __index = _G })
	env.game = { const = {} }
	env.getTime = function() return world.time end
	env.LOADER = { apis = {}, menu = { key = 68, is_open = function() return world.menu end } }
	env.io = { open = function(path) return consent and path:find("allow_lua.txt", 1, true) and { close = function() end } or nil end }
	env.plugin = { native = native, folder = "plugins/bridge/", version = "0", settings = { connect = true, wait = true }, log = function() end, say = function(_, en) return en end, provide = function() end }
	env.dofile = function(path) return setfenv(assert(loadfile("plugins/bridge/" .. path)), env)() end
	env.dofile("main.lua")
	function world.step(seconds)
		world.time = world.time + (seconds or 0.02) * 1000
		frame()
	end
	local id = 0
	function world.ask(method, params)
		id = id + 1
		world.incoming[#world.incoming + 1] = json.encode({ jsonrpc = "2.0", id = id, method = method, params = params or {} })
		return id
	end
	function world.answer(wanted)
		for _, message in ipairs(world.sent) do if message.id == wanted then return message.result end end
	end
	return world
end
local function tools(world)
	local id = world.ask("tools/list")
	world.step()
	local names = {}
	for _, tool in ipairs(world.answer(id).tools) do names[tool.name] = true end
	return names
end
local function press(world, keys, seconds) return world.ask("tools/call", { name = "press", arguments = { keys = keys, seconds = seconds } }) end

check("默认没有 lua 工具", not tools(start(false)).lua)
check("玩家放了文件以后才有", tools(start(true)).lua)

local world = start(false)
local id = press(world, "w+f10")
world.step()
check("打开插件菜单的键被拒绝", world.answer(id) and world.answer(id).isError)
check("一起按的键也没有按下", next(world.held) == nil)

world.menu = true
id = world.ask("tools/call", { name = "look" })
world.step()
check("菜单打开时不执行工具", world.answer(id) and world.answer(id).isError)

world.menu = false
id = press(world, "w", 5)
world.step()
check("平常可以按键", world.held[17] and not world.answer(id))
world.menu = true
world.step()
check("做到一半玩家打开菜单，马上停下", world.answer(id) and world.answer(id).isError)
check("并且松开按键", next(world.held) == nil)

print(string.format("%d 项通过，%d 项失败", passed, failed))
os.exit(failed == 0 and 0 or 1)
