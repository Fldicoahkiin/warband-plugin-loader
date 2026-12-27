-- 界面和日志的文字。say("中文 %s", "English %s", 值) 按游戏语言取一种，所以两种写法总在一起。
local M = { chinese = false }

-- 模组的字符串表是翻译过的，里面有汉字就说明玩家用的是中文。中文字库只有这时才会载入。
function M.detect(game)
	M.chinese = false
	for id = 0, 400 do
		local ok, value = pcall(game.getString, id)
		if not ok then break end
		if value:find("[\228-\233][\128-\191][\128-\191]") then
			M.chinese = true
			break
		end
	end
	return M.chinese
end

function M.say(zh, en, ...)
	local text = M.chinese and zh or en
	if select("#", ...) == 0 then return text end
	return (string.format(text, ...))
end

-- 两种语言写在一起的文字：{ zh = , en = }，或者 DLL 插件返回的“中文\nEnglish”
function M.pick(value)
	if type(value) == "table" then return (M.chinese and value.zh) or value.en or value.zh or "" end
	local zh, en = tostring(value or ""):match("^([^\n]*)\n([^\n]+)$")
	if not zh then return tostring(value or "") end
	return M.chinese and zh or en
end

-- 显示在游戏画面上的文字。游戏的中文字库没有留字距，官方译文在每个字后面写一个空格
function M.spaced(words) return (words:gsub("[\227-\239][\128-\191][\128-\191]", "%0 ")) end

return M
