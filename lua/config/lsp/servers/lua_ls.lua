---@type vim.lsp.Config
vim.lsp.config("lua_ls", {
	cmd = {
		"lua-language-server",
	},
	filetypes = { "lua" },
	settings = {
		Lua = {
			runtime = {
				version = "LuaJIT",
			},
			workspace = {
				checkThirdParty = false,
				library = {
					vim.env.VIMRUNTIME .. "/lua",
					"${3rd}/luv/library",
					"/usr/share/hypr/stubs/hl.meta.lua",
					vim.uv.os_homedir() .. "/.config/scroll/scroll.lua",
				},
			},
			completion = {
				autoRequire = true,
				callSnippet = "Both",
				displayContext = 5,
				enable = true,
				keywordSnippet = "Both",
				postfix = ".",
				showWord = "Enable",
			},
			diagnostics = {
				globals = { "vim", "scroll" },
			},
			doc = {
				privateName = { "^_" },
			},
			hint = {
				enable = true,
			},
			signatureHelp = {
				enable = true,
			},
			telemetry = {
				enable = false,
			},
			format = {
				enable = false,
			},
		},
	},
})

vim.lsp.enable("lua_ls")
