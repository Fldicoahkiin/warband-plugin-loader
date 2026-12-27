-- 外来骨架的生物：动作替换、播放、事件、骨骼坐标和命中判定。
--
-- 引擎里每个动作只能用于骨骼数相同的骨架，用错会直接报错退出。外来骨架的人一生成，引擎就会
-- 让他播放原版的站立动作，所以要在生成的同一刻把原版动作全部换成他自己的。
local M = { version = 1 }
local cards, actions, names = {}, nil, nil

-- 动作表里的动作按出现顺序编号
local function table_of_actions(path)
	local ids, list = {}, {}
	local file = assert(io.open(path or "../actions.txt"))
	local left, n = 0, 0
	file:read("*l")
	for line in file:lines() do
		if left > 0 then
			if line:find("%S") then left = left - 1 end
		else
			local name, count = line:match("^%s*(%S+)%s.-(%d+)%s*$")
			if name then
				ids[name], list[n] = n, name
				n, left = n + 1, tonumber(count)
			end
		end
	end
	file:close()
	return ids, list, n
end

function M.action(name)
	if not actions then actions, names = table_of_actions(M.actions_path) end
	return actions[name] or error("动作表里没有 " .. tostring(name), 2)
end

-- 原版动作按名称归到几种用途。先匹配的优先。
local USES = {
	{ "death", "^fall_" }, { "death", "^death" }, { "death", "^rider_fall" },
	{ "hit", "^strike" }, { "hit", "^blocked" }, { "hit", "^parried" }, { "hit", "_stop$" },
	{ "attack", "^ready_" }, { "attack", "^release_" }, { "attack", "^quick_" }, { "attack", "^kick" },
	{ "run", "^run_" }, { "run", "^sprint" }, { "walk", "^walk_" }, { "walk", "^turn_" }, { "walk", "^crouch_walk" },
	{ "jump", "^jump" },
}
-- 生物没有某种动作时用哪一种代替
local INSTEAD = { run = "walk", walk = "run", jump = "stand", hit = "stand", attack = "stand", death = "hit" }

local function use_of(name)
	for _, rule in ipairs(USES) do
		if name:find(rule[2]) then return rule[1] end
	end
	return "stand"
end

-- 说明文件没有写用途时，按动作名猜
local HINTS = {
	stand = { "idle", "stand", "survey", "breath" }, walk = { "walk" }, run = { "run", "gallop", "sprint", "trot" },
	attack = { "attack", "bite", "punch", "claw", "slash", "strike" }, hit = { "hit", "hurt", "react", "damage" },
	death = { "death", "die", "dead" }, jump = { "jump", "leap" },
}
local function guess(card)
	local uses, sorted = {}, {}
	for name in pairs(card.actions) do sorted[#sorted + 1] = name end
	table.sort(sorted)
	for use, words in pairs(HINTS) do
		for _, word in ipairs(words) do
			for _, name in ipairs(sorted) do
				if not uses[use] and name:sub(#card.name + 2):find(word, 1, true) == 1 then uses[use] = name end
			end
		end
	end
	uses.stand = uses.stand or sorted[1]
	return uses
end

function M.load(name)
	if cards[name] then return cards[name] end
	local card = dofile((M.cards_path or "creatures/") .. name .. ".lua")
	assert(card.format == 1, "不认识的说明文件版本 " .. tostring(card.format))
	card.uses = card.uses or {}
	for use, action in pairs(guess(card)) do card.uses[use] = card.uses[use] or action end
	card.ids = {}
	for action in pairs(card.actions) do card.ids[action] = M.action(action) end
	cards[name] = card
	return card
end

local function replacement(card, use)
	local seen = {}
	while not card.uses[use] and not seen[use] do
		seen[use] = true
		use = INSTEAD[use] or "stand"
	end
	return card.ids[card.uses[use] or card.uses.stand]
end

-- 生成一个人之后立刻调用，晚一帧就会报错退出。
function M.dress(agent, name)
	local card = M.load(name)
	if not card.map then
		card.map = {}
		for id, action in pairs(names) do
			if not card.actions[action] then card.map[id] = replacement(card, use_of(action)) end
		end
	end
	for id, own in pairs(card.map) do game.agent_set_personal_animation(agent, id, own) end
	game.agent_set_animation(agent, card.ids[card.uses.stand], 0)
	return card
end

function M.play(agent, name, action, channel)
	local card = M.load(name)
	game.agent_set_animation(agent, card.ids[action] or M.action(action), channel or 0)
end

-- 骨骼在场景里的位置和朝向。返回 game.pos。
function M.bone(agent, name, bone)
	local info = M.load(name).bones[bone] or error(name .. " 没有骨骼 " .. tostring(bone), 2)
	game.agent_get_bone_position(64, agent, info.id, 1)
	return game.preg[64]
end

return M
