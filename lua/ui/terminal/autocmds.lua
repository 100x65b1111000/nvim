local terminal_group = vim.api.nvim_create_augroup("UITerminal", { clear = true })

vim.api.nvim_create_autocmd("WinClosed", {
	group = terminal_group,
	callback = function(args)
		local win = tonumber(args.match)
		if win then
			require("ui.terminal.utils").on_win_closed(win)
		end
	end,
})

vim.api.nvim_create_autocmd("BufWipeout", {
	group = terminal_group,
	callback = function(args)
		require("ui.terminal.utils").on_buf_wipeout(args.buf)
	end,
})

vim.api.nvim_create_autocmd("BufWinEnter", {
	group = terminal_group,
	callback = function(args)
		require("ui.terminal.utils").on_buf_win_enter(args.buf)
	end,
})

vim.api.nvim_create_autocmd("WinEnter", {
	group = terminal_group,
	callback = function()
		require("ui.terminal.utils").on_win_enter()
	end,
})

vim.api.nvim_create_autocmd("TermClose", {
	group = terminal_group,
	callback = function(args)
		vim.schedule(function()
			require("ui.terminal.utils").on_term_close(args.buf)
		end)
	end,
})

vim.api.nvim_create_autocmd({ "WinResized", "VimResized" }, {
	group = terminal_group,
	callback = function()
		require("ui.terminal.utils").render_winbar()
	end,
})
