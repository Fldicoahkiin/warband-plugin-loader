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
local loader = { version = VERSION, plugins = {}, order = {}, why = {}, apis = {} }
LOADER = loader

local file = io.open("plugins.log", "w")
local lines = {}
function loader.log(text, ...)
	if select("#", ...) > 0 then text = string.format(text, ...) end
	lines[#lines + 1] = text
	if #lines > 400 then table.remove(lines, 1) end
	if file then
		file:write(os.date("%H:%M:%S "), text, "\n")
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
		local text = io.open(mark):read("*a")
		for name in lsdir("../..") do
			if name ~= "." and name ~= ".." then
				local other = io.open("../../" .. name .. "/lua/" .. mark, "r")
				if other then
					local same = other:read("*a") == text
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
				manifest = { error = "plugin.lua 有错：" .. tostring(manifest) }
			end
			manifest.id = manifest.id or name
			manifest.folder = ROOT .. name .. "/"
			manifest.version = tostring(manifest.version or "0")
			if not manifest.error and manifest.id ~= name then
				manifest.error = "文件夹名要和 id 相同，id 是 " .. tostring(manifest.id)
				manifest.id = name
			end
			found[name] = manifest
		end
	end
	return found
end

-- plugins.txt 每行一个插件，+ 开 - 关，从上到下是玩家想要的顺序
local function wanted()
	local list, seen = {}, {}
	local text = io.open(ROOT .. "plugins.txt", "r")
	if text then
		for line in text:lines() do
			local sign, id = line:match("^%s*([%+%-])%s*([%w_%-]+)")
			if id and not seen[id] then
				seen[id] = true
				list[#list + 1] = { id = id, on = sign == "+" }
			end
		end
		text:close()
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
	loader.switches = switches
	return list
end

function loader.switch(id, on)
	loader.switches[id] = on
	mkdir(DATA)
	store.write(DATA .. "/switches.lua", loader.switches)
end

---------------------------------------------------------------- 运行插件

local ranks = { module = 0 }
local generation = {}
local hooks = dofile(ROOT .. "loader/hooks.lua").new(game, {
	log = loader.log,
	rank = function(owner) return ranks[owner] or math.huge end,
	failed = function(owner, reason)
		loader.why[owner] = "连续出错，已停用：" .. reason
		pcall(function() game.display_message("插件 " .. owner .. " 连续出错，已停用。详情见 plugins.log", 0xFFFF6666) end)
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
	function plugin.log(text, ...) loader.log(id .. "：" .. tostring(text), ...) end
	-- 给别的插件用的接口
	function plugin.provide(api) loader.apis[id] = api end
	function plugin.use(other)
		return loader.apis[other] or error("插件 " .. other .. " 没有提供接口，请在 plugin.lua 的 requires 里写上它", 2)
	end
	-- 随存档保存的数据，只能放数字、文字、布尔值和由它们组成的表
	function plugin.data()
		saved[id] = saved[id] or {}
		return saved[id]
	end
	-- 每一帧，任何任务里
	function plugin.on_mission_frame(call)
		for i = 0, game.getNumTemplates() - 1 do
			game.addTrigger(i, 0, 0, 0, function()
				call()
				return false
			end)
		end
	end
	return plugin
end

local function start(id)
	local manifest = loader.plugins[id]
	generation[id] = (generation[id] or 0) + 1
	manifest.object = object_for(manifest)
	-- 每个插件有自己的全局表，互相不会改到对方的变量
	local env = setmetatable({ plugin = manifest.object }, { __index = _G })
	env._G = env
	local function inside(path)
		local chunk, why = loadfile(manifest.folder .. path)
		if not chunk then chunk, why = loadfile(path) end
		if not chunk then error(why, 3) end
		return setfenv(chunk, env)
	end
	env.loadfile = function(path) return inside(path) end
	env.dofile = function(path) return inside(path)() end
	local ok = hooks.run(id, function() return env.dofile(manifest.main or "main.lua") end)
	if not ok then
		hooks.stop(id)
		loader.why[id] = "加载时出错，详情见 plugins.log"
	end
	return ok
end

-- 改了插件的代码以后重新运行它，不用重启游戏
function loader.reload(id)
	hooks.clear(id)
	hooks.stopped[id] = nil
	loader.why[id] = nil
	local ok = start(id)
	loader.log("重新加载 %s：%s", id, ok and "成功" or "失败")
	return ok
end

---------------------------------------------------------------- 存档数据

local function slot_file(slot) return string.format("%s/saves/slot_%d.lua", DATA, slot) end
local function hours() return (game.store_current_hours(0)) end
hooks.run("module", function()
	game.OnSave = function(slot)
		mkdir(DATA)
		mkdir(DATA .. "/saves")
		local ok, why = store.write(slot_file(slot), { format = 1, hours = hours(), plugins = saved })
		if not ok then loader.log("存档 %d 的插件数据没有写入：%s", slot, tostring(why)) end
	end
	game.OnLoadSave = function(slot)
		local all = store.read(slot_file(slot))
		-- 去掉的插件的数据也留着，装回来还能接着用
		saved = all and all.plugins or {}
		if all and math.abs((all.hours or 0) - hours()) > 1 then
			loader.log("存档 %d 和插件数据的时间不同，可能被其他存档覆盖过", slot)
		end
		for _, id in ipairs(loader.order) do
			local call = loader.plugins[id].object.on_load
			if call and not hooks.stopped[id] then hooks.run(id, call) end
		end
	end
end)
function loader.new_game() saved = {} end

---------------------------------------------------------------- 启动

local host = { loader = VERSION, wse2 = wse2_version(), module = module_name() }
loader.host = host
loader.plugins = discover()
loader.order, loader.why = order.resolve(loader.plugins, wanted(), host)
loader.log("加载器 %s，WSE2 %s，模组 %s", VERSION, host.wse2, host.module)
for i, id in ipairs(loader.order) do ranks[id] = i end
if game.script then
	hooks.run("module", function()
		local ok, script = pcall(function() return game.script.game_start end)
		if ok and script then game.hookScript(script, function() loader.new_game() end) end
	end)
end
for _, id in ipairs(loader.order) do
	local plugin = loader.plugins[id]
	-- 依赖的插件加载失败时，不再运行它
	local blocked
	for key, value in pairs(plugin.requires or {}) do
		local other = type(key) == "number" and value or key
		if hooks.stopped[other] then blocked = other end
	end
	if blocked then
		hooks.stop(id)
		loader.why[id] = "依赖的 " .. blocked .. " 没有加载成功"
	elseif start(id) then
		loader.log("已加载 %s %s", id, plugin.version)
	end
end
local missing = {}
for id in pairs(loader.why) do missing[#missing + 1] = id end
table.sort(missing)
for _, id in ipairs(missing) do loader.log("没有加载 %s：%s", id, loader.why[id]) end
for _, item in ipairs(hooks.shared()) do
	loader.log("共用%s %s：%s", item.kind, tostring(item.id), table.concat(item.owners, "、"))
end
hooks.run("module", function() dofile(ROOT .. "loader/menu.lua")(loader) end)
return loader
