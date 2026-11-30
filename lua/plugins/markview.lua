vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("markview_setup", { clear = true }),
	pattern = { "markdown", "yaml", "html", "latex" },
	once = true,
	callback = function()
		require("markview").setup({
			-- preview = {
			-- 	enabled = true,
			-- 	icon_provider = "mini",
			-- },
			experimental = {
				check_rtp = false,
			},
		})
	end,
})
