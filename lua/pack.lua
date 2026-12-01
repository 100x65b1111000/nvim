require("core.pack").setup("plugins")

vim.keymap.set("n", "<leader>P", "<cmd>packupdate<CR>", { desc = "Update vim.pack plugins" })
