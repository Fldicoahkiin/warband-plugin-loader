return {
	id = "engine",
	name = { zh = "引擎接口", en = "Engine access" },
	description = { zh = "按名称查找和调用引擎的函数，读写引擎的数据。给开发者和 AI 用，默认关闭。", en = "Finds and calls functions of the engine by name and reads and writes its data. For developers and AI, off by default." },
	version = "0.1",
	loader = ">=1.1",
	wse2 = ">=1.1.5.7",
	native = true,
	before = { "bridge" },
}
