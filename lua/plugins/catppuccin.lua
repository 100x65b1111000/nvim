local M = { "catppuccin/nvim" }

M.name = "catppuccin"
M.colorscheme = "catppuccin*"

M.config = function()
	require("catppuccin").setup({
		flavour = "mocha",
		background = {
			light = "latte",
			dark = "mocha",
		},
		transparent_background = false,
		term_colors = true,
		dim_inactive = {
			enabled = false,
		},
		styles = {
			comments = { "italic" },
			conditionals = { "italic" },
			keywords = { "italic" },
		},
		---@param c CtpColors<string>
		custom_highlights = function(c)
			return {
				TabLineFill = {
					bg = c.mantle,
					fg = c.text,
				},
				WinBarFill = {
					bg = c.mantle,
					fg = c.lavender,
				},
				WinSeparator = {
					bg = c.mantle,
					fg = c.surface1,
				},
				WinBar = {
					bg = c.mantle,
				},
				WinBarNC = {
					bg = c.crust,
				},
				StatusLine = {
					bg = c.mantle,
					fg = c.text,
				},
				StatusLineNC = {
					link = "StatusLine",
				},
				SignColumn = {
					bg = c.mantle,
				},
				CursorLineNr = {
					fg = c.peach,
					bold = true,
					italic = true,
				},
				LineNrAbove = {
					bg = c.mantle,
					fg = c.overlay0,
				},
				LineNrBelow = {
					bg = c.mantle,
					fg = c.overlay0,
				},
				Folded = {
					bg = c.surface0,
				},
				FloatTitle = {
					bg = c.mauve,
					fg = c.crust,
				},
				Pmenu = {
					fg = c.text,
					bg = c.mantle,
				},
				PmenuSel = {
					bg = c.blue,
					fg = c.crust,
				},
				PmenuSbar = {
					bg = c.surface0,
				},
				PmenuThumb = {
					bg = c.overlay0,
				},
				PmenuBorder = {
					fg = c.mantle,
					bg = c.mantle,
				},
				BlinkCmpScrollBarThumb = {
					bg = c.overlay0,
				},
				BlinkCmpScrollBarGutter = {
					bg = c.surface1,
				},
				BlinkCmpDocBorder = {
					fg = c.mantle,
					bg = c.mantle,
				},
				BlinkCmpDoc = {
					bg = c.mantle,
				},
				BlinkCmpKindFile = {
					bg = "NONE",
					fg = c.text,
				},
				BlinkCmpMenuBorder = {
					fg = c.overlay0,
					bg = "NONE",
				},
				BlinkCmpMenuSelection = {
					link = "CursorLine",
				},
				BlinkCmpKindVariable = {
					fg = c.mauve,
					bg = "NONE",
				},
				MiniFilesTitle = {
					fg = c.blue,
					bg = c.crust,
					reverse = true,
				},
				MiniFilesTitleFocused = {
					fg = c.green,
					bg = c.crust,
					reverse = true,
				},
				MiniFilesBorder = {
					fg = c.crust,
					bg = c.crust,
				},
				MiniFilesBorderModified = {
					fg = c.peach,
					bg = c.mantle,
				},
				SnacksPickerTotals = {
					fg = c.peach,
					bg = "NONE",
				},
				SnacksPickerInputTitle = {
					fg = c.pink,
					bg = c.crust,
					reverse = true,
				},
				SnacksPickerPreview = {
					bg = c.crust,
				},
				SnacksPickerPreviewTitle = {
					fg = c.green,
					bg = c.crust,
					reverse = true,
				},
				SnacksPickerPreviewBorder = {
					bg = c.crust,
					fg = c.crust,
				},
				SnacksPickerInput = {
					bg = c.surface0,
					fg = c.lavender,
				},
				SnacksPickerInputBorder = {
					bg = c.surface0,
					fg = c.surface0,
				},
				SnacksPickerList = {
					bg = c.crust,
				},
				SnacksPickerListTitle = {
					bg = c.crust,
					fg = c.lavender,
					reverse = true,
				},
				SnacksPickerListBorder = {
					bg = c.crust,
					fg = c.crust,
				},
				SnacksPickerListCursorLine = {
					bg = c.surface1,
				},
				FzfLuaNormal = {
					bg = c.mantle,
				},
				FzfLuaBorder = {
					bg = c.mantle,
				},
				FzfLuaTitle = {
					fg = c.peach,
					bg = c.mantle,
					reverse = true,
				},
				FzfLuaPreviewTitle = {
					fg = c.teal,
					bg = c.mantle,
					reverse = true,
				},
				FzfLuaSearch = {
					fg = c.mauve,
					bg = c.mantle,
				},
				FzfLuaTabTitle = {
					fg = c.mauve,
					bg = c.mantle,
					reverse = true,
				},
				TelescopePromptTitle = {
					fg = c.peach,
					bg = c.mantle,
					reverse = true,
				},
				TelescopePromptBorder = {
					fg = c.surface0,
					bg = c.surface0,
				},
				TelescopePromptNormal = {
					fg = c.text,
					bg = c.surface0,
				},
				TelescopePromptCounter = {
					bg = "NONE",
					fg = c.subtext0,
				},
				TelescopePreviewTitle = {
					fg = c.blue,
					bg = c.mantle,
					reverse = true,
				},
				TelescopePreviewBorder = {
					fg = c.mantle,
					bg = c.mantle,
				},
				TelescopeResultsBorder = {
					fg = c.mantle,
					bg = c.mantle,
				},
				TelescopeResultsTitle = {
					fg = c.mauve,
					bg = c.mantle,
					reverse = true,
				},
				TelescopeSelectionCaret = {
					fg = c.teal,
					bg = c.surface0,
				},
				TelescopeSelection = {
					bg = c.surface0,
				},
				MasonMutedBlock = {
					fg = c.crust,
					bg = c.overlay0,
				},
				MasonMuted = {
					fg = c.peach,
					bg = "NONE",
				},
				MasonHighlightBlockBold = {
					fg = c.crust,
					bg = c.blue,
					bold = true,
				},
				MasonHighlight = {
					fg = c.green,
					bg = "NONE",
				},
				MasonHeader = {
					fg = c.crust,
					bg = c.pink,
				},
				DashboardMRUIcon = {
					fg = c.yellow,
				},
				DashboardMRUTitle = {
					fg = c.lavender,
				},
				DashboardProjectTitle = {
					fg = c.lavender,
				},
				DashboardProjectTitleIcon = {
					fg = c.peach,
				},
				DashboardProjectIcon = {
					fg = c.peach,
				},
				DashboardHeader = {
					fg = c.blue,
				},
				DashboardFooter = {
					fg = c.mauve,
				},
				WhichKeyNormal = {
					fg = c.text,
					bg = c.crust,
				},
				WhichKeyBorder = {
					bg = c.crust,
					fg = c.crust,
				},
				WhichKeyTitle = {
					fg = c.pink,
					bg = c.crust,
					reverse = true,
				},
				DiagnosticError = {
					fg = c.red,
				},
				DiagnosticUnderlineError = {
					fg = c.red,
					underline = true,
					undercurl = true,
				},
				LspReferencesText = {
					bg = c.surface0,
				},
				LspReferencesRead = {
					bg = c.surface0,
				},
				LspReferencesWrite = {
					bg = c.surface0,
				},
				MatchParen = {
					bold = true,
					fg = c.peach,
					italic = true,
				},
				MarkviewCode = {
					bg = c.mantle,
				},
				PreProc = {
					fg = c.red,
				},
				Number = {
					fg = c.mauve,
					bg = "NONE",
				},
				["@module.python"] = {
					fg = c.teal,
					italic = true,
				},
				["@lsp.typemod.variable.global.lua"] = {
					fg = c.red,
				},
				["@markup.link.label.markdown_inline"] = {
					underline = false,
					bold = true,
					fg = c.pink,
				},
			}
		end,
		integrations = {
			blink_cmp = true,
			dashboard = true,
			fzf = true,
			gitsigns = true,
			mason = true,
			mini = {
				enabled = true,
			},
			native_lsp = {
				enabled = true,
				underlines = {
					errors = { "undercurl" },
					hints = { "undercurl" },
					warnings = { "undercurl" },
					information = { "undercurl" },
				},
			},
			snacks = {
				enabled = true,
			},
			treesitter = true,
			which_key = true,
		},
	})
end

return M
