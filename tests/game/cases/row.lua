-- 把说明文件夹里的全部生物排成一排，用来比较外观。
local creatures = dofile("creatures.lua")
return function(lab)
	local names = {}
	for file in lsdir("creatures") do
		local name = file:match("([%w_]+)%.lua$")
		if name then names[#names + 1] = name end
	end
	table.sort(names)
	lab.log("creatures: %s", table.concat(names, " "))
	for i, name in ipairs(names) do
		lab.at(1 + i * 0.2, function()
			local card = creatures.load(name)
			game.troop_set_type(3, card.race)
			local pos = game.preg[61]
			pos.o.x, pos.o.y = lab.origin.x + (i - (#names + 1) / 2) * 2.2, lab.origin.y + 8
			game.preg[62] = pos
			game.set_spawn_position(62)
			game.spawn_agent(3)
			creatures.dress(game.reg[0], name)
		end)
	end
	lab.at(5, function() lab.look({ x = lab.origin.x, y = lab.origin.y + 8, z = lab.origin.z }, 8, 1.6, 180) end)
	lab.at(6, function() lab.shot("back") end)
	lab.at(6.5, function() lab.look({ x = lab.origin.x, y = lab.origin.y + 8, z = lab.origin.z }, 8, 1.6, 0) end)
	lab.at(7.5, function() lab.shot("front") end)
	lab.at(8, function()
		lab.check("drawn", true)
		lab.done()
	end)
end
