local M = {}

---@param opts StatusLineConfig
M.setup = function(opts)
	opts = opts or {}
	if opts.enabled then
		local states = require("ui.states").statusline_states
		states.current_config = vim.tbl_deep_extend("force", states.default_config, opts)
		states.enabled_modules = nil
		require("ui.statusline.autocmds")
		vim.o.statusline = "%{%v:lua.require('ui.statusline.utils').set_statusline()%}"
	else
		vim.o.statusline = ""
	end
end

return M
