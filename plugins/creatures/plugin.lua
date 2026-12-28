return {
	id = "creatures",
	name = { zh = "外来生物", en = "Imported creatures" },
	description = { zh = "让导入的骨架、动作和模型在游戏里活动、攻击和受击。", en = "Imported skeletons, actions and models move, attack and take hits in the game." },
	version = "1.0",
	loader = ">=1.0",
	-- 64 根骨骼从 1.1.1.8 开始，单独转骨骼从 1.1.5.7 开始
	wse2 = ">=1.1.5.7",
	-- 停用以后，下一只生成的生物会让游戏报错退出，所以出错也不停用
	vital = true,
	settings = {
		automatic = { default = true, name = { zh = "生成时自动换上自己的动作", en = "Use own actions as soon as one spawns" } },
		strip = { default = true, name = { zh = "脱掉人的盔甲、靴子和手套", en = "Take off human armour, boots and gloves" } },
	},
}
