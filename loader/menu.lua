-- 游戏里的插件菜单：大地图和战斗中按 F10 打开。能开关插件、改设置、导出问题报告。
local LOAD, RUN, CHANGE = -60, -61, -62
local ESCAPE = 0x01
local LEFT, SCROLL = 0x4, 0x2000
local KEYS = {
	F1 = 0x3B, F2 = 0x3C, F3 = 0x3D, F4 = 0x3E, F5 = 0x3F, F6 = 0x40, F7 = 0x41, F8 = 0x42, F9 = 0x43, F10 = 0x44, F11 = 0x57, F12 = 0x58,
}
local INK, FAINT, GOOD, BAD = 0x000000, 0x4A4034, 0x1E5A1E, 0x8C1A1A

-- 界面用到的网格，模组改过网格表时编号会变，所以按名称找
local function meshes()
	local ids, n = {}, 0
	for line in io.lines("../meshes.txt") do
		local id = line:match("^mesh_(%S+)")
		if id then ids[id], n = n, n + 1 end
	end
	return ids
end

return function(loader)
	local say, pick, spaced = loader.say, loader.pick, loader.spaced
	local selected, actions, index
	local notice, released = "", false
	local mesh = meshes()
	local name = tostring(loader.key or "F10"):upper()
	if not KEYS[name] then name = "F10" end
	local key = KEYS[name]

	local function size(x, y)
		local pos = game.pos.new()
		pos.o.x, pos.o.y = x / 1000, y / 1000
		return pos
	end
	local function put(overlay, x, y, scale)
		game.overlay_set_position(overlay, size(x, y))
		if scale then game.overlay_set_size(overlay, size(scale, scale)) end
		return overlay
	end
	local function text(words, x, y, scale, color)
		local overlay = put(game.create_text_overlay(0, spaced(words), LEFT), x, y, scale)
		game.overlay_set_color(overlay, color or INK)
		return overlay
	end
	-- 会自动换行的一段文字，y 是下边
	local function paragraph(words, x, y, width, height, color)
		local overlay = put(game.create_text_overlay(0, spaced(words), SCROLL), x, y, 800)
		game.overlay_set_area_size(overlay, size(width, height))
		game.overlay_set_color(overlay, color)
	end
	local function check(on, x, y, act)
		local overlay = put(game.create_check_box_overlay(0, mesh.checkbox_off, mesh.checkbox_on), x, y)
		game.overlay_set_val(overlay, on and 1 or 0)
		actions[overlay] = function(value) act(value == 1) end
	end
	local function button(words, x, y, scale, act)
		local overlay = put(game.create_button_overlay(0, spaced(words), LEFT), x, y, scale)
		actions[overlay] = act
		return overlay
	end
	-- 里面的内容放不下时出现滚动条。draw 收到可用的高度位置，返回用掉的高度。
	local function scroll(x, y, width, height, content, draw)
		local box = put(game.create_text_overlay(0, "", SCROLL), x, y)
		game.overlay_set_area_size(box, size(width, height))
		game.set_container_overlay(box)
		draw(math.max(content, height))
		game.set_container_overlay(-1)
	end
	local function show() game.start_presentation(index) end

	local function names()
		local out, seen = {}, {}
		for _, id in ipairs(loader.order) do
			out[#out + 1], seen[id] = id, true
		end
		local rest = {}
		for id in pairs(loader.plugins) do if not seen[id] then rest[#rest + 1] = id end end
		table.sort(rest)
		for _, id in ipairs(rest) do out[#out + 1] = id end
		return out
	end

	local function draw_list(ids)
		scroll(60, 130, 400, 490, #ids * 34, function(top)
			for i, id in ipairs(ids) do
				local y = top - i * 34
				check(loader.enabled(id), 4, y + 6, function(on)
					loader.switch(id, on)
					notice = say("开关在重新启动游戏后生效", "Switches take effect after restarting the game")
					show()
				end)
				local overlay = button(loader.plugins[id].title, 34, y, 900, function()
					selected = id
					show()
				end)
				game.overlay_set_color(overlay, loader.why[id] and BAD or INK)
			end
		end)
	end

	-- 设置项的控件。数字用滑块，按 step 一格一格走
	local function control(id, key, option, value, y)
		if type(option.default) == "boolean" then
			check(value, 4, y, function(on) loader.set(id, key, on) end)
		elseif option.choices then
			local combo = put(game.create_combo_button_overlay(0), 130, y, 650)
			for i, choice in ipairs(option.choices) do
				game.overlay_add_item(combo, spaced(pick(option.labels and option.labels[i] or choice)))
				if choice == value then game.overlay_set_val(combo, i - 1) end
			end
			actions[combo] = function(now) loader.set(id, key, option.choices[now + 1]) end
		elseif type(option.default) == "number" then
			local step = option.step or 1
			local low, high = option.min or 0, option.max or 100
			local slider = put(game.create_slider_overlay(0, 0, math.floor((high - low) / step + 0.5)), 130, y + 4, 700)
			game.overlay_set_val(slider, math.floor((value - low) / step + 0.5))
			local shown = text(string.format("%g", value), 200, y + 26, 850)
			actions[slider] = function(now)
				local new = low + now * step
				loader.set(id, key, new)
				game.overlay_set_text(shown, string.format("%g", new))
			end
		end
	end

	local function draw_plugin(id)
		local plugin = loader.plugins[id]
		local options = {}
		-- 没有加载的插件不能改设置
		for key in pairs(plugin.object and plugin.settings or {}) do options[#options + 1] = key end
		table.sort(options, function(a, b)
			local x, y = plugin.settings[a].order or 99, plugin.settings[b].order or 99
			if x ~= y then return x < y end
			return a < b
		end)
		text(plugin.title .. " " .. plugin.version, 500, 600, 1200)
		local state, color = say("正在运行", "Running"), GOOD
		if loader.why[id] then state, color = loader.why[id], BAD end
		paragraph(state, 500, 548, 430, 45, color)
		if plugin.description then paragraph(pick(plugin.description), 500, 480, 430, 65, FAINT) end
		scroll(500, 170, 430, 300, #options * 62, function(top)
			for i, key in ipairs(options) do
				local option = plugin.settings[key]
				local y = top - i * 62
				local boolean = type(option.default) == "boolean"
				text(pick(option.name or key), boolean and 34 or 4, y + 26, 850)
				local value = plugin.object and plugin.object.settings[key]
				if value == nil then value = option.default end
				control(id, key, option, value, boolean and y + 30 or y)
			end
		end)
		if not loader.why[id] or loader.hooks.stopped[id] then
			button(say("重新加载", "Reload"), 500, 125, 800, function()
				local ok = loader.reload(id)
				notice = ok and say("已重新加载 %s", "Reloaded %s", plugin.title) or say("重新加载失败，见 plugins.log", "Reload failed, see plugins.log")
				show()
			end)
		end
	end

	index = game.addPrsnt({
		id = "plugin_loader", mesh = mesh.load_window or 0, flags = { 2 },
		triggers = {
			[LOAD] = function()
				game.set_fixed_point_multiplier(1000)
				game.presentation_set_duration(999999)
				actions = {}
				text(say("插件", "Plugins"), 60, 670, 1600)
				text(say("加载器 %s    WSE2 %s    模组 %s", "Loader %s    WSE2 %s    Module %s", loader.version, loader.host.wse2, loader.host.module), 200, 676, 800, FAINT)
				local ids = names()
				if #ids == 0 then
					text(say("plugins 文件夹里还没有插件", "The plugins folder is empty"), 60, 600, 900)
				else
					selected = loader.plugins[selected or ""] and selected or ids[1]
					draw_list(ids)
					draw_plugin(selected)
				end
				text(notice, 60, 90, 800, FAINT)
				notice = ""
				button(say("导出问题报告", "Export a report"), 60, 50, 900, function()
					local path, why = loader.report()
					notice = path and say("已写到 %s", "Written to %s", path) or say("没有写入：%s", "Not written: %s", tostring(why))
					show()
				end)
				button(say("关闭 (%s)", "Close (%s)", name), 800, 50, 900, function() game.presentation_set_duration(0) end)
			end,
			[RUN] = function()
				-- 打开菜单的那次按键松开以后，再按一次才是关闭
				if not released then released = not (game.key_is_down(key)) end
				-- Esc 会同时打开引擎的暂停菜单，回到游戏时这个菜单应当已经关了
				if (game.key_clicked(ESCAPE)) or released and (game.key_clicked(key)) then game.presentation_set_duration(0) end
			end,
			[CHANGE] = function()
				local act = actions[(game.store_trigger_param_1(0))]
				if act then act((game.store_trigger_param_2(0))) end
			end,
		},
	})
	-- 给替玩家操作的插件用：菜单里的开关只能由玩家自己动
	loader.menu = { key = key, is_open = function() return (game.is_presentation_active(index)) and true or false end }
	-- id 是打开时选中的插件，可以不写
	function loader.open_menu(id)
		selected = id or selected
		show()
	end

	local function watch()
		if (game.key_clicked(key)) and not (game.is_presentation_active(index)) then
			released = false
			show()
		end
	end
	game.OnWorldTrigger = watch
	for template = 0, game.getNumTemplates() - 1 do
		game.addTrigger(template, 0, 0, 0, function()
			watch()
			return false
		end)
	end
end
