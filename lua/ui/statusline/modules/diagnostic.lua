local states = require("ui.states").statusline_states
local ui_utils = require("ui.utils")

local api = vim.api
local cmd = vim.cmd
local schedule = vim.schedule

local M = {}

---@param severity string
---@return string
local function format_diagnostics(severity)
	local info = states.cache.severity_map[severity]
	if info.count > 0 then
		return ui_utils.wrap_click(
			string.format("%s%s%s%%#StatusLineHl#", info.hl, info.icon, info.count),
			"statusline_click_diagnostic",
			info.sev
		)
	end
	return ""
end

_G.statusline_click_diagnostic = function(severity)
	local winid, bufnr = ui_utils.resolve_click_window()
	local diags = vim.diagnostic.get(bufnr, { severity = severity })
	if #diags == 0 then
		return
	end

	table.sort(diags, function(a, b)
		if a.lnum ~= b.lnum then
			return a.lnum < b.lnum
		end
		return a.col < b.col
	end)

	if winid ~= api.nvim_get_current_win() then
		api.nvim_set_current_win(winid)
	end

	local pos = api.nvim_win_get_cursor(winid)
	local cur_lnum, cur_col = pos[1] - 1, pos[2]
	local target = diags[1]
	for _, d in ipairs(diags) do
		if d.lnum > cur_lnum or (d.lnum == cur_lnum and d.col > cur_col) then
			target = d
			break
		end
	end

	local line_count = api.nvim_buf_line_count(bufnr)
	local target_line = math.max(1, math.min(target.lnum + 1, line_count))
	local line_text = api.nvim_buf_get_lines(bufnr, target_line - 1, target_line, false)[1] or ""
	local target_col = math.max(0, math.min(target.col, #line_text))
	api.nvim_win_set_cursor(winid, { target_line, target_col })
	pcall(cmd, "normal! zv")
end

M.fetch = function()
	states.diagnostic_debounce_timer = ui_utils.timer_fn(states.diagnostic_debounce_timer, 100, function()
		local bufnr = api.nvim_get_current_buf()
		local counts = vim.diagnostic.count(bufnr)
		states.cache.severity_map = {
			["ERROR"] = {
				hl = "%#StatusLineDiagnosticError#",
				icon = "  ",
				count = counts[1] or 0,
				sev = vim.diagnostic.severity.ERROR,
			},
			["WARN"] = {
				hl = "%#StatusLineDiagnosticWarn#",
				icon = "  ",
				count = counts[2] or 0,
				sev = vim.diagnostic.severity.WARN,
			},
			["INFO"] = {
				hl = "%#StatusLineDiagnosticInfo#",
				icon = "  ",
				count = counts[3] or 0,
				sev = vim.diagnostic.severity.INFO,
			},
			["HINT"] = {
				hl = "%#StatusLineDiagnosticHint#",
				icon = "  ",
				count = counts[4] or 0,
				sev = vim.diagnostic.severity.HINT,
			},
		}

		local diagnostic_str = string.format(
			"%s%s%s%s",
			format_diagnostics("ERROR"),
			format_diagnostics("WARN"),
			format_diagnostics("INFO"),
			format_diagnostics("HINT")
		)

		schedule(function()
			if api.nvim_buf_is_valid(bufnr) then
				api.nvim_buf_set_var(bufnr, "statusline_diagnostic_info", string.format(" %s ", diagnostic_str))
			end
			cmd.redrawstatus()
		end)
	end)
end

---@return StatusLineModuleFnTable
M.render = function()
	return { string = vim.b.statusline_diagnostic_info, trim_priority = 2 }
end

return M
