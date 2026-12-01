local M = { "stevearc/conform.nvim" }

M.event = { "BufReadPre", "BufNewFile" }
M.cmd = "FormatToggle"

M.config = function()
	require("conform").setup({
		formatters_by_ft = {
			lua = { "stylua" },
			python = { "ruff_format" },
			c = { "clang-format" },
			cpp = { "clang-format" },
			css = { "prettier" },
			json = { "prettier" },
			sh = { "shfmt" },
			bash = { "shfmt" },
		},
		default_format_opts = {
			lsp_format = "fallback",
		},
		format_on_save = function()
			if vim.g.autoformat_enabled then
				return { timeout_ms = 500, lsp_format = "fallback" }
			end
		end,
		formatters = {
			shfmt = { prepend_args = { "-i", "4" } },
			["clang-format"] = {
				prepend_args = function(_, ctx)
					if not vim.fs.root(ctx.dirname, { ".clang-format", "_clang-format" }) then
						return { "--style={BasedOnStyle: LLVM, IndentWidth: 4}" }
					end
					return {}
				end,
			},
		},
	})

	-- vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
	vim.api.nvim_create_user_command("FormatToggle", function()
		vim.g.autoformat_enabled = not vim.g.autoformat_enabled
		local status = vim.g.autoformat_enabled and "Enabled" or "Disabled"
		vim.notify("Autoformat " .. status, vim.log.levels.INFO, { title = "Conform" })
	end, { desc = "Toggle Autoformat" })
end

return M
