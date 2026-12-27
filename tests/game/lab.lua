-- 游戏内试验台。跳过建角，落到大地图后直接进入一个安静的场景，再运行 case.lua。
--
-- case.lua 返回一个函数，参数是 lab：
--   lab.log(格式, ...)      写进 lab.log
--   lab.check(名称, 是否成立, 说明)
--   lab.at(秒, 函数)        场景开始后多少秒执行一次
--   lab.frame(函数)         每帧执行
--   lab.shot(名称)          请外面的脚本截图
--   lab.key(扫描码)         请外面的脚本按一下键盘
--   lab.click(x, y)         请外面的脚本点鼠标，位置是占窗口宽、高的比例
--   lab.look(目标, 距离, 高度, 角度)  把镜头对准一个位置
--   lab.done()              结束，写出结果
local lab = { time = 0, passed = 0, failed = 0, tasks = {}, frames = {} }
local file = io.open("lab.log", "w")
function lab.log(format, ...)
	local line = select("#", ...) > 0 and string.format(format, ...) or tostring(format)
	file:write(string.format("%8.2f ", lab.time), line, "\n")
	file:flush()
end
function lab.check(name, ok, note)
	lab[ok and "passed" or "failed"] = lab[ok and "passed" or "failed"] + 1
	lab.log("%s %s %s", ok and "PASS" or "FAIL", name, note and tostring(note) or "")
end
function lab.at(time, call)
	local place = #lab.tasks + 1
	while place > 1 and lab.tasks[place - 1].time > time do place = place - 1 end
	table.insert(lab.tasks, place, { time = time, call = call })
end
function lab.frame(call) table.insert(lab.frames, call) end
-- 外面的脚本照做以前计时停住，后面的步骤不会改变画面
local function ask(...)
	lab.asked = (lab.asked or 0) + 1
	lab.waiting = getTime()
	lab.log(...)
end
function lab.shot(name) ask("SHOT %s", name) end
function lab.key(code) ask("KEY %d", code) end
function lab.click(x, y) ask("CLICK %.3f,%.3f", x, y) end
local function answered()
	if getTime() - lab.waiting > 5000 then return true end
	local seen = io.open("lab_done", "r")
	local count = seen and tonumber(seen:read("*a")) or 0
	if seen then seen:close() end
	return count >= lab.asked
end
function lab.done()
	if lab.over then return end
	lab.over = true
	lab.log("LAB RESULT %d passed, %d failed", lab.passed, lab.failed)
end

local config = dofile("lab_config.lua")
lab.config = config

local function guarded(what, call, ...)
	local ok, why = xpcall(call, debug.traceback, ...)
	if not ok then
		lab.log("LAB ERROR %s: %s", what, tostring(why))
		lab.done()
	end
	return ok
end

function lab.look(at, distance, height, angle)
	local a = math.rad(angle or 0)
	local pos = game.pos.new()
	pos.o.x = at.x + math.sin(a) * distance
	pos.o.y = at.y + math.cos(a) * distance
	pos.o.z = at.z + height
	-- 镜头沿自己的 Y 轴看
	local dx, dy, dz = at.x - pos.o.x, at.y - pos.o.y, at.z + (lab.aim or 0.8) - pos.o.z
	pos:rotZ(-math.deg(math.atan2(dx, dy)))
	pos:rotX(math.deg(math.atan2(dz, math.sqrt(dx * dx + dy * dy))))
	lab.camera = pos
end

local function template(name)
	for i = 0, game.getNumTemplates() - 1 do
		if game.getTemplateId(i) == name then return i end
	end
	error("没有任务模板 " .. name)
end

-- 载入存档时没有建角，直接就在大地图上。自定义战斗不经过战役
local skipped, launched, mission, began = config.load or config.custom, false, false, 0

-- 原版只在菜单里切换场景，所以先打开扎营菜单，在它的脚本里跳走
local function menu(name)
	local n = 0
	for line in io.lines("../menus.txt") do
		local id = line:match("^%s*(menu_[%w_]+)")
		if id == name then return n end
		if id then n = n + 1 end
	end
	error("没有菜单 " .. name)
end
local entering = false
local function enter()
	launched = true
	lab.log("LAB map")
	if lab.on_map then guarded("map", lab.on_map) end
	entering = true
	game.jump_to_menu(menu("menu_camp"))
end
game.hookOperation("jump_to_menu", function(number)
	if skipped then return true end
	skipped = true
	lab.log("LAB skipped menu %d", number)
	game.change_screen_map()
	return false
end)

game.hookOperation("set_background_mesh", function()
	-- 任务结束后先回到扎营菜单
	if lab.finish_on_map then game.change_screen_map() end
	if not entering then return true end
	entering = false
	guarded("scene", function()
		game.modify_visitors_at_site(config.scene)
		game.reset_visitors()
		game.set_jump_mission(template(config.template))
		game.jump_to_scene(config.scene)
		game.change_screen_mission()
	end)
	return true
end)
-- 新手提示框会停住大地图
for _, name in ipairs({ "dialog_box", "tutorial_box" }) do
	game.hookOperation(name, function() return false end)
end
local waiting = 0
game.hookScript(game.script.game_get_date_text, function()
	if skipped and not launched then guarded("enter", enter) end
	-- save 用例回到大地图后自动存档
	if lab.finish_on_map then
		if waiting == 0 then
			lab.log("LAB saving")
			game.OnSave = function(slot)
				lab.log("saved slot %d", slot)
				lab.done()
			end
			game.auto_save()
		end
		waiting = 1
	end
	return true
end)

game.addTrigger(config.template, 0, 0, 0, function()
	if not mission then
		mission = true
		began = getTime()
		lab.player = game.get_player_agent_no(0)
		game.agent_get_position(61, lab.player)
		lab.origin = game.preg[61].o
		lab.log("LAB mission, player %d", lab.player)
		guarded("case", function() dofile("case.lua")(lab) end)
	end
	if lab.over then return false end
	if lab.waiting then
		if answered() then
			began = began + getTime() - lab.waiting
			lab.waiting = nil
		end
	else
		lab.time = (getTime() - began) / 1000
	end
	-- 一帧跨过好几步时也按时间先后执行
	while not lab.waiting and lab.tasks[1] and lab.time >= lab.tasks[1].time do
		if not guarded("task", table.remove(lab.tasks, 1).call) then return false end
	end
	if lab.camera then
		game.mission_cam_set_mode(1)
		game.preg[60] = lab.camera
		game.mission_cam_set_position(60)
	end
	for _, call in ipairs(lab.frames) do
		if not guarded("frame", call) then return false end
	end
	if lab.time > (config.seconds or 60) then
		lab.log("LAB timeout")
		lab.done()
	end
	return false
end)
lab.log("LAB ready")
return lab
