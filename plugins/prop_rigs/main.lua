-- 会动的场景物件：给一个普通场景物件装上导入的骨架、模型和动作，例如吊桥、藤蔓、捕兽夹、旗帜。
-- 不占用人物名额，也没有人物的走路和战斗逻辑。骨架和动画由 prop_rigs_x64.dll 交给引擎。
--
-- 接口见 docs/prop-rigs.md。模型和动作用 creatures 插件的说明文件，和生物共用。
local creatures = plugin.use("creatures")
local native, say = plugin.native, plugin.say
local M = { version = 1 }

local Rig = {}
Rig.__index = Rig
local placed = {}

local function checked(value, why, ...)
	if value == nil then error(plugin.pick(why), 3) end
	return value, why, ...
end

-- 给场景物件 prop 装上 name 的骨架和模型。options：
--   meshes = { 模型名, ... }  不写时用导入时的模型
--   keep = true               保留物件自己的模型，不写时隐藏
function M.attach(prop, name, options)
	options = options or {}
	local card = creatures.card(name)
	checked(native.attach(prop, card.skeleton, options.meshes or card.meshes or { card.name }))
	native.hide(prop, not options.keep)
	local self = setmetatable({ prop = prop, card = card, turned = {} }, Rig)
	placed[prop] = self
	return self
end
function M.get(prop) return placed[prop] end

function Rig:index(bone)
	if type(bone) == "number" then return bone end
	local info = self.card.bones[bone]
	return info and info.id or error(say("%s 没有骨骼 %s", "%s has no bone %s", self.card.name, tostring(bone)), 3)
end

local function reapply(self)
	for id, q in pairs(self.turned) do native.turn(self.prop, id, q[1], q[2], q[3], q[4]) end
end

-- 播放动作。options：speed 倍速，blend 过渡秒数，loop 是否循环，channel 用 1 时叠在 0 上面，
-- done() 不循环的动作播完时调用
function Rig:play(action, options)
	options = options or {}
	local id = self.card.ids[action] or error(say("%s 没有动作 %s", "%s has no action %s", self.card.name, tostring(action)), 2)
	local channel = options.channel or 0
	checked(native.play(self.prop, channel, id, options.variation or 0, options.speed or 1, options.blend or 0.2, options.loop))
	self[channel] = { action = action, done = plugin.callback(options.done) }
	if channel == 0 then reapply(self) end
end
function Rig:stop(channel, blend)
	checked(native.stop(self.prop, channel or 1, blend or 0.2))
	self[channel or 1] = nil
end

-- 正在播放的动作和进度 0～1
function Rig:playing(channel)
	local now = self[channel or 0]
	return now and now.action, math.min(checked(native.progress(self.prop, channel or 0)), 1)
end
function Rig:seek(progress, channel) checked(native.progress(self.prop, channel or 0, progress)) end

-- 在动作之外再转动一根骨头，例如让炮口对准目标。q 是四元数 { x, y, z, w }，nil 还原
function Rig:turn(bone, q)
	local id = self:index(bone)
	self.turned[id] = q
	if q then checked(native.turn(self.prop, id, q[1], q[2], q[3], q[4])) else checked(native.turn(self.prop, id)) end
end

-- 骨头在场景里的位置和朝向，返回 game.pos
function Rig:bone(bone)
	local ox, oy, oz, sx, sy, sz, fx, fy, fz, ux, uy, uz = checked(native.bone(self.prop, self:index(bone)))
	local pos = game.pos.new()
	pos.o.x, pos.o.y, pos.o.z = ox, oy, oz
	pos.rot.s.x, pos.rot.s.y, pos.rot.s.z = sx, sy, sz
	pos.rot.f.x, pos.rot.f.y, pos.rot.f.z = fx, fy, fz
	pos.rot.u.x, pos.rot.u.y, pos.rot.u.z = ux, uy, uz
	return pos
end

-- 指定的骨头此刻碰到谁。返回 agent、对方的骨骼编号和位置。options：radius 加粗多少米，skip 是不再算的 agent
function Rig:touch(bones, options)
	local spans = {}
	for i, name in ipairs(bones) do
		local bone = self.card.bones[name] or error(say("%s 没有骨骼 %s", "%s has no bone %s", self.card.name, tostring(name)), 2)
		spans[i] = creatures.span(self:bone(bone.id), bone)
	end
	return creatures.reach(spans, options)
end

function Rig:remove()
	native.detach(self.prop)
	native.hide(self.prop, false)
	placed[self.prop] = nil
end

plugin.on_mission_frame(function()
	for prop, self in pairs(placed) do
		if not (game.prop_instance_is_valid(prop)) then
			placed[prop] = nil
		else
			for channel = 0, 1 do
				local now = self[channel]
				if now and now.done and native.progress(prop, channel) >= 1 then
					local done = now.done
					now.done = nil
					done(self)
				end
			end
		end
	end
end)

-- 场景结束后物件和骨架由引擎一起销毁，编号会被下一个场景重新使用
for i = 0, game.getNumTemplates() - 1 do
	game.addTrigger(i, -19, 0, 0, function()
		placed = {}
		return false
	end)
end

plugin.provide(M)
