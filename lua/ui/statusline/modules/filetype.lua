local ui_utils = require("ui.utils")
local generate_highlight = ui_utils.generate_highlight
local nvim_get_option_value = vim.api.nvim_get_option_value

local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	local filetype_ = nvim_get_option_value("filetype", { buf = 0 })
	local filetype = (filetype_ == "" and "") or filetype_ .. " "
	local sephl = generate_highlight(
		"StatusLine",
		"StatusLine",
		{},
		0,
		10,
		"",
		"",
		"StatusLinefileTypeSep",
		{ use_bg_for_fg = true }
	)
	local ft_hl = generate_highlight("StatusLine", "StatusLine", {}, 10, 0, "", "", "StatusLineFiletype")

	if not package.loaded["mini.icons"] then
		return {
			string = filetype,
			hl_group = ft_hl,
			icon = "  ",
			icon_hl = ft_hl,
			right_sep_hl = sephl,
			show_right_sep = true,
			trim_priority = 5,
		}
	end

	local icon, mini_hl = ui_utils.get_filetype_icon(filetype_)
	local icon_hl = mini_hl
		and generate_highlight(mini_hl, "StatusLine", {}, 10, 0, "StatusLine", "", nil)
		or generate_highlight("StatusLine", "StatusLine", {}, 10, 0, "", "", "StatusLineFiletypeIcon")
	return {
		string = filetype,
		hl_group = ft_hl,
		icon = string.format(" %s ", icon),
		icon_hl = icon_hl,
		right_sep_hl = sephl,
		show_right_sep = true,
		trim_priority = 5,
	}
end

return M
