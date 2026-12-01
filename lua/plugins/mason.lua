return {
	"williamboman/mason.nvim",
	cmd = "Mason",
	keys = {
		{ "<leader>M", "<cmd>Mason<CR>", desc = "Launch Mason" },
	},
	opts = {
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
	},
}
