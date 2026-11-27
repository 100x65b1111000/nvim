local M = {}

---@param opts StatusLineConfig
M.setup = function(opts)
	opts = opts or {}
	if opts.enabled then
		require("ui.statusline.autocmds")
		local utils = require("ui.statusline.utils")
		utils.initialize_stl(opts)
		vim.o.statusline = "%{%v:lua.require('ui.statusline.utils').set_statusline()%}"
	else
		vim.o.statusline = ""
	end
end

return M
