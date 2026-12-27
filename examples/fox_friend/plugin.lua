return {
	id = "fox_friend",
	name = { zh = "狐狸同伴", en = "Fox friend" },
	description = { zh = "战斗中按 K 叫来一只狐狸，它跟着你，扑咬靠近的敌人。按 L 叫来一只可以骑的。", en = "Press K in battle to call a fox. It follows you and bites enemies that come close. Press L for one you can ride." },
	version = "1.0",
	loader = ">=1.0",
	-- 用到其他插件的接口时写在这里，加载器会先加载它
	requires = { creatures = ">=1.0" },
	settings = {
		damage = { order = 1, name = { zh = "咬一口的伤害", en = "Bite damage" }, default = 25, min = 5, max = 100, step = 5 },
	},
}
