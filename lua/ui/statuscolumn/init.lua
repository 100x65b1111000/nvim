local M = {}
local utils = require("ui.utils")
local sc_utils = require("ui.statuscolumn.utils")

local function debounce(fn, ms)
	local timer = nil
	return function(...)
		local call_args = { ... }
		timer = utils.timer_fn(timer, ms, function()
			fn(unpack(call_args))
		end)
	end
end

M.setup = function(opts)
	opts = opts or {}
	if not opts.enabled then
		vim.o.statuscolumn = ""
	else
		local group = vim.api.nvim_create_augroup("StatusColumnRefresh", { clear = true })

		local immediate_refresh_callback = function(args)
			sc_utils.reset_cache(args.buf)
			vim.schedule(function()
				vim.cmd.redrawstatus()
			end)
		end

		local debounced_refresh_callback = debounce(function(args)
			sc_utils.reset_cache(args.buf)
			vim.schedule(function()
				vim.cmd.redrawstatus()
			end)
		end, 200)

		vim.api.nvim_create_autocmd({
			"BufWrite",
			"BufEnter",
			"FocusGained",
			"LspAttach",
			"DiagnosticChanged",
			"CursorHold",
		}, {
			group = group,
			callback = immediate_refresh_callback,
		})

		vim.api.nvim_create_autocmd({
			"TextChanged",
			"TextChangedI",
		}, {
			group = group,
			callback = debounced_refresh_callback,
		})

		vim.api.nvim_create_autocmd("BufWipeout", {
			group = group,
			callback = function(args)
				sc_utils.reset_cache(args.buf)
			end,
		})

		vim.api.nvim_create_autocmd("TermOpen", {
			group = group,
			callback = function()
				local win = vim.api.nvim_get_current_win()
				vim.wo[win].statuscolumn = ""
				vim.wo[win].number = false
				vim.wo[win].relativenumber = false
				vim.wo[win].signcolumn = "no"
				vim.wo[win].foldcolumn = "0"
			end,
		})

		vim.o.statuscolumn = "%!v:lua.require('ui.statuscolumn.utils').set_statuscolumn()"
	end
end

return M
