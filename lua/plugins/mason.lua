vim.api.nvim_create_user_command("Mason", function()
	vim.api.nvim_del_user_command("Mason")
	require("mason").setup({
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
	})
	vim.cmd("Mason")
end, { desc = "Launch Mason" })

vim.keymap.set("n", "<leader>M", "<cmd>Mason<CR>", { desc = "Launch Mason" })
