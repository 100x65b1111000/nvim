local gh = function(repo)
	return "https://github.com/" .. repo
end

-- Register build hooks before the first vim.pack.add() so lockfile installs also trigger them.
vim.api.nvim_create_autocmd("PackChanged", {
	group = vim.api.nvim_create_augroup("vim_pack_hooks", { clear = true }),
	callback = function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if kind ~= "install" and kind ~= "update" then
			return
		end

		local ok, err = pcall(function()
			if name == "blink.cmp" then
				if not ev.data.active then
					vim.cmd.packadd("blink.lib")
					vim.cmd.packadd("blink.cmp")
				end
				require("blink.cmp").build():pwait()
			elseif name == "fff" then
				if not ev.data.active then
					vim.cmd.packadd("fff")
				end
				require("fff.download").download_or_build_binary()
			elseif name == "LuaSnip" then
				local res = vim.system({ "make", "install_jsregexp" }, { cwd = ev.data.path }):wait()
				if res.code ~= 0 then
					error(res.stderr or "make install_jsregexp failed")
				end
			elseif name == "nvim-treesitter" then
				if not ev.data.active then
					vim.cmd.packadd("nvim-treesitter")
				end
				vim.cmd("TSUpdate")
			end
		end)
		if not ok then
			vim.schedule(function()
				vim.notify(("PackChanged hook failed for %s: %s"):format(name, err), vim.log.levels.WARN)
			end)
		end
	end,
})

vim.pack.add({
	-- Core / shared dependencies first
	gh("echasnovski/mini.icons"),
	{ src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
	gh("rafamadriz/friendly-snippets"),
	gh("L3MON4D3/LuaSnip"),
	gh("saghen/blink.lib"),
	gh("Saghen/blink.cmp"),

	-- Colorschemes
	{ src = gh("rose-pine/nvim"), name = "rose-pine" },
	gh("rebelot/kanagawa.nvim"),
	gh("folke/tokyonight.nvim"),

	-- UI & utilities
	gh("nvimdev/dashboard-nvim"),
	gh("dmtrKovalenko/fff"),
	{ src = gh("j-hui/fidget.nvim"), version = vim.version.range("*") },
	gh("stevearc/conform.nvim"),
	gh("Bekaboo/dropbar.nvim"),
	gh("lewis6991/gitsigns.nvim"),
	gh("folke/lazydev.nvim"),
	gh("OXY2DEV/markview.nvim"),
	gh("williamboman/mason.nvim"),
	gh("echasnovski/mini.files"),
	gh("brenoprata10/nvim-highlight-colors"),
	gh("nvzone/showkeys"),
	gh("dstein64/vim-startuptime"),
	gh("folke/which-key.nvim"),
})

vim.keymap.set("n", "<leader>P", "<cmd>packupdate<CR>", { desc = "Update vim.pack plugins" })

-- Load mini.icons before dashboard & ui, rosepine before ui highlights, luasnip before blink-cmp.
for _, name in ipairs({
	"mini-icons",
	"rosepine",
	"kanagawa",
	"tokyonight",
	"dashboard",
	"fff",
	"fidget",
	"nvim-treesitter",
	"luasnip",
	"blink-cmp",
	"conform",
	"dropbar",
	"git-signs",
	"lazydev",
	"markview",
	"mason",
	"mini-files",
	"nvim-highlight-colors",
	"showkeys",
	"vim-startuptime",
	"which-key",
	"helpview",
	"mini-pairs",
}) do
	require("plugins." .. name)
end
