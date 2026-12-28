-- 按名称使用引擎：
--
--   local engine = plugin.use("engine")
--   engine.find("HitPoints")                              名称里有这几个字的函数和全局变量
--   engine.type("mbAgent")                                结构体的成员
--   local mission = engine.global("g_mission", "mbMission")
--   local agent = engine.call("mbMission::getAgent", mission, 15)
--   agent.m_hitPoints = 100                               像表一样读写
--
-- 名称和类型来自 WSE2 自带的 .pdb，换了版本也不用改。传错参数会让游戏出错甚至退出，先看 find 给出的写法。
local native = plugin.native
local M = { version = 1 }
function M.find(text)
	local out = {}
	for _, item in ipairs(native.find(text)) do
		-- 编译器自己生成的内容帮不上忙
		if not item.name:find("`", 1, true) then
			item.signature = item.signature:gsub(" ?__ptr64", "")
			out[#out + 1] = item
		end
	end
	return out
end
local View = {}

-- 参数和返回值的写法 -> 种类和字节数
local BASIC = {
	["float"] = { "f", 4 }, ["double"] = { "f", 8 }, ["bool"] = { "b", 1 }, ["char"] = { "i", 1 }, ["signed char"] = { "i", 1 }, ["unsigned char"] = { "u", 1 },
	["short"] = { "i", 2 }, ["unsigned short"] = { "u", 2 }, ["int"] = { "i", 4 }, ["unsigned int"] = { "u", 4 }, ["long"] = { "i", 4 }, ["unsigned long"] = { "u", 4 },
	["__int64"] = { "i", 8 }, ["unsigned __int64"] = { "u", 8 },
}
local function kind_of(text)
	text = text:gsub("%s*const%s*$", ""):gsub("^%s*const%s+", ""):gsub("^%s+", ""):gsub("%s+$", "")
	if text == "void" then return { "v", 0, text = text } end
	if text:find("[*&]") then return { "p", 8, text = text, to = text:match("^%a+ ([%w_:]+)") } end
	local basic = BASIC[text]
	if basic then return { basic[1], basic[2], text = text } end
	if text:find("^enum ") then return { "i", 4, text = text } end
	return { "s", 0, text = text, to = text:match("^%a+ ([%w_:]+)") }
end

local function split(text)
	local out, depth, from = {}, 0, 1
	for i = 1, #text do
		local c = text:sub(i, i)
		if c == "<" or c == "(" then depth = depth + 1 elseif c == ">" or c == ")" then depth = depth - 1
		elseif c == "," and depth == 0 then
			out[#out + 1] = text:sub(from, i - 1)
			from = i + 1
		end
	end
	out[#out + 1] = text:sub(from)
	return out
end

-- "void __cdecl mbAgent::setHitPoints(float)" 拆成返回值、是不是成员函数、参数
local function parse(signature)
	local static = signature:find("^static ") ~= nil
	local head, inside = signature:gsub("^static ", ""):gsub("^virtual ", ""):match("^(.-)%((.*)%)[^)]*$")
	if not head then return nil end
	local before, name = head:match("^(.-)%s*__%a+%s+(.+)$")
	if not name then return nil end
	local parsed = { returns = kind_of(before ~= "" and before or "void"), method = name:find("::") and not static and not signature:find("^%S.-namespace") or false, parameters = {} }
	if inside ~= "void" and inside ~= "" then for i, text in ipairs(split(inside)) do parsed.parameters[i] = kind_of(text) end end
	return parsed
end

local functions = {}
local function resolve(name)
	if functions[name] then return functions[name] end
	local plain = name:match("^[^(]+")
	local fits = {}
	for _, item in ipairs(M.find(plain)) do
		if item.name == plain and item.signature:find("(", 1, true) and (plain == name or item.signature:find(name, 1, true)) then fits[#fits + 1] = item end
	end
	if #fits == 0 then error("the engine has no function " .. name, 3) end
	if #fits > 1 then
		local list = {}
		for i, item in ipairs(fits) do list[i] = item.signature end
		error("several functions are called " .. plain .. ", write the one you mean with its parameters:\n" .. table.concat(list, "\n"), 3)
	end
	local parsed = parse(fits[1].signature) or error("cannot read " .. fits[1].signature, 3)
	parsed.address, parsed.signature = fits[1].address, fits[1].signature
	functions[name] = parsed
	return parsed
end

local types = {}
function M.type(name)
	if not types[name] then
		local members, size = native.members(name)
		if size < 0 then error("the engine has no type " .. tostring(name), 2) end
		local by_name = {}
		for _, member in ipairs(members) do by_name[member.name] = by_name[member.name] or member end
		types[name] = { name = name, size = size, members = members, by_name = by_name }
	end
	return types[name]
end

-- 引擎里的一个对象，成员像表里的内容一样读写
function M.view(address, type)
	address = getmetatable(address) == View and rawget(address, "_address") or address
	if not address or address == 0 then return nil end
	return setmetatable({ _address = address, _type = type }, View)
end
local function member_of(view, name)
	local type = M.type(rawget(view, "_type"))
	return type.by_name[name] or error(rawget(view, "_type") .. " has no member " .. tostring(name), 3)
end
local function known(name)
	local base = name and name:gsub("[*%s]+$", "")
	return base and pcall(M.type, base) and #M.type(base).members > 0 and base or nil
end
View.__index = function(view, name)
	local member = member_of(view, name)
	local at = rawget(view, "_address") + member.offset
	if member.type == "rglString" then return M.text(at) end
	if member.kind == "s" then return M.view(at, member.type) end
	if member.kind == "a" then return at end
	local value = native.read(at, member.kind, member.size)
	if value == nil then error("cannot read " .. name .. ", the object is gone", 2) end
	if member.kind == "b" then return value ~= 0 end
	if member.kind == "p" then
		local target = not member.type:find("%*%*$") and known(member.type)
		if target then return M.view(value, target) end
	end
	return value
end
View.__newindex = function(view, name, value)
	local member = member_of(view, name)
	if member.kind == "s" or member.kind == "a" then error("write the members of " .. name .. " one by one", 2) end
	if type(value) == "boolean" then value = value and 1 or 0 end
	if getmetatable(value) == View then value = rawget(value, "_address") end
	if not native.write(rawget(view, "_address") + member.offset, member.kind, member.size, value) then error("cannot write " .. name, 2) end
end
View.__tostring = function(view) return string.format("%s at 0x%x", rawget(view, "_type"), rawget(view, "_address")) end
View.__eq = function(a, b) return rawget(a, "_address") == rawget(b, "_address") end

-- 引擎的 rglString
function M.text(address)
	local buffer = M.type("rglString").by_name.m_buffer
	local at = native.read(address, "p", buffer.size)
	return at and at ~= 0 and native.text(at) or ""
end
-- 对象的全部成员，读成一张普通的表。结构体和指针只写成文字
function M.dump(view)
	local out = {}
	for _, member in ipairs(M.type(rawget(view, "_type")).members) do
		local ok, value = pcall(function() return view[member.name] end)
		out[member.name] = ok and (type(value) == "table" and tostring(value) or value) or nil
	end
	return out
end
M.buffer, M.read, M.write = native.buffer, native.read, native.write

-- 全局变量的地址。写了类型就返回可以读写的对象，变量本身是指针时用 pointer = true
function M.global(name, type, pointer)
	for _, item in ipairs(M.find(name)) do
		if item.name == name and not item.signature:find("(", 1, true) then
			local address = item.address
			if pointer or item.signature:find("%*%s*" .. name .. "$") then address = native.read(address, "p", 8) end
			return type and M.view(address, type) or address
		end
	end
	error("the engine has no global variable " .. name, 2)
end

-- 调用引擎函数。成员函数的第一个参数是对象。只在 64 位的游戏里可用
function M.call(name, ...)
	if not native.call then error("engine.call works only in the 64-bit game", 2) end
	local f = resolve(name)
	local given, wanted = { ... }, {}
	if f.method then wanted[1] = { "p", 8, text = "this" } end
	for _, parameter in ipairs(f.parameters) do wanted[#wanted + 1] = parameter end
	if select("#", ...) ~= #wanted then error(string.format("%s needs %d arguments%s, got %d", f.signature, #wanted, f.method and " with the object first" or "", select("#", ...)), 2) end
	local list, returns, room = {}, f.returns, nil
	for i, parameter in ipairs(wanted) do
		local value = given[i]
		local kind, size = parameter[1], parameter[2]
		if kind == "s" then error("pass " .. parameter.text .. " by address, this function takes it by value", 2) end
		if getmetatable(value) == View then value = rawget(value, "_address") end
		if type(value) == "string" and kind == "p" then kind = "t"
		elseif type(value) == "nil" and kind == "p" then value = 0
		elseif type(value) ~= "number" and type(value) ~= "boolean" then error(string.format("argument %d of %s should be %s", i, f.signature, parameter.text), 2) end
		list[#list + 1], list[#list + 2], list[#list + 3] = kind, size, value
	end
	-- 返回结构体的函数要一块地方来放，成员函数里它排在对象后面
	if returns[1] == "s" then
		room = native.buffer(256)
		local at = f.method and 4 or 1
		table.insert(list, at, "p") table.insert(list, at + 1, 8) table.insert(list, at + 2, room)
	end
	local fine, value = native.call(f.address, returns[1] == "s" and "p" or returns[1] == "v" and "i" or returns[1], returns[2] > 0 and returns[2] or 8, unpack(list))
	if not fine then error(name .. " touched memory that is not there, check the arguments", 2) end
	if returns[1] == "v" then return end
	if returns[1] == "b" then return value ~= 0 end
	if returns[1] == "s" then return returns.to == "rglString" and M.text(room) or known(returns.to) and M.view(room, returns.to) or room end
	if returns[1] == "p" then return known(returns.to) and M.view(value, returns.to) or value end
	return value
end

plugin.provide(M)
