-- Lua 能读写哪些位置，哪些库可用。决定插件能不能放在游戏根目录、存档数据放在哪。
return function(lab)
	local function try(name, call, ...)
		local ok, a, b = pcall(call, ...)
		lab.log("%s: %s %s %s", name, tostring(ok), tostring(a), tostring(b))
		return ok and a
	end
	local function readable(path)
		local file, why = io.open(path, "r")
		if file then
			local line = file:read("*l")
			file:close()
			return "read " .. tostring(line):sub(1, 40)
		end
		return "no: " .. tostring(why)
	end
	for _, path in ipairs({ "../module.ini", "../../Native/module.ini", "../../../WSE2/x", "../../../plugins/probe.lua", "../../../fx_configuration.h", "C:/Windows/win.ini" }) do
		lab.log("read %s -> %s", path, readable(path))
	end
	try("dofile game root", dofile, "../../../plugins/probe.lua")
	try("dofile absolute", dofile, (lab.config.game or "W:/wb-rig/game") .. "/plugins/probe.lua")
	for _, path in ipairs({ "write_here.txt", "../write_module.txt", "../../../plugins/write_root.txt" }) do
		local file, why = io.open(path, "w")
		lab.log("write %s -> %s", path, file and "yes" or tostring(why))
		if file then file:write("x"); file:close() end
	end
	for _, dir in ipairs({ ".", "../../../plugins", "../.." }) do
		local ok, iter, why = pcall(lsdir, dir)
		local names = {}
		if ok and iter then for name, attr in iter do names[#names + 1] = name .. ":" .. tostring(attr) end end
		lab.log("lsdir %s -> %s %s", dir, table.concat(names, " "):sub(1, 200), tostring(why))
	end
	lab.log("package.path=%s cpath=%s", tostring(package and package.path), tostring(package and package.cpath))
	try("require ffi", require, "ffi")
	try("ffi C", function() local ffi = require("ffi"); ffi.cdef("unsigned long GetCurrentProcessId(void);"); return tonumber(ffi.C.GetCurrentProcessId()) end)
	try("package.loadlib", function() return package.loadlib("nothere.dll", "*") end)
	local globals = {}
	for name, value in pairs(_G) do globals[#globals + 1] = name .. ":" .. type(value):sub(1, 1) end
	table.sort(globals)
	lab.log("globals %s", table.concat(globals, " "))
	for _, lib in ipairs({ "os", "io", "debug", "package", "jit" }) do
		local names = {}
		for name in pairs(_G[lib] or {}) do names[#names + 1] = name end
		table.sort(names)
		lab.log("%s: %s", lib, table.concat(names, " "))
	end
	local keys = {}
	for name, value in pairs(game) do keys[#keys + 1] = tostring(name) end
	table.sort(keys)
	lab.log("game: %s", table.concat(keys, " "))
	lab.at(1, function()
		lab.check("ran", true)
		lab.done()
	end)
end
