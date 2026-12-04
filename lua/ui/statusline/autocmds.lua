local api = vim.api
local statusline_fetchers = api.nvim_create_augroup("StatusLineFetchers", { clear = true })

---@param buf? integer
---@return boolean
local function is_file(buf)
	buf = buf or 0
	return api.nvim_buf_get_name(buf) ~= "" and vim.bo[buf].buftype == ""
end

local function fetch_git_for_buf()
	if not is_file() then
		return
	end
	if not require("ui.statusline.utils").is_module_enabled("git-status") or not require("ui.utils").get_git_root() then
		return
	end
	require("ui.statusline.modules.git_status").fetch()
end

api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "FocusGained", "InsertLeave", "TermLeave", "CmdlineLeave" }, {
	group = statusline_fetchers,
	callback = fetch_git_for_buf,
})

api.nvim_create_autocmd({ "SessionLoadPost", "UIEnter" }, {
	group = statusline_fetchers,
	callback = function()
		if not is_file() then
			return
		end
		local stl = require("ui.statusline.utils")
		local in_git = require("ui.utils").get_git_root() ~= nil
		if in_git and stl.is_module_enabled("git-status") then
			require("ui.statusline.modules.git_status").fetch()
		end
		if in_git and stl.is_module_enabled("git-branch") then
			require("ui.statusline.modules.git_branch").fetch()
		end
		if
			stl.is_module_enabled("diagnostic")
			and rawget(vim, "diagnostic")
			and next(vim.diagnostic.count(0)) ~= nil
		then
			require("ui.statusline.modules.diagnostic").fetch()
		end
		if stl.is_module_enabled("lsp-info") and rawget(vim, "lsp") and #vim.lsp.get_clients({ bufnr = 0 }) > 0 then
			require("ui.statusline.modules.lsp_info").fetch()
		end
	end,
})

api.nvim_create_autocmd({ "BufEnter", "CmdlineLeave" }, {
	group = statusline_fetchers,
	callback = function()
		if not is_file() then
			return
		end
		if require("ui.statusline.utils").is_module_enabled("git-branch") and require("ui.utils").get_git_root() then
			require("ui.statusline.modules.git_branch").fetch()
		end
	end,
})

api.nvim_create_autocmd("BufFilePost", {
	group = statusline_fetchers,
	callback = function(ev)
		if api.nvim_buf_is_valid(ev.buf) then
			pcall(api.nvim_buf_del_var, ev.buf, "ui_git_root")
		end
	end,
})

api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
	group = statusline_fetchers,
	callback = function(ev)
		if require("ui.statusline.utils").is_module_enabled("lsp-info") then
			require("ui.statusline.modules.lsp_info").fetch(ev.buf)
		end
	end,
})

api.nvim_create_autocmd("LspProgress", {
	group = statusline_fetchers,
	callback = function(ev)
		if require("ui.statusline.utils").is_module_enabled("lsp-info") then
			require("ui.statusline.modules.lsp_info").handle_progress(ev.data)
		end
	end,
})

api.nvim_create_autocmd("DiagnosticChanged", {
	group = statusline_fetchers,
	callback = function()
		if not is_file() then
			return
		end
		if require("ui.statusline.utils").is_module_enabled("diagnostic") then
			require("ui.statusline.modules.diagnostic").fetch()
		end
	end,
})

api.nvim_create_autocmd("ModeChanged", {
	group = statusline_fetchers,
	pattern = { "*[/:?]*" },
	callback = function()
		vim.schedule(function()
			vim.cmd.redrawstatus()
		end)
	end,
})

api.nvim_create_autocmd("BufLeave", {
	group = statusline_fetchers,
	callback = function()
		local git_diff = package.loaded["ui.statusline.modules.git_diff"]
		if git_diff then
			git_diff.clear()
		end
	end,
})
