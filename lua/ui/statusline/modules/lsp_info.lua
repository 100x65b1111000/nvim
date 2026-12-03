local states = require("ui.states").statusline_states
local ui_utils = require("ui.utils")

local api = vim.api
local cmd = vim.cmd
local schedule = vim.schedule

local M = {}

local lsp_spinner = { "", "", "", "", "", "" }

local function stop_lsp_spinner()
	states.lsp_spinner_timer = ui_utils.stop_timer(states.lsp_spinner_timer)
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

---@param data { client_id?: integer, params?: { token?: lsp.ProgressToken, value?: table } }
M.handle_progress = function(data)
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

---@param bufnr integer?
M.fetch = function(bufnr)
	states.lsp_debounce_timer = ui_utils.timer_fn(states.lsp_debounce_timer, 200, function()
		local buf = (bufnr and api.nvim_buf_is_valid(bufnr)) and bufnr or api.nvim_get_current_buf()
		local clients = vim.lsp.get_clients({ bufnr = buf })
		local client_names = {}
		local client_ids = {}
		for _, client in ipairs(clients) do
			client_names[#client_names + 1] = client.name
			client_ids[#client_ids + 1] = client.id
		end
		schedule(function()
			if api.nvim_buf_is_valid(buf) then
				api.nvim_buf_set_var(buf, "statusline_lsp_clients", client_names)
				api.nvim_buf_set_var(buf, "statusline_lsp_client_ids", client_ids)
			end
			cmd.redrawstatus()
		end)
	end)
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

---@return StatusLineModuleFnTable
M.render = function()
	local clients = table.concat(vim.b.statusline_lsp_clients or {}, ", ")
	local icon = ""
	if clients ~= "" then
		icon = is_buf_lsp_loading() and string.format(" %s ", lsp_spinner[states.lsp_spinner_idx]) or " ✓ "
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

return M
