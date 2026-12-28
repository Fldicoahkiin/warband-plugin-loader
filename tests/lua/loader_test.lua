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
local text = dofile("loader/text.lua")
text.chinese = true
local host = { loader = "1.0", wse2 = "1.1.5.9", module = "Native", say = text.say }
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
	equal(why.a, "加载顺序互相等待：a b", "原因")
end)

---------------------------------------------------------------- 钩子
local function hooks_with(ranks)
	local fake, log, stopped = engine.new(), {}, {}
	local hooks = dofile("loader/hooks.lua").new(fake.game, {
		rank = function(owner) return ranks[owner] or 99 end,
		log = function(line) log[#log + 1] = line end,
		say = text.say,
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
-- prepare(env) 在加载器运行前改动它看到的全局变量
local function boot(files, state, prepare)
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
	env.io.lines = function(path) return assert(env.io.open(path)).lines() end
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
	files["../meshes.txt"] = files["../meshes.txt"] or "3\nmesh_load_window 0\nmesh_checkbox_off 0\nmesh_checkbox_on 0\n"
	env.game.script.game_start = "game_start"
	if prepare then prepare(env) end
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
	equal(loader.why.needs, "依赖的 bad 没有加载", "连带")
	equal(loader.why.good, nil, "好的")
	equal(loader.why.uses, nil, "用到接口的")
	equal(loader.why.syntax:match("^plugin.lua 有错") ~= nil, true, "清单写错")
end)
test("插件文件写错时日志指出是哪个文件哪一行", function()
	local loader = boot({ [P .. "typo/plugin.lua"] = "return {}", [P .. "typo/main.lua"] = "dofile('part.lua')", [P .. "typo/part.lua"] = "local a = 1\nlocal b = = 2" })
	local log = table.concat(loader.lines, "\n")
	equal(log:find("typo/part.lua:2:", 1, true) ~= nil, true, "日志\n" .. log)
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
test("模组自己后写的回调不会顶掉加载器的", function()
	local count = { [P .. "count/plugin.lua"] = "return {}", [P .. "count/main.lua"] = "plugin.provide({ data = plugin.data })" }
	local state = {}
	local loader, fake = boot(count, state)
	-- 模组的 main.lua 在加载器那一行之后才写这些
	local own = {}
	fake.game.OnSave = function(slot) own[#own + 1] = "save" .. slot end
	fake.game.OnLoadSave = function(slot) own[#own + 1] = "load" .. slot end
	fake.game.OnWorldTrigger = function() own[#own + 1] = "world" end
	fake.game.hookScript("game_start", function() own[#own + 1] = "start" end)
	fake.game.OnRglLogWrite("Loading time")
	loader.apis.count.data().n = 77
	fake.call("OnSave", 1)
	fake.script("game_start")
	equal(loader.apis.count.data().n, nil, "新游戏从头开始")
	fake.call("OnLoadSave", 1)
	equal(loader.apis.count.data().n, 77, "数据存下又读回")
	fake.press(0x44)
	equal(fake.overlays() ~= nil, true, "F10 打开菜单")
	equal(own, { "save1", "start", "load1", "world" }, "模组自己的也都收到")
end)
test("一个插件的数据存不了时，其他插件的照样存下", function()
	local files = { [P .. "bad/plugin.lua"] = "return {}", [P .. "bad/main.lua"] = "plugin.data().n = 1 / 0; plugin.provide(plugin.data)",
		[P .. "good/plugin.lua"] = "return {}", [P .. "good/main.lua"] = "plugin.provide(plugin.data)" }
	local state = {}
	local loader, fake = boot(files, state)
	loader.apis.good().n = 5
	fake.call("OnSave", 1)
	equal(table.concat(loader.lines, "\n"):find("bad 的数据没有存进存档 1", 1, true) ~= nil, true, "日志点名")
	local again, back = boot(files, state)
	back.call("OnLoadSave", 1)
	equal(again.apis.good().n, 5, "好的还在")
end)
test("plugin.lua 里写错种类的项目只影响它自己", function()
	for _, wrong in ipairs({ "requires = 'a'", "modules = 'Native'", "conflicts = 'x'", "settings = { speed = 5 }", "settings = 3" }) do
		local loader = boot({ [P .. "bad/plugin.lua"] = "return { " .. wrong .. " }", [P .. "bad/main.lua"] = "",
			[P .. "good/plugin.lua"] = "return {}", [P .. "good/main.lua"] = "" })
		equal(loader.order, { "good" }, wrong)
		equal(loader.why.bad:find("格式不对", 1, true) ~= nil, true, wrong)
	end
end)
test("重新加载一个插件时，用到它的也重新运行", function()
	local loader = boot({
		[P .. "lib/plugin.lua"] = "return {}", [P .. "lib/main.lua"] = "plugin.provide({})",
		[P .. "user/plugin.lua"] = "return { requires = { 'lib' } }", [P .. "user/main.lua"] = "plugin.provide({ lib = plugin.use('lib') })",
		[P .. "other/plugin.lua"] = "return {}", [P .. "other/main.lua"] = "plugin.provide({})",
	})
	local other = loader.apis.other
	loader.reload("lib")
	equal(loader.apis.user.lib == loader.apis.lib, true, "拿到新的接口")
	equal(loader.apis.other == other, true, "无关的不动")
end)
test("交给别的插件的函数出错算自己的，停用以后不再调用", function()
	local loader, fake = boot({
		[P .. "lib/plugin.lua"] = "return { vital = true }",
		[P .. "lib/main.lua"] = "local list = {}; plugin.provide({ on = function(f) list[#list + 1] = plugin.callback(f) end }); plugin.on_mission_frame(function() for _, f in ipairs(list) do f() end end)",
		[P .. "user/plugin.lua"] = "return { requires = { 'lib' } }",
		[P .. "user/main.lua"] = "calls = 0; plugin.provide({ calls = function() return calls end }); plugin.use('lib').on(function() calls = calls + 1 error('坏了') end)",
	})
	for _ = 1, 9 do fake.frame(0) end
	equal(loader.apis.user.calls(), 5, "五次以后停用")
	equal(loader.hooks.stopped, { user = true }, "停用的是写错的那个")
end)
test("一个函数一直出错时，同一个插件的其他函数正常也会停用", function()
	local loader, fake = boot({ [P .. "half/plugin.lua"] = "return {}",
		[P .. "half/main.lua"] = "plugin.on_mission_frame(function() end) plugin.on_mission_frame(function() error('坏了') end)" })
	for _ = 1, 20 do fake.frame(0) end
	equal(loader.hooks.stopped, { half = true }, "停用")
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

---------------------------------------------------------------- 菜单和文字
local function shown(fake)
	local out = {}
	for _, item in ipairs(fake.overlays() or {}) do if item.text and item.text ~= "" then out[#out + 1] = item.text end end
	return table.concat(out, "\n")
end
local function has(fake, words) if not shown(fake):find(words, 1, true) then error("界面上没有“" .. words .. "”：\n" .. shown(fake), 2) end end
local F9, F10, ESCAPE = 0x43, 0x44, 0x01

test("菜单列出插件和没有加载的原因，再按一次或按 Esc 关闭", function()
	local _, fake = boot({ [P .. "a/plugin.lua"] = "return { name = { zh = '甲', en = 'First' }, version = '2.1' }", [P .. "a/main.lua"] = "",
		[P .. "b/plugin.lua"] = "return { name = '乙', requires = { 'none' }, settings = { x = { name = '设置项', default = 1 } } }", [P .. "b/main.lua"] = "" })
	equal(fake.overlays(), nil, "按键前没有打开")
	fake.press(F10)
	has(fake, "甲 2.1")
	has(fake, "正在运行")
	fake.click("button", "乙")
	has(fake, "缺少依赖 none")
	equal(shown(fake):find("设置项", 1, true), nil, "没有加载的插件不显示设置")
	fake.press(F10)
	equal(fake.overlays(), nil, "再按一次关闭")
	fake.press(F10)
	fake.press(ESCAPE)
	equal(fake.overlays(), nil, "Esc 关闭")
end)
test("在菜单里关掉的插件下次不加载，再打开就回来", function()
	local files, state = { [P .. "a/plugin.lua"] = "return { name = '甲' }", [P .. "a/main.lua"] = "" }, {}
	local loader, fake = boot(files, state)
	fake.press(F10)
	fake.click("check_box", nil, 0)
	equal(loader.order, { "a" }, "这一次照常运行")
	has(fake, "重新启动游戏后生效")
	loader, fake = boot(files, state)
	equal(loader.order, {}, "下一次不加载")
	fake.press(F10)
	has(fake, "已关闭")
	fake.click("check_box", nil, 1)
	equal(boot(files, state).order, { "a" }, "又打开了")
end)
test("在菜单里改设置立刻告诉插件，并且记住", function()
	local files, state = { [P .. "s/plugin.lua"] = [[return { settings = {
			speed = { name = "速度", default = 1.5, min = 0.5, max = 3, step = 0.25 },
			mode = { default = "slow", choices = { "slow", "fast" }, labels = { "慢", "快" } } } }]],
		[P .. "s/main.lua"] = "local seen = {} plugin.on_setting = function(key, value) seen[key] = value end plugin.provide(seen)" }, {}
	local loader, fake = boot(files, state)
	fake.press(F10)
	has(fake, "速度")
	has(fake, "1.5")
	fake.click("slider", nil, 6)
	has(fake, "2")
	fake.click("combo_button", nil, 1)
	equal(loader.apis.s, { speed = 2, mode = "fast" }, "插件收到新的值")
	equal(boot(files, state).plugins.s.object.settings, { speed = 2, mode = "fast" }, "记住")
end)
test("plugins.txt 可以换掉打开菜单的按键", function()
	local _, fake = boot({ [P .. "plugins.txt"] = "key F9\n" })
	fake.press(F10)
	equal(fake.overlays(), nil, "F10 不再有用")
	fake.press(F9)
	has(fake, "plugins 文件夹里还没有插件")
end)
test("问题报告写进模组的 lua 文件夹，包含版本、状态和日志结尾", function()
	local state = {}
	local _, fake = boot({ [P .. "a/plugin.lua"] = "return { version = '2.1' }", [P .. "a/main.lua"] = "plugin.log('你好')",
		["../../../rgl_log.txt"] = "旧的一行\n读取 C:\\Users\\Alice\\Documents\\x.ini\n最后一行" }, state)
	fake.press(F10)
	fake.click("button", "导出问题报告")
	has(fake, "plugins_report.txt")
	for _, part in ipairs({ "WSE2 1.1.5.9", "a 2.1: running", "a: 你好", "最后一行" }) do
		equal(state["plugins_report.txt"]:find(part, 1, true) ~= nil, true, "报告里有 " .. part)
	end
	equal(state["plugins_report.txt"]:find("Alice", 1, true), nil, "不带用户名")
end)
test("游戏不是中文时文字用英文", function()
	engine.strings = { "Yes" }
	local loader, fake = boot({ [P .. "a/plugin.lua"] = "return { name = { zh = '甲', en = 'First' }, requires = { 'none' } }", [P .. "a/main.lua"] = "" })
	engine.strings = { "是" }
	equal(loader.why.a, "requires none, which is not installed", "原因")
	fake.press(F10)
	has(fake, "First")
	has(fake, "Close")
end)
test("DLL 插件收到打开的结果，没装加载器或打不开时说明原因", function()
	local files = { [P .. "n/plugin.lua"] = "return { native = true }", [P .. "n/main.lua"] = "plugin.provide(plugin.native.answer)" }
	equal(boot(files).why.n:find("winhttp.dll", 1, true) ~= nil, true, "没有装")
	local loader = boot(files, nil, function(env) env.PLUGIN_NATIVE = { open = function(id) return { answer = id .. "!" } end } end)
	equal(loader.apis.n, "n!", "拿到 DLL 给的值")
	loader = boot(files, nil, function(env) env.PLUGIN_NATIVE = { open = function() return nil, "版本不对\nwrong version" end } end)
	equal(loader.why.n, "版本不对", "原因")
	equal(loader.order, { "n" }, "其他插件不受影响")
end)

print(string.format("%d 项通过，%d 项失败", passed, failed))
os.exit(failed == 0 and 0 or 1)
