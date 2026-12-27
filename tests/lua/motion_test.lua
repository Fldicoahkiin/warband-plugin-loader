-- 机械动画的读取与坐标计算。用法：luajit tests/lua/motion_test.lua
local motion = dofile("plugins/machines/motion.lua")
local function near(a, b, what)
	for i = 1, #b do assert(math.abs(a[i] - b[i]) < 1e-4, what .. " 第 " .. i .. " 项是 " .. a[i] .. "，应为 " .. b[i]) end
end
-- 一个零件三帧：原地，前移 1 米并绕上轴转 90 度，再到 2 米
local clip = motion.unpack({ frames = 3, scaled = false, data = "0 0 0 0 0 0 10000 0 10000 0 0 0 7071 7071 0 20000 0 0 0 10000 0" }, 1)
near((motion.sample(clip, 1, 1, 0.5)), { 0, 1, 0 }, "中间一帧的位置")
near((motion.sample(clip, 1, 1, 0.75)), { 0, 1.5, 0 }, "两帧之间")
near((motion.sample(clip, 1, 1, 2)), { 0, 2, 0 }, "超过结尾时停在最后")
local _, turn = motion.sample(clip, 1, 1, 0.5)
near(motion.rotate(turn, { 1, 0, 0 }), { 0, 1, 0 }, "转 90 度后右变前")
near(motion.multiply(motion.turn({ 0, 0, 1 }, 30), motion.turn({ 0, 0, 1 }, 60)), motion.turn({ 0, 0, 1 }, 90), "两次转动相加")
local scaled = motion.unpack({ frames = 1, scaled = true, data = "0 0 0 0 0 0 10000 2000 1000 500" }, 1)
near(select(3, motion.sample(scaled, 1, 1, 0)), { 2, 1, 0.5 }, "缩放")
assert(not pcall(motion.unpack, { frames = 2, scaled = false, data = "1 2 3" }, 1), "数据不全要报错")
print("机械动画计算通过")
