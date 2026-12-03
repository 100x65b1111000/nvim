local tabline_augroup_buffers = vim.api.nvim_create_augroup("TabLineBuffers", { clear = true })

vim.api.nvim_create_autocmd(
	{ "BufEnter", "BufUnload", "FileType", "InsertEnter", "InsertLeave", "BufWrite", "VimResized", "TextChanged" },
	{
		group = tabline_augroup_buffers,
		callback = function(args)
			if vim.bo[args.buf].buflisted or args.event == "BufUnload" or args.event == "VimResized" then
				require("ui.tabline.utils").refresh_tabline()
			end
		end,
	}
)

local tabline_augroup_tabpages = vim.api.nvim_create_augroup("TabLineTabPages", { clear = true })
vim.api.nvim_create_autocmd({ "TabEnter", "TabClosed", "TabNew" }, {
	group = tabline_augroup_tabpages,
	callback = function()
		require("ui.tabline.utils").refresh_tabline()
	end,
})
