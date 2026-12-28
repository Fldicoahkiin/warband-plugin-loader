-- 机械和机关：一组硬零件，按动画逐帧摆放。零件是普通场景物件，有自己的碰撞。
-- 接口见 docs/machines.md。
local motion = dofile("motion.lua")
local say = plugin.say
local M = { version = 1 }
local FOLDER = "machines"

local props, count = {}, 0
for line in io.lines("../scene_props.txt") do
	local id = line:match("^%s*(spr_[%w_%.]+)%s")
	if id then props[id], count = count, count + 1 end
end

local kinds = {}
for file in lsdir(FOLDER) or function() end do
	local name = file:match("^([%w_]+)%.lua$")
	if name then
		local card = dofile(FOLDER .. "/" .. file)
		assert(card.format == 1, say("%s：不认识的说明文件版本", "%s: unknown file version", name))
		for _, clip in pairs(card.clips) do motion.unpack(clip, #card.parts) end
		for _, part in ipairs(card.parts) do part.kind = props[part.prop] or error(say("场景物件表里没有 %s", "no scene prop %s in scene_props.txt", part.prop)) end
		kinds[name] = card
	end
end

function M.list()
	local out = {}
	for name in pairs(kinds) do out[#out + 1] = name end
	table.sort(out)
	return out
end
function M.card(name) return kinds[name] or error(say("没有机械 %s", "no machine %s", tostring(name)), 2) end

local placed = {}
local Machine = {}
Machine.__index = Machine

-- 由 game.pos 换成位置和四元数
local function from_pos(pos)
	local s, f, u = pos.rot.s, pos.rot.f, pos.rot.u
	local trace = s.x + f.y + u.z
	local q
	if trace > 0 then
		local k = math.sqrt(trace + 1) * 2
		q = { (f.z - u.y) / k, (u.x - s.z) / k, (s.y - f.x) / k, k / 4 }
	elseif s.x > f.y and s.x > u.z then
		local k = math.sqrt(1 + s.x - f.y - u.z) * 2
		q = { k / 4, (f.x + s.y) / k, (u.x + s.z) / k, (f.z - u.y) / k }
	elseif f.y > u.z then
		local k = math.sqrt(1 + f.y - s.x - u.z) * 2
		q = { (f.x + s.y) / k, k / 4, (u.y + f.z) / k, (u.x - s.z) / k }
	else
		local k = math.sqrt(1 + u.z - s.x - f.y) * 2
		q = { (u.x + s.z) / k, (u.y + f.z) / k, k / 4, (s.y - f.x) / k }
	end
	return { pos.o.x, pos.o.y, pos.o.z }, q
end

local function to_pos(at, turn)
	local s, f, u = motion.axes(turn)
	local pos = game.pos.new()
	pos.o.x, pos.o.y, pos.o.z = at[1], at[2], at[3]
	pos.rot.s.x, pos.rot.s.y, pos.rot.s.z = s[1], s[2], s[3]
	pos.rot.f.x, pos.rot.f.y, pos.rot.f.z = f[1], f[2], f[3]
	pos.rot.u.x, pos.rot.u.y, pos.rot.u.z = u[1], u[2], u[3]
	return pos
end

-- 在一个位置放出机械。pos 是 game.pos，返回的对象用下面的方法控制。
function M.spawn(name, pos)
	local card = M.card(name)
	local self = setmetatable({ card = card, parts = {}, extra = {}, speed = 1, progress = 0 }, Machine)
	self.at, self.turn = from_pos(pos)
	for i, part in ipairs(card.parts) do
		local at, turn = self:place(i)
		game.preg[62] = to_pos(at, turn)
		game.set_spawn_position(62)
		game.spawn_scene_prop(part.kind)
		self.parts[i] = game.reg[0]
	end
	placed[#placed + 1] = self
	return self
end

-- 零件此刻在场景里的位置
function Machine:place(i)
	local card = self.card
	local at, turn, scale
	if self.clip then
		at, turn, scale = motion.sample(self.clip, #card.parts, i, self.progress)
	else
		at, turn = card.parts[i].at, card.parts[i].turn
	end
	local extra = self.extra[i]
	if extra then
		if extra.move then
			local shift = motion.rotate(turn, extra.move)
			at = { at[1] + shift[1], at[2] + shift[2], at[3] + shift[3] }
		end
		if extra.turn then turn = motion.multiply(turn, extra.turn) end
	end
	local world = motion.rotate(self.turn, at)
	return { self.at[1] + world[1], self.at[2] + world[2], self.at[3] + world[3] }, motion.multiply(self.turn, turn), scale
end

function Machine:index(part)
	if type(part) == "number" then return part end
	for i, item in ipairs(self.card.parts) do if item.name == part then return i end end
	error(say("%s 没有零件 %s", "%s has no part %s", self.card.name, tostring(part)), 2)
end

-- 播放动画。options: loop 循环，speed 倍速，from 起始进度，done() 播完时调用
function Machine:play(clip, options)
	options = options or {}
	self.clip = self.card.clips[clip] or error(say("%s 没有动画 %s", "%s has no animation %s", self.card.name, tostring(clip)), 2)
	self.name, self.progress, self.speed, self.done = clip, options.from or 0, options.speed or 1, plugin.callback(options.done)
	self.loop = options.loop
	if self.loop == nil then self.loop = self.clip.cyclic end
	self.running, self.dirty = true, true
end
function Machine:pause() self.running = false end
function Machine:resume() self.running = self.clip ~= nil end
function Machine:seek(progress) self.progress, self.dirty = progress, true end

-- 在动画之外再移动或转动一个零件，例如让炮塔对准目标。move 和 turn 都相对零件自己。
function Machine:adjust(part, change)
	self.extra[self:index(part)] = change
	self.dirty = true
end
function Machine:move_to(pos)
	self.at, self.turn = from_pos(pos)
	self.dirty = true
end
function Machine:part_position(part) return to_pos(self:place(self:index(part))) end

-- 零件的碰撞开关
function Machine:set_solid(on, part)
	for i, id in ipairs(self.parts) do
		if not part or i == self:index(part) then game.prop_instance_enable_physics(id, on and 1 or 0) end
	end
end

function Machine:remove()
	for _, id in ipairs(self.parts) do game.scene_prop_remove(id) end
	self.parts, self.gone = {}, true
end

function Machine:update(elapsed)
	if self.running then
		self.progress = self.progress + elapsed * self.speed / math.max(self.clip.seconds, 0.001)
		self.dirty = true
		if self.progress >= 1 then
			if self.loop then
				self.progress = self.progress % 1
			else
				self.progress, self.running = 1, false
			end
		end
	end
	if not self.dirty then return end
	self.dirty = false
	for i, id in ipairs(self.parts) do
		local at, turn, scale = self:place(i)
		game.preg[62] = to_pos(at, turn)
		game.prop_instance_set_position(id, 62)
		if scale then
			game.set_fixed_point_multiplier(1000)
			game.prop_instance_set_scale(id, scale[1] * 1000, scale[2] * 1000, scale[3] * 1000)
		end
	end
	if self.progress == 1 and not self.running and self.done then
		local done = self.done
		self.done = nil
		done()
	end
end

local last
for template = 0, game.getNumTemplates() - 1 do
	game.addTrigger(template, -19, 0, 0, function()
		placed, last = {}, nil
		return false
	end)
end
plugin.on_mission_frame(function()
	local now = getTime() / 1000
	local elapsed = last and math.min(now - last, 0.1) or 0
	last = now
	for i = #placed, 1, -1 do
		if placed[i].gone then table.remove(placed, i) else placed[i]:update(elapsed) end
	end
end)

plugin.provide(M)
plugin.log(say("%d 种机械：%s", "%d machines: %s", #M.list(), table.concat(M.list(), " ")))
