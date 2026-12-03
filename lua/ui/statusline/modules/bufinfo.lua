local generate_highlight = require("ui.utils").generate_highlight

local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	local buf_hl = generate_highlight("StatusLine", "StatusLine", { italic = true }, 15, 0, "", "", "StatusLineBufname")
	local sephl = generate_highlight(
		buf_hl,
		"StatusLine",
		{},
		10,
		0,
		"",
		"",
		"StatusLineBufNameSep",
		{ use_bg_for_fg = true }
	)
	return { string = " %t ", hl_group = buf_hl, right_sep_hl = sephl, show_right_sep = true, trim_priority = 1 }
end

return M
