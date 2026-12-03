local borders = require("config.utils").borders
local float_win_opts = require("config.utils").float_win_opts
local M = {}

---@param client vim.lsp.Client
local function lsp_restart(client)
	local name = client.name
	vim.schedule(function()
		vim.lsp.enable(name, false)
		vim.lsp.enable(name, true)
	end)
end

local group_dh = vim.api.nvim_create_augroup("document_highlight", { clear = true })

---@param client vim.lsp.Client
---@param bufnr integer
local setup_document_highlight = function(client, bufnr)
	vim.api.nvim_clear_autocmds({ group = group_dh, buf = bufnr })
	vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
		group = group_dh,
		buf = bufnr,
		callback = function()
			if
				client:supports_method("textDocument/documentHighlight")
				and vim.api.nvim_get_mode().mode == "n"
				and vim.bo[bufnr].buftype == ""
			then
				vim.lsp.buf.document_highlight()
			end
		end,
	})

	vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter" }, {
		group = group_dh,
		buf = bufnr,
		callback = function()
			if client:supports_method("textDocument/documentHighlight") then
				vim.lsp.buf.clear_references()
			end
		end,
	})
end

---@param root_patterns string|table|nil
---@param fallback boolean|string|nil
---@param path string|nil
local find_root = function(root_patterns, fallback, path)
	local start = path or vim.api.nvim_buf_get_name(0)
	if start == "" then
		start = vim.uv.cwd()
	end

	local root = vim.fs.root(start, root_patterns or { ".git" })
	if root then
		return root
	end

	if fallback then
		return vim.fs.dirname(start)
	end

	return vim.uv.cwd()
end

local make_lsp_capabilities = function()
	return vim.tbl_deep_extend("force", vim.lsp.protocol.make_client_capabilities() or {}, {
		textDocument = {
			completion = {
				dynamicRegistration = false,
				completionItem = {
					snippetSupport = true,
					commitCharactersSupport = true,
					deprecatedSupport = true,
					preselectSupport = true,
					tagSupport = {
						valueSet = {
							1, -- Deprecated
						},
					},
					insertReplaceSupport = true,
					resolveSupport = {
						properties = {
							"documentation",
							"detail",
							"additionalTextEdits",
							"sortText",
							"filterText",
							"insertText",
							"textEdit",
							"insertTextFormat",
							"insertTextMode",
						},
					},
					insertTextModeSupport = {
						valueSet = {
							1, -- asIs
							2, -- adjustIndentation
						},
					},
					labelDetailsSupport = true,
				},
				contextSupport = true,
				insertTextMode = 1,
				completionList = {
					itemDefaults = {
						"commitCharacters",
						"editRange",
						"insertTextFormat",
						"insertTextMode",
						"data",
					},
				},
			},
		},
	})
end

---@param client vim.lsp.Client
---@param bufnr integer
local on_attach = function(client, bufnr)
	if client:supports_method("textDocument/inlayHint") then
		vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
	end

	local function map(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { desc = desc, buf = bufnr })
	end

	map("n", "<leader>ld", vim.lsp.buf.definition, "Jump to definition")
	map("n", "<leader>lD", vim.lsp.buf.type_definition, "Jump to type definition")
	map("n", "<leader>lh", function()
		vim.lsp.buf.hover(vim.tbl_extend("force", { border = borders.padded }, float_win_opts))
	end, "Show hover information")
	map("n", "<leader>lc", vim.lsp.buf.code_action, "Show code actions")
	map({ "n", "v" }, "<leader>lF", function()
		require("conform").format({ async = false, lsp_format = "fallback", timeout_ms = 500 })
	end, "Format the code")
	map("n", "<leader>lI", function()
		vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }), { bufnr = bufnr })
	end, "Toggle lsp inlay hints")
	map("n", "<leader>li", vim.lsp.buf.implementation, "Show implementations of the current word")
	map("n", "<leader>lr", vim.lsp.buf.rename, "Rename all the instances of the symbol in the current buffer")
	map("n", "<leader>lR", function()
		lsp_restart(client)
	end, "Restart the LSP server")
	map("n", "<leader>ls", vim.lsp.buf.signature_help, "Open Signature Help")
	map("n", "<leader>ll", vim.lsp.buf.declaration, "Jump to declaration")
	map("n", "<leader>lf", function()
		vim.diagnostic.open_float()
	end, "Show float diagnostics")

	if client:supports_method("textDocument/documentHighlight") then
		setup_document_highlight(client, bufnr)
	end
end

local load_lsp_configs = function(dir)
	local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
	if not vim.env.PATH:find(mason_bin, 1, true) then
		vim.env.PATH = vim.env.PATH .. ":" .. mason_bin
	end

	local path = vim.fn.stdpath("config") .. "/lua/" .. dir

	if vim.fn.isdirectory(path) == 0 then
		vim.notify("LSP configs directory not found: " .. path, vim.log.levels.WARN)
		return
	end

	local failed_configs = {}

	for name, entry_type in vim.fs.dir(path) do
		if entry_type == "file" and name:sub(-4) == ".lua" then
			local serverconf = name:sub(1, -5)
			local ok, err = pcall(require, "config.lsp.servers." .. serverconf)
			if not ok then
				table.insert(failed_configs, serverconf)
				vim.notify("Failed to load LSP config " .. serverconf .. ": " .. err, vim.log.levels.ERROR)
			end
		end
	end
	if #failed_configs > 0 then
		vim.notify(
			"Skipped " .. #failed_configs .. " broken LSP config(s): " .. table.concat(failed_configs, ", "),
			vim.log.levels.WARN
		)
	end
	require("config.lsp.diagnostic")
end

M.on_attach = on_attach
M.find_root = find_root
M.load_lsp_configs = load_lsp_configs

---@type vim.lsp.Config
M.default_server_config = {
	on_attach = on_attach,
	capabilities = make_lsp_capabilities(),
	root_markers = { ".git" },
	on_error = function(code, err)
		vim.notify("[LSP Error " .. tostring(code) .. "]: " .. tostring(err), vim.log.levels.ERROR)
	end,
}

return M
