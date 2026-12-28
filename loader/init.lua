-- 插件加载器。各模组的 lua/main.lua 里写一行：dofile("../../../plugins/loader/init.lua")
--
-- 插件放在游戏根目录的 plugins 文件夹，装一次，所有模组都能用。WSE2 只允许 Lua 写当前模组的
-- lua 文件夹，所以设置和存档数据写在那里。
local VERSION = "1.0"
local ROOT = "../../../plugins/"
local DATA = "plugin_data"
if rawget(_G, "LOADER") then return LOADER end

local order = dofile(ROOT .. "loader/order.lua")
local store = dofile(ROOT .. "loader/store.lua")
local text = dofile(ROOT .. "loader/text.lua")
text.detect(game)
local say = text.say
local loader = { version = VERSION, plugins = {}, order = {}, why = {}, apis = {}, say = say, pick = text.pick, spaced = text.spaced }
LOADER = loader

local file = io.open("plugins.log", "w")
local lines = {}
function loader.log(line, ...)
	if select("#", ...) > 0 then line = string.format(line, ...) end
	line = os.date("%H:%M:%S ") .. line
	lines[#lines + 1] = line
	if #lines > 400 then table.remove(lines, 1) end
	if file then
		file:write(line, "\n")
		file:flush()
	end
end
loader.lines = lines

---------------------------------------------------------------- 找到插件

-- WSE2 把 1.1.5.9 报成 1159
local function wse2_version()
	local ok, value = pcall(function() return (game.store_wse_version(0, 1)) end)
	local a, b, c, d = tostring(ok and value or ""):match("^(%d)(%d)(%d)(%d+)$")
	return a and table.concat({ a, b, c, d }, ".") or "0"
end

local function module_name()
	local ini = io.open("../module.ini", "r")
	if ini then ini:close() end
	-- 上一级目录的名字就是模组名。Lua 看不到绝对路径，从 Modules 里逐个对照这份日志文件
	local mark = "loader_mark"
	local own = io.open(mark, "w")
	if own then
		own:write(tostring(getTime and getTime() or os.clock()))
		own:close()
		local written = io.open(mark):read("*a")
		for name in lsdir("../..") do
			if name ~= "." and name ~= ".." then
				local other = io.open("../../" .. name .. "/lua/" .. mark, "r")
				if other then
					local same = other:read("*a") == written
					other:close()
					if same then
						os.remove(mark)
						return name
					end
				end
			end
		end
		os.remove(mark)
	end
	return "?"
end

local function discover()
	local found = {}
	for name in assert(lsdir(ROOT:sub(1, -2))) do
		local path = ROOT .. name .. "/plugin.lua"
		local probe = name ~= "." and name ~= ".." and name ~= "loader" and io.open(path, "r")
		if probe then
			probe:close()
			local ok, manifest = pcall(dofile, path)
			if not ok or type(manifest) ~= "table" then
				manifest = { error = say("plugin.lua 有错：%s", "plugin.lua failed: %s", tostring(manifest)) }
			end
			local wrong = order.mistake(manifest)
			if wrong then manifest = { error = say("plugin.lua 的 %s 格式不对，应当是一个表", "%s in plugin.lua has the wrong form, it should be a table", wrong) } end
			manifest.id = manifest.id or name
			manifest.folder = ROOT .. name .. "/"
			manifest.version = tostring(manifest.version or "0")
			manifest.title = manifest.name and text.pick(manifest.name) or manifest.id
			if not manifest.error and manifest.id ~= name then
				manifest.error = say("文件夹名要和 id 相同，id 是 %s", "the folder must be named after the id, which is %s", tostring(manifest.id))
				manifest.id = name
			end
			found[name] = manifest
		end
	end
	return found
end

-- plugins.txt 每行一个插件，+ 开 - 关，从上到下是玩家想要的顺序。“key F9”换掉打开插件菜单的按键
local function wanted()
	local list, seen = {}, {}
	local file = io.open(ROOT .. "plugins.txt", "r")
	if file then
		for line in file:lines() do
			loader.key = line:match("^%s*key%s+(%w+)") or loader.key
			local sign, id = line:match("^%s*([%+%-])%s*([%w_%-]+)")
			if id and not seen[id] then
				seen[id] = true
				list[#list + 1] = { id = id, on = sign == "+" }
			end
		end
		file:close()
	end
	-- 游戏里的菜单只能写模组目录，这份开关优先
	local switches = store.read(DATA .. "/switches.lua") or {}
	for id, on in pairs(switches) do
		if seen[id] then
			for _, entry in ipairs(list) do if entry.id == id then entry.on = on end end
		else
			list[#list + 1] = { id = id, on = on }
		end
	end
	loader.switches, loader.off = switches, {}
	for _, entry in ipairs(list) do loader.off[entry.id] = not entry.on or nil end
	return list
end

-- 玩家要不要这个插件，不管它这次有没有加载成功
function loader.enabled(id)
	if loader.switches[id] ~= nil then return loader.switches[id] end
	return not loader.off[id]
end
function loader.switch(id, on)
	loader.switches[id] = on
	mkdir(DATA)
	store.write(DATA .. "/switches.lua", loader.switches)
end

---------------------------------------------------------------- 运行插件

-- 加载器自己先读档、最后存档，这样插件在存档前写进 plugin.data() 的内容也能存下
local ranks = { module = 0, loader = -1, saver = math.huge }
local BUILTIN = { module = true, loader = true, saver = true }
local generation = {}
local hooks = dofile(ROOT .. "loader/hooks.lua").new(game, {
	log = loader.log,
	say = say,
	rank = function(owner) return ranks[owner] or 1e6 end,
	vital = function(owner) return BUILTIN[owner] or loader.plugins[owner] and loader.plugins[owner].vital end,
	failed = function(owner, reason)
		loader.why[owner] = say("连续出错，已停用：%s", "stopped after repeated errors: %s", reason)
		pcall(function() game.display_message(text.spaced(say("插件 %s 连续出错，已停用。详情见 plugins.log", "Plugin %s was stopped after repeated errors. See plugins.log", owner)), 0xFFFF6666) end)
	end,
})
hooks.generation = function(owner) return generation[owner] end
loader.hooks = hooks

local function settings_of(manifest)
	local saved = store.read(DATA .. "/settings/" .. manifest.id .. ".lua") or {}
	local out = {}
	for key, option in pairs(manifest.settings or {}) do
		local value = saved[key]
		if type(value) ~= type(option.default) then value = option.default end
		if option.choices then
			local known = false
			for _, choice in ipairs(option.choices) do known = known or choice == value end
			if not known then value = option.default end
		end
		if type(value) == "number" then
			value = math.max(option.min or value, math.min(option.max or value, value))
		end
		out[key] = value
	end
	return out
end

function loader.set(id, key, value)
	local plugin = loader.plugins[id]
	plugin.object.settings[key] = value
	mkdir(DATA)
	mkdir(DATA .. "/settings")
	store.write(DATA .. "/settings/" .. id .. ".lua", plugin.object.settings)
	local changed = plugin.object.on_setting
	if changed then hooks.run(id, changed, key, value) end
end

local saved = {}
local function object_for(manifest)
	local id = manifest.id
	local plugin = { id = id, version = manifest.version, settings = settings_of(manifest), folder = manifest.folder }
	function plugin.log(line, ...) loader.log(id .. ": " .. tostring(line), ...) end
	-- plugin.say("中文 %s", "English %s", 值) 按游戏语言取一种。显示在画面上的中文再过一遍
	-- plugin.spaced，游戏的中文字库才有字距
	plugin.say, plugin.pick, plugin.spaced = say, text.pick, text.spaced
	-- 给别的插件用的接口
	function plugin.provide(api) loader.apis[id] = api end
	function plugin.use(other)
		return loader.apis[other] or error(say("插件 %s 没有提供接口，请在 plugin.lua 的 requires 里写上它", "plugin %s offers no interface, list it in requires in plugin.lua", other), 2)
	end
	-- 随存档保存的数据，只能放数字、文字、布尔值和由它们组成的表
	function plugin.data()
		saved[id] = saved[id] or {}
		return saved[id]
	end
	-- 别的插件交来的函数，用它包一层再存下来。出错算交来的那个插件的，它停用或重新加载以后不再调用
	function plugin.callback(call)
		if call == nil then return nil end
		local owner = hooks.owner
		local born = generation[owner]
		return function(...)
			if hooks.stopped[owner] or generation[owner] ~= born then return end
			local result = { hooks.run(owner, call, ...) }
			if result[1] then return unpack(result, 2, table.maxn(result)) end
		end
	end
	local function in_every_mission(check, call)
		for i = 0, game.getNumTemplates() - 1 do
			game.addTrigger(i, check, 0, 0, function()
				call()
				return false
			end)
		end
	end
	-- 每一帧，任何任务里
	function plugin.on_mission_frame(call) in_every_mission(0, call) end
	-- 每次进战斗、城镇这类场景之前。agent 编号从头开始数，记下的编号要在这里清掉
	function plugin.on_mission_start(call) in_every_mission(-19, call) end
	return plugin
end

local function start(id)
	local manifest = loader.plugins[id]
	generation[id] = (generation[id] or 0) + 1
	manifest.object = object_for(manifest)
	if manifest.native then
		local bridge, value, reason = rawget(_G, "PLUGIN_NATIVE"), nil, say("这个插件带有 DLL，需要把加载器的 winhttp.dll 放到游戏根目录", "this plugin contains a DLL and needs the loader's winhttp.dll in the game folder")
		if bridge then
			value, reason = bridge.open(id)
			reason = text.pick(reason)
		end
		if value == nil then
			hooks.stop(id)
			loader.why[id] = reason
			return false
		end
		manifest.object.native = value
	end
	-- 每个插件有自己的全局表，互相不会改到对方的变量
	local env = setmetatable({ plugin = manifest.object }, { __index = _G })
	env._G = env
	-- 先找自己文件夹里的，没有才按模组的 lua 文件夹找
	local function inside(path)
		local own = io.open(manifest.folder .. path, "r")
		if own then own:close() end
		local chunk, why = loadfile(own and manifest.folder .. path or path)
		if not chunk then error(why, 3) end
		return setfenv(chunk, env)
	end
	env.loadfile = function(path) return inside(path) end
	env.dofile = function(path) return inside(path)() end
	local ok = hooks.run(id, function() return env.dofile(manifest.main or "main.lua") end)
	if not ok then
		hooks.stop(id)
		loader.why[id] = say("加载时出错，详情见 plugins.log", "failed to start, see plugins.log")
	end
	return ok
end

local function restart(id)
	hooks.clear(id)
	hooks.stopped[id] = nil
	loader.why[id] = nil
	local ok = start(id)
	loader.log(ok and say("重新加载了 %s", "reloaded %s", id) or say("重新加载 %s 失败：%s", "could not reload %s: %s", id, tostring(loader.why[id])))
	return ok
end

-- 改了插件的代码以后重新运行它，不用重启游戏。用到它的插件拿着旧的接口，也一起重新运行
function loader.reload(id)
	local fresh, manifest = pcall(dofile, ROOT .. id .. "/plugin.lua")
	if fresh and type(manifest) == "table" and not order.mistake(manifest) then loader.plugins[id].settings = manifest.settings end
	local again, ok = { [id] = true }, restart(id)
	for _, other in ipairs(loader.order) do
		for _, needed in ipairs(order.needs(loader.plugins[other])) do
			if again[needed] and not again[other] then
				again[other] = true
				restart(other)
			end
		end
	end
	return ok
end

---------------------------------------------------------------- 存档数据

local function slot_file(slot) return string.format("%s/saves/slot_%d.lua", DATA, slot) end
local function hours() return (game.store_current_hours(0)) end
hooks.run("saver", function()
	game.OnSave = function(slot)
		mkdir(DATA)
		mkdir(DATA .. "/saves")
		local good = {}
		for id, data in pairs(saved) do
			local fine, why = pcall(store.encode, data)
			if fine then
				good[id] = data
			else
				loader.log(say("%s 的数据没有存进存档 %d：%s", "the data of %s was not saved in slot %d: %s", id, slot, tostring(why)))
			end
		end
		local ok, why = store.write(slot_file(slot), { format = 1, hours = hours(), plugins = good })
		if not ok then loader.log(say("存档 %d 的插件数据没有写入：%s", "plugin data of save %d was not written: %s", slot, tostring(why))) end
	end
end)
hooks.run("loader", function()
	game.OnLoadSave = function(slot)
		local all = store.read(slot_file(slot))
		-- 去掉的插件的数据也留着，装回来还能接着用
		saved = all and all.plugins or {}
		if all and math.abs((all.hours or 0) - hours()) > 1 then
			loader.log(say("存档 %d 和插件数据的时间不同，可能被其他存档覆盖过", "save %d and its plugin data are from different times, another save may have replaced one of them", slot))
		end
		for _, id in ipairs(loader.order) do
			local call = loader.plugins[id].object.on_load
			if call and not hooks.stopped[id] then hooks.run(id, call) end
		end
	end
end)
function loader.new_game() saved = {} end

---------------------------------------------------------------- 问题报告

local function tail(path, count)
	local file = io.open(path, "r")
	if not file then return "" end
	local kept = {}
	for line in file:lines() do
		kept[#kept + 1] = line
		if #kept > count * 2 then for i = 1, count do table.remove(kept, 1) end end
	end
	file:close()
	return table.concat(kept, "\n", math.max(1, #kept - count + 1))
end

-- 把排查问题要用的内容写进一个文件：版本、插件和状态、设置、日志和游戏日志的结尾
function loader.report()
	local out = {}
	local function add(...) out[#out + 1] = string.format(...) end
	add("loader %s\nWSE2 %s\nmodule %s\ntime %s\n", VERSION, loader.host.wse2, loader.host.module, os.date("%Y-%m-%d %H:%M:%S"))
	local ids = {}
	for id in pairs(loader.plugins) do ids[#ids + 1] = id end
	table.sort(ids)
	local place = {}
	for i, id in ipairs(loader.order) do place[id] = i end
	add("[plugins]")
	for _, id in ipairs(ids) do
		local plugin = loader.plugins[id]
		add("%s %s %s: %s", place[id] or "-", id, plugin.version, loader.why[id] or "running")
		for key, value in pairs(plugin.object and plugin.object.settings or {}) do add("    %s = %s", key, tostring(value)) end
	end
	add("\n[shared hooks]")
	for _, item in ipairs(hooks.shared()) do add("%s %s: %s", item.kind, tostring(item.id), table.concat(item.owners, " ")) end
	add("\n[plugins.log]\n%s", table.concat(lines, "\n"))
	add("\n[rgl_log.txt]\n%s", tail("../../../rgl_log.txt", 200))
	local report, why = io.open("plugins_report.txt", "w")
	if not report then return nil, why end
	-- 日志里的路径可能带着 Windows 用户名
	local text = table.concat(out, "\n"):gsub("([Uu]sers[\\/])[^\\/\n]+", "%1...")
	report:write(text, "\n")
	report:close()
	return "Modules/" .. loader.host.module .. "/lua/plugins_report.txt"
end

---------------------------------------------------------------- 启动

local host = { loader = VERSION, wse2 = wse2_version(), module = module_name(), say = say }
loader.host = host
loader.plugins = discover()
loader.order, loader.why = order.resolve(loader.plugins, wanted(), host)
loader.log(say("加载器 %s，WSE2 %s，模组 %s", "loader %s, WSE2 %s, module %s", VERSION, host.wse2, host.module))
for i, id in ipairs(loader.order) do ranks[id] = i end
if game.script then
	hooks.run("loader", function()
		local ok, script = pcall(function() return game.script.game_start end)
		if ok and script then game.hookScript(script, function() loader.new_game() end) end
	end)
end
for _, id in ipairs(loader.order) do
	local plugin = loader.plugins[id]
	-- 依赖的插件加载失败时，不再运行它
	local blocked
	for _, other in ipairs(order.needs(plugin)) do if hooks.stopped[other] then blocked = other end end
	if blocked then
		hooks.stop(id)
		loader.why[id] = say("依赖的 %s 没有加载", "requires %s, which did not load", blocked)
	elseif start(id) then
		loader.log(say("已加载 %s %s", "loaded %s %s", id, plugin.version))
	end
end
local missing = {}
for id in pairs(loader.why) do missing[#missing + 1] = id end
table.sort(missing)
for _, id in ipairs(missing) do loader.log(say("没有加载 %s：%s", "did not load %s: %s", id, loader.why[id])) end
for _, item in ipairs(hooks.shared()) do
	loader.log(say("共用%s %s：%s", "shared %s %s: %s", item.kind, tostring(item.id), table.concat(item.owners, " ")))
end
hooks.run("loader", function() dofile(ROOT .. "loader/menu.lua")(loader) end)
return loader
