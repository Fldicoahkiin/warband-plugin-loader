return {
	id = "bridge",
	name = { zh = "AI 接口（MCP）", en = "AI interface (MCP)" },
	description = { zh = "让本机的 AI 程序看见并操作游戏，用来自动游玩和测试模组。", en = "Lets AI programs on this computer see and play the game, for automatic play and for testing modules." },
	version = "0.1",
	loader = ">=1.1",
	wse2 = ">=1.1.5.7",
	native = true,
	settings = {
		connect = {
			name = { zh = "允许 AI 程序连接", en = "Let AI programs connect" },
			description = { zh = "连接的程序能看见并控制游戏。只接受这台电脑上、你的账户运行的程序。", en = "Programs that connect can see and control the game. Only programs of your account on this computer are accepted." },
			default = false,
		},
		lua = {
			name = { zh = "允许 AI 运行 Lua", en = "Let the AI run Lua" },
			description = { zh = "多给 AI 一个工具，在游戏里运行它写的 Lua。只在你信任它看到的内容时打开。改完重新加载插件。", en = "Gives the AI one more tool that runs Lua it wrote inside the game. Only for content you trust. Reload the plugin after changing it." },
			default = false,
		},
		wait = {
			name = { zh = "场景等 AI 思考", en = "Scenes wait for the AI" },
			description = { zh = "AI 没有动作时，战场和场景停住。你按任意键就接手，场景继续。", en = "Battles and scenes stand still while the AI is thinking. Press any key to take over." },
			default = true,
		},
	},
}
