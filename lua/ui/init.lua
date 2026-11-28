local M = {}

local default_config = {
	enabled = true,
	statusline = { enabled = true },
	tabline = { enabled = true, hide_misc_buffers = false },
	statuscolumn = { enabled = true },
}

local function refresh_ui(opts)
	local states = require("ui.states")
	local ui_utils = require("ui.utils")

	states.cache.highlights = {}
	states.statusline_states.cache.highlights = states.cache.highlights
	states.tabline_states.cache.highlights = states.cache.highlights
	states.tabline_states.cache.fileicons = {}

	ui_utils.setup_highlights()

	if opts.statuscolumn.enabled then
		require("ui.statuscolumn.utils").reset_all_caches()
	end
	if opts.tabline.enabled then
		require("ui.tabline.utils").refresh_tabline({ immediate = true })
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
			callback = function()
				refresh_ui(opts)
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
	else
		require("ui.statuscolumn").setup({ enabled = false })
		---@diagnostic disable-next-line: missing-fields
		require("ui.statusline").setup({ enabled = false })
		require("ui.tabline").setup({ enabled = false })
	end
end

return M
