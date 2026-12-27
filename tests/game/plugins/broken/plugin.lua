return {
	id = "broken",
	name = { zh = "缺依赖的插件", en = "Plugin without its dependency" },
	description = { zh = "测试用。它依赖一个没有安装的插件，所以永远不会加载，用来看菜单里长的说明会不会换行。", en = "For tests. It requires a plugin that is not installed, so it never loads. Shows whether long descriptions wrap in the menu." },
	version = "1.0",
	requires = { a_plugin_with_a_rather_long_name_that_nobody_installed = ">=2.0" },
}
