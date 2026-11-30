local enabled = false
if not enabled then
	return
end

vim.pack.add({ "https://github.com/OXY2DEV/helpview.nvim" })

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("helpview_setup", { clear = true }),
	pattern = "help",
	once = true,
	callback = function()
		require("helpview").setup()
	end,
})
