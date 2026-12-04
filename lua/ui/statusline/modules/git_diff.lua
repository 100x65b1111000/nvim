local states = require("ui.states").statusline_states
local ui_utils = require("ui.utils")

local api = vim.api
local cmd = vim.cmd

local M = {}

local git_diff_ns = api.nvim_create_namespace("StatusLineGitDiff")
local git_diff_hl_active = false

---@param ins any
---@return string
local function format_insertions(ins)
	if ins and ins ~= "0" and ins ~= "" then
		return ui_utils.wrap_click(
			string.format("%s%s%s", "%#StatusLineGitInsertions# %#StatusLineHl#", ins, " "),
			"statusline_click_git_status",
			1
		)
	end
	return ""
end

---@param del any
---@return string
local function format_deletions(del)
	if del and del ~= "0" and del ~= "" then
		return ui_utils.wrap_click(
			string.format("%s%s%s", "%#StatusLineGitDeletions# %#StatusLineHl#", del, " "),
			"statusline_click_git_status",
			2
		)
	end
	return ""
end

---@param ins any
---@param del any
---@return string
M.format_diff = function(ins, del)
	return format_insertions(ins) .. format_deletions(del)
end

---@param bufnr? integer
---@param file_path? string
---@param parent? string
M.fetch = function(bufnr, file_path, parent)
	local run = function()
		local buf = (bufnr and api.nvim_buf_is_valid(bufnr)) and bufnr or api.nvim_get_current_buf()
		local root = parent or ui_utils.get_git_root(buf)
		if not root then
			return
		end
		local path = file_path or api.nvim_buf_get_name(buf)
		vim.system(ui_utils.git_argv(root, { "diff", "--numstat", "--", path }), { text = true }, function(out)
			ui_utils.set_buf_obj(buf, "statusline_git_diff_obj", out, function()
				cmd([[redrawstatus]])
			end)
		end)
	end

	if bufnr and parent then
		run()
		return
	end
	states.git_diff_debounce_timer = ui_utils.timer_fn(states.git_diff_debounce_timer, 50, run)
end

---@param bufnr integer
---@param cached? boolean
---@return table[]
local function parse_git_diff_hunks(bufnr, cached)
	local file_path = api.nvim_buf_get_name(bufnr)
	local parent = ui_utils.get_git_root(bufnr)
	if not parent then
		return {}
	end
	local args = cached and { "diff", "--cached", "--unified=0", "--no-color", "--", file_path }
		or { "diff", "--unified=0", "--no-color", "--", file_path }
	local out = vim.system(ui_utils.git_argv(parent, args), { text = true }):wait()
	if not out or out.code ~= 0 or not out.stdout or out.stdout == "" then
		return {}
	end
	local hunks = {}
	for line in out.stdout:gmatch("[^\r\n]+") do
		local old_s, old_c, new_s, new_c = line:match("^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@")
		if old_s then
			local old_count = old_c == "" and 1 or (tonumber(old_c) or 0)
			local new_count = new_c == "" and 1 or (tonumber(new_c) or 0)
			local hunk_type = (old_count == 0 and new_count > 0) and "add"
				or (new_count == 0 and old_count > 0) and "delete"
				or "change"
			hunks[#hunks + 1] = {
				type = hunk_type,
				added = { start = tonumber(new_s) or 1, count = new_count },
				removed = { start = tonumber(old_s) or 1, count = old_count },
			}
		end
	end
	return hunks
end

---@param bufnr integer
---@return table[] hunks
---@return table? gitsigns_mod
---@return boolean is_untracked
local function get_git_hunks(bufnr)
	local ok, gs = pcall(require, "gitsigns")
	local gs_mod = ok and gs or nil
	if gs_mod and type(gs_mod.get_hunks) == "function" then
		local hunks = gs_mod.get_hunks(bufnr)
		if hunks and #hunks > 0 then
			return hunks, gs_mod, false
		end
	end

	local hunks = parse_git_diff_hunks(bufnr, false)
	if #hunks > 0 then
		return hunks, gs_mod, false
	end

	local stat_obj = vim.b[bufnr].statusline_git_stat_obj
	local stat_out = stat_obj and stat_obj.stdout or ""
	if stat_out:sub(1, 2) == "??" then
		return {}, gs_mod, true
	end
	if stat_out:sub(1, 1) == "M" or stat_out:sub(1, 1) == "A" then
		hunks = parse_git_diff_hunks(bufnr, true)
		if #hunks > 0 then
			return hunks, gs_mod, false
		end
	end
	return {}, gs_mod, false
end

local function clear_git_diff_extmarks()
	for _, buf in ipairs(api.nvim_list_bufs()) do
		if api.nvim_buf_is_valid(buf) then
			api.nvim_buf_clear_namespace(buf, git_diff_ns, 0, -1)
		end
	end
end

---@param bufnr integer
---@param hunks table[]
---@param is_untracked boolean
local function apply_git_diff_extmarks(bufnr, hunks, is_untracked)
	api.nvim_buf_clear_namespace(bufnr, git_diff_ns, 0, -1)
	local line_count = api.nvim_buf_line_count(bufnr)
	if is_untracked then
		for row = 0, line_count - 1 do
			api.nvim_buf_set_extmark(bufnr, git_diff_ns, row, 0, { line_hl_group = "DiffAdd" })
		end
		return
	end
	for _, hunk in ipairs(hunks) do
		local added_count = hunk.added and hunk.added.count or 0
		local removed_count = hunk.removed and hunk.removed.count or 0
		local start_line = math.max(1, hunk.added and hunk.added.start or 1)
		if added_count > 0 then
			local hl = removed_count > 0 and "DiffChange" or "DiffAdd"
			local last_row = math.min(line_count, start_line + added_count - 1) - 1
			for row = start_line - 1, last_row do
				api.nvim_buf_set_extmark(bufnr, git_diff_ns, row, 0, { line_hl_group = hl })
			end
		elseif removed_count > 0 then
			local row = math.min(line_count - 1, math.max(0, start_line - 1))
			api.nvim_buf_set_extmark(bufnr, git_diff_ns, row, 0, { line_hl_group = "DiffDelete" })
		end
	end
end

---@param enable boolean
---@param bufnr? integer
---@param hunks? table[]
---@param gs_mod? table
---@param is_untracked? boolean
local function set_git_diff_highlights(enable, bufnr, hunks, gs_mod, is_untracked)
	clear_git_diff_extmarks()
	local gs = gs_mod
	if not gs then
		local ok, mod = pcall(require, "gitsigns")
		if ok then
			gs = mod
		end
	end
	local has_gs_hunks = gs and bufnr and type(gs.get_hunks) == "function" and gs.get_hunks(bufnr)
	if enable then
		if has_gs_hunks and #has_gs_hunks > 0 then
			pcall(gs.toggle_linehl, true)
			pcall(gs.toggle_word_diff, true)
			pcall(gs.preview_hunk_inline)
		elseif bufnr then
			apply_git_diff_extmarks(bufnr, hunks or {}, is_untracked == true)
		end
		git_diff_hl_active = true
	else
		if gs then
			pcall(gs.toggle_linehl, false)
			pcall(gs.toggle_word_diff, false)
		end
		git_diff_hl_active = false
	end
end

---@param hunks table[]
---@param cur_line integer
---@param kind integer
---@param line_count integer
---@return integer?
local function find_next_hunk_line(hunks, cur_line, kind, line_count)
	local matching = {}
	for _, hunk in ipairs(hunks) do
		local match = (kind == 0)
			or (kind == 1 and hunk.added and hunk.added.count > 0)
			or (kind == 2 and hunk.removed and hunk.removed.count > 0)
		if match then
			local start_line = math.max(1, math.min(hunk.added and hunk.added.start or 1, line_count))
			matching[#matching + 1] = start_line
		end
	end
	if #matching == 0 then
		return nil
	end
	for _, line in ipairs(matching) do
		if line > cur_line then
			return line
		end
	end
	return matching[1]
end

M.clear = function()
	if git_diff_hl_active then
		set_git_diff_highlights(false)
	end
end

M.on_click = function(kind, _, button)
	if button == "r" then
		set_git_diff_highlights(false)
		return
	end

	local winid, bufnr = ui_utils.resolve_click_window()
	if not ui_utils.buf_is_file(bufnr) then
		return
	end

	if kind == 0 and git_diff_hl_active then
		set_git_diff_highlights(false)
		return
	end

	local hunks, gs_mod, is_untracked = get_git_hunks(bufnr)
	if #hunks == 0 and not is_untracked then
		if git_diff_hl_active then
			set_git_diff_highlights(false, bufnr, hunks, gs_mod, false)
		end
		return
	end

	if winid ~= api.nvim_get_current_win() then
		api.nvim_set_current_win(winid)
	end

	local line_count = api.nvim_buf_line_count(bufnr)
	local cur_line = api.nvim_win_get_cursor(winid)[1]
	local target_line = is_untracked and 1
		or (
			find_next_hunk_line(hunks, cur_line, kind, line_count)
			or find_next_hunk_line(hunks, cur_line, 0, line_count)
		)
	if target_line then
		api.nvim_win_set_cursor(winid, { target_line, 0 })
		pcall(cmd, "normal! zv")
	end

	set_git_diff_highlights(true, bufnr, hunks, gs_mod, is_untracked)
end

return M
