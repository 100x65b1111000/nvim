local states = require("ui.states").terminal_states

local M = {}

local function set_keymaps()
	local utils = require("ui.terminal.utils")
	vim.keymap.set("n", "<leader>th", function()
		utils.open("horizontal")
	end, { desc = "Open terminal (horizontal split)" })
	vim.keymap.set("n", "<leader>tv", function()
		utils.open("vertical")
	end, { desc = "Open terminal (vertical split)" })
	vim.keymap.set("n", "<leader>tf", function()
		utils.open("float")
	end, { desc = "Open terminal (float)" })
	vim.keymap.set("n", "<leader>ta", utils.open_agy, { desc = "Open Antigravity (vertical split)" })
	vim.keymap.set("n", "<leader>tt", utils.toggle, { desc = "Toggle terminal window" })
	vim.keymap.set("n", "<leader>tn", utils.next, { desc = "Next terminal" })
	vim.keymap.set("n", "<leader>tp", utils.prev, { desc = "Previous terminal" })
	vim.keymap.set("n", "<leader>tx", function()
		utils.close()
	end, { desc = "Close active terminal" })
	vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })
end

M.setup = function(opts)
	opts = opts or {}
	states.active_config = vim.tbl_deep_extend("force", states.default_config, opts)
	if states.active_config.enabled then
		require("ui.terminal.autocmds")
		require("ui.terminal.utils").setup_hover()
		set_keymaps()
		vim.g.ui_terminal_enabled = true
	else
		require("ui.terminal.utils").teardown_hover()
		vim.g.ui_terminal_enabled = false
	end
end

return M
