local M = { "ibhagwan/fzf-lua" }

M.cmd = { "FzfLua" }

M.keys = {
	{
		"<leader>ff",
		function()
			require("fzf-lua").files()
		end,
		desc = "Find files",
	},
	{
		"<leader>fg",
		function()
			require("fzf-lua").live_grep()
		end,
		desc = "Live grep",
	},
	{
		"<leader>fz",
		function()
			require("fzf-lua").grep_project()
		end,
		desc = "Live fuzzy grep",
	},
	{
		"<leader>fw",
		function()
			require("fzf-lua").grep_cword()
		end,
		mode = "n",
		desc = "Search current word",
	},
	{
		"<leader>fw",
		function()
			require("fzf-lua").grep_visual()
		end,
		mode = "x",
		desc = "Search current selection",
	},
	{
		"<leader>fc",
		function()
			require("fzf-lua").colorschemes()
		end,
		desc = "Select colorscheme",
	},
}

local padded_border = { " ", " ", " ", " ", " ", " ", " ", " " }

M.opts = {
	defaults = {
		formatter = "path.filename_first",
	},
	winopts = {
		height = 0.80,
		width = 0.80,
		row = 0.50,
		col = 0.50,
		border = padded_border,
		title_pos = "center",
		title_flags = false,
		backdrop = 100,
		preview = {
			default = "builtin",
			layout = "horizontal",
			horizontal = "right:50%",
			border = padded_border,
			title = true,
			title_pos = "center",
			scrollbar = false,
		},
	},
	hls = {
		-- normal = "NormalFloat",
		-- border = "FloatBorder",
		-- title = "FloatTitle",
		-- preview_normal = "NormalFloat",
		-- preview_border = "FloatBorder",
		-- preview_title = "FloatTitle",
	},
	fzf_colors = {
		true,
		["fg"] = { "fg", "NormalFloat" },
		["bg"] = { "bg", "FzfLuaNormal" },
		["gutter"] = { "bg", "FzfLuaNormal" },
		["fg+"] = { "fg", "NormalFloat" },
		["bg+"] = { "bg", "CursorLine" },
		["hl"] = { "fg", "Function" },
		["hl+"] = { "fg", "Function" },
		["info"] = { "fg", "Comment" },
		["header"] = { "fg", "Comment" },
		["prompt"] = { "fg", "Special" },
		["pointer"] = { "fg", "Special" },
		["marker"] = { "fg", "DiagnosticHint" },
		["spinner"] = { "fg", "DiagnosticOk" },
		["input-bg"] = { "bg", "Pmenu" },
		["input-fg"] = { "fg", "Pmenu" },
	},
	fzf_opts = {
		["--layout"] = "reverse",
		["--info"] = "inline-right",
		["--no-separator"] = "",
		["--border"] = "none",
	},
	keymap = {
		builtin = {
			["<C-u>"] = "preview-page-up",
			["<C-d>"] = "preview-page-down",
		},
		fzf = {
			["alt-k"] = "up",
			["alt-j"] = "down",
			["ctrl-u"] = "preview-page-up",
			["ctrl-d"] = "preview-page-down",
		},
	},
	colorschemes = {
		prompt = "Colorschemes❯ ",
		live_preview = true,
		winopts = {
			height = 0.55,
			width = 0.35,
			title = " Colorschemes ",
		},
	},
}

-- Add lazy-loaded colorscheme plugins to runtimepath so vim.fn.getcompletion("", "color") discovers them.
local function packadd_colorschemes()
	local pack = require("core.pack")
	for _, name in ipairs(pack.order) do
		local p = pack.plugins[name]
		if p and p.active and p.installed and #p.colorscheme > 0 then
			pack.packadd(name)
		end
	end
end

M.config = function(_, opts)
	packadd_colorschemes()
	require("fzf-lua").setup(opts)
end

return M
