local M = { "echasnovski/mini.icons" }

M.priority = 900
M.opts = {
	lsp = {
		["function"] = { glyph = "󰡱" },
		null = { glyph = "󰟢" },
		keyword = { glyph = "" },
		number = { glyph = "" },
		copilot = { glyph = "cp" },
	},
	directory = { glyph = "" },
}

M.config = function(_, opts)
	local mini_icons = require("mini.icons")
	mini_icons.setup(opts)
	mini_icons.mock_nvim_web_devicons()
end

return M
