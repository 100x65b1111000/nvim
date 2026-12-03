local g = vim.g
local o = vim.o
local opt = vim.opt
local api = vim.api

g.loaded_netrw = 1
g.loaded_netrwPlugin = 1
o.tabstop = 4
o.shiftwidth = 4
o.number = true
o.updatetime = 300
o.relativenumber = true
o.undofile = true
o.backup = false
o.writebackup = false
o.clipboard = "unnamedplus"
o.swapfile = false
o.whichwrap = "<,>,[,],s,b"
g.copilot_no_tab_map = false
o.showtabline = 2
o.termguicolors = true
o.expandtab = false
o.incsearch = true -- Makes search act like search in modern browsers
o.inccommand = "split"
o.showmatch = true -- show matching brackets when text indicator is over theme
o.smartindent = true
o.smarttab = true
o.wildignore =
	"*.docx,*.png,*.jpg,*.jpeg,*.gif,*.pdf,*.svg,*.mp4,*.mkv,*.avi,*.mp3,*.wav,*.ogg,*.zip,*.tar.gz,*.tar.bz2,*.tar.xz,*.tar.zst,*.rar,*.7z,*.exe,*.msi,*.apk,*.iso,*.img,*.bin,*.db,*.sqlite,*.db3,*.sql,*.dbf,*.mdb,*.log,*.cache,*.tmp,*.temp,*.o,*.obj,*.dll,*.class,*.pyc,*.pyo,*.rbc,*.jar,*.war,*.ear,*.sar"
o.splitright = true
o.background = "dark" -- tell vim what the background color looks like
o.wrap = false
o.title = true
o.spell = false
o.cursorlineopt = "line,number"
o.cursorline = true
o.cursorcolumn = false
-- o.completeopt = "menu,menuone,preview,popup,fuzzy"

o.list = true
o.listchars = "tab:  ,eol:↵,space: ,extends:…"

o.scrolloff = 10
o.sidescrolloff = 10
o.ignorecase = true
o.smartcase = true
o.laststatus = 3
o.cmdheight = 1
o.foldopen = "hor,insert,percent,search,undo"
o.foldminlines = 2
o.foldmethod = "manual"
o.formatexpr = "v:lua.require'conform'.formatexpr()"
vim.opt.sessionoptions:remove("blank")
o.undodir = vim.fn.stdpath("cache") .. "/undo"
o.winborder = "+,-,+,|,+,-,+,|"

api.nvim_create_augroup("AutoSave", {
	clear = true,
})

api.nvim_create_autocmd({ "FocusLost", "InsertLeave" }, {
	group = "AutoSave",
	desc = "AutoSave file",
	callback = function(args)
		local buf = args.buf
		local bo = vim.bo[buf]
		if
			bo.modified
			and bo.modifiable
			and not bo.readonly
			and bo.buftype == ""
			and api.nvim_buf_get_name(buf) ~= ""
		then
			vim.schedule(function()
				if api.nvim_buf_is_valid(buf) and vim.bo[buf].modified then
					api.nvim_buf_call(buf, function()
						vim.cmd("silent! write")
					end)
				end
			end)
		end
	end,
})

api.nvim_create_autocmd("TextYankPost", {
	desc = "Highlight yanked text",
	callback = function()
		vim.hl.hl_op({ higroup = "IncSearch", timeout = 250 })
	end,
})

local function fold_virt_text(result, s, lnum, coloff)
	if not s or s == "" then
		return
	end
	coloff = coloff or 0
	local ok, captures = pcall(vim.treesitter.get_captures, 0, lnum)
	if not ok or #captures == 0 then
		table.insert(result, { s, nil })
		return
	end

	local len = #s
	local line_hls = {}
	for _, cap in ipairs(captures) do
		local c_start = cap.row < lnum and 0 or cap.col
		local c_end = cap.end_row > lnum and (coloff + len) or cap.end_col
		local s_idx = math.max(1, c_start - coloff + 1)
		local e_idx = math.min(len, c_end - coloff)
		if s_idx <= e_idx then
			local hl_name = "@" .. cap.capture
			for idx = s_idx, e_idx do
				line_hls[idx] = hl_name
			end
		end
	end

	local cur_hl = line_hls[1]
	local run_start = 1
	for idx = 2, len do
		local next_hl = line_hls[idx]
		if next_hl ~= cur_hl then
			table.insert(result, { s:sub(run_start, idx - 1), cur_hl })
			cur_hl = next_hl
			run_start = idx
		end
	end
	table.insert(result, { s:sub(run_start, len), cur_hl })
end

function _G.custom_foldtext()
	local start = api.nvim_buf_get_lines(0, vim.v.foldstart - 1, vim.v.foldstart, false)[1] or ""
	local end_str = api.nvim_buf_get_lines(0, vim.v.foldend - 1, vim.v.foldend, false)[1] or ""
	local end_ = vim.trim(end_str)
	local result = {}
	fold_virt_text(result, start, vim.v.foldstart - 1)
	table.insert(result, { " ... ", "Delimiter" })
	fold_virt_text(result, end_, vim.v.foldend - 1, #(end_str:match("^(%s+)") or ""))
	return result
end

opt.fillchars = "fold: "
opt.foldtext = "v:lua.custom_foldtext()"

for _, plugin in pairs({
	"netrwFileHandlers",
	"getscript",
	"getscriptPlugin",
	"vimball",
	"vimballPlugin",
	"2html_plugin",
	"logipat",
	"rrhelper",
	"spellfile_plugin",
	"matchit",
	"nvim_dir_plugin",
	"gzip",
	"matchparen",
	"tarPlugin",
	"tutor_mode_plugin",
	"nvim_zip_plugin",
}) do
	g["loaded_" .. plugin] = 1
end
