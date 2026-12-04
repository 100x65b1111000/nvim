local states = require("ui.states").statusline_states
local ui_utils = require("ui.utils")

local api = vim.api

local M = {}

local EMPTY_RESULT = { string = "" }

---@type table<string, { mod: string, cond?: fun(): boolean }>
local MODULE_SPECS = {
	["mode"] = { mod = "ui.statusline.modules.mode" },
	["buf-status"] = { mod = "ui.statusline.modules.buf_status" },
	["bufinfo"] = { mod = "ui.statusline.modules.bufinfo" },
	["filetype"] = { mod = "ui.statusline.modules.filetype" },
	["cursor-pos"] = { mod = "ui.statusline.modules.cursor_pos" },
	["file-percent"] = { mod = "ui.statusline.modules.file_percent" },
	["root-dir"] = { mod = "ui.statusline.modules.root_dir" },
	["search-status"] = {
		mod = "ui.statusline.modules.search_status",
		cond = function()
			return vim.v.hlsearch ~= 0 and vim.fn.getreg("/") ~= ""
		end,
	},
	["diagnostic"] = {
		mod = "ui.statusline.modules.diagnostic",
		cond = function()
			return vim.b.statusline_diagnostic_info ~= nil
		end,
	},
	["lsp-info"] = {
		mod = "ui.statusline.modules.lsp_info",
		cond = function()
			return vim.b.statusline_lsp_clients ~= nil
		end,
	},
	["git-branch"] = {
		mod = "ui.statusline.modules.git_branch",
		cond = function()
			return vim.b.statusline_git_branch_obj ~= nil
		end,
	},
	["git-status"] = {
		mod = "ui.statusline.modules.git_status",
		cond = function()
			return vim.b.statusline_git_stat_obj ~= nil
		end,
	},
}

M.buf_is_file = ui_utils.buf_is_file

---@param name string
---@return boolean
M.is_module_enabled = function(name)
	if not states.enabled_modules then
		local cfg = states.current_config or states.default_config
		local enabled = {}
		for _, section in ipairs({ cfg.left, cfg.middle, cfg.right }) do
			if section and section.modules then
				for _, mod in ipairs(section.modules) do
					if type(mod) == "string" then
						enabled[mod] = true
					end
				end
			end
		end
		states.enabled_modules = enabled
	end
	return states.enabled_modules[name] == true
end
M.fetch_git_file_stat = function(...)
	return require("ui.statusline.modules.git_status").fetch(...)
end
M.fetch_git_file_diff = function(...)
	return require("ui.statusline.modules.git_diff").fetch(...)
end
M.fetch_git_branch = function(...)
	return require("ui.statusline.modules.git_branch").fetch(...)
end
M.fetch_diagnostics = function(...)
	return require("ui.statusline.modules.diagnostic").fetch(...)
end
M.fetch_lsp_info = function(...)
	return require("ui.statusline.modules.lsp_info").fetch(...)
end
M.handle_lsp_progress = function(...)
	return require("ui.statusline.modules.lsp_info").handle_progress(...)
end
M.statusline_git_file_status = function(...)
	return require("ui.statusline.modules.git_status").render(...)
end
M.statusline_diagnostics = function(...)
	return require("ui.statusline.modules.diagnostic").render(...)
end

---@param opts StatusLineConfig?
M.initialize_stl = function(opts)
	states.current_config = states.current_config or vim.tbl_deep_extend("force", states.default_config, opts or {})
	states.enabled_modules = nil
end

---@param hl_group any
---@return string
local function format_hl_string(hl_group)
	if not hl_group or hl_group == "" then
		return ""
	end
	return string.format("%%#%s#", hl_group)
end

---@param module string|fun(): StatusLineModuleFnTable
---@return StatusLineModuleFnTable
local function evaluate_module(module)
	if type(module) == "function" then
		local ok, result = pcall(module)
		if not ok then
			vim.notify_once("Error in custom statusline function: " .. tostring(result), vim.log.levels.ERROR, {
				title = "Statusline Error",
			})
			return { string = "ERROR", hl_group = "ErrorMsg" }
		end
		return result or EMPTY_RESULT
	end

	local fn_ref = states.modules_map[module]
	if not fn_ref then
		local spec = MODULE_SPECS[module]
		if not spec then
			vim.notify_once("Unknown statusline module: " .. tostring(module), vim.log.levels.ERROR, {
				title = "Statusline Error",
			})
			return { string = "ERROR", hl_group = "ErrorMsg" }
		end
		if spec.cond and not spec.cond() then
			return EMPTY_RESULT
		end
		fn_ref = require(spec.mod).render
		states.modules_map[module] = fn_ref
	else
		local spec = MODULE_SPECS[module]
		if spec and spec.cond and not spec.cond() then
			return EMPTY_RESULT
		end
	end

	local ok, result = pcall(fn_ref)
	if not ok then
		vim.notify_once(
			"Error in statusline module '" .. tostring(module) .. "': " .. tostring(result),
			vim.log.levels.ERROR,
			{ title = "Statusline Error" }
		)
		return { string = "ERROR", hl_group = "ErrorMsg" }
	end
	return result or EMPTY_RESULT
end

---@param module_type StatusLineModuleTypeConfig
---@param winid integer
---@return { str: string, width: integer, trim_priority: integer, trimmed: boolean }[]
local function build_section_elements(module_type, winid)
	local elements = {}
	for _, module in ipairs(module_type.modules) do
		local module_info = evaluate_module(module)
		local module_info_tbl = {}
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
		table.insert(module_info_tbl, "%#StatusLineHl#")

		local str = table.concat(module_info_tbl)
		local width = str ~= "" and api.nvim_eval_statusline(str, { winid = winid }).width or 0
		local trim_priority = module_info.trim_priority ~= nil and module_info.trim_priority or 1
		table.insert(elements, { str = str, width = width, trim_priority = trim_priority, trimmed = false })
	end
	return elements
end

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
	local config = states.current_config or states.default_config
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
		"%=%#StatusLineHl#",
		join_section(middle_elements),
		"%=%#StatusLineHl#",
		join_section(right_elements)
	)
	return states.cache.statusline_string
end

return M
