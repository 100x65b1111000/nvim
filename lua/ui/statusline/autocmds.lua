local statusline_fetchers = vim.api.nvim_create_augroup("StatusLineFetchers", { clear = true })

vim.api.nvim_create_autocmd(
	{ "BufReadPost", "BufWritePost", "FocusGained", "InsertLeave", "TermLeave", "CmdlineLeave" },
	{
		group = statusline_fetchers,
		callback = function()
			local utils = require("ui.statusline.utils")
			if utils.buf_is_file() then
				utils.fetch_git_file_stat()
				utils.fetch_git_file_diff()
				vim.schedule(function()
					vim.cmd.redrawstatus()
				end)
			end
		end,
	}
)

vim.api.nvim_create_autocmd({ "SessionLoadPost", "UIEnter" }, {
	group = statusline_fetchers,
	callback = function()
		local utils = require("ui.statusline.utils")
		if utils.buf_is_file() then
			utils.fetch_git_file_stat()
			utils.fetch_git_file_diff()
			utils.fetch_git_branch()
			utils.fetch_diagnostics()
			utils.fetch_lsp_info()
			vim.schedule(function()
				vim.cmd.redrawstatus()
			end)
		end
	end,
})

vim.api.nvim_create_autocmd({ "BufEnter", "CmdlineLeave" }, {
	group = statusline_fetchers,
	callback = function()
		local utils = require("ui.statusline.utils")
		if utils.buf_is_file() then
			utils.fetch_git_branch()
			vim.schedule(function()
				vim.cmd.redrawstatus()
			end)
		end
	end,
})

vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
	group = statusline_fetchers,
	callback = function(ev)
		require("ui.statusline.utils").fetch_lsp_info(ev.buf)
	end,
})

vim.api.nvim_create_autocmd("LspProgress", {
	group = statusline_fetchers,
	callback = function(ev)
		require("ui.statusline.utils").handle_lsp_progress(ev.data)
	end,
})

vim.api.nvim_create_autocmd({ "DiagnosticChanged" }, {
	group = statusline_fetchers,
	callback = function()
		local utils = require("ui.statusline.utils")
		if utils.buf_is_file() then
			utils.fetch_diagnostics()
			vim.schedule(function()
				vim.cmd.redrawstatus()
			end)
		end
	end,
})

vim.api.nvim_create_autocmd({ "ModeChanged" }, {
	group = statusline_fetchers,
	pattern = { "*[/:?]*" },
	callback = function()
		vim.schedule(function()
			vim.cmd.redrawstatus()
		end)
	end,
})
