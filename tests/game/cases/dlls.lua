-- 几个 DLL 插件同时加载。载具物理和撞击公式要事先放进游戏的 plugins 文件夹。
return function(lab)
	for _, id in ipairs({ "prop_rigs", "vehicle_physics", "charge_formula" }) do
		lab.check(id .. " loaded", LOADER.apis[id] ~= nil, LOADER.why[id])
	end
	local physics = LOADER.apis.vehicle_physics
	lab.check("physics answers", physics and physics.ping(7) == 8, physics and physics.build)
	local log = io.open("../../../charge_formula.log")
	local text = log and log:read("*a") or ""
	lab.log("charge_formula.log: %s", text:gsub("\n", " | "))
	lab.check("charge formula hooked the game", text:find("ready", 1, true) ~= nil)
	lab.at(1, function() lab.done() end)
end
