vim.api.nvim_create_autocmd("ColorSchemePre", {
	group = vim.api.nvim_create_augroup("kanagawa_setup", { clear = true }),
	pattern = "kanagawa*",
	once = true,
	callback = function()
		---@type KanagawaConfig
		require("kanagawa").setup({
		undercurl = true,
		commentStyle = { italic = true },
		compile = false,
		background = "dark",
		functionStyle = {},
		keywordStyle = { italic = true },
		statementStyle = { bold = true },
		transparent = false,
		dimInactive = false,
		terminalColors = true,
		typeStyle = {},
		theme = "wave",
		---@type KanagawaColors
		colors = {
			---@diagnostic disable-next-line: missing-fields
			theme = {
				all = {
					---@diagnostic disable-next-line: missing-fields
					ui = {
						bg_gutter = "none",
					},
				},
			},
			palette = {
				sumiInk0 = "#16161c",
				sumiInk3 = "#1d1d26",
				sumiInk5 = "#30303f",
				sumiInk6 = "#434358",
			},
		},
		---@param colors KanagawaColors Kanagwa colors
		overrides = function(colors)
			local c = colors.palette
			return {
				TabLineFill = {
					bg = c.sumiInk1,
					fg = c.fujiWhite,
				},
				WinBarFill = {
					bg = c.sumiInk2,
					fg = c.oniViolet2,
				},
				WinSeparator = {
					bg = c.sumiInk3,
					fg = c.sumiInk6
				},
				WinBar = {
					bg = c.sumiInk1
				},
				WinBarNC = {
					bg = c.sumiInk0
				},
				CursorLineNr = {
					-- winblend = 50
					bold = true,
					italic = true,
				},
				LineNrAbove = {
					bg = c.sumiInk1,
					fg = c.sumiInk6,
				},
				LineNrBelow = {
					bg = c.sumiInk1,
					fg = c.sumiInk6,
				},
				Pmenu = {
					bg = "none",
				},
				PmenuSel = {
					bg = c.dragonBlue,
					fg = c.sumiInk2,
				},
				PmenuSbar = {
					bg = c.sumiInk5,
				},
				PmenuThumb = {
					bg = c.katanaGray,
				},
				StatusLine = {
					bg = c.sumiInk1,
					fg = c.fujiWhite
				},
				MiniFilesTitle = {
					fg = c.springViolet1,
					bg = c.sumiInk0,
					reverse = true,
				},
				MiniFilesTitleFocused = {
					fg = c.springGreen,
					bg = c.sumiInk0,
					reverse = true,
				},
				MiniFilesBorder = {
					fg = c.sumiInk0,
					bg = c.sumiInk0,
				},
				MiniFilesBorderModified = {
					fg = c.surimiOrange,
					bg = c.sumiInk1,
				},
				Folded = {
					bg = c.sumiInk5,
				},
				SnacksPickerTotals = {
					fg = c.surimiOrange,
					bg = "none",
				},
				MasonMutedBlock = {
					fg = c.sumiInk0,
					bg = c.katanaGray,
				},
				MasonMuted = {
					fg = c.surimiOrange,
					bg = "none",
				},
				MasonHighlightBlockBold = {
					fg = c.sumiInk0,
					bg = c.springBlue,
					bold = true,
				},
				MasonHighlight = {
					fg = c.autumnGreen,
					bg = "none",
				},
				MasonHeader = {
					fg = c.sumiInk0,
					bg = c.sakuraPink,
				},
				DashboardMRUIcon = {
					fg = c.roninYellow
				},
				DashboardMRUTitle = {
					fg = c.oniViolet2
				},
				DashboardProjectTitle = {
					fg = c.oniViolet2
				},
				DashboardProjectTitleIcon = {
					fg = c.surimiOrange
				},
				DashboardProjectIcon = {
					fg = c.surimiOrange
				},
				DashboardHeader = {
					fg = c.springBlue
				},
				DashboardFooter = {
					fg = c.oniViolet
				},
				SnacksPickerInputTitle = {
					fg = c.sakuraPink,
					bg = c.sumiInk0,
					reverse = true
				},
				SnacksPickerPreview = {
					bg = c.sumiInk0,
				},
				SnacksPickerPreviewTitle = {
					fg = c.springGreen,
					bg = c.sumiInk0,
					reverse = true
				},
				SnacksPickerPreviewBorder = {
					bg = c.sumiInk0,
					fg = c.sumiInk0
				},
				SnacksPickerInput = {
					bg = c.sumiInk4,
					fg = c.oniViolet2
				},
				SnacksPickerInputBorder = {
					bg = c.sumiInk4,
					-- fg = c.oniViolet2
				},
				SnacksPickerList = {
					bg = c.sumiInk0,
				},
				SnacksPickerListTitle = {
					bg = c.sumiInk0,
					fg = c.springViolet1,
					reverse = true
				},
				SnacksPickerListBorder = {
					bg = c.sumiInk0,
					fg = c.sumiInk0,
				},
				SnacksPickerListCursorLine = {
					bg = c.sumiInk5,
				},
				WhichKeyNormal = {
					bg = c.sumiInk0
				},
				WhichKeyBorder = {
					bg = c.sumiInk0,
					fg = c.sumiInk0
				},
				WhichKeyTitle = {
					fg = c.sakuraPink,
					bg = c.sumiInk0,
					reverse = true
				},
				BlinkCmpMenuBorder = {
					bg = "none",
					fg = c.sumiInk6
				},
				["@markup.link.label.markdown_inline"] = {
					underline = false,
					bold = true,
					fg = c.sakuraPink
				}
			}
		end,
	})
	end,
})
