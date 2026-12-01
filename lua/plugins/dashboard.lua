return {
	"nvimdev/dashboard-nvim",
	priority = 800,
	cond = function()
		return vim.fn.argc(-1) == 0
	end,
	config = function()
		local function fff()
			require("core.pack").load("fff")
			return require("fff")
		end

		local dashboard_headers = require("config.utils").dashboard_headers
		local dashboard_footers = require("config.utils").dashboard_footers
		local g = vim.g
		g.dashboard_custom_header = dashboard_headers.neovim_3
		local dashboard_footer_art = vim.deepcopy(dashboard_footers.cat2)
		local dashboard_footer_text = " " .. dashboard_footers.lyrics[math.random(#dashboard_footers.lyrics)] .. "  "
		table.insert(dashboard_footer_art, 1, "")
		table.insert(dashboard_footer_art, 2, dashboard_footer_text)
		table.insert(dashboard_footer_art, 3, "")
		g.dashboard_custom_footer = dashboard_footer_art

		require("dashboard").setup({
			theme = "hyper",
			disable_move = true,
			shortcut_type = "letter",
			shuffle_letter = false,
			change_to_vcs_root = false,
			config = {
				header = vim.g.dashboard_custom_header,
				week_header = {
					enable = false,
				},
				packages = { enable = true },
				shortcut = {
					{ desc = " Updates", group = "@boolean", key = "u", action = "packupdate" },
					{
						desc = "󰥨 Find",
						group = "Number",
						key = "f",
						action = function()
							fff().find_files_in_dir("~")
						end,
					},
					{
						desc = "󰍉 Grep",
						group = "Keyword",
						key = "g",
						action = function()
							fff().live_grep()
						end,
					},
					{
						desc = " Dotfiles",
						group = "@function",
						key = "d",
						action = function()
							fff().find_files_in_dir("~/.config")
						end,
					},
					{
						desc = " Config",
						group = "@attribute.builtin",
						key = "c",
						action = function()
							fff().find_files_in_dir(vim.fn.stdpath("config"))
						end,
					},
				},
				project = {
					action = function(path)
						fff().find_files({ cwd = path })
					end,
					enable = true,
					limit = 5,
					icon = " ",
					label = "Recent Projects",
				},
				mru = { enable = true, icon = " ", limit = 8, label = "Recently edited", cwd_only = false },
				footer = vim.g.dashboard_custom_footer,
			},
			hide = {
				statusline = false,
				tabline = true,
				winbar = true,
			},
			preview = {},
		})
	end,
}
