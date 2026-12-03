local M = {}

M.setup = function(opts)
	opts = opts or {}
	if opts.enabled then
		local utils = require("ui.tabline.utils")
		require("ui.tabline.autocmds")
		vim.o.mousemoveevent = true
		utils.initialize_tabline(opts)
		vim.o.tabline = [[%!v:lua.require('ui.tabline.utils').get_tabline()]]
		vim.g.ui_tabline_enabled = true
	else
		require("ui.tabline.utils").teardown_hover()
		vim.o.tabline = ""
		vim.g.ui_tabline_enabled = false
	end
end

return M
