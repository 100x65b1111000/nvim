vim.api.nvim_create_user_command("HighlightColors", function(opts)
	vim.api.nvim_del_user_command("HighlightColors")
	require("nvim-highlight-colors").setup({
		render = "background",
		virtual_symbol = "",
		virtual_symbol_position = "eow",
		virtual_symbol_prefix = " ",
		virtual_symbol_suffix = "",
		enable_named_colors = false,
		enable_tailwind = true,
	})
	vim.cmd("HighlightColors" .. (opts.args ~= "" and (" " .. opts.args) or ""))
end, { nargs = "*" })
