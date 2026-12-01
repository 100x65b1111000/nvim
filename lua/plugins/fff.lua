return {
	"dmtrKovalenko/fff",
	keys = {
		{
			"<leader>ff",
			function()
				require("fff").find_files()
			end,
			desc = "FFFind files",
		},
		{
			"<leader>fg",
			function()
				require("fff").live_grep()
			end,
			desc = "LiFFFe grep",
		},
		{
			"<leader>fz",
			function()
				require("fff").live_grep({ grep = { modes = { "fuzzy", "plain" } } })
			end,
			desc = "Live fffuzy grep",
		},
		{
			"<leader>fw",
			function()
				require("fff").live_grep_under_cursor()
			end,
			mode = { "n", "x" },
			desc = "Search current word / selection",
		},
	},
	build = function()
		require("core.pack").packadd("fff")
		require("fff.download").download_or_build_binary()
	end,
	opts = {
		debug = {
			enabled = false,
			show_scores = true,
		},
		layout = {
			prompt_position = "top",
			border = {
				{ "q", "w", "e", "r", "t", "y", "u", "i" },
				{ "-", "-", "-", "-", "-" },
			},
			title_position = "center",
			filename_position = "center",
			anchor = "center",
		},
		filep_picker = {
			fuzzy_query_highlighting = true,
		},
		keymaps = {
			close = "<Esc>",
			select = "<CR>",
			select_split = "<C-s>",
			select_vsplit = "<C-v>",
			select_tab = "<C-t>",
			move_up = { "<Up>", "<M-k>" },
			move_down = { "<Down>", "<M-j>" },
			preview_scroll_up = "<C-u>",
			preview_scroll_down = "<C-d>",
			toggle_debug = "<F2>",
			cycle_grep_modes = "<S-Tab>",
			insert_newline_escape = "<C-CR>",
			-- grep mode only: jump cursor to first match of next/prev file group
			grep_jump_to_next_file = { "<C-A-n>", "<A-Down>" },
			grep_jump_to_prev_file = { "<C-A-p>", "<A-Up>" },
			cycle_previous_query = "<C-Up>",
			cycle_forward_query = "<C-Down>",
			-- unbound by default, wipes the whole input line
			-- clear_query = '<C-u>', -- overrides preview_scroll_up in insert mode
			toggle_select = "<Tab>",
			send_to_quickfix = "<C-q>",
			focus_list = "<leader>l",
			focus_preview = "<leader>p",
		},
		hl = {
			winhl = {
				prompt = "Normal:Pmenu,FloatBorder:PmenuBorder",
				list = "Normal:NormalFloat,FloatBorder:FloatBorder",
				preview = "Normal:NormalFloat,FloatBorder:FloatBorder",
			},
		},
	},
}
