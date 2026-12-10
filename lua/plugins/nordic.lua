---@diagnostic disable: inject-field
local M = {
	"AlexvZyl/nordic.nvim",
}

M.priority = 1000

M.config = function()
	require("nordic").setup({
		bold_keywords = false,
		italic_comments = true,
		transparent = {
			bg = false,
			float = false,
		},
		bright_border = false,
		reduced_blue = true,
		swap_backgrounds = true,
		cursorline = {
			bold = false,
			bold_number = true,
			theme = "light",
			blend = 0.50,
		},
		on_palette = function(palette)
			palette.bg_black = "#14181e"
		end,
		---@param hl Highlights
		---@param c ExtendedPalette
		on_highlight = function(hl, c)
			hl.TabLineFill = {
				bg = c.bg_black,
				fg = c.fg,
			}
			hl.WinBarFill = {
				bg = c.black2,
				fg = c.magenta.bright,
			}
			hl.WinBar = {
				bg = c.black0,
			}
			hl.WinBarNC = {
				bg = c.black0,
			}
			hl.WinSeparator = {
				bg = c.bg,
				fg = c.gray3,
			}
			hl.SignColumn = {
				bg = c.black0,
			}
			hl.FoldColumn = {
				bg = c.black0,
				fg = c.gray4,
			}
			hl.CursorLineNr = {
				bg = c.black0,
				fg = c.orange.base,
				bold = true,
				italic = true,
			}
			hl.LineNr = {
				bg = c.bg_black,
				fg = c.gray4,
			}
			hl.LineNrAbove = {
				bg = c.bg_black,
				fg = c.gray4,
			}
			hl.LineNrBelow = {
				bg = c.bg_black,
				fg = c.gray4,
			}
			hl.StatusLine = {
				bg = c.bg_black,
				fg = c.fg,
			}
			hl.StatusLineNC = {
				link = "StatusLine",
			}
			hl.Folded = {
				bg = c.gray2,
			}
			hl.MatchParen = {
				fg = c.orange.base,
				bold = true,
				italic = true,
			}
			hl.FloatTitle = {
				bg = c.magenta.base,
				fg = c.black0,
			}
			hl.Pmenu = {
				fg = c.fg,
				bg = c.black0,
			}
			hl.PmenuSel = {
				bg = c.blue1,
				fg = c.black0,
			}
			hl.PmenuSbar = {
				bg = c.gray2,
			}
			hl.PmenuThumb = {
				bg = c.gray4,
			}
			hl.PmenuBorder = {
				fg = c.black0,
				bg = c.black0,
			}
			hl.BlinkCmpMenu = {
				fg = c.fg,
				bg = c.black0,
			}
			hl.BlinkCmpMenuBorder = {
				fg = c.gray4,
				bg = c.black0,
			}
			hl.BlinkCmpMenuSelection = {
				link = "CursorLine",
			}
			hl.BlinkCmpDoc = {
				bg = c.black0,
			}
			hl.BlinkCmpDocBorder = {
				fg = c.black0,
				bg = c.black0,
			}
			hl.BlinkCmpScrollBarThumb = {
				bg = c.gray4,
			}
			hl.BlinkCmpScrollBarGutter = {
				bg = c.gray1,
			}
			hl.MiniFilesNormal = {
				fg = c.fg,
				bg = c.bg_black,
			}
			hl.MiniFilesCursorLine = {
				bg = c.gray1,
			}
			hl.MiniFilesTitle = {
				fg = c.blue1,
				bg = c.black0,
				reverse = true,
			}
			hl.MiniFilesTitleFocused = {
				fg = c.green.base,
				bg = c.black0,
				reverse = true,
			}
			hl.MiniFilesBorder = {
				fg = c.bg_black,
				bg = c.bg_black,
			}
			hl.MiniFilesBorderModified = {
				fg = c.orange.base,
				bg = c.black1,
			}
			hl.SnacksPickerInputTitle = {
				fg = c.magenta.base,
				bg = c.black0,
				reverse = true,
			}
			hl.SnacksPickerInput = {
				bg = c.gray1,
				fg = c.fg_bright,
			}
			hl.SnacksPickerInputBorder = {
				bg = c.gray1,
				fg = c.gray1,
			}
			hl.SnacksPickerPreview = {
				bg = c.black0,
			}
			hl.SnacksPickerPreviewTitle = {
				fg = c.green.base,
				bg = c.black0,
				reverse = true,
			}
			hl.SnacksPickerPreviewBorder = {
				bg = c.black0,
				fg = c.black0,
			}
			hl.SnacksPickerList = {
				bg = c.black0,
			}
			hl.SnacksPickerListTitle = {
				bg = c.black0,
				fg = c.blue1,
				reverse = true,
			}
			hl.SnacksPickerListBorder = {
				bg = c.black0,
				fg = c.black0,
			}
			hl.SnacksPickerListCursorLine = {
				bg = c.gray2,
			}
			hl.SnacksPickerTotals = {
				fg = c.orange.base,
				bg = c.none,
			}
			hl.FzfLuaNormal = {
				fg = c.fg,
				bg = c.black0,
			}
			hl.FzfLuaFzfNormal = {
				fg = c.fg,
				bg = c.black0,
			}
			hl.FzfLuaBorder = {
				bg = c.black0,
				fg = c.black0,
			}
			hl.FzfLuaPreviewNormal = {
				fg = c.fg,
				bg = c.black0,
			}
			hl.FzfLuaPreviewBorder = {
				bg = c.black0,
				fg = c.black0,
			}
			hl.FzfLuaTitle = {
				fg = c.orange.base,
				bg = c.black0,
				reverse = true,
			}
			hl.FzfLuaPreviewTitle = {
				fg = c.cyan.base,
				bg = c.black0,
				reverse = true,
			}
			hl.FzfLuaSearch = {
				fg = c.magenta.base,
				bg = c.black0,
			}
			hl.FzfLuaTabTitle = {
				fg = c.magenta.base,
				bg = c.black0,
				reverse = true,
			}
			hl.WhichKeyNormal = {
				bg = c.black0,
			}
			hl.WhichKeyBorder = {
				bg = c.black0,
				fg = c.black0,
			}
			hl.WhichKeyTitle = {
				fg = c.magenta.base,
				bg = c.black0,
				reverse = true,
			}
			hl.MasonMutedBlock = {
				fg = c.black0,
				bg = c.gray4,
			}
			hl.MasonMuted = {
				fg = c.orange.base,
				bg = c.none,
			}
			hl.MasonHighlightBlockBold = {
				fg = c.black0,
				bg = c.blue2,
				bold = true,
			}
			hl.MasonHighlight = {
				fg = c.green.base,
				bg = c.none,
			}
			hl.MasonHeader = {
				fg = c.black0,
				bg = c.magenta.base,
			}
			hl.DashboardMRUIcon = {
				fg = c.yellow.base,
			}
			hl.DashboardMRUTitle = {
				fg = c.magenta.bright,
			}
			hl.DashboardProjectTitle = {
				fg = c.magenta.bright,
			}
			hl.DashboardProjectTitleIcon = {
				fg = c.orange.base,
			}
			hl.DashboardProjectIcon = {
				fg = c.orange.base,
			}
			hl.DashboardHeader = {
				fg = c.blue2,
			}
			hl.DashboardFooter = {
				fg = c.magenta.base,
			}
		end,
	})
	vim.cmd[[ colorscheme nordic ]]
end

return M
