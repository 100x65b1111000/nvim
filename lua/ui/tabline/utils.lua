local states = require("ui.states").tabline_states
local utils = require("ui.utils")

local api = vim.api
local fn = vim.fn
local nvim_buf_get_name = api.nvim_buf_get_name
local nvim_get_option_value = api.nvim_get_option_value
local nvim_list_bufs = api.nvim_list_bufs
local nvim_strwidth = api.nvim_strwidth
local nvim_eval_statusline = api.nvim_eval_statusline
local nvim_get_current_buf = api.nvim_get_current_buf
local nvim_buf_delete = api.nvim_buf_delete
local nvim_get_mode = api.nvim_get_mode
local timer_fn = utils.timer_fn
local generate_highlight = utils.generate_highlight
local find_index = utils.find_index
local fnamemodify = fn.fnamemodify
local schedule = vim.schedule
local nvim_get_current_tabpage = api.nvim_get_current_tabpage
local nvim_list_tabpages = api.nvim_list_tabpages
local isdirectory = fn.isdirectory

local M = {}

---Checks if a buffer is valid for display in the tabline.
---@param bufnr integer The buffer number to check.
---@return boolean True if the buffer is valid, false otherwise.
local function buf_is_valid(bufnr)
	if nvim_get_option_value("buftype", { buf = bufnr }) == "terminal" then
		return false
	end
	local hide_misc = states.active_config.hide_misc_buffers
	local listed = nvim_get_option_value("buflisted", { buf = bufnr })
	if hide_misc then
		return listed and isdirectory(nvim_buf_get_name(bufnr)) == 0 and nvim_buf_get_name(bufnr) ~= ""
	end
	return listed
end

---Filters a list of buffer numbers, returning only the valid ones.
---@param buffers integer[] A table of buffer numbers.
---@return integer[] A table of valid buffer numbers.
local function get_tabline_buffers_list(buffers)
	states.buffer_map = {}
	local buf_list = {}
	for _, i in ipairs(buffers) do
		if buf_is_valid(i) then
			table.insert(buf_list, i)
			states.buffer_map[i] = i
		end
	end
	return buf_list
end

--@param state integer
local function generate_tabline_highlight(source, state, opts, new_name, extra_opts)
	if new_name and states.cache.highlights[new_name] then
		return new_name
	end
	local suffix, prefix, brightness_bg, brightness_fg = nil, nil, 0, 0
	if state == states.BufferStates.ACTIVE then
		suffix, prefix, brightness_bg, brightness_fg = "Active", "TabLine", 10, 0
	elseif state == states.BufferStates.INACTIVE then
		suffix, prefix, brightness_bg, brightness_fg = "Inactive", "TabLine", 5, -25
		extra_opts = vim.tbl_extend("force", extra_opts or {}, { saturation_bg = -10, saturation_fg = -10 })
	elseif state == states.BufferStates.NONE then
		suffix, prefix, brightness_bg, brightness_fg = "None", "TabLine", 0, -25
	elseif state == states.BufferStates.MISC then
		suffix, prefix, brightness_bg, brightness_fg = "None", "TabLine", 6, 0
		extra_opts = vim.tbl_extend("force", extra_opts or {}, { saturation_bg = -10, saturation_fg = -10 })
	elseif state == states.BufferStates.HOVER then
		suffix, prefix, brightness_bg, brightness_fg = "Hover", "TabLine", 12, 0
	end
	return generate_highlight(
		source,
		"TabLineFill",
		opts,
		brightness_bg,
		brightness_fg,
		prefix,
		suffix,
		new_name,
		extra_opts
	)
end

---Gets the buffer state.
---@param bufnr integer The buffer number.
---@return integer
local function get_buffer_state(bufnr)
	if bufnr == nvim_get_current_buf() then
		return states.BufferStates.ACTIVE
	elseif states.buffer_map[bufnr] then
		return states.BufferStates.INACTIVE
	end
	return states.BufferStates.NONE
end

---Processes the buffer name for display.
---@param bufnr integer The buffer number.
---@return string The processed buffer name.
local function process_buffer_name(bufnr)
	return utils.format_short_name(nvim_buf_get_name(bufnr), states.duplicate_buf_names, states.init_files)
end

---Gets left and right padding.
---@param buf_string string The buffer string.
---@return string, string The left and right padding strings.
local function get_lr_padding(buf_string)
	local width = states.tabline_buf_str_max_width
	local padding = width - #buf_string
	local left_padding, right_padding = 2, 2

	if padding <= 3 then
		right_padding = math.floor(padding / 2)
		left_padding = padding - right_padding
	end

	return string.rep(" ", left_padding), string.rep(" ", right_padding)
end

local get_file_icon = function(bufnr)
	return utils.get_buf_icon(bufnr, "", "TabLineFill")
end

---Gets the close button string and display width.
---@param bufnr integer The buffer number.
---@param is_hovered? boolean Whether the buffer is hovered.
---@param is_close_hovered? boolean Whether the close icon is hovered.
---@return string, integer
local function get_close_button(bufnr, is_hovered, is_close_hovered)
	if states.buffers_spec[bufnr] and states.jump_mode_enabled then
		if states.buffers_spec[bufnr].close_btn then
			return states.buffers_spec[bufnr].close_btn, nvim_strwidth(states.icons.close)
		end
	end
	local close_button_str = "%%%d@v:lua.tabline_close_button_callback@%%#%s#%s%%X"
	local is_active = bufnr == nvim_get_current_buf()
	local is_insert = nvim_get_mode().mode == "i" and is_active
	local is_modified = nvim_get_option_value("modified", { buf = bufnr })
	local icon = (is_insert or is_modified) and states.icons.active_dot or states.icons.close

	local hl
	if is_close_hovered then
		hl = "TabLineCloseButtonHover"
	elseif is_insert then
		hl = generate_tabline_highlight("String", states.BufferStates.ACTIVE, {}, "TabLineDotActive")
	elseif is_modified and is_active then
		hl = generate_tabline_highlight("Constant", states.BufferStates.ACTIVE, {}, "TabLineModifiedActive")
	elseif is_modified then
		if is_hovered then
			hl = generate_tabline_highlight("Constant", states.BufferStates.HOVER, {}, "TabLineModifiedHover")
		else
			hl = generate_tabline_highlight("Constant", states.BufferStates.MISC, {}, "TabLineModifiedInactive")
		end
	elseif is_active then
		hl = generate_tabline_highlight("PreProc", states.BufferStates.ACTIVE, {}, "TabLineCloseButtonActive")
	elseif is_hovered then
		hl = generate_tabline_highlight("PreProc", states.BufferStates.HOVER, {}, "TabLineCloseButtonBufHover")
	else
		hl = generate_tabline_highlight("PreProc", states.BufferStates.INACTIVE, {}, "TabLineCloseButtonInactive")
	end

	return string.format(close_button_str, bufnr, hl, icon), nvim_strwidth(icon)
end

_G.tabline_click_buffer_callback = function(bufnr)
	if not buf_is_valid(bufnr) and nvim_get_option_value("buflisted", { buf = bufnr }) then
		return
	end

	if vim.wo.winfixbuf then
		if vim.g.ui_terminal_enabled then
			require("ui.terminal.utils").hide_float()
		end
		local target_win
		for _, w in ipairs(fn.win_findbuf(bufnr)) do
			if api.nvim_win_get_config(w).relative == "" and not vim.wo[w].winfixbuf then
				target_win = w
				break
			end
		end
		target_win = target_win or utils.find_normal_window(true)
		if target_win then
			api.nvim_set_current_win(target_win)
			vim.cmd.stopinsert()
		end
	end

	vim.cmd(string.format("buffer %s", bufnr))
end

---Gets buffer information.
---@param bufnr integer The buffer number.
---@return { buf_name: string, buf_name_length: integer, icon_hl: string,icon:  string,length: integer,state: integer, left_padding: string, right_padding: string, close_btn: string}|nil
local function get_buffer_info(bufnr)
	local buf_name = process_buffer_name(bufnr)
	local state = get_buffer_state(bufnr)
	local icon, raw_icon_hl = get_file_icon(bufnr)
	icon = icon .. " "
	local icon_hl = generate_tabline_highlight(raw_icon_hl, state, {}, nil)
	local left_padding, right_padding = get_lr_padding(buf_name)
	local body_width = nvim_strwidth(states.icons.separator)
		+ nvim_strwidth(left_padding)
		+ nvim_strwidth(icon)
		+ nvim_strwidth(buf_name)
		+ nvim_strwidth(right_padding)
	local close_btn, close_width = get_close_button(bufnr)
	local length = body_width + close_width
	return {
		buf_name = buf_name,
		padding_length = #left_padding + #right_padding,
		raw_icon_hl = raw_icon_hl,
		icon_hl = icon_hl,
		icon = icon,
		length = length,
		body_width = body_width,
		state = state,
		left_padding = left_padding,
		right_padding = right_padding,
		close_btn = close_btn,
	}
end

M.buf_is_valid = buf_is_valid
M.get_buffer_info = get_buffer_info

---Gets valid buffers.
---@return {buf_name: string, icon: string, icon_hl: string, length: integer, state: integer, left_padding: string, right_padding: string}[]
local function get_buffers_with_specs(bufs)
	local bufs_spec = {}
	for _, i in ipairs(bufs) do
		local info = get_buffer_info(i) or {}
		bufs_spec[i] = info
	end
	return bufs_spec
end

local calculate_buf_space = function(bufs) -- bufs is a list of bufnrs
	local length = 0
	for _, bufnr in ipairs(bufs) do
		if states.buffers_spec[bufnr] and states.buffers_spec[bufnr].length then
			length = length + states.buffers_spec[bufnr].length
		else
			-- Fallback: This case should ideally not be hit if buffers_spec is always populated first.
			-- Warning: Calling get_buffer_info here can be expensive and might lead to recursion if not handled carefully.
			-- For safety, let's log if this happens, or consider a default length.
			-- vim.notify("Warning: Buffer spec not found for " .. bufnr .. " in calculate_buf_space", vim.log.levels.WARN)
			local buf_info = get_buffer_info(bufnr) -- Ensure this doesn't cause issues if called mid-update
			if buf_info then
				length = length + buf_info.length
			end
		end
	end
	return length
end

M.update_overflow_info = function()
	local bufs = states.buffers_list
	local left_dist = states.start_idx - 1
	local right_dist = #bufs - states.end_idx
	states.left_overflow_str = ""
	states.right_overflow_str = ""
	states.left_overflow_idicator_length = 0
	states.right_overflow_idicator_length = 0
	if left_dist > 0 then
		states.left_overflow_str = string.format(
			"%s%s%s %d %%* ",
			"%#TabLineOverflowIndicator#",
			states.icons.left_overflow_indicator,
			"%#TabLineOverflowCount#",
			left_dist
		)
		states.left_overflow_idicator_length =
			nvim_eval_statusline(states.left_overflow_str, { use_tabline = true }).width
	end
	if right_dist > 0 then
		states.right_overflow_str = string.format(
			" %s %d %s%s%%*",
			"%#TabLineOverflowCount#",
			right_dist,
			"%#TabLineOverflowIndicator#",
			states.icons.right_overflow_indicator
		)
		states.right_overflow_idicator_length =
			nvim_eval_statusline(states.right_overflow_str, { use_tabline = true }).width
	end
end

M.calculate_buf_space = calculate_buf_space

local fetch_visible_buffers = function(bufnr, bufs, buf_specs)
	local columns = nvim_get_option_value("columns", {})
	local available_space = columns
		- (states.left_overflow_idicator_length + states.right_overflow_idicator_length + states.tabpages_str_length)
	local buf_space = calculate_buf_space(bufs)
	states.visible_buffers = bufs
	states.start_idx = 1
	states.end_idx = #states.visible_buffers
	states.available_space = available_space

	if buf_space <= available_space then
		return
	end

	local visible_buf_space = calculate_buf_space(states.visible_buffers)
	if visible_buf_space <= available_space then
		return
	end
	local current_buf_index = find_index(bufs, bufnr)
	local visible_buffers = { bufnr }
	local occupied_space = buf_specs[bufnr].length
	local left_idx = current_buf_index - 1
	local right_idx = current_buf_index + 1
	local left_space = 0
	local right_space = 0

	while occupied_space <= available_space do
		local left_buf = bufs[left_idx]
		local right_buf = bufs[right_idx]
		local left_len = left_buf and buf_specs[left_buf].length or 0
		local right_len = right_buf and buf_specs[right_buf].length or 0

		local can_add_left = left_len > 1 and (occupied_space + left_len <= available_space)
		local can_add_right = right_len > 1 and (occupied_space + right_len <= available_space)
		if can_add_left and (not can_add_right or left_space <= right_space) then
			table.insert(visible_buffers, 1, left_buf)
			left_space = left_space + left_len
			occupied_space = occupied_space + left_len
			left_idx = left_idx - 1
		elseif can_add_right then
			table.insert(visible_buffers, right_buf)
			right_space = right_space + right_len
			occupied_space = occupied_space + right_len
			right_idx = right_idx + 1
		else
			break
		end
	end

	states.occupied_space = occupied_space
	states.start_idx = find_index(bufs, visible_buffers[1])
	states.end_idx = find_index(bufs, visible_buffers[#visible_buffers])
	states.visible_buffers = visible_buffers
end

M.fetch_visible_buffers = fetch_visible_buffers

---Gets buffer highlight.
---@param bufnr integer The buffer number.
---@param is_hovered? boolean Whether the unfocused buffer is hovered.
---@return string The highlight group name.
local function get_buffer_highlight(bufnr, is_hovered) -- changed from get_buf_hl
	if nvim_get_current_buf() == bufnr then
		return generate_tabline_highlight(
			"TabLineFill",
			states.BufferStates.ACTIVE,
			{ italic = true, bold = true },
			"TabLineActive"
		)
	end
	if is_hovered then
		return generate_tabline_highlight("TabLineFill", states.BufferStates.HOVER, {}, "TabLineHover")
	end
	return generate_tabline_highlight("TabLineFill", states.BufferStates.INACTIVE, {}, "TabLineInactive")
end

_G.tabline_close_button_callback = function(bufnr)
	if not buf_is_valid(bufnr) and nvim_get_option_value("buflisted", { buf = bufnr }) then
		return
	end
	local force = true
	if nvim_get_option_value("modified", { buf = bufnr }) then
		local choice = vim.fn.confirm("This buffer's been modified!! Wanna save first before closing?", "&Yes\n&No", 2)
		if choice == 1 then
			local ok, err = pcall(api.nvim_buf_call, bufnr, function()
				vim.cmd("w")
			end)
			if not ok then
				vim.notify("Save failed: " .. tostring(err), vim.log.levels.ERROR)
				return
			end
			force = false
		end
	end
	schedule(function()
		if api.nvim_buf_is_valid(bufnr) then
			utils.replace_win_buf(bufnr)
			if package.loaded["vim.lsp"] then
				vim.lsp.inlay_hint.enable(false, { bufnr = bufnr }) -- disable inlay hints prior deleting the buffer
			end
			nvim_buf_delete(bufnr, { force = force })
		end
		M.refresh_tabline({ immediate = true })
	end)
end

---Generates the buffer string for the tabline.
---@param bufnr integer The buffer number.
---@return string The formatted buffer string.
---@return integer? body_width
---@return integer? total_width
local function generate_buffer_string(bufnr)
	local buf_spec = states.buffers_spec[bufnr] or get_buffer_info(bufnr)
	if not buf_spec then
		return ""
	end
	local is_active = nvim_get_current_buf() == bufnr
	local is_hovered = not is_active and states.hovered_buf == bufnr
	local is_close_hovered = states.hovered_close_buf == bufnr
	local state = is_active and states.BufferStates.ACTIVE
		or (is_hovered and states.BufferStates.HOVER or states.BufferStates.INACTIVE)
	local icon_hl = buf_spec.raw_icon_hl and generate_tabline_highlight(buf_spec.raw_icon_hl, state, {}, nil)
		or buf_spec.icon_hl
	local buf_hl = get_buffer_highlight(bufnr, is_hovered)
	local close_btn, close_width = get_close_button(bufnr, is_hovered, is_close_hovered)
	local left_padding, right_padding = buf_spec.left_padding, buf_spec.right_padding
	local buf_string = string.format(
		"%%%d@v:lua.tabline_click_buffer_callback@%%#%s#%s%s%s%%#%s#%s%s%%X%s%%*",
		bufnr,
		icon_hl,
		states.icons.separator,
		left_padding,
		buf_spec.icon,
		buf_hl,
		buf_spec.buf_name,
		right_padding,
		close_btn
	)
	local body_width = buf_spec.body_width or (buf_spec.length - close_width)
	return buf_string, body_width, body_width + close_width
end

local function render_tabline_string()
	local parts = {}
	local regions = {}
	local col = states.left_overflow_idicator_length + 1
	for _, bufnr in ipairs(states.visible_buffers) do
		local buf_str, body_width, total_width = generate_buffer_string(bufnr)
		parts[#parts + 1] = buf_str
		if total_width and total_width > 0 then
			regions[#regions + 1] = {
				bufnr = bufnr,
				start_col = col,
				close_start_col = col + body_width,
				end_col = col + total_width - 1,
			}
			col = col + total_width
		end
	end
	states.hover_regions = regions

	states.cache.tabline_string = string.format(
		"%s%s%s%s%s",
		states.left_overflow_str,
		table.concat(parts),
		states.right_overflow_str,
		"%#TabLineFill#%=",
		states.tabpages_str
	)
	vim.cmd.redrawtabline()
end

local function update_hover_state()
	local showtabline = vim.o.showtabline
	local tabline_visible = vim.g.ui_tabline_enabled
		and (showtabline == 2 or (showtabline == 1 and #nvim_list_tabpages() > 1))
	local hovered_buf, hovered_close_buf
	if tabline_visible then
		local pos = fn.getmousepos()
		if pos.screenrow == 1 then
			local col = pos.screencol
			for _, region in ipairs(states.hover_regions) do
				if col >= region.start_col and col <= region.end_col then
					hovered_buf = region.bufnr
					if col >= region.close_start_col then
						hovered_close_buf = region.bufnr
					end
					break
				end
			end
		end
	end
	if hovered_buf ~= states.hovered_buf or hovered_close_buf ~= states.hovered_close_buf then
		states.hovered_buf = hovered_buf
		states.hovered_close_buf = hovered_close_buf
		return true
	end
	return false
end

M.setup_hover = function()
	if states.hover_ns then
		return
	end
	local mousemove = vim.keycode("<MouseMove>")
	states.hover_ns = api.nvim_create_namespace("TabLineHover")
	vim.on_key(function(key, typed)
		if key ~= mousemove and typed ~= mousemove then
			return
		end
		states.has_mouse_moved = true
		if update_hover_state() then
			schedule(function()
				if vim.g.ui_tabline_enabled then
					render_tabline_string()
				end
			end)
		end
		return ""
	end, states.hover_ns)
end

M.teardown_hover = function()
	if states.hover_ns then
		vim.on_key(nil, states.hover_ns)
		states.hover_ns = nil
	end
	states.hovered_buf = nil
	states.hovered_close_buf = nil
	states.hover_regions = {}
	states.has_mouse_moved = false
end

---Updates the global tabline buffer string.
local function update_tabline_buffer_string()
	states.tabline_update_buffer_string_timer = timer_fn(states.tabline_update_buffer_string_timer, 50, function()
		states.timer_count = states.timer_count + 1
		render_tabline_string()
	end)
end

M.previous_buffer = function()
	if not vim.g.ui_tabline_enabled then
		return vim.cmd("bprev")
	end
	local bufs = states.buffers_list
	local buf = vim.api.nvim_get_current_buf()
	local pos = utils.find_index(bufs, buf)
	if pos - 1 >= 1 then
		pos = pos - 1
	else
		pos = #bufs
	end
	if bufs[pos] then
		vim.cmd(string.format("buffer %d", bufs[pos]))
	end
end

M.next_buffer = function()
	if not vim.g.ui_tabline_enabled then
		return vim.cmd("bnext")
	end
	local bufs = states.buffers_list
	local buf = vim.api.nvim_get_current_buf()
	local pos = utils.find_index(bufs, buf)
	if pos + 1 <= #bufs then
		pos = pos + 1
	else
		pos = 1
	end
	if bufs[pos] then
		vim.cmd(string.format("buffer %d", bufs[pos]))
	end
end

M.set_keymaps = function()
	-- bufffer mappings
	vim.keymap.set("n", "<leader>bh", M.previous_buffer, { desc = "Previous buffer" })
	vim.keymap.set("n", "<leader>bl", M.next_buffer, { desc = "Next buffer" })
	vim.keymap.set("n", "<leader>bj", M.jump_mode, { desc = "Toggle Jump Mode" })
end

M.initialize_tabline = function(opts)
	states.active_config = states.active_config or vim.tbl_deep_extend("force", states.default_config, opts or {})
	M.set_keymaps()
	M.setup_hover()
	M.refresh_tabline({ immediate = true })
end

M.get_tabline = function()
	return states.cache.tabline_string
end

local get_tabpage_hl = function(tab)
	local status_icon_active_hl = generate_tabline_highlight(
		"TabLineTabPageActive",
		states.BufferStates.ACTIVE,
		{ reverse = false },
		"TablineTabPageStatusIcon",
		{ use_bg_for_fg = true }
	)
	local status_icon_inactive_hl = generate_tabline_highlight(
		"TabLineTabPageActive",
		states.BufferStates.INACTIVE,
		{ reverse = false },
		"TablineTabPageStatusIconInactive",
		{ use_bg_for_fg = true }
	)
	local tabnr_inactive_hl = generate_tabline_highlight(
		"TabLineTabPageActive",
		states.BufferStates.INACTIVE,
		{ reverse = true },
		"TabLineTabPageInactive",
		{ use_bg_for_fg = true }
	)
	if nvim_get_current_tabpage() == tab then
		return "%#TabLineTabPageActive#",
			string.format("%%#%s#", status_icon_active_hl),
			states.icons.tabpage_status_icon_active
	end
	return string.format("%%#%s#", tabnr_inactive_hl),
		string.format("%%#%s#", status_icon_inactive_hl),
		states.icons.tabpage_status_icon_inactive
end

M.update_tabline_string = function(tabs)
	local str = ""
	for idx, tab in ipairs(tabs) do
		local hl, close_hl, close_icon = get_tabpage_hl(tab)
		str = string.format(
			"%s%s%s %s %d ",
			str,
			close_hl,
			utils.wrap_click(close_icon, "tabline_click_tabpage_callback", idx),
			hl,
			idx
		)
	end
	states.tabpages_str = string.format(
		" %s%s%%* %s",
		"%#TabLineTabPageIcon#",
		utils.wrap_click(string.format(" %s ", states.icons.tabpage_icon), "tabline_click_tabpage_icon_callback"),
		str
	)
end

_G.tabline_click_tabpage_callback = function(tabnr, n_clicks, type)
	if type == "r" then
		if #(vim.api.nvim_list_tabpages()) <= 1 then
			vim.notify("Cannot close the last tabpage !!", vim.log.levels.ERROR, { title = "Invalid Tabpage Action" })
			return
		end
		vim.cmd(string.format("tabclose %d", tabnr))
	elseif type == "l" and n_clicks == 2 then
		vim.cmd("tabnew")
	elseif type == "l" and n_clicks == 1 then
		vim.cmd(string.format("tabnext %s", tabnr))
	end
end

_G.tabline_click_tabpage_icon_callback = function()
	vim.cmd([[tabnew]])
end

local function refresh_tabpages_sync()
	local tabs = nvim_list_tabpages() or {}
	M.update_tabline_string(tabs)
	states.tabpages_str_length = nvim_eval_statusline(states.tabpages_str, { use_tabline = true }).width
end

local function refresh_buffers_sync()
	states.timer_count = states.timer_count + 1
	states.buffers_list = get_tabline_buffers_list(nvim_list_bufs())

	local current_bufnr = nvim_get_current_buf()
	if not buf_is_valid(current_bufnr) then
		current_bufnr = states.buffers_list[1]
		if not current_bufnr then
			states.buffers_spec = {}
			states.visible_buffers = {}
			states.left_overflow_str = ""
			states.right_overflow_str = ""
			states.left_overflow_idicator_length = 0
			states.right_overflow_idicator_length = 0
			return
		end
	end

	-- Cache duplicate buffer names once per refresh
	local buf_paths = {}
	for _, bufnr_iter in ipairs(states.buffers_list) do
		buf_paths[#buf_paths + 1] = nvim_buf_get_name(bufnr_iter)
	end
	states.duplicate_buf_names = utils.find_duplicate_names(buf_paths)

	states.buffers_spec = get_buffers_with_specs(states.buffers_list)

	states.left_overflow_str = ""
	states.right_overflow_str = ""
	states.left_overflow_idicator_length = 0
	states.right_overflow_idicator_length = 0

	fetch_visible_buffers(current_bufnr, states.buffers_list, states.buffers_spec)
	M.update_overflow_info()

	if states.left_overflow_idicator_length > 0 or states.right_overflow_idicator_length > 0 then
		fetch_visible_buffers(current_bufnr, states.buffers_list, states.buffers_spec)
		M.update_overflow_info()
	end
end

local function close_timer(key)
	states[key] = utils.stop_timer(states[key])
end

---Refreshes tabpages, buffers, highlights, and renders tabline in order without timer races.
---@param opts? { immediate?: boolean }
M.refresh_tabline = function(opts)
	local function run()
		refresh_tabpages_sync()
		refresh_buffers_sync()
		render_tabline_string()
		if states.has_mouse_moved and update_hover_state() then
			render_tabline_string()
		end
	end

	if opts and opts.immediate then
		close_timer("tabline_tabpage_timer")
		close_timer("tabline_update_buffer_info_timer")
		close_timer("tabline_update_buffer_string_timer")
		run()
		return
	end

	states.tabline_update_buffer_info_timer = timer_fn(states.tabline_update_buffer_info_timer, 50, run)
end

M.tabline_update_tabpages_info = function()
	M.refresh_tabline()
end

M.update_tabline_buffer_info = function()
	M.refresh_tabline()
end

M.get_tabline_buffers_list = get_tabline_buffers_list
M.update_tabline_buffer_string = update_tabline_buffer_string
M.get_buffers_with_specs = get_buffers_with_specs
M.generate_buffer_string = generate_buffer_string

M.reset_jump_chars = function()
	states.jump_mode_enabled = false
	for bufnr, spec in pairs(states.buffers_spec) do
		spec.close_btn = get_close_button(bufnr)
	end
	render_tabline_string()
end

M.toggle_jump_chars = function()
	states.jump_char_map = {}
	states.jump_mode_enabled = true
	local current_buf = nvim_get_current_buf()
	for i, buf in ipairs(states.visible_buffers) do
		if buf ~= current_buf then
			local jump_char = string.sub(states.active_config.jump_chars, i, i)
			if jump_char == "" then
				break
			end
			states.jump_char_map[jump_char] = buf
			if states.buffers_spec[buf] then
				states.buffers_spec[buf].close_btn = string.format("%%#TabLineJumpChar#%s%s%s", " ", jump_char, " %*")
			end
		end
	end

	render_tabline_string()
end

M.jump_mode = function()
	if #states.visible_buffers <= 1 then
		return
	end

	M.toggle_jump_chars()

	local char = vim.fn.getcharstr()
	local bufnr = states.jump_char_map[char]
	if bufnr then
		vim.cmd(string.format("buffer %d", bufnr))
	end
	M.reset_jump_chars()
end

return M
