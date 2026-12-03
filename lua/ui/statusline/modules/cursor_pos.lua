local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	return {
		string = " %l:%v ",
		hl_group = "StatusLineCursorPos",
		icon = "  ",
		icon_hl = "StatusLineCursorIcon",
		reverse = true,
		trim_priority = 4,
	}
end

return M
