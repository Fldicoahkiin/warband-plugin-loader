-- 一个插件常用的几样东西都在这里：触发器、设置、跟着存档走的数据、两种语言的文字。
local say = plugin.say

-- 触发器编号取自模块系统的 header_triggers.py
local ON_KILLED_OR_WOUNDED = -26

for template = 0, game.getNumTemplates() - 1 do
	game.addTrigger(template, ON_KILLED_OR_WOUNDED, 0, 0, function()
		local dead, killer = game.store_trigger_param_1(0), game.store_trigger_param_2(0)
		-- 返回“成立或不成立”的命令要多加一层括号，只取第一个值
		if killer ~= (game.get_player_agent_no(0)) or not (game.agent_is_human(dead)) then return false end
		if (game.agent_is_ally(dead)) then return false end
		-- plugin.data() 里的内容会随存档保存，读档时自动换回来
		local data = plugin.data()
		data.count = (data.count or 0) + 1
		if data.count % plugin.settings.every == 0 then
			local color = plugin.settings.gold and 0xFFFFD24A or 0xFFFFFFFF
			game.display_message(plugin.spaced(say("你已经击倒了 %d 个敌人", "You have knocked down %d enemies", data.count)), color)
		end
		return false
	end)
end

-- 其他插件可以用 plugin.use("kill_counter").count() 读到这个数字
plugin.provide({ count = function() return plugin.data().count or 0 end })
