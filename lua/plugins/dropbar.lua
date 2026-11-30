vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("dropbar_setup", { clear = true }),
	once = true,
	callback = function()
		require("dropbar").setup({})
	end,
})

vim.keymap.set("n", "<leader>;", function()
	require("dropbar.api").pick()
end, { desc = "Pick symbols from Winbar" })
