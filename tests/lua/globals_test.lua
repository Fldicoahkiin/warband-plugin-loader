-- 找出写错或用在声明之前的局部变量：它们会变成全局变量，到运行时才报错。用法：luajit tests/lua/globals_test.lua
local KNOWN = {}
for name in ([[
	assert dofile error getmetatable io ipairs loadfile loadstring math next os pairs pcall print rawget rawset require select
	setfenv setmetatable string table tonumber tostring type unpack xpcall debug bit jit package _G arg
	game vector3 getTime lsdir mkdir plugin LOADER PLUGIN_NATIVE TROOP
]]):gmatch("%S+") do KNOWN[name] = true end
local bad, files = 0, 0
for path in io.popen("git ls-files '*.lua'"):lines() do
	files = files + 1
	for line in io.popen("luajit -bl '" .. path .. "'"):lines() do
		local name = line:match("G[GS]ET.*\"([%w_]+)\"")
		if name and not KNOWN[name] then
			bad = bad + 1
			print(path .. ": " .. name)
		end
	end
end
print(string.format("%d 个文件，%d 处不认识的全局变量", files, bad))
os.exit(bad == 0 and 0 or 1)
