local generate_highlight = require("ui.utils").generate_highlight
local searchcount = vim.fn.searchcount

local M = {}

---@return StatusLineModuleFnTable
M.render = function()
	if vim.v.hlsearch == 0 then
		return { string = "" }
	end

	local ok, search_count = pcall(searchcount, { maxcount = 999, recompute = 1 })
	if not ok or search_count.total == nil or search_count.total < 1 then
		return { string = "" }
	end

	local icon_hl = generate_highlight("Identifier", "StatusLine", {}, 0, 0, nil, nil, "StatusLineSearchStatusIcon")
	local text
	if search_count.incomplete == 1 then
		text = " [?/??] "
	elseif search_count.incomplete == 2 and search_count.total > search_count.maxcount then
		local cur = search_count.current > search_count.maxcount and (">" .. search_count.current)
			or tostring(search_count.current)
		text = string.format(" [%s/>%d] ", cur, search_count.total)
	else
		text = string.format(" [%d/%d] ", search_count.current, search_count.total)
	end

	return {
		icon = "  ",
		icon_hl = icon_hl,
		string = text,
		hl_group = "StatusLineSearchStatus",
		trim_priority = 3,
	}
end

return M
