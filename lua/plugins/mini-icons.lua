local mini_icons = require("mini.icons")

mini_icons.setup({
	lsp = {
		["function"] = { glyph = "󰡱" },
		null = { glyph = "󰟢" },
		keyword = { glyph = "" },
		number = { glyph = "" },
		copilot = { glyph = "cp" },
	},
	directory = { glyph = "" },
})

mini_icons.mock_nvim_web_devicons()
