local states = require("ui.states").statusline_states
local ui_utils = require("ui.utils")

local api = vim.api

local M = {}

_G.statusline_click_git_status = function(kind, clicks, button)
	return require("ui.statusline.modules.git_diff").on_click(kind, clicks, button)
end

M.fetch = function()
	states.git_stat_debounce_timer = ui_utils.timer_fn(states.git_stat_debounce_timer, 50, function()
		local bufnr = api.nvim_get_current_buf()
		local parent = ui_utils.get_git_root(bufnr)
		if not parent then
			return
		end
		local file_path = api.nvim_buf_get_name(bufnr)
		vim.system(
			ui_utils.git_argv(parent, { "status", "--short", "--porcelain", "--", file_path }),
			{ text = true },
			function(out)
				local stat_out = out and out.stdout or ""
				local first, second = stat_out:sub(1, 1), stat_out:sub(2, 2)
				local tracked_unstaged = out
					and out.code == 0
					and stat_out ~= ""
					and first ~= "?"
					and first ~= "!"
					and second ~= " "
					and second ~= "?"

				vim.schedule(function()
					if api.nvim_buf_is_valid(bufnr) then
						api.nvim_buf_set_var(bufnr, "statusline_git_stat_obj", {
							code = out.code,
							stdout = out.stdout,
							stderr = out.stderr,
						})
						if not tracked_unstaged then
							pcall(api.nvim_buf_del_var, bufnr, "statusline_git_diff_obj")
						end
					end
					vim.cmd([[redrawstatus]])
					if tracked_unstaged and api.nvim_buf_is_valid(bufnr) then
						require("ui.statusline.modules.git_diff").fetch(bufnr, file_path, parent)
					end
				end)
			end
		)
	end)
end

---@return StatusLineModuleFnTable
M.render = function()
	if not ui_utils.buf_is_file() then
		return { hl_group = "", string = "" }
	end

	local stat_output_obj = vim.b.statusline_git_stat_obj
	if not stat_output_obj or stat_output_obj.code ~= 0 then
		return { hl_group = "", string = "" }
	end

	local git_diff = ""
	local diff_output_obj = vim.b.statusline_git_diff_obj
	if diff_output_obj and diff_output_obj.code == 0 then
		local diff_output = diff_output_obj.stdout:gsub("([^%s]+)[\r\n]", "%1") or ""
		if diff_output ~= "" then
			local diff_split = vim.split(diff_output, "\t")
			git_diff = require("ui.statusline.modules.git_diff").format_diff(diff_split[1], diff_split[2])
		end
	end

	local stat_output = stat_output_obj.stdout or ""
	local first, second = stat_output:sub(1, 1), stat_output:sub(2, 2)
	local changed = second == "M"
	local staged = first == "M"
	local git_status = ""

	if staged and changed then
		git_status =
			"%#StatusLineModified#[%#StatusLineGitStaged#%#StatusLineHl#%#StatusLineModified#]%#StatusLineHl# "
	elseif staged then
		git_status = "%#StatusLineGitStaged# "
	elseif stat_output == "" then
		git_status = "%#StatusLineGitUptodate# %#StatusLineHl#"
	elseif first == "?" and second == "?" then
		git_status = "%#StatusLineGitUntracked# %#StatusLineHl#"
	end

	return {
		hl_group = "",
		string = ui_utils.wrap_click(git_status, "statusline_click_git_status", 0) .. git_diff,
		trim_priority = 8,
	}
end

return M
