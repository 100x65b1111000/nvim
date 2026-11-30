vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("lazydev_setup", { clear = true }),
	pattern = "lua",
	once = true,
	callback = function()
		require("lazydev").setup({
			library = {
				"snacks.nvim",
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			},
			-- disable when a .luarc.json file is found
			enabled = function(root_dir)
				return not vim.uv.fs_stat(root_dir .. "/.luarc.json")
			end,
		})
	end,
})
