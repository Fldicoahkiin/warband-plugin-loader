-- 把由数字、文字、布尔值和表组成的数据存成 Lua 文件，读的时候不执行其中的代码。
local M = {}

local function write(value, out, depth)
	local kind = type(value)
	if kind == "table" then
		assert(depth < 32, "数据嵌套过深或互相引用")
		out[#out + 1] = "{"
		local keys = {}
		for key in pairs(value) do keys[#keys + 1] = key end
		table.sort(keys, function(a, b)
			if type(a) == type(b) and type(a) ~= "boolean" then return a < b end
			return type(a) < type(b)
		end)
		for _, key in ipairs(keys) do
			out[#out + 1] = "["
			write(key, out, depth + 1)
			out[#out + 1] = "]="
			write(value[key], out, depth + 1)
			out[#out + 1] = ","
		end
		out[#out + 1] = "}"
	elseif kind == "string" then
		out[#out + 1] = string.format("%q", value):gsub("\\\n", "\\n"):gsub("\r", "\\r"):gsub("%z", "\\0")
	elseif kind == "number" then
		assert(value == value and value ~= math.huge and value ~= -math.huge, "不能保存无效数字")
		out[#out + 1] = string.format("%.17g", value)
	elseif kind == "boolean" then
		out[#out + 1] = tostring(value)
	else
		error("不能保存 " .. kind)
	end
end

function M.encode(value)
	local out = {}
	write(value, out, 0)
	return "return " .. table.concat(out)
end

function M.decode(text, name)
	local chunk, why = loadstring(text, name or "data")
	if not chunk then return nil, why end
	-- 空环境：文件里只能有数据，调用任何函数都会出错
	setfenv(chunk, {})
	local ok, value = pcall(chunk)
	if not ok then return nil, value end
	return value
end

-- 先写到旁边再改名，中途退出不会留下半个文件
function M.write(path, value)
	local ok, text = pcall(M.encode, value)
	if not ok then return nil, text end
	local file, why = io.open(path .. ".new", "w")
	if not file then return nil, why end
	file:write(text)
	file:close()
	os.remove(path)
	return os.rename(path .. ".new", path)
end

function M.read(path)
	local file = io.open(path, "r")
	if not file then return nil end
	local text = file:read("*a")
	file:close()
	return M.decode(text, path)
end

return M
