local states = require("ui.states").statusline_states
local utils = require("ui.utils")
local generate_highlight = utils.generate_highlight
local timer_fn = utils.timer_fn
local api = vim.api
local nvim_get_option_value = api.nvim_get_option_value
local nvim_get_mode = api.nvim_get_mode
local nvim_get_current_buf = api.nvim_get_current_buf
local nvim_buf_set_var = api.nvim_buf_set_var
local fn = vim.fn
local expand = fn.expand
local fnamemodify = fn.fnamemodify
local find = vim.fs.find
local cmd = vim.cmd
local schedule = vim.schedule
local M = {}

--- Display readonly and modified status of the current file
---@return StatusLineModuleFnTable
function M.buf_status()
	-- if not M.buf_is_file() then
	-- 	return { hl_group = "", string = "" }
	-- end
	local hl = generate_highlight("Constant", "StatusLine", {}, 25, 0, "", "", "StatusLineBufStatus")
	local mo_string = nvim_get_option_value("modified", { buf = 0 }) and " %m " or ""
	local ro_string = nvim_get_option_value("readonly", { buf = 0 }) and " %r " or ""
	local sephl = generate_highlight(
		hl,
		"StatusLine",
		{},
		15,
		0,
		"",
		"",
		"StatusLineBufStatusSep",
		{ use_bg_for_fg = true }
	)
	return { hl_group = hl, string = ro_string .. mo_string, right_sep_hl = sephl, show_right_sep = true, trim_priority = 2 }
end

--- Display the current mode
---@return StatusLineModuleFnTable
function M.statusline_mode()
	local mode = states.Modes[nvim_get_mode().mode] or states.Modes["n"]
	local mode_string = mode.name or ""
	local mode_name = mode.mode_name or ""
	local hl_string = "StatusLine" .. mode_name
	local sephl = generate_highlight(
		hl_string,
		"StatusLine",
		{},
		25,
		0,
		"",
		"",
		"StatusLineModeSep" .. mode_name,
		{ use_bg_for_fg = true }
	)
	return {
		hl_group = hl_string,
		string = mode_string,
		right_sep_hl = sephl,
		show_right_sep = true,
		trim_priority = 0,
	}
end

--- To check whether the opened buffer is a file
--- @return boolean
local function buf_is_file()
	return expand("%:p") ~= "" and nvim_get_option_value("buftype", { buf = 0 }) == ""
end

M.buf_is_file = buf_is_file

--- Display the filename
---@return StatusLineModuleFnTable
function M.statusline_bufinfo()
	local buf_hl = generate_highlight("StatusLine", "StatusLine", { italic = true }, 15, 0, "", "", "StatusLineBufname")
	local sephl = generate_highlight(
		buf_hl,
		"StatusLine",
		{},
		10,
		0,
		"",
		"",
		"StatusLineBufNameSep",
		{ use_bg_for_fg = true }
	)
	return { string = " %t ", hl_group = buf_hl, right_sep_hl = sephl, show_right_sep = true, trim_priority = 1 }
end

--- Display the filetype information about the buffers
---@return StatusLineModuleFnTable
M.statusline_filetype_info = function()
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
	if not states.cache.filetype_icons[filetype_] then
		local icon, mini_hl = MiniIcons.get("filetype", filetype_)
		states.cache.filetype_icons[filetype_] = { icon = string.format(" %s ", icon), source_hl = mini_hl }
	end
	local cached = states.cache.filetype_icons[filetype_]
	local icon_hl = cached.source_hl
		and generate_highlight(cached.source_hl, "StatusLine", {}, 10, 0, "StatusLine", "", nil)
		or generate_highlight("StatusLine", "StatusLine", {}, 10, 0, "", "", "StatusLineFiletypeIcon")
	return {
		string = filetype,
		hl_group = ft_hl,
		icon = cached.icon,
		icon_hl = icon_hl,
		right_sep_hl = sephl,
		show_right_sep = true,
		trim_priority = 5,
	}
end

--- Returns the root dir if the current file is in a git repo
---@param path string
---@return string?
local find_parent = function(path)
	local git_parent = find({ ".git" }, { path = path, upward = true, stop = vim.env.HOME })[1]
	if git_parent then
		return fnamemodify(git_parent, ":h")
	end
	return nil
end

---@param ins any
---@return string
local insertions = function(ins)
	if ins and ins ~= "0" and ins ~= "" then
		return string.format("%s%s%s", "%#StatusLineGitInsertions# %#StatusLineHl#", ins, " ")
	end
	return ""
end

---@param del any
---@return string
local deletions = function(del)
	if del and del ~= "0" and del ~= "" then
		return string.format("%s%s%s", "%#StatusLineGitDeletions# %#StatusLineHl#", del, " ")
	end
	return ""
end

--- Builds a git argv table (no shell, so filenames with metacharacters are safe)
---@param parent string repo directory
---@param args string[] git subcommand and flags
local function git_argv(parent, args)
	local argv = { "git", "--no-pager", "--no-optional-locks", "--literal-pathspecs", "-c", "gc.auto=", "-C", parent }
	for _, a in ipairs(args) do
		argv[#argv + 1] = a
	end
	return argv
end

--- Stores git output on the buffer that requested it, then redraws
local function set_buf_obj(bufnr, name, out)
	schedule(function()
		if api.nvim_buf_is_valid(bufnr) then
			nvim_buf_set_var(bufnr, name, { code = out.code, stdout = out.stdout, stderr = out.stderr })
		end
		cmd([[redrawstatus]])
	end)
end

--- Fetch the git file status info about the current file
M.fetch_git_file_stat = function()
	states.git_stat_debounce_timer = timer_fn(states.git_stat_debounce_timer, 50, function()
		local bufnr = nvim_get_current_buf()
		local file_path = expand("%:p")
		local parent = find_parent(file_path)
		if not parent then
			return
		end
		vim.system(
			git_argv(parent, { "status", "--short", "--porcelain", "--", file_path }),
			{ text = true },
			function(out)
				set_buf_obj(bufnr, "statusline_git_stat_obj", out)
			end
		)
	end)
end

--- Fetch the git diff status info about the current file
M.fetch_git_file_diff = function()
	states.git_diff_debounce_timer = timer_fn(states.git_diff_debounce_timer, 50, function()
		local bufnr = nvim_get_current_buf()
		local file_path = expand("%:p")
		local parent = find_parent(file_path)
		if not parent then
			return
		end
		vim.system(git_argv(parent, { "diff", "--numstat", "--", file_path }), { text = true }, function(out)
			set_buf_obj(bufnr, "statusline_git_diff_obj", out)
		end)
	end)
end

--- Display the git file status
---@return StatusLineModuleFnTable
M.statusline_git_file_status = function()
	if not buf_is_file() then
		return { hl_group = "", string = "" }
	end
	local git_diff = ""

	local diff_output_obj = vim.b.statusline_git_diff_obj
	if not diff_output_obj or diff_output_obj.code ~= 0 then
		return { hl_group = "", string = "" }
	end

	local diff_output = diff_output_obj.stdout:gsub("([^%s]+)[\r\n]", "%1") or ""
	if diff_output ~= "" and diff_output then
		local diff_split = vim.split(diff_output, "\t")
		git_diff = insertions(diff_split[1]) .. deletions(diff_split[2])
	end

	local stat_output_obj = vim.b.statusline_git_stat_obj
	if not stat_output_obj or stat_output_obj.code ~= 0 then
		return { hl_group = "", string = "" }
	end

	local git_status = ""

	local stat_output = stat_output_obj.stdout or ""

	local first, second = stat_output:sub(1, 1), stat_output:sub(2, 2)
	local changed = second == "M"
	local staged = first == "M"
	local staged_and_changed = staged and changed
	local untracked = first == "?" and second == "?"
	local up_to_date = stat_output == ""

	if staged_and_changed then
		git_status = "%#StatusLineModified#[%#StatusLineGitStaged#%*%#StatusLineModified#]%* "
	elseif staged then
		git_status = "%#StatusLineGitStaged# "
	elseif up_to_date then
		git_status = "%#StatusLineGitUptodate# %*"
	elseif untracked then
		git_status = "%#StatusLineGitUntracked# %*"
	end

	return { hl_group = "", string = git_status .. git_diff, trim_priority = 8 }
end

--- Fetch the git branch of the current file (if inside a git repo)
M.fetch_git_branch = function()
	states.statusline_git_branch_timer = timer_fn(states.statusline_git_branch_timer, 50, function()
		local bufnr = nvim_get_current_buf()
		local file_path = expand("%:p")
		local parent = find_parent(file_path)
		if not parent then
			return
		end
		vim.system(git_argv(parent, { "branch", "--show-current" }), { text = true }, function(out)
			set_buf_obj(bufnr, "statusline_git_branch_obj", out)
		end)
	end)
end

--- Display the git diff status (insertions + deletions)
---@return StatusLineModuleFnTable
M.statusline_root_dir = function()
	local parent = fnamemodify(find_parent(expand("%:p")) or "", ":~")
	if parent ~= "" then
		return { hl_group = "StatusLine", string = parent, icon_hl = "StatusLineCwdIcon", icon = "  ", trim_priority = 10 }
	end
	return {
		hl_group = "StatusLine",
		string = fnamemodify(vim.uv.cwd() or "", ":~"),
		icon_hl = "StatusLineCwdIcon",
		icon = "  ",
		trim_priority = 10,
	}
end

--- Display the git branch for the current buffer ( if inside a git directory )
---@return StatusLineModuleFnTable
M.statusline_git_branch = function()
	local git_branch_obj = vim.b.statusline_git_branch_obj
	if not git_branch_obj or (git_branch_obj.code ~= 0) then
		return {}
	end

	local git_branch = vim.trim(git_branch_obj.stdout)
	return {
		hl_group = "StatusLine",
		string = git_branch .. " ",
		icon_hl = "StatusLineGitBranchIcon",
		icon = "  ",
		trim_priority = 9,
	}
end

local lsp_spinner = { "", "", "", "", "", "" }

local function stop_lsp_spinner()
	local timer = states.lsp_spinner_timer
	if timer and not timer:is_closing() then
		timer:stop()
		timer:close()
	end
	states.lsp_spinner_timer = nil
end

---@return boolean
local function has_active_lsp_progress()
	for client_id in pairs(states.lsp_progress) do
		local client = vim.lsp.get_client_by_id(client_id)
		if not client or client:is_stopped() then
			states.lsp_progress[client_id] = nil
		else
			return true
		end
	end
	return false
end

--- Track LSP progress events and animate the statusline spinner while loading
---@param data { client_id?: integer, params?: { token?: lsp.ProgressToken, value?: table } }
M.handle_lsp_progress = function(data)
	if not data or not data.client_id or type(data.params) ~= "table" then
		return
	end
	local value = data.params.value
	if type(value) ~= "table" then
		return
	end

	local client_id = data.client_id
	local token = data.params.token ~= nil and data.params.token or "_default"
	if value.kind == "end" then
		if states.lsp_progress[client_id] then
			states.lsp_progress[client_id][token] = nil
			if next(states.lsp_progress[client_id]) == nil then
				states.lsp_progress[client_id] = nil
			end
		end
	else
		states.lsp_progress[client_id] = states.lsp_progress[client_id] or {}
		states.lsp_progress[client_id][token] = true
	end

	if has_active_lsp_progress() then
		if not states.lsp_spinner_timer or states.lsp_spinner_timer:is_closing() then
			local timer = vim.uv.new_timer()
			assert(timer)
			states.lsp_spinner_timer = timer
			timer:start(
				0,
				80,
				vim.schedule_wrap(function()
					if not has_active_lsp_progress() then
						stop_lsp_spinner()
						cmd.redrawstatus()
						return
					end
					states.lsp_spinner_idx = (states.lsp_spinner_idx % #lsp_spinner) + 1
					cmd.redrawstatus()
				end)
			)
		end
	else
		stop_lsp_spinner()
		schedule(function()
			cmd.redrawstatus()
		end)
	end
end

--- Fetch lsp information about the current file
---@param bufnr integer?
M.fetch_lsp_info = function(bufnr)
	states.lsp_debounce_timer = timer_fn(states.lsp_debounce_timer, 200, function()
		local buf = (bufnr and api.nvim_buf_is_valid(bufnr)) and bufnr or nvim_get_current_buf()
		local clients = vim.lsp.get_clients({ bufnr = buf })
		local client_names = {}
		local client_ids = {}
		for _, i in ipairs(clients) do
			table.insert(client_names, i.name)
			table.insert(client_ids, i.id)
		end
		schedule(function()
			if api.nvim_buf_is_valid(buf) then
				nvim_buf_set_var(buf, "statusline_lsp_clients", client_names)
				nvim_buf_set_var(buf, "statusline_lsp_client_ids", client_ids)
			end
			cmd.redrawstatus()
		end)
	end)
end

--- Display the cursor position
---@return StatusLineModuleFnTable
M.statusline_cursor_pos = function()
	return {
		string = " %l:%v ",
		hl_group = "StatusLineCursorPos",
		icon = "  ",
		icon_hl = "StatusLineCursorIcon",
		reverse = true,
		trim_priority = 4,
	}
end

--- Display how much percentage of file is scrolled in the visible area
---@return StatusLineModuleFnTable
M.statusline_file_percent = function()
	return {
		string = " %P ",
		hl_group = "StatusLineFilePerc",
		icon = "   ",
		icon_hl = "StatusLineFilePercIcon",
		reverse = true,
		trim_priority = 6,
	}
end

---@return boolean
local function is_buf_lsp_loading()
	for _, client_id in ipairs(vim.b.statusline_lsp_client_ids or {}) do
		if states.lsp_progress[client_id] then
			local client = vim.lsp.get_client_by_id(client_id)
			if client and not client:is_stopped() then
				return true
			end
			states.lsp_progress[client_id] = nil
		end
	end
	return false
end

--- Display the name of the lsp server(s) attached to the current buffer
---@return StatusLineModuleFnTable
M.statusline_lsp_info = function()
	local clients = table.concat(vim.b.statusline_lsp_clients or {}, ", ")
	local icon = ""
	if clients ~= "" then
		if is_buf_lsp_loading() then
			icon = string.format(" %s ", lsp_spinner[states.lsp_spinner_idx])
		else
			icon = " ✓ "
		end
	end
	return {
		string = string.format(" %s ", clients),
		hl_group = "StatusLineLspInfo",
		icon = icon,
		icon_hl = "StatusLineLspIcon",
		reverse = true,
		trim_priority = 7,
	}
end

--- Returns the formatted string containing the diagnostic icons and their count
---@param severity any
---@return string
local format_diagnostics = function(severity)
	local count = states.cache.severity_map[severity].count
	local hl = states.cache.severity_map[severity].hl
	local icon = states.cache.severity_map[severity].icon
	if count > 0 then
		return string.format("%s%s%s%%*", hl, icon, count)
	end

	return ""
end

--- Fetch the diagnostic information for the current file
M.fetch_diagnostics = function()
	states.diagnostic_debounce_timer = timer_fn(states.diagnostic_debounce_timer, 100, function()
		local bufnr = nvim_get_current_buf()
		local counts = vim.diagnostic.count(bufnr)
		states.cache.severity_map = {
			["ERROR"] = { hl = "%#DiagnosticError#", icon = "  ", count = counts[1] or 0 },
			["WARN"] = { hl = "%#DiagnosticWarn#", icon = "  ", count = counts[2] or 0 },
			["INFO"] = { hl = "%#DiagnosticInfo#", icon = "  ", count = counts[3] or 0 },
			["HINT"] = { hl = "%#DiagnosticHint#", icon = "  ", count = counts[4] or 0 },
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
				nvim_buf_set_var(bufnr, "statusline_diagnostic_info", string.format(" %s ", diagnostic_str))
			end
			cmd.redrawstatus()
		end)
	end)
end

---@return StatusLineModuleFnTable
M.statusline_search_status = function()
	if vim.v.hlsearch == 0 then
		return { string = "" }
	end

	local ok, search_count = pcall(fn.searchcount, { maxcount = 999, recompute = 1 })

	if not ok then
		return { string = "" }
	end

	if search_count.total == nil or search_count.total < 1 then
		return { string = "" }
	end

	local icon_hl = generate_highlight("Identifier", "StatusLine", {}, 0, 0, nil, nil, "StatusLineSearchStatusIcon")

	if search_count.incomplete == 1 then
		return {
			icon = "  ",
			icon_hl = icon_hl,
			string = " [?/??] ",
			hl_group = "StatusLineSearchStatus",
			trim_priority = 3,
		}
	end

	if search_count.incomplete == 2 then
		if search_count.total > search_count.maxcount and search_count.current > search_count.maxcount then
			return {
				icon = "  ",
				icon_hl = icon_hl,
				string = string.format(" [>%d/>%d] ", search_count.current, search_count.total),
				hl_group = "StatusLineSearchStatus",
				trim_priority = 3,
			}
		end
		if search_count.total > search_count.maxcount then
			return {
				icon = "  ",
				icon_hl = icon_hl,
				string = string.format(" [%d/>%d] ", search_count.current, search_count.total),
				hl_group = "StatusLineSearchStatus",
				trim_priority = 3,
			}
		end
	end

	return {
		icon = "  ",
		icon_hl = icon_hl,
		string = string.format(" [%d/%d] ", search_count.current, search_count.total),
		hl_group = "StatusLineSearchStatus",
		trim_priority = 3,
	}
end

--- Display the diagnostic information
M.statusline_diagnostics = function()
	return { string = vim.b.statusline_diagnostic_info, trim_priority = 2 }
end

--- Initialize all the things needed to set the statusline
---@param opts StatusLineConfig
function M.initialize_stl(opts)
	states.current_config = states.current_config or vim.tbl_deep_extend("force", states.default_config, opts or {})

	states.modules_map["mode"] = M.statusline_mode
	states.modules_map["buf-status"] = M.buf_status
	states.modules_map["bufinfo"] = M.statusline_bufinfo
	states.modules_map["git-status"] = M.statusline_git_file_status
	states.modules_map["git-branch"] = M.statusline_git_branch
	states.modules_map["root-dir"] = M.statusline_root_dir
	states.modules_map["filetype"] = M.statusline_filetype_info
	states.modules_map["lsp-info"] = M.statusline_lsp_info
	states.modules_map["cursor-pos"] = M.statusline_cursor_pos
	states.modules_map["file-percent"] = M.statusline_file_percent
	states.modules_map["diagnostic"] = M.statusline_diagnostics
	states.modules_map["search-status"] = M.statusline_search_status
end

--- Takes the hl_group string and returns the formmatted string that can be evaluated by the statusline
--- @param hl_group any
--- @return string
local function format_hl_string(hl_group)
	if not hl_group or hl_group == "" then
		return ""
	end
	return string.format("%%#%s#", hl_group)
end

--- Evaluates each module in a section into rendered element entries with width and trim_priority
---@param module_type StatusLineModuleTypeConfig
---@param winid integer
---@return { str: string, width: integer, trim_priority: integer, trimmed: boolean }[]
local function build_section_elements(module_type, winid)
	local modules = module_type.modules
	local elements = {}
	for _, module in ipairs(modules) do
		local module_info
		local module_info_tbl = {}
		if type(module) == "function" then
			local status, result = pcall(module)
			if not status then
				local err_msg = "Error in custom statusline function: " .. tostring(result)
				vim.notify_once(err_msg, vim.log.levels.ERROR, { title = "Statusline Error" })
				module_info = { string = "ERROR", hl_group = "ErrorMsg" }
			else
				module_info = result
			end
		else
			local module_fn = states.modules_map[module]
			if not module_fn then
				local err_msg = "Unknown statusline module: " .. tostring(module)
				vim.notify_once(err_msg, vim.log.levels.ERROR, { title = "Statusline Error" })
				module_info = { string = "ERROR", hl_group = "ErrorMsg" }
			else
				local status, result = pcall(module_fn)
				if not status then
					local err_msg = "Error in statusline module '" .. tostring(module) .. "': " .. tostring(result)
					vim.notify_once(err_msg, vim.log.levels.ERROR, { title = "Statusline Error" })
					module_info = { string = "ERROR", hl_group = "ErrorMsg" }
				else
					module_info = result
				end
			end
		end
		table.insert(module_info_tbl, module_info.show_left_sep and format_hl_string(module_info.left_sep_hl) or "")
		table.insert(module_info_tbl, module_info.show_left_sep and module_type.separator.left or "")
		if module_info.reverse then
			table.insert(module_info_tbl, format_hl_string(module_info.hl_group))
			table.insert(module_info_tbl, module_info.string)
			table.insert(module_info_tbl, format_hl_string(module_info.icon_hl))
			table.insert(module_info_tbl, module_info.icon)
		else
			table.insert(module_info_tbl, format_hl_string(module_info.icon_hl))
			table.insert(module_info_tbl, module_info.icon)
			table.insert(module_info_tbl, format_hl_string(module_info.hl_group))
			table.insert(module_info_tbl, module_info.string)
		end
		table.insert(module_info_tbl, module_info.show_right_sep and format_hl_string(module_info.right_sep_hl) or "")
		table.insert(module_info_tbl, module_info.show_right_sep and module_type.separator.right or "")
		table.insert(module_info_tbl, "%*")

		local str = table.concat(module_info_tbl)
		local width = str ~= "" and api.nvim_eval_statusline(str, { winid = winid }).width or 0
		local trim_priority = module_info.trim_priority ~= nil and module_info.trim_priority or 1
		table.insert(elements, { str = str, width = width, trim_priority = trim_priority, trimmed = false })
	end
	return elements
end

--- Marks highest-priority trimmable elements as trimmed until total width fits max_width
---@param ranked_sections { rank: integer, elements: table[] }[]
---@param max_width integer
local function trim_elements(ranked_sections, max_width)
	local total_width = 0
	local candidates = {}
	for _, section in ipairs(ranked_sections) do
		for idx, el in ipairs(section.elements) do
			total_width = total_width + el.width
			if el.trim_priority > 0 and el.width > 0 then
				table.insert(candidates, { el = el, rank = section.rank, idx = idx })
			end
		end
	end

	if total_width <= max_width then
		return
	end

	table.sort(candidates, function(a, b)
		if a.el.trim_priority ~= b.el.trim_priority then
			return a.el.trim_priority > b.el.trim_priority
		end
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.idx > b.idx
	end)

	for _, c in ipairs(candidates) do
		if total_width <= max_width then
			break
		end
		c.el.trimmed = true
		total_width = total_width - c.el.width
	end
end

---@param elements { str: string, trimmed: boolean }[]
---@return string
local function join_section(elements)
	local out = {}
	for _, el in ipairs(elements) do
		if not el.trimmed then
			table.insert(out, el.str)
		end
	end
	return table.concat(out)
end

--- Meta function to set the statusline
M.set_statusline = function()
	local config = states.current_config
	local winid = (vim.g.statusline_winid and vim.g.statusline_winid ~= 0) and vim.g.statusline_winid
		or api.nvim_get_current_win()
	local max_width = vim.o.laststatus == 3 and vim.o.columns or api.nvim_win_get_width(winid)

	local left_elements = build_section_elements(config.left, winid)
	local middle_elements = build_section_elements(config.middle, winid)
	local right_elements = build_section_elements(config.right, winid)

	trim_elements({
		{ rank = 1, elements = middle_elements },
		{ rank = 2, elements = right_elements },
		{ rank = 3, elements = left_elements },
	}, max_width)

	states.cache.statusline_string = string.format(
		"%s%s%s%s%s",
		join_section(left_elements),
		"%=%#StatusLine#",
		join_section(middle_elements),
		"%=%#StatusLine#",
		join_section(right_elements)
	)
	return states.cache.statusline_string
end

return M
