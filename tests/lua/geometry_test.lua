-- 胶囊距离与逐点枚举的结果对照，受击范围与游戏自带文件对照。用法：luajit tests/lua/geometry_test.lua [skeleton_bodies.xml]
local geometry = dofile("plugins/creatures/geometry.lua")
math.randomseed(7)
local function point() return { math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1 } end
local function at(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
local worst = 0
for round = 1, 400 do
	local a, b, c, d = point(), point(), point(), point()
	if round % 10 == 0 then b = a end
	if round % 15 == 0 then d = c end
	if round % 7 == 0 then d = { c[1] + b[1] - a[1], c[2] + b[2] - a[2], c[3] + b[3] - a[3] } end
	local best = math.huge
	for i = 0, 60 do
		local p = at(a, b, i / 60)
		for j = 0, 60 do
			local q = at(c, d, j / 60)
			best = math.min(best, math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2))
		end
	end
	local gap = geometry.nearest(a, b, c, d)
	assert(gap <= best + 1e-9, "比枚举的还远")
	worst = math.max(worst, best - gap)
end
assert(worst < 0.03, "与枚举相差 " .. worst)
if arg[1] then
	local text = assert(io.open(arg[1])):read("*a")
	local human, bones = geometry.bodies(text, "skel_human")
	local count = 0
	for _ in pairs(human) do count = count + 1 end
	-- 文件里人有 20 根骨骼，手和武器没有胶囊，脚只在倒地时用
	assert(bones == 20 and count == 14, bones .. " 根骨骼，" .. count .. " 个胶囊")
	assert(human[9].radius == 0.08 and human[9].to[2] == 0.16, "头部胶囊")
	assert(select(2, geometry.bodies(text, "skel_horse")) == 28, "马有 28 根骨骼，注释里的旧数据不算")
end
print("几何通过，与枚举最多相差 " .. string.format("%.4f", worst))
