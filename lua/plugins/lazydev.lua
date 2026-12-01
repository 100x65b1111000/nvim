local M = { "folke/lazydev.nvim" }

M.ft = "lua"
M.opts = {
	library = {
		"snacks.nvim",
		{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
	},
	-- disable when a .luarc.json file is found
	enabled = function(root_dir)
		return not vim.uv.fs_stat(root_dir .. "/.luarc.json")
	end,
}

return M
