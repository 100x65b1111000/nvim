local M = { "L3MON4D3/LuaSnip" }

M.event = "InsertEnter"
M.dependencies = { "rafamadriz/friendly-snippets" }
M.build = "make install_jsregexp"

M.config = function()
	require("snippets")
	local types = require("luasnip.util.types")
	require("luasnip").setup({
		history = false,
		update_events = { "TextChanged", "TextChangedI" },
		enable_autosnippets = true,
		ext_opts = {
			[types.choiceNode] = {
				active = {
					virt_text = { { "<- ", "Error" } },
				},
			},
		},
	})
end

return M
