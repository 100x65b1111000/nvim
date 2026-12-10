local M = {}
local api = vim.api
local ui_utils = require("ui.utils")
local extmark_cache = {}

M.reset_cache = function(bufnr)
	bufnr = bufnr or api.nvim_get_current_buf()
	extmark_cache[bufnr] = nil
end

M.reset_all_caches = function()
	extmark_cache = {}
end

---@param str string?
M.get_sign_type = function(str)
	str = str or ""
	return str:match("GitSign") or str:match("Diagnostic")
end

local function compute_folds(lnum)
	local fold_level = vim.fn.foldlevel(lnum)
	local is_fold_closed = vim.fn.foldclosed(lnum) == lnum and vim.fn.foldclosedend(lnum) ~= -1
	if is_fold_closed then
		return "%#Folded#" .. ui_utils.wrap_click(" ", "statuscolumn_click_fold_callback")
	elseif fold_level > vim.fn.foldlevel(lnum - 1) then
		return ui_utils.wrap_click(" ", "statuscolumn_click_fold_callback")
	end
	return ""
end

M.get_folds = function(win, lnum)
	if win == api.nvim_get_current_win() then
		return compute_folds(lnum)
	end
	return api.nvim_win_call(win, function()
		return compute_folds(lnum)
	end)
end

_G.statuscolumn_click_fold_callback = function()
	local pos = vim.fn.getmousepos()
	if not api.nvim_win_is_valid(pos.winid) then
		vim.notify("Error: Invalid window ID in statuscolumn_click_fold_callback", vim.log.levels.ERROR)
		return
	end
	api.nvim_win_set_cursor(pos.winid, { pos.line, 1 })
	api.nvim_win_call(pos.winid, function()
		if vim.fn.foldlevel(pos.line) > 0 then
			vim.cmd("normal! za")
		end
	end)
end

M.get_extmark_info = function(bufnr, _lnum)
	local cached = extmark_cache[bufnr]
	if cached then
		return cached
	end

	local signs = {}
	local extmarks = api.nvim_buf_get_extmarks(bufnr, -1, 0, -1, { details = true, type = "sign" })

	for _, extmark in ipairs(extmarks) do
		local line = extmark[2] + 1
		local details = extmark[4]
		if details then
			signs[line] = signs[line] or {}
			local name = details.sign_hl_group or details.sign_name
			table.insert(signs[line], {
				name = name,
				bufnr = bufnr,
				text = details.sign_text or "",
				type = M.get_sign_type(name),
				text_hl = details.sign_hl_group or "Normal",
				priority = details.priority,
			})
		end
	end

	extmark_cache[bufnr] = signs
	return signs
end

M.get_git_sign = function(extmarks, bufnr)
	for _, i in ipairs(extmarks) do
		if i.bufnr == bufnr and i.type == "GitSign" then
			return string.format("%%#%s#%s%%* ", i.text_hl, i.text)
		end
	end
	return "   "
end

M.get_diagnostic_sign = function(extmarks, bufnr)
	for _, i in ipairs(extmarks) do
		if i.bufnr == bufnr and i.type == "Diagnostic" then
			return string.format("%%#%s#%s", i.text_hl, i.text)
		end
	end
	return ""
end

M.right_sign = function(win, lnum, extmarks, bufnr)
	local diagnostic_sign_str = M.get_diagnostic_sign(extmarks, bufnr)
	if diagnostic_sign_str ~= "" then
		return string.format("%%3.3(%s%%)", diagnostic_sign_str)
	end

	local fold_str = M.get_folds(win, lnum)
	if fold_str ~= "" then
		return string.format("%%3.3(%s%%)", fold_str)
	end

	return "%3.3(%)" -- Returns a 3-character wide empty string for alignment
end

M.generate_extmark_string = function(win, lnum)
	if vim.v.virtnum ~= 0 then
		return ""
	end
	local bufnr = api.nvim_win_get_buf(win)
	if vim.bo[bufnr].buftype == "terminal" then
		return ""
	end
	local all_extmarks_for_buffer = M.get_extmark_info(bufnr, lnum)
	local extmarks_for_line = all_extmarks_for_buffer[lnum] or {}

	return string.format(
		"%s%%l%s",
		M.get_git_sign(extmarks_for_line, bufnr),
		M.right_sign(win, lnum, extmarks_for_line, bufnr)
	)
end

M.set_statuscolumn = function()
	local lnum = vim.v.lnum
	local win = vim.g.statusline_winid
	if not win or win == 0 then
		win = api.nvim_get_current_win()
	end
	return M.generate_extmark_string(win, lnum)
end

return M
