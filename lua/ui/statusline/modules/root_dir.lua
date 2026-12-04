local ui_utils = require("ui.utils")
local fnamemodify = vim.fn.fnamemodify

local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	local parent = fnamemodify(ui_utils.get_git_root() or "", ":~")
	if parent ~= "" then
		return {
			hl_group = "StatusLineHl",
			string = parent,
			icon_hl = "StatusLineCwdIcon",
			icon = "  ",
			trim_priority = 10,
		}
	end
	return {
		hl_group = "StatusLineHl",
		string = fnamemodify(vim.uv.cwd() or "", ":~"),
		icon_hl = "StatusLineCwdIcon",
		icon = "  ",
		trim_priority = 10,
	}
end

return M
