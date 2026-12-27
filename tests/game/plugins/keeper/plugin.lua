return {
	id = "keeper",
	name = { zh = "测试插件", en = "Test plugin" },
	version = "1.0",
	settings = {
		speed = { order = 1, name = { zh = "速度", en = "Speed" }, default = 1.5, min = 0.5, max = 3, step = 0.25 },
		mode = { order = 2, name = { zh = "方式", en = "Mode" }, default = "slow", choices = { "slow", "fast" }, labels = { { zh = "慢", en = "Slow" }, { zh = "快", en = "Fast" } } },
		loud = { order = 3, name = { zh = "提示音", en = "Sound" }, default = false },
	},
}
