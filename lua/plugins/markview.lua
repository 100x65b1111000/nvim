local M = { "OXY2DEV/markview.nvim" }

M.ft = { "markdown", "yaml", "html", "latex" }
M.opts = {
	-- preview = {
	-- 	enabled = true,
	-- 	icon_provider = "mini",
	-- },
	experimental = {
		check_rtp = false,
	},
}

return M
