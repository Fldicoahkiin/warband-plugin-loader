-- 照教程做完以后的样子：执行 docs/tutorial.md 里的代码，狐狸用新截的动作咬人，事件按时响。
local creatures = LOADER.apis.creatures
return function(lab)
	game.set_fixed_point_multiplier(1000)
	local file = assert(io.open("tutorial.md"))
	local text = file:read("*a"):gsub("\r", "")
	file:close()
	local function block(word)
		for code in text:gmatch("```lua\n(.-)```") do
			if code:find(word, 1, true) then return code end
		end
		error("教程里没有 " .. word)
	end
	local fox, man, bitten, heard
	local function run(word)
		local env = setmetatable({ creatures = creatures, fox = fox, plugin = { settings = { damage = 60 } } }, { __index = _G })
		setfenv(assert(loadstring(block(word), word)), env)()
	end
	game.addTrigger(lab.config.template, -28, 0, 0, function()
		if man and game.store_trigger_param_1(0) == man and game.store_trigger_param_2(0) == fox then bitten = (game.store_trigger_param_3(0)) end
		return false
	end)
	lab.at(1, function()
		lab.check("the action from the tutorial exists", creatures.card("fox").ids.fox_bite ~= nil)
		lab.check("it is the attack", creatures.card("fox").uses.attack == "fox_bite", tostring(creatures.card("fox").uses.attack))
		local pos = game.pos.new()
		pos.o.x, pos.o.y, pos.o.z = lab.origin.x, lab.origin.y + 6, lab.origin.z
		game.preg[62] = pos
		game.set_spawn_position(62)
		fox = creatures.spawn("fox", 3)
		pos.o.y = pos.o.y + 1.1
		game.preg[62] = pos
		game.set_spawn_position(62)
		game.spawn_agent(38)
		man = game.reg[0]
		game.team_set_relation(5, 4, -1)
		game.team_set_relation(4, 5, -1)
		game.agent_set_team(fox, 4)
		game.agent_set_team(man, 5)
		game.agent_set_no_dynamics(man, 1)
		game.agent_set_hit_points(man, 100, 0)
		creatures.on("fox", "bite", function(agent) heard = agent end)
		run("creatures.on(")
	end)
	lab.at(2, function()
		run("creatures.strike(")
		lab.look({ x = lab.origin.x, y = lab.origin.y + 6.5, z = lab.origin.z }, 4, 1.2, 90)
	end)
	lab.at(2.25, function()
		lab.check("plays it", (creatures.playing(fox)) == "fox_bite", tostring((creatures.playing(fox))))
		lab.shot("0bite")
	end)
	lab.at(3.5, function()
		lab.check("hits the man", bitten ~= nil, bitten)
		lab.check("the event arrives", heard == fox, tostring(heard))
		lab.check("stands again", (creatures.playing(fox)) ~= "fox_bite", tostring((creatures.playing(fox))))
		lab.done()
	end)
end
