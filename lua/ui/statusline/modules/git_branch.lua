local states = require("ui.states").statusline_states
local ui_utils = require("ui.utils")

local api = vim.api
local cmd = vim.cmd

local M = {}

M.fetch = function()
	states.statusline_git_branch_timer = ui_utils.timer_fn(states.statusline_git_branch_timer, 50, function()
		local bufnr = api.nvim_get_current_buf()
		local parent = ui_utils.get_git_root(bufnr)
		if not parent then
			return
		end
		vim.system(ui_utils.git_argv(parent, { "branch", "--show-current" }), { text = true }, function(out)
			ui_utils.set_buf_obj(bufnr, "statusline_git_branch_obj", out, function()
				cmd([[redrawstatus]])
			end)
		end)
	end)
end

---@return StatusLineModuleFnTable
M.render = function()
	local git_branch_obj = vim.b.statusline_git_branch_obj
	if not git_branch_obj or git_branch_obj.code ~= 0 then
		return {}
	end

	local git_branch = vim.trim(git_branch_obj.stdout)
	return {
		hl_group = "StatusLineHl",
		string = git_branch .. " ",
		icon_hl = "StatusLineGitBranchIcon",
		icon = "  ",
		trim_priority = 9,
	}
end

return M
