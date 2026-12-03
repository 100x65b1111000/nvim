local states = require("ui.states").statusline_states
local generate_highlight = require("ui.utils").generate_highlight
local nvim_get_mode = vim.api.nvim_get_mode

local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	local mode = states.Modes[nvim_get_mode().mode] or states.Modes["n"]
	local mode_string = mode.name or ""
	local mode_name = mode.mode_name or ""
	local hl_string = "StatusLine" .. mode_name
	local sephl = generate_highlight(
		hl_string,
		"StatusLine",
		{},
		25,
		0,
		"",
		"",
		"StatusLineModeSep" .. mode_name,
		{ use_bg_for_fg = true }
	)
	return {
		hl_group = hl_string,
		string = mode_string,
		right_sep_hl = sephl,
		show_right_sep = true,
		trim_priority = 0,
	}
end

return M
