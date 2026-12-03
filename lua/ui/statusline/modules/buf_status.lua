local generate_highlight = require("ui.utils").generate_highlight
local nvim_get_option_value = vim.api.nvim_get_option_value

local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	local hl = generate_highlight("Constant", "StatusLine", {}, 25, 0, "", "", "StatusLineBufStatus")
	local mo_string = nvim_get_option_value("modified", { buf = 0 }) and " %m " or ""
	local ro_string = nvim_get_option_value("readonly", { buf = 0 }) and " %r " or ""
	local sephl = generate_highlight(
		hl,
		"StatusLine",
		{},
		15,
		0,
		"",
		"",
		"StatusLineBufStatusSep",
		{ use_bg_for_fg = true }
	)
	return {
		hl_group = hl,
		string = ro_string .. mo_string,
		right_sep_hl = sephl,
		show_right_sep = true,
		trim_priority = 2,
	}
end

return M
