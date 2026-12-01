local M = { "nvim-treesitter/nvim-treesitter" }

M.version = "main"
M.event = { "BufReadPre", "BufNewFile" }
M.cmd = { "TSUpdate", "TSInstall", "TSUninstall" }
M.build = ":TSUpdate"
M.config = true

return M
