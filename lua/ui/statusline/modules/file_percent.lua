local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	return {
		string = " %P ",
		hl_group = "StatusLineFilePerc",
		icon = "   ",
		icon_hl = "StatusLineFilePercIcon",
		reverse = true,
		trim_priority = 6,
	}
end

return M
