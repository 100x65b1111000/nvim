local function setup_mini_files()
	local MiniFiles = require("mini.files")
	MiniFiles.setup({
		mappings = {
			close = "<Esc>",
			go_in = "L",
			go_in_plus = "l",
			go_out = "H",
			go_out_plus = "h",
			mark_goto = "'",
			mark_set = "m",
			reset = "<BS>",
			reveal_cwd = "@",
			show_help = "g?",
			synchronize = "s",
			trim_left = "<",
			trim_right = ">",
		},

		-- General options
		options = {
			-- Whether to delete permanently or move into module-specific trash
			permanent_delete = false,
			-- Whether to use for editing directories
			use_as_default_explorer = true,
		},

		-- Customization of explorer windows
		windows = {
			-- Maximum number of windows to show side by side
			max_number = math.huge,
			-- Whether to show preview of file/directory under cursor
			preview = true,
			-- Width of focused window
			width_focus = 50,
			-- Width of non-focused window
			width_nofocus = 20,
			-- Width of preview window
			width_preview = 50,
		},
	})

	-- toggle dotfiles(from mini.files wiki)
	local show_dotfiles = true

	local filter_show = function()
		return true
	end

	local filter_hide = function(fs_entry)
		return not vim.startswith(fs_entry.name, ".")
	end

	local toggle_dotfiles = function()
		show_dotfiles = not show_dotfiles
		local new_filter = show_dotfiles and filter_show or filter_hide
		MiniFiles.refresh({ content = { filter = new_filter } })
	end

	-- Set focused directory as current working directory
	local set_cwd = function()
		local path = (MiniFiles.get_fs_entry() or {}).path
		if path == nil then
			return vim.notify("Cursor is not on valid entry")
		end
		vim.fn.chdir(vim.fs.dirname(path))
	end

	-- Yank in register full path of entry under cursor
	local yank_path = function()
		local path = (MiniFiles.get_fs_entry() or {}).path
		if path == nil then
			return vim.notify("Cursor is not on valid entry")
		end
		vim.fn.setreg(vim.v.register, path)
	end

	-- Open path with system default handler (useful for non-text files)
	local ui_open = function()
		local entry = MiniFiles.get_fs_entry()
		if entry and entry.path then
			vim.ui.open(entry.path)
		end
	end

	vim.api.nvim_create_autocmd("User", {
		pattern = "MiniFilesBufferCreate",
		callback = function(args)
			local buf = args.data.buf_id
			vim.keymap.set("n", "g.", toggle_dotfiles, { buf = buf, desc = "Toggle hidden files" })
			vim.keymap.set("n", "g/", set_cwd, { buf = buf, desc = "Set cwd" })
			vim.keymap.set("n", "go", ui_open, { buf = buf, desc = "OS open" })
			vim.keymap.set("n", "gy", yank_path, { buf = buf, desc = "Yank path" })
		end,
	})

	vim.api.nvim_create_autocmd("User", {
		pattern = "MiniFilesWindowOpen",
		callback = function(args)
			local win_id = args.data.win_id

			-- Customize window-local settings
			vim.wo[win_id].relativenumber = true
			vim.wo[win_id].number = true
			-- vim.wo[win_id].winhighlight = ""
			local config = vim.api.nvim_win_get_config(win_id)
			config.border, config.title_pos = "single", "center"
			vim.api.nvim_win_set_config(win_id, config)
		end,
	})
end

local function resolve_terminal_cwd(buf)
	local chan = vim.bo[buf].channel
	if chan and chan > 0 then
		local ok, pid = pcall(vim.fn.jobpid, chan)
		if ok and pid and pid > 0 then
			local cwd = vim.uv.fs_readlink("/proc/" .. pid .. "/cwd")
			if cwd and vim.uv.fs_stat(cwd) then
				return cwd
			end
		end
	end
	return vim.fn.getcwd(0)
end

function ToggleMiniFiles()
	local MiniFiles = require("mini.files")
	local cur_win = vim.api.nvim_get_current_win()
	local cur_buf = vim.api.nvim_get_current_buf()
	local file_path = vim.api.nvim_buf_get_name(cur_buf)
	local buftype = vim.bo[cur_buf].buftype
	if buftype == "terminal" then
		file_path = resolve_terminal_cwd(cur_buf)
	elseif buftype ~= "" or file_path == "" or not vim.uv.fs_stat(file_path) then
		local parent = file_path ~= "" and vim.fn.fnamemodify(file_path, ":h") or ""
		if parent ~= "" and vim.uv.fs_stat(parent) then
			file_path = parent
		else
			file_path = vim.fn.getcwd(0)
		end
	end
	if not MiniFiles.close() then
		if vim.wo[cur_win].winfixbuf then
			if vim.g.ui_terminal_enabled then
				require("ui.terminal.utils").hide_float()
			end
			local normal_win = require("ui.utils").find_normal_window(true)
			if normal_win then
				vim.api.nvim_set_current_win(normal_win)
			end
		end
		MiniFiles.open(file_path)
	end
end

local M = { "echasnovski/mini.files" }

M.keys = {
	{
		"<leader>e",
		function()
			ToggleMiniFiles()
		end,
		desc = "Toggle mini-files explorer",
	},
}

M.init = function()
	vim.api.nvim_create_autocmd("UIEnter", {
		group = vim.api.nvim_create_augroup("MiniFiles_start_with_directory", { clear = true }),
		desc = "Start MiniFiles with directory",
		once = true,
		callback = function()
			if package.loaded["mini.files"] then
				return
			end
			local arg = vim.fn.argv(0)
			local stats = arg ~= "" and vim.uv.fs_stat(arg) or nil
			if not (stats and stats.type == "directory") then
				return
			end
			vim.defer_fn(function()
				if not package.loaded["mini.files"] then
					local dir_buf = vim.api.nvim_get_current_buf()
					require("core.pack").load("mini.files", "directory arg")
					ToggleMiniFiles()
					if vim.api.nvim_buf_is_valid(dir_buf) then
						vim.bo[dir_buf].buflisted = false
					end
				end
			end, 1) -- prevent mini.files from losing focus
		end,
	})
end

M.config = setup_mini_files

return M
