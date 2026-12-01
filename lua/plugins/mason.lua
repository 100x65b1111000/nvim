local M = { "williamboman/mason.nvim" }

M.cmd = "Mason"
M.keys = {
	{ "<leader>M", "<cmd>Mason<CR>", desc = "Launch Mason" },
}
M.opts = {
	PATH = "append",
	ui = {
		check_outdated_packages_on_open = true,
		border = "none",
		width = 0.75,
		height = 0.70,
		icons = {
			package_installed = " ",
			package_pending = "󱦟",
			package_uninstalled = "󰚌 ",
		},
	},
}

return M
