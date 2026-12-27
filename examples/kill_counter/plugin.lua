-- 清单。id 要和文件夹同名，只用小写字母、数字和下划线。
return {
	id = "kill_counter",
	name = { zh = "击倒计数", en = "Kill counter" },
	description = { zh = "数你一共击倒了多少敌人，数字跟着存档走。", en = "Counts the enemies you knock down. The number is kept in your saves." },
	version = "1.0",
	loader = ">=1.0",
	settings = {
		every = { order = 1, name = { zh = "每多少个提示一次", en = "Announce every" }, default = 5, min = 1, max = 50 },
		gold = { order = 2, name = { zh = "提示用金色", en = "Announce in gold" }, default = true },
	},
}
