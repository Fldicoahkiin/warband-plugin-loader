-- JSON 和 Lua 互相转换。空表默认写成对象，M.list 标记过的写成数组；null 是 M.null。
local M = { null = setmetatable({}, { __tostring = function() return "null" end }) }
local List = {}
function M.list(items) return setmetatable(items or {}, List) end

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
local function quote(text)
	return '"' .. text:gsub('[%z\1-\31"\\]', function(c) return ESCAPES[c] or string.format("\\u%04x", c:byte()) end) .. '"'
end

local function encode(value, depth)
	local kind = type(value)
	if value == nil or value == M.null then return "null" end
	if kind == "boolean" then return tostring(value) end
	if kind == "number" then
		if value ~= value or value == math.huge or value == -math.huge then return "null" end
		return value % 1 == 0 and math.abs(value) < 1e15 and string.format("%d", value) or string.format("%.6g", value)
	end
	if kind ~= "table" then return quote(tostring(value)) end
	if depth > 32 then return quote("...") end
	local out = {}
	if getmetatable(value) == List or #value > 0 then
		for i = 1, #value do out[i] = encode(value[i], depth + 1) end
		return "[" .. table.concat(out, ",") .. "]"
	end
	local keys = {}
	for key in pairs(value) do keys[#keys + 1] = key end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for i, key in ipairs(keys) do out[i] = quote(tostring(key)) .. ":" .. encode(value[key], depth + 1) end
	return "{" .. table.concat(out, ",") .. "}"
end
function M.encode(value) return encode(value, 0) end

local function utf8(code)
	if code < 0x80 then return string.char(code) end
	if code < 0x800 then return string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40) end
	if code < 0x10000 then return string.char(0xE0 + math.floor(code / 0x1000), 0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40) end
	return string.char(0xF0 + math.floor(code / 0x40000), 0x80 + math.floor(code / 0x1000) % 0x40, 0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
end

local SHORT = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
function M.decode(text)
	local at = 1
	local function fail(what) error(string.format("JSON: %s at %d", what, at), 0) end
	local function skip() at = text:find("[^ \t\r\n]", at) or #text + 1 end
	local function string_value()
		local out = {}
		at = at + 1
		while true do
			local stop = text:find('["\\]', at) or fail("unfinished string")
			out[#out + 1] = text:sub(at, stop - 1)
			if text:sub(stop, stop) == '"' then
				at = stop + 1
				return table.concat(out)
			end
			local c = text:sub(stop + 1, stop + 1)
			at = stop + 2
			if c == "u" then
				local code = tonumber(text:match("^%x%x%x%x", at) or fail("bad escape"), 16)
				at = at + 4
				local low = code >= 0xD800 and code < 0xDC00 and text:match("^\\u(%x%x%x%x)", at)
				if low then
					code = 0x10000 + (code - 0xD800) * 0x400 + (tonumber(low, 16) - 0xDC00)
					at = at + 6
				end
				out[#out + 1] = utf8(code)
			else
				out[#out + 1] = SHORT[c] or c
			end
		end
	end
	local value
	local function items(close, one)
		at = at + 1
		skip()
		if text:sub(at, at) == close then at = at + 1 return end
		while true do
			one()
			skip()
			local c = text:sub(at, at)
			at = at + 1
			if c == close then return end
			if c ~= "," then fail("expected , or " .. close) end
			skip()
		end
	end
	function value(depth)
		if depth > 64 then fail("too deep") end
		skip()
		local c = text:sub(at, at)
		if c == "{" then
			local out = {}
			items("}", function()
				if text:sub(at, at) ~= '"' then fail("expected a key") end
				local key = string_value()
				skip()
				if text:sub(at, at) ~= ":" then fail("expected :") end
				at = at + 1
				out[key] = value(depth + 1)
			end)
			return out
		elseif c == "[" then
			local out = M.list()
			items("]", function() out[#out + 1] = value(depth + 1) end)
			return out
		elseif c == '"' then
			return string_value()
		end
		for word, meaning in pairs({ ["true"] = true, ["false"] = false, null = M.null }) do
			if text:sub(at, at + #word - 1) == word then at = at + #word return meaning end
		end
		local number = text:match("^-?%d+%.?%d*[eE]?[+-]?%d*", at)
		if not number or not tonumber(number) then fail("unexpected character") end
		at = at + #number
		return tonumber(number)
	end
	local result = value(0)
	skip()
	if at <= #text then fail("text after the end") end
	return result
end

return M
