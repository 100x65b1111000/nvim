local ui_states = require("ui.states")
local states = ui_states.terminal_states
local tabline_states = ui_states.tabline_states
local ui_utils = require("ui.utils")

local api = vim.api
local fn = vim.fn

local M = {}

local ISOLATED_KEYMAPS = { "<leader>bh", "<leader>bl", "<leader>bj", "<leader>bd", "<leader>bb", "<leader>bp" }

local function prune_terms()
	local alive = {}
	for _, entry in ipairs(states.terms) do
		if api.nvim_buf_is_valid(entry.buf) then
			alive[#alive + 1] = entry
		end
	end
	states.terms = alive
	if states.active_buf and not api.nvim_buf_is_valid(states.active_buf) then
		states.active_buf = alive[#alive] and alive[#alive].buf or nil
	end
end

local function find_term_index(bufnr)
	for i, entry in ipairs(states.terms) do
		if entry.buf == bufnr then
			return i
		end
	end
	return nil
end

local function make_tab_hl(source_fg, is_active, opts, prefix, named)
	local suffix = is_active and "Active" or "Inactive"
	local bg_bright = is_active and 10 or 5
	local fg_bright = is_active and 0 or -25
	local name = named and (named .. suffix) or nil
	return ui_utils.generate_highlight(source_fg, "TabLineFill", opts or {}, bg_bright, fg_bright, prefix, suffix, name)
end

local function get_parent_icon_hl(parent_buf, is_active)
	local source_hl = "DiagnosticInfo"
	if parent_buf and api.nvim_buf_is_valid(parent_buf) then
		local _, hl = ui_utils.get_buf_icon(parent_buf, nil, "DiagnosticInfo")
		if hl and hl ~= "" then
			source_hl = hl
		end
	end
	return make_tab_hl(source_hl, is_active, {}, "TerminalIcon")
end

local function isolate_terminal_buffer(bufnr)
	vim.bo[bufnr].buflisted = false
	vim.bo[bufnr].bufhidden = "hide"
	for _, lhs in ipairs(ISOLATED_KEYMAPS) do
		vim.keymap.set({ "n", "v" }, lhs, "<Nop>", { buffer = bufnr })
	end
end

local function set_window_opts(win)
	vim.wo[win].winfixbuf = true
	vim.wo[win].number = false
	vim.wo[win].relativenumber = false
	vim.wo[win].signcolumn = "no"
end

local function with_internal_switch(cb)
	states.internal_switch = true
	local ok, res = pcall(cb)
	states.internal_switch = false
	if not ok then
		error(res)
	end
	return res
end

local function open_window_for_mode(mode, buf)
	return with_internal_switch(function()
		local cfg = states.active_config or states.default_config
		local win
		if mode == "horizontal" then
			vim.cmd("botright split")
			win = api.nvim_get_current_win()
			api.nvim_win_set_buf(win, buf)
			api.nvim_win_set_height(win, cfg.split_height)
		elseif mode == "vertical" then
			vim.cmd("botright vsplit")
			win = api.nvim_get_current_win()
			api.nvim_win_set_buf(win, buf)
			api.nvim_win_set_width(win, cfg.vsplit_width)
		else
			local width = math.floor(vim.o.columns * cfg.float_width)
			local height = math.floor(vim.o.lines * cfg.float_height)
			win = api.nvim_open_win(buf, true, {
				relative = "editor",
				width = width,
				height = height,
				col = math.floor((vim.o.columns - width) / 2),
				row = math.floor((vim.o.lines - height) / 2),
				style = "minimal",
				border = "single",
			})
		end
		set_window_opts(win)
		states.win = win
		states.mode = mode
		states.last_mode = mode
		return win
	end)
end

local function ensure_window(mode, target_buf)
	return with_internal_switch(function()
		if states.win and api.nvim_win_is_valid(states.win) then
			if states.mode == mode then
				api.nvim_set_current_win(states.win)
				if target_buf and api.nvim_win_get_buf(states.win) ~= target_buf then
					vim.wo[states.win].winfixbuf = false
					api.nvim_win_set_buf(states.win, target_buf)
					vim.wo[states.win].winfixbuf = true
				end
				return states.win
			end
			if #api.nvim_tabpage_list_wins(0) > 1 then
				vim.wo[states.win].winfixbuf = false
				pcall(api.nvim_win_close, states.win, true)
				states.win = nil
			end
		end
		return open_window_for_mode(mode, target_buf)
	end)
end

M.render_winbar = function()
	if not (states.win and api.nvim_win_is_valid(states.win)) then
		return
	end
	prune_terms()
	if #states.terms == 0 then
		vim.wo[states.win].winbar = ""
		return
	end

	local term_paths = {}
	for _, entry in ipairs(states.terms) do
		if entry.parent_buf and api.nvim_buf_is_valid(entry.parent_buf) then
			local path = api.nvim_buf_get_name(entry.parent_buf)
			if path ~= "" then
				term_paths[#term_paths + 1] = path
			end
		end
	end
	local duplicate_names = ui_utils.find_duplicate_names(term_paths)

	local parts = {}
	for i, entry in ipairs(states.terms) do
		local is_active = entry.buf == states.active_buf
		local tab_hl = make_tab_hl(
			"TabLineFill",
			is_active,
			is_active and { italic = true, bold = true } or {},
			"TerminalTab",
			"TerminalTab"
		)
		local is_agy = entry.kind == "agy"
		local icon_hl = is_agy and make_tab_hl("Special", is_active, {}, "TerminalAgyIcon", "TerminalAgyIcon")
			or get_parent_icon_hl(entry.parent_buf, is_active)
		local icon = is_agy and states.icons.agy or states.icons.term
		local close_hl = make_tab_hl("PreProc", is_active, {}, "TerminalClose", "TerminalClose")
		local raw_label = entry.label
		if entry.parent_buf and api.nvim_buf_is_valid(entry.parent_buf) then
			local path = api.nvim_buf_get_name(entry.parent_buf)
			if path ~= "" then
				raw_label = ui_utils.format_short_name(path, duplicate_names, tabline_states.init_files)
			end
		end
		local label = raw_label:gsub("%%", "%%%%")
		parts[#parts + 1] = string.format(
			"%%%d@v:lua.terminal_click_tab_callback@%%#%s#%s%s%%#%s#%d:%s %%X%%%d@v:lua.terminal_close_tab_callback@%%#%s#%s%%X%%*",
			entry.buf,
			icon_hl,
			states.icons.separator,
			icon,
			tab_hl,
			i,
			label,
			entry.buf,
			close_hl,
			states.icons.close
		)
	end
	vim.wo[states.win].winbar = table.concat(parts) .. "%#TabLineFill#%="
end

M.switch_to = function(term_buf, enter_insert)
	if not (term_buf and api.nvim_buf_is_valid(term_buf)) then
		return
	end
	with_internal_switch(function()
		if not (states.win and api.nvim_win_is_valid(states.win)) then
			open_window_for_mode(states.last_mode or "horizontal", term_buf)
		else
			api.nvim_set_current_win(states.win)
			if api.nvim_win_get_buf(states.win) ~= term_buf then
				vim.wo[states.win].winfixbuf = false
				api.nvim_win_set_buf(states.win, term_buf)
				vim.wo[states.win].winfixbuf = true
			end
		end
	end)
	states.active_buf = term_buf
	M.render_winbar()
	if enter_insert ~= false then
		vim.cmd.startinsert()
	end
end

M.close = function(term_buf)
	prune_terms()
	term_buf = term_buf or states.active_buf
	if not term_buf then
		return
	end

	local idx = find_term_index(term_buf)
	if not idx and not api.nvim_buf_is_valid(term_buf) then
		return
	end
	if idx then
		table.remove(states.terms, idx)
	end

	local replacement = states.terms[idx] or states.terms[idx and (idx - 1) or #states.terms]
	with_internal_switch(function()
		if states.win and api.nvim_win_is_valid(states.win) then
			if replacement then
				if api.nvim_win_get_buf(states.win) == term_buf then
					vim.wo[states.win].winfixbuf = false
					api.nvim_win_set_buf(states.win, replacement.buf)
					vim.wo[states.win].winfixbuf = true
					states.active_buf = replacement.buf
				else
					states.active_buf = api.nvim_win_get_buf(states.win)
				end
			else
				vim.wo[states.win].winfixbuf = false
				if #api.nvim_tabpage_list_wins(0) > 1 then
					pcall(api.nvim_win_close, states.win, true)
				else
					vim.wo[states.win].winbar = ""
				end
				states.win = nil
				states.mode = nil
				states.active_buf = nil
			end
		elseif states.active_buf == term_buf then
			states.active_buf = replacement and replacement.buf or nil
		end

		if api.nvim_buf_is_valid(term_buf) then
			pcall(api.nvim_buf_delete, term_buf, { force = true })
		end
	end)
	M.render_winbar()
end

local function find_by_parent(parent_buf)
	for _, entry in ipairs(states.terms) do
		if entry.parent_buf == parent_buf then
			return entry
		end
	end
	return nil
end

local function find_agy_by_dir(dir)
	for _, entry in ipairs(states.terms) do
		if entry.kind == "agy" and entry.dir == dir then
			return entry
		end
	end
	return nil
end

local function focus_existing(mode, term_buf)
	ensure_window(mode, term_buf)
	states.active_buf = term_buf
	M.render_winbar()
	vim.cmd.startinsert()
end

local function spawn_terminal(mode, cmd, dir, entry_fields)
	local term_buf = api.nvim_create_buf(false, true)
	with_internal_switch(function()
		ensure_window(mode, term_buf)
		isolate_terminal_buffer(term_buf)

		fn.jobstart(cmd, {
			term = true,
			cwd = dir,
			on_exit = function()
				vim.schedule(function()
					M.close(term_buf)
				end)
			end,
		})
		isolate_terminal_buffer(term_buf)

		local entry = vim.tbl_extend("force", { buf = term_buf }, entry_fields)
		states.terms[#states.terms + 1] = entry
		states.active_buf = term_buf
	end)

	M.render_winbar()
	vim.cmd.startinsert()
	return term_buf
end

local function open_for_buffer(mode, parent_buf)
	mode = mode or "horizontal"
	prune_terms()
	local is_regular = vim.bo[parent_buf].buftype == ""

	local existing = is_regular and find_by_parent(parent_buf) or nil
	if not existing and states.win and api.nvim_get_current_win() == states.win and states.mode ~= mode then
		if states.active_buf and api.nvim_buf_is_valid(states.active_buf) then
			existing = { buf = states.active_buf }
		end
	end
	if existing then
		focus_existing(mode, existing.buf)
		return
	end

	local name = is_regular and api.nvim_buf_get_name(parent_buf) or ""
	local dir = name ~= "" and (fn.isdirectory(name) == 1 and name or fn.fnamemodify(name, ":p:h")) or ""
	if dir == "" or fn.isdirectory(dir) == 0 then
		dir = fn.getcwd()
	end

	local label = is_regular
			and (name ~= "" and ui_utils.format_short_name(name, nil, tabline_states.init_files) or ("[No Name #" .. parent_buf .. "]"))
		or "shell"

	local term_buf = spawn_terminal(mode, vim.o.shell, dir, {
		parent_buf = is_regular and parent_buf or nil,
		label = label,
	})

	if is_regular then
		api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
			buffer = parent_buf,
			once = true,
			callback = function()
				vim.schedule(function()
					M.close(term_buf)
				end)
			end,
		})
	end
end

M.open = function(mode)
	open_for_buffer(mode, api.nvim_get_current_buf())
end

M.open_agy = function()
	prune_terms()
	local cur_buf = api.nvim_get_current_buf()
	local cur_idx = find_term_index(cur_buf)
	local cur_entry = cur_idx and states.terms[cur_idx] or nil
	if cur_entry and cur_entry.kind == "agy" then
		focus_existing("vertical", cur_entry.buf)
		return
	end

	local source_buf = (cur_entry and cur_entry.parent_buf and api.nvim_buf_is_valid(cur_entry.parent_buf))
			and cur_entry.parent_buf
		or cur_buf
	local dir = ui_utils.get_git_root(source_buf) or fn.getcwd()
	local existing = find_agy_by_dir(dir)
	if existing then
		focus_existing("vertical", existing.buf)
		return
	end

	local agy_bin = fn.executable("agy") == 1 and "agy" or fn.expand("~/.local/bin/agy")
	if fn.executable(agy_bin) == 0 then
		vim.notify("agy executable not found", vim.log.levels.ERROR)
		return
	end

	local tail = fn.fnamemodify(dir:gsub("/+$", ""), ":t")
	local label = tail ~= "" and tail or dir
	spawn_terminal("vertical", { agy_bin }, dir, {
		kind = "agy",
		dir = dir,
		label = label,
	})
end

local function hide_window()
	if states.win and api.nvim_win_is_valid(states.win) and #api.nvim_tabpage_list_wins(0) > 1 then
		vim.wo[states.win].winfixbuf = false
		pcall(api.nvim_win_close, states.win, true)
		states.win = nil
		states.mode = nil
	end
end

M.hide_float = function()
	if states.mode == "float" then
		hide_window()
	end
end

M.toggle = function()
	prune_terms()
	if states.win and api.nvim_win_is_valid(states.win) then
		hide_window()
		return
	end
	if #states.terms == 0 then
		M.open(states.last_mode or "horizontal")
		return
	end
	local target = (states.active_buf and api.nvim_buf_is_valid(states.active_buf)) and states.active_buf
		or states.terms[#states.terms].buf
	M.switch_to(target)
end

local function step_terminal(delta)
	prune_terms()
	if #states.terms == 0 then
		return
	end
	local idx = find_term_index(states.active_buf) or 1
	local next_idx = ((idx - 1 + delta) % #states.terms) + 1
	M.switch_to(states.terms[next_idx].buf, false)
end

M.next = function()
	step_terminal(1)
end

M.prev = function()
	step_terminal(-1)
end

local function parse_terminal_entry(buf)
	local buf_name = api.nvim_buf_get_name(buf)
	local raw_cwd, cmd = buf_name:match("^term://(.-)//%d+:(.*)$")
	local raw_dir = (raw_cwd and raw_cwd ~= "") and fn.fnamemodify(fn.expand(raw_cwd), ":p") or fn.getcwd()
	local trimmed_dir = raw_dir:gsub("/+$", "")
	local cwd = trimmed_dir ~= "" and trimmed_dir or "/"
	local tail = fn.fnamemodify(cwd, ":t")
	local cmd_bin = cmd and vim.trim(cmd):match("^%S+") or ""
	if cmd_bin ~= "" and fn.fnamemodify(cmd_bin, ":t") == "agy" then
		return {
			buf = buf,
			kind = "agy",
			dir = cwd,
			label = tail ~= "" and tail or cwd,
		}
	end
	return {
		buf = buf,
		label = tail ~= "" and tail or "shell",
	}
end

---Adopts terminal windows and loaded terminal buffers restored by `:restart` / session load.
M.restore_from_session = function()
	if not vim.g.ui_terminal_enabled then
		return
	end
	prune_terms()

	if not (states.win and api.nvim_win_is_valid(states.win)) then
		local candidate_wins = {}
		for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
			candidate_wins[#candidate_wins + 1] = w
		end
		for _, w in ipairs(api.nvim_list_wins()) do
			candidate_wins[#candidate_wins + 1] = w
		end
		for _, w in ipairs(candidate_wins) do
			if api.nvim_win_is_valid(w) and api.nvim_win_get_config(w).relative == "" then
				local b = api.nvim_win_get_buf(w)
				if api.nvim_buf_is_valid(b) and vim.bo[b].buftype == "terminal" then
					states.win = w
					states.active_buf = b
					local is_vertical = api.nvim_win_get_width(w) < vim.o.columns
						and api.nvim_win_get_height(w) >= vim.o.lines - vim.o.cmdheight - 3
					states.mode = is_vertical and "vertical" or "horizontal"
					states.last_mode = states.mode
					set_window_opts(w)
					break
				end
			end
		end
	end

	for _, b in ipairs(api.nvim_list_bufs()) do
		if api.nvim_buf_is_valid(b) and api.nvim_buf_is_loaded(b) and vim.bo[b].buftype == "terminal" then
			if not find_term_index(b) then
				isolate_terminal_buffer(b)
				states.terms[#states.terms + 1] = parse_terminal_entry(b)
			end
		end
	end

	if states.win and api.nvim_win_is_valid(states.win) and not states.active_buf then
		local win_buf = api.nvim_win_get_buf(states.win)
		if find_term_index(win_buf) then
			states.active_buf = win_buf
		end
	end

	M.render_winbar()
end

M.on_term_close = function(bufnr)
	if find_term_index(bufnr) then
		M.close(bufnr)
	end
end

M.on_win_closed = function(closed_win)
	if states.win and closed_win == states.win then
		states.win = nil
		states.mode = nil
	end
end

M.on_buf_wipeout = function(bufnr)
	local idx = find_term_index(bufnr)
	if not idx then
		return
	end
	table.remove(states.terms, idx)
	if states.active_buf == bufnr then
		local replacement = states.terms[idx] or states.terms[idx - 1]
		states.active_buf = replacement and replacement.buf or nil
	end
	M.render_winbar()
end

M.on_buf_win_enter = function(buf)
	if states.internal_switch then
		return
	end
	if not (states.win and api.nvim_win_is_valid(states.win)) then
		return
	end
	if api.nvim_get_current_win() ~= states.win then
		return
	end
	if not api.nvim_buf_is_valid(buf) or find_term_index(buf) or vim.bo[buf].buftype == "terminal" then
		return
	end

	with_internal_switch(function()
		local restore_buf = (states.active_buf and api.nvim_buf_is_valid(states.active_buf)) and states.active_buf
			or nil
		if restore_buf then
			vim.wo[states.win].winfixbuf = false
			api.nvim_win_set_buf(states.win, restore_buf)
			vim.wo[states.win].winfixbuf = true
			M.render_winbar()
		end

		local target_win = ui_utils.find_normal_window(true)
		if target_win and api.nvim_win_is_valid(target_win) then
			M.hide_float()
			api.nvim_set_current_win(target_win)
			api.nvim_win_set_buf(target_win, buf)
			vim.schedule(function()
				if api.nvim_win_is_valid(target_win) then
					api.nvim_set_current_win(target_win)
					vim.cmd.stopinsert()
				end
			end)
		end
	end)
end

M.on_win_enter = function()
	if states.internal_switch then
		return
	end
	if not (states.win and api.nvim_win_is_valid(states.win)) then
		return
	end
	local cur_win = api.nvim_get_current_win()
	if cur_win ~= states.win then
		if states.mode == "float" and api.nvim_win_get_config(cur_win).relative == "" then
			M.hide_float()
			vim.cmd.stopinsert()
		end
		return
	end

	local cfg = states.active_config or states.default_config
	if not cfg.open_for_buffer then
		return
	end

	local prev_win = fn.win_getid(fn.winnr("#"))
	if not (prev_win and prev_win ~= 0 and prev_win ~= states.win and api.nvim_win_is_valid(prev_win)) then
		return
	end
	if api.nvim_win_get_config(prev_win).relative ~= "" or vim.wo[prev_win].winfixbuf then
		return
	end

	local prev_buf = api.nvim_win_get_buf(prev_win)
	if not api.nvim_buf_is_valid(prev_buf) or vim.bo[prev_buf].buftype ~= "" or not vim.bo[prev_buf].buflisted then
		return
	end
	local name = api.nvim_buf_get_name(prev_buf)
	if name ~= "" and fn.isdirectory(name) == 1 then
		return
	end

	vim.schedule(function()
		if states.winbar_clicked then
			states.winbar_clicked = false
			return
		end
		if not (states.win and api.nvim_win_is_valid(states.win)) or api.nvim_get_current_win() ~= states.win then
			return
		end
		if not api.nvim_buf_is_valid(prev_buf) then
			return
		end
		prune_terms()
		if not find_by_parent(prev_buf) then
			open_for_buffer(states.mode or "horizontal", prev_buf)
		end
	end)
end

_G.terminal_click_tab_callback = function(bufnr)
	states.winbar_clicked = true
	M.switch_to(bufnr)
	vim.schedule(function()
		states.winbar_clicked = false
	end)
end

_G.terminal_close_tab_callback = function(bufnr)
	states.winbar_clicked = true
	M.close(bufnr)
	vim.schedule(function()
		states.winbar_clicked = false
	end)
end

return M
