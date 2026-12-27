-- 加载器的离线测试。用法：luajit tests/lua/loader_test.lua（在仓库根目录）
package.path = "tests/lua/?.lua;" .. package.path
local engine = require("engine")
local passed, failed = 0, 0

local function show(value)
	if type(value) ~= "table" then return tostring(value) end
	local out = {}
	for key, item in pairs(value) do out[#out + 1] = tostring(key) .. "=" .. show(item) end
	table.sort(out)
	return "{" .. table.concat(out, ", ") .. "}"
end
local function equal(actual, expected, what)
	if show(actual) ~= show(expected) then error(string.format("%s：得到 %s，应为 %s", what, show(actual), show(expected)), 2) end
end
local function test(name, call)
	local ok, why = xpcall(call, debug.traceback)
	if ok then passed = passed + 1 else failed = failed + 1; print("失败 " .. name .. "\n  " .. tostring(why)) end
end

---------------------------------------------------------------- 顺序
local order = dofile("loader/order.lua")
local host = { loader = "1.0", wse2 = "1.1.5.9", module = "Native" }
local function plugin(fields)
	fields.version = fields.version or "1.0"
	return fields
end

test("版本按数字比较", function()
	equal(order.compare("1.1.5.10", "1.1.5.9"), 1, "十大于九")
	equal(order.compare("1.2", "1.2.0"), 0, "缺的位当作零")
	equal(order.satisfies("1.1.5.9", ">=1.1.5.7 <2"), true, "范围内")
	equal(order.satisfies("1.1.4.6", ">=1.1.5.7"), false, "太旧")
end)
test("依赖先加载，其余按玩家的顺序", function()
	local all = { a = plugin({ requires = { "z" } }), b = plugin({}), z = plugin({}) }
	local list = order.resolve(all, { { id = "a", on = true }, { id = "b", on = true } }, host)
	equal(list, { "b", "z", "a" }, "a 等 z")
	list = order.resolve(all, { { id = "z", on = true }, { id = "a", on = true }, { id = "b", on = true } }, host)
	equal(list, { "z", "a", "b" }, "z 排前面时不用等")
end)
test("缺依赖、版本不够和被关掉都说明原因", function()
	local all = {
		a = plugin({ requires = { lib = ">=2" } }), lib = plugin({ version = "1.5" }), b = plugin({ requires = { "none" } }),
		c = plugin({ requires = { "off" } }), off = plugin({}), new = plugin({ wse2 = ">=1.2" }), other = plugin({ modules = { "Pendor" } }),
	}
	local list, why = order.resolve(all, { { id = "off", on = false } }, host)
	equal(list, { "lib" }, "只剩 lib")
	equal(why.a, "需要 lib >=2，当前是 1.5", "版本")
	equal(why.b, "缺少依赖 none", "缺少")
	equal(why.c, "依赖的 off 没有加载", "连带")
	equal(why.new, "需要 WSE2 >=1.2，当前是 1.1.5.9", "引擎版本")
	equal(why.other, "不用于模组 Native", "模组")
end)
test("冲突时保留玩家排在前面的", function()
	local all = { a = plugin({ conflicts = { "b" } }), b = plugin({}) }
	local list, why = order.resolve(all, { { id = "b", on = true } }, host)
	equal(list, { "b" }, "b 在前")
	equal(why.a, "与 b 冲突", "原因")
end)
test("互相等待时都不加载", function()
	local all = { a = plugin({ after = { "b" } }), b = plugin({ after = { "a" } }), c = plugin({}) }
	local list, why = order.resolve(all, {}, host)
	equal(list, { "c" }, "只有 c")
	equal(why.a, "加载顺序互相等待：a、b", "原因")
end)

---------------------------------------------------------------- 钩子
local function hooks_with(ranks)
	local fake, log, stopped = engine.new(), {}, {}
	local hooks = dofile("loader/hooks.lua").new(fake.game, {
		rank = function(owner) return ranks[owner] or 99 end,
		log = function(text) log[#log + 1] = text end,
		failed = function(owner) stopped[#stopped + 1] = owner end,
	})
	return fake, hooks, log, stopped
end

test("两个插件都能收到同一个脚本，参数依次传递", function()
	local fake, hooks = hooks_with({ a = 1, b = 2 })
	hooks.run("b", function() fake.game.hookScript("s", function(x) return x * 10 end) end)
	hooks.run("a", function() fake.game.hookScript("s", function(x) return x + 1 end) end)
	equal(fake.script("s", 4), { 50 }, "先 a 后 b")
end)
test("拦下脚本后，后面的插件没收到会记下来", function()
	local fake, hooks, log = hooks_with({ a = 1, b = 2 })
	local reached = false
	hooks.run("a", function() fake.game.hookScript("s", function() return false end) end)
	hooks.run("b", function() fake.game.hookScript("s", function() reached = true end) end)
	equal(fake.script("s", 1), nil, "没有执行")
	equal(reached, false, "b 没有收到")
	equal(log[1], "a 拦下了脚本 s，b 的改动这次没有生效", "记录")
	fake.script("s", 1)
	equal(#log, 1, "只记一次")
end)
test("操作的返回值原样交给引擎", function()
	local fake, hooks = hooks_with({ a = 1, b = 2 })
	hooks.run("a", function() fake.game.hookOperation("o", function() end) end)
	hooks.run("b", function() fake.game.hookOperation("o", function() return false, true, 7 end) end)
	equal({ fake.operation("o") }, { false, true, 7 }, "三个值")
end)
test("直接给 OnSave 赋值的写法也能共存", function()
	local fake, hooks = hooks_with({ a = 1, b = 2 })
	local seen = {}
	hooks.run("a", function() fake.game.OnSave = function(slot) seen[#seen + 1] = "a" .. slot end end)
	hooks.run("b", function() fake.game.OnSave = function(slot) seen[#seen + 1] = "b" .. slot end end)
	fake.call("OnSave", 3)
	equal(seen, { "a3", "b3" }, "两个都收到")
end)
test("一个插件出错不影响别的，连续出错后停用", function()
	local fake, hooks, _, stopped = hooks_with({ bad = 1, good = 2 })
	local count = 0
	hooks.run("bad", function()
		fake.game.hookScript("s", function() error("坏了") end)
		fake.game.addTrigger(0, 0, 0, 0, function() error("坏了") end)
	end)
	hooks.run("good", function() fake.game.hookScript("s", function() count = count + 1 end) end)
	for _ = 1, 6 do fake.script("s", 1) end
	equal(count, 6, "好的一直收到")
	equal(stopped, { "bad" }, "坏的停用")
	fake.frame(0)
end)
test("取消最后一个钩子后还给引擎", function()
	local fake, hooks = hooks_with({ a = 1 })
	hooks.run("a", function() fake.game.hookScript("s", function() end) end)
	equal(fake.hooked("s"), true, "占用")
	hooks.clear("a")
	equal(fake.hooked("s"), false, "归还")
end)

---------------------------------------------------------------- 数据
local store = dofile("loader/store.lua")
test("数据写出再读回不变，读取时不执行代码", function()
	local value = { a = { 1, 2.5, -3 }, ["中文\n\"引号\""] = true, [7] = "x\0y", nested = { deep = { false } } }
	equal(store.decode(store.encode(value)), value, "往返")
	equal(store.decode("return os.remove('x')"), nil, "拒绝调用")
	equal(pcall(store.encode, { f = print }), false, "不能存函数")
end)

---------------------------------------------------------------- 整个加载器
local real = { open = io.open, loadfile = loadfile, dofile = dofile }
-- 在内存里放一个游戏目录，加载器看到的路径与游戏里相同
local function boot(files, state)
	state = state or {}
	local fake = engine.new()
	local env = setmetatable({}, { __index = _G })
	env._G = env
	local function normal(path)
		if path:sub(1, 23) == "../../../plugins/loader" then return nil, "loader" .. path:sub(24) end
		return path
	end
	local function read(path)
		local inside, disk = normal(path)
		if disk then
			local file = real.open(disk)
			if not file then return nil end
			local text = file:read("*a")
			file:close()
			return text
		end
		return state[inside] or files[inside]
	end
	env.io = { open = function(path, mode)
		if (mode or "r"):sub(1, 1) == "w" then
			if path:sub(1, 3) == "../" then return nil, "只读" end
			state[path] = ""
			return { write = function(_, ...) state[path] = state[path] .. table.concat({ ... }) end, flush = function() end, close = function() end }
		end
		local text = read(path)
		if not text then return nil, "没有 " .. path end
		local at = 1
		return {
			read = function() return text end, close = function() end,
			lines = function() return text:gmatch("([^\n]+)") end,
		}
	end }
	env.os = { date = function() return "" end, clock = function() return 1 end, remove = function(path) state[path] = nil end,
		rename = function(from, to) state[to], state[from] = state[from], nil return true end }
	env.mkdir = function() return true end
	env.lsdir = function(dir)
		local names = {}
		for path in pairs(files) do
			if path:sub(1, #dir + 1) == dir .. "/" then names[path:sub(#dir + 2):match("^[^/]+")] = true end
		end
		return pairs(names)
	end
	env.loadfile = function(path)
		local text = read(path)
		if not text then return nil, "没有 " .. path end
		local chunk, why = loadstring(text, "@" .. path)
		return chunk and setfenv(chunk, env), why
	end
	env.dofile = function(path) return assert(env.loadfile(path))() end
	env.game = fake.game
	env.game.script.game_start = "game_start"
	return env.dofile("../../../plugins/loader/init.lua"), fake, state, env
end
local P = "../../../plugins/"

test("两个改同一处的插件同时生效，第三方脚本不用改", function()
	local loader, fake = boot({
		[P .. "plain/plugin.lua"] = "return { version = '1.0' }",
		[P .. "plain/main.lua"] = "count = 0; game.hookScript(game.script.tax, function(x) count = count + 1 return x + 1 end)",
		[P .. "double/plugin.lua"] = "return { version = '1.0', after = { 'plain' } }",
		[P .. "double/main.lua"] = "count = 100; game.hookScript(game.script.tax, function(x) return x * 2 end)",
	})
	equal(loader.order, { "plain", "double" }, "顺序")
	equal(fake.script("tax", 4), { 10 }, "先加一再乘二")
	equal(loader.hooks.shared(), { { kind = "脚本", id = "tax", owners = { "plain", "double" } } }, "共用的钩子列得出来")
end)
test("一个加载失败，依赖它的不加载，其他照常", function()
	local loader = boot({
		[P .. "bad/plugin.lua"] = "return {}", [P .. "bad/main.lua"] = "error('坏了')",
		[P .. "needs/plugin.lua"] = "return { requires = { 'bad' } }", [P .. "needs/main.lua"] = "",
		[P .. "good/plugin.lua"] = "return {}", [P .. "good/main.lua"] = "plugin.provide({ answer = 42 })",
		[P .. "uses/plugin.lua"] = "return { requires = { 'good' } }", [P .. "uses/main.lua"] = "assert(plugin.use('good').answer == 42)",
		[P .. "syntax/plugin.lua"] = "return {", [P .. "syntax/main.lua"] = "",
	})
	equal(loader.why.bad, "加载时出错，详情见 plugins.log", "坏的")
	equal(loader.why.needs, "依赖的 bad 没有加载成功", "连带")
	equal(loader.why.good, nil, "好的")
	equal(loader.why.uses, nil, "用到接口的")
	equal(loader.why.syntax:match("^plugin.lua 有错") ~= nil, true, "清单写错")
end)
test("存档数据按插件分开，拆掉再装回来还在", function()
	local counter = { [P .. "counter/plugin.lua"] = "return {}",
		[P .. "counter/main.lua"] = "game.hookScript('tick', function() local d = plugin.data() d.n = (d.n or 0) + 1 end); plugin.on_load = function() seen = plugin.data().n end; plugin.provide({ n = function() return plugin.data().n end })" }
	local other = { [P .. "other/plugin.lua"] = "return {}", [P .. "other/main.lua"] = "" }
	local state = {}
	local loader, fake = boot(counter, state)
	fake.script("tick") fake.script("tick")
	fake.call("OnSave", 1)
	fake.script("game_start")
	equal(loader.apis.counter.n(), nil, "新游戏从头开始")
	-- 没有这个插件时读档再存档
	local _, without = boot(other, state)
	without.call("OnLoadSave", 1)
	without.call("OnSave", 1)
	local again, back = boot(counter, state)
	back.call("OnLoadSave", 1)
	equal(again.apis.counter.n(), 2, "数据还在")
end)
test("设置有默认值、有范围，改了会记住", function()
	local files = { [P .. "s/plugin.lua"] = "return { settings = { speed = { default = 5, min = 1, max = 9 }, on = { default = true } } }", [P .. "s/main.lua"] = "plugin.provide(plugin.settings)" }
	local state = {}
	local loader = boot(files, state)
	equal(loader.apis.s, { speed = 5, on = true }, "默认值")
	loader.set("s", "speed", 8)
	loader.set("s", "on", false)
	equal(boot(files, state).apis.s, { speed = 8, on = false }, "记住")
end)
test("plugins.txt 决定开关，游戏里的开关优先", function()
	local files = { [P .. "a/plugin.lua"] = "return {}", [P .. "a/main.lua"] = "", [P .. "b/plugin.lua"] = "return {}", [P .. "b/main.lua"] = "",
		[P .. "plugins.txt"] = "# 注释\n+ b\n- a\n" }
	local state = {}
	local loader = boot(files, state)
	equal(loader.order, { "b" }, "a 关着")
	loader.switch("a", true)
	loader.switch("b", false)
	equal(boot(files, state).order, { "a" }, "反过来")
end)
test("任务里的触发器和每帧函数都能运行", function()
	local loader, fake = boot({ [P .. "t/plugin.lua"] = "return {}",
		[P .. "t/main.lua"] = [[local seen = {}
			game.addTrigger(0, 0, 0, 0, function() return true end, function() seen[#seen + 1] = "后续" end)
			plugin.on_mission_frame(function() seen[#seen + 1] = "每帧" end)
			plugin.provide(seen)]] })
	equal(loader.why, {}, "没有出错")
	fake.frame(0)
	fake.frame(1)
	equal(loader.apis.t, { "后续", "每帧", "每帧" }, "模板 0 两个，模板 1 一个")
end)
test("重新加载后只剩新代码的钩子", function()
	local files = { [P .. "live/plugin.lua"] = "return {}", [P .. "live/main.lua"] = "game.hookScript('s', function(x) return x + 1 end); game.addTrigger(0,0,0,0,function() ticks = (ticks or 0) + 1; plugin.provide(ticks) end)" }
	local loader, fake = boot(files)
	files[P .. "live/main.lua"] = "game.hookScript('s', function(x) return x + 100 end)"
	loader.reload("live")
	equal(fake.script("s", 1), { 101 }, "只有新的")
	fake.frame(0)
	equal(loader.apis.live, nil, "旧触发器不再运行")
end)

print(string.format("%d 项通过，%d 项失败", passed, failed))
os.exit(failed == 0 and 0 or 1)
