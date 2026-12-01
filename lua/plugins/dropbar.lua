local M = { "Bekaboo/dropbar.nvim" }

M.event = { "BufReadPost", "BufNewFile" }
M.keys = {
	{
		"<leader>;",
		function()
			require("dropbar.api").pick()
		end,
		desc = "Pick symbols from Winbar",
	},
}
M.opts = {}

return M
