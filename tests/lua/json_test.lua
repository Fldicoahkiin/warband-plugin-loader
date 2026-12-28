-- bridge 插件的 JSON 转换。运行：luajit tests/lua/json_test.lua
local json = dofile("plugins/bridge/json.lua")
local failed, passed = 0, 0
local function check(name, ok)
	if ok then passed = passed + 1 else failed = failed + 1 print("失败 " .. name) end
end
local text = [[{"a":[1,2.5,-300,true,null],"b":{"c":"x\"\\你😀\n"},"d":[],"e":{}}]]
check("读进来再写出去不变", json.encode(json.decode(text)) == text)
check("代理对合成一个字", json.decode([["\ud83d\ude00"]]) == "😀")
check("空数组和空对象分得清", json.encode({ list = json.list(), map = {} }) == [[{"list":[],"map":{}}]])
check("不是数的数写成 null", json.encode({ 0 / 0, 1 / 0 }) == "[null,null]")
for _, wrong in ipairs({ "[1,", "{a:1}", '"abc', "[1] 2", "tru", "", ("["):rep(100) }) do
	check("拒绝 " .. wrong:sub(1, 10), not pcall(json.decode, wrong))
end
print(string.format("%d 项通过，%d 项失败", passed, failed))
os.exit(failed == 0 and 0 or 1)
