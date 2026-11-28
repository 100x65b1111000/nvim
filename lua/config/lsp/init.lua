local utils = require("config.lsp.lsputils")
--
vim.schedule(function()
	vim.lsp.config("*", utils.default_server_config)
	utils.load_lsp_configs("config/lsp/servers")
end)
