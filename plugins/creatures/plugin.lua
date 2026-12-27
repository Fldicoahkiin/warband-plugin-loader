return {
	id = "creatures",
	name = "外来生物",
	version = "1.0",
	loader = ">=1.0",
	-- 64 根骨骼从 1.1.1.8 开始，单独转骨骼从 1.1.5.7 开始
	wse2 = ">=1.1.5.7",
	settings = {
		automatic = { default = true, label = "生成时自动换上自己的动作" },
	},
}
