-- 能不能只用编号调用命令，存档回调什么时候触发，WSE2 版本怎么取。
return function(lab)
	local function try(name, call, ...)
		local result = { pcall(call, ...) }
		for i = 1, 4 do result[i] = tostring(result[i]) end
		lab.log("%s: %s", name, table.concat(result, " | "))
	end
	try("execOperation by number", game.execOperation, 1700, 0)
	try("getOperationFlags by number", game.getOperationFlags, 1700)
	try("getOperationFlags by name", game.getOperationFlags, "get_player_agent_no")
	try("get_player_agent_no", function() return game.get_player_agent_no(0) end)
	for i = 0, 2 do try("wse version " .. i, function() return game.store_wse_version(0, i) end) end
	lab.log("rawget OnSave %s, meta %s", tostring(rawget(game, "OnSave")), tostring(getmetatable(game) and getmetatable(game).__index))
	lab.log("op table %s", type(game.op))
	local env = setmetatable({}, { __index = _G })
	local chunk = assert(loadstring("x = 1; return x"))
	setfenv(chunk, env)
	lab.log("setfenv %s, leaked %s", tostring(chunk()), tostring(rawget(_G, "x")))
	try("loadfile root", function() return type(loadfile("../../../plugins/probe.lua")) end)
	try("mkdir", mkdir, "made_here")
	try("mkdir nested", mkdir, "made_here/deeper")
	try("remove", os.remove, "write_here.txt")
	lab.at(1, function() lab.check("ran", true); lab.done() end)
end
