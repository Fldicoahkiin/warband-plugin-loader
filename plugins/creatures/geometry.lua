-- 胶囊之间的距离和受击范围文件。只做计算，不碰游戏。向量写成 { x, y, z }。
local M = {}

local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function along(a, d, t) return { a[1] + d[1] * t, a[2] + d[2] * t, a[3] + d[3] * t } end
local function clamp(v) return v < 0 and 0 or v > 1 and 1 or v end

-- 两条线段最近的一对点。返回距离和第二条线段上的点。
function M.nearest(p1, q1, p2, q2)
	local d1, d2, r = sub(q1, p1), sub(q2, p2), sub(p1, p2)
	local a, e, f = dot(d1, d1), dot(d2, d2), dot(d2, r)
	local s, t
	if a < 1e-9 and e < 1e-9 then
		s, t = 0, 0
	elseif a < 1e-9 then
		s, t = 0, clamp(f / e)
	else
		local c = dot(d1, r)
		if e < 1e-9 then
			s, t = clamp(-c / a), 0
		else
			local b = dot(d1, d2)
			local denominator = a * e - b * b
			s = denominator > 1e-9 and clamp((b * f - c * e) / denominator) or 0
			t = (b * s + f) / e
			if t < 0 then
				s, t = clamp(-c / a), 0
			elseif t > 1 then
				s, t = clamp((b - c) / a), 1
			end
		end
	end
	local x, y = along(p1, d1, s), along(p2, d2, t)
	local gap = sub(x, y)
	return math.sqrt(dot(gap, gap)), y
end

-- skeleton_bodies.xml 里一副骨架的胶囊，按骨骼编号从 0 开始
function M.bodies(xml, skeleton)
	xml = xml:gsub("<!%-%-.-%-%->", "")
	local body = xml:match('<Skeleton%s+name="' .. skeleton:gsub("%p", "%%%0") .. '".->(.-)</Skeleton>')
	if not body then return nil end
	local out, id = {}, -1
	for tag in body:gmatch("<(.-)>") do
		if tag:match("^Bone%s") then
			id = id + 1
		elseif tag:match("^body%s") and tag:match('type="capsule"') and not tag:match('for_ragdoll_only="1"') and not out[id] then
			local function n(key) return tonumber(tag:match("%s" .. key .. '%s*=%s*"%s*([%-%d%.]+)')) or 0 end
			out[id] = {
				id = id, radius = n("radius"),
				from = { n("pos_x"), n("pos_y"), n("pos_z") }, to = { n("pos2_x"), n("pos2_y"), n("pos2_z") },
			}
		end
	end
	return out, id + 1
end

return M
