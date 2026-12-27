-- 机械的逐帧位置：读取、插值和坐标相乘。只做计算，不碰游戏。
-- 朝向写成四元数 { x, y, z, w }，位置单位米。
local M = {}

-- 说明文件里的整数串：位置 0.1 毫米，四元数万分之一，缩放千分之一
function M.unpack(clip, parts)
	local numbers, n = {}, 0
	for word in clip.data:gmatch("%-?%d+") do
		n = n + 1
		numbers[n] = tonumber(word)
	end
	local width = clip.scaled and 10 or 7
	assert(n == clip.frames * parts * width, "动画数据不完整")
	clip.width, clip.numbers, clip.data = width, numbers, nil
	return clip
end

-- 第 part 个零件（从 1 开始）在进度 0～1 的位置
function M.sample(clip, parts, part, progress)
	local at = math.max(0, math.min(1, progress)) * (clip.frames - 1)
	local first = math.floor(at)
	local second = math.min(first + 1, clip.frames - 1)
	local t = at - first
	local a = (first * parts + part - 1) * clip.width
	local b = (second * parts + part - 1) * clip.width
	local n = clip.numbers
	local function mix(i, unit) return (n[a + i] + (n[b + i] - n[a + i]) * t) / unit end
	local x, y, z, w = mix(4, 10000), mix(5, 10000), mix(6, 10000), mix(7, 10000)
	local length = math.sqrt(x * x + y * y + z * z + w * w)
	local scale
	if clip.scaled then scale = { mix(8, 1000), mix(9, 1000), mix(10, 1000) } end
	return { mix(1, 10000), mix(2, 10000), mix(3, 10000) }, { x / length, y / length, z / length, w / length }, scale
end

function M.multiply(a, b)
	return {
		a[4] * b[1] + a[1] * b[4] + a[2] * b[3] - a[3] * b[2],
		a[4] * b[2] - a[1] * b[3] + a[2] * b[4] + a[3] * b[1],
		a[4] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[4],
		a[4] * b[4] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3],
	}
end

-- 四元数对应的三根轴：右、前、上
function M.axes(q)
	local x, y, z, w = q[1], q[2], q[3], q[4]
	return { 1 - 2 * (y * y + z * z), 2 * (x * y + w * z), 2 * (x * z - w * y) },
		{ 2 * (x * y - w * z), 1 - 2 * (x * x + z * z), 2 * (y * z + w * x) },
		{ 2 * (x * z + w * y), 2 * (y * z - w * x), 1 - 2 * (x * x + y * y) }
end

function M.rotate(q, v)
	local s, f, u = M.axes(q)
	return { s[1] * v[1] + f[1] * v[2] + u[1] * v[3], s[2] * v[1] + f[2] * v[2] + u[2] * v[3], s[3] * v[1] + f[3] * v[2] + u[3] * v[3] }
end

-- 绕一根轴转多少度
function M.turn(axis, degrees)
	local half = math.rad(degrees) / 2
	local s = math.sin(half)
	return { axis[1] * s, axis[2] * s, axis[3] * s, math.cos(half) }
end

return M
