local M = {}

local default_config = {
	enabled = true,
	statusline = { enabled = true },
	tabline = { enabled = true, hide_misc_buffers = false },
	statuscolumn = { enabled = true },
	terminal = { enabled = true, open_for_buffer = true },
}

local function refresh_ui(opts, event)
	local states = require("ui.states")
	local ui_utils = require("ui.utils")

	states.cache.highlights = {}
	states.cache.fileicons = {}
	states.statusline_states.cache.highlights = states.cache.highlights
	states.tabline_states.cache.highlights = states.cache.highlights
	states.tabline_states.cache.fileicons = states.cache.fileicons
	states.terminal_states.cache.highlights = states.cache.highlights

	ui_utils.setup_highlights()

	if opts.statuscolumn.enabled then
		require("ui.statuscolumn.utils").reset_all_caches()
	end
	if opts.tabline.enabled then
		require("ui.tabline.utils").refresh_tabline({ immediate = true })
	end
	if opts.terminal.enabled then
		local terminal_utils = require("ui.terminal.utils")
		if event == "SessionLoadPost" then
			terminal_utils.restore_from_session()
		else
			terminal_utils.render_winbar()
		end
	end
	vim.schedule(function()
		vim.cmd("silent! redrawstatus!")
		if opts.tabline.enabled then
			vim.cmd("silent! redrawtabline")
		end
	end)
end

M.setup = function(opts)
	opts = vim.tbl_deep_extend("force", default_config, opts or {})
	if opts.enabled then
		local ui_group = vim.api.nvim_create_augroup("CustomUIColorScheme", { clear = true })
		require("ui.utils").setup_highlights()

		vim.api.nvim_create_autocmd({ "ColorScheme", "UIEnter", "SessionLoadPost" }, {
			group = ui_group,
			callback = function(ev)
				refresh_ui(opts, ev.event)
			end,
		})
		vim.api.nvim_create_autocmd("OptionSet", {
			group = ui_group,
			pattern = "background",
			callback = function()
				refresh_ui(opts)
			end,
		})

		require("ui.statusline").setup(opts.statusline)
		require("ui.statuscolumn").setup(opts.statuscolumn)
		require("ui.tabline").setup(opts.tabline)
		require("ui.terminal").setup(opts.terminal)
	else
		require("ui.statuscolumn").setup({ enabled = false })
		---@diagnostic disable-next-line: missing-fields
		require("ui.statusline").setup({ enabled = false })
		require("ui.tabline").setup({ enabled = false })
		require("ui.terminal").setup({ enabled = false })
	end
end

return M
