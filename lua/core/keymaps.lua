local map = vim.keymap.set
local nmap = function(keys, cmd, opts)
	map("n", keys, cmd, opts)
end
local imap = function(keys, cmd, opts)
	map("i", keys, cmd, opts)
end
local vmap = function(keys, cmd, opts)
	map("v", keys, cmd, opts)
end

-- keymaps for normal mode
nmap("<leader>a", "maggVG", { desc = "Select all" })
nmap("<leader>ay", "maggVGy`a", { desc = "Select all and copy" })
nmap("<Esc>", function()
	vim.v.hlsearch = 0
end)
nmap(";", ":")
nmap("<Tab>", "<cmd>tabnext<CR>", { desc = "Switch to the next tab" })
nmap("<S-Tab>", "<cmd>tabprev<CR>", { desc = "Switch to the previous tab" })

imap("<>", "<><left>", { desc = "Enter into angled brackets" })
imap("()", "()<left>", { desc = "Enter into round brackets" })
imap("{}", "{}<left>", { desc = "Enter into curly brackets" })
imap("[]", "[]<left>", { desc = "Enter into square brackets" })
imap('""', '""<left>', { desc = "Enter into double quotes" })
imap("''", "''<left>", { desc = "Enter into single quotes" })
imap("``", "``<left>", { desc = "Enter into backticks" })
map({ "n", "v" }, "<leader>bd", function()
	local buf = vim.api.nvim_get_current_buf()
	if vim.bo[buf].modified then
		vim.cmd("bdelete")
		return
	end
	require("ui.utils").replace_win_buf(buf)
	if vim.api.nvim_buf_is_valid(buf) then
		vim.cmd("silent! bdelete " .. buf)
	end
end, { desc = "Delete buffer" })
map({ "n", "v" }, "<leader>bb", "<cmd>b#<CR>", { desc = "Switch with previous buffer" })
map({ "n", "v" }, "<leader>bp", "<cmd>buffers<CR>", { desc = "List buffers" })

-- wincmds
local wincmds = {
	{ "<leader>wh", "h", "Focus window (left)" },
	{ "<leader>wj", "j", "Focus window (down)" },
	{ "<leader>wk", "k", "Focus window (up)" },
	{ "<leader>wl", "l", "Focus window (right)" },
	{ "<leader>wo", "o", "Close all other windows" },
	{ "<leader>ws", "s", "Split window(horizontally)" },
	{ "<leader>wv", "v", "Split window(vertically)" },
	{ "<leader>wq", "q", "Quit window" },
	{ "<leader>wT", "T", "Break out to a new tab" },
	{ "<leader>ww", "w", "Switch windows" },
	{ "<leader>wx", "x", "Swap window with next" },
	{ "<leader>w+", "+", "Increase height" },
	{ "<leader>w-", "-", "Decrease height" },
	{ "<leader>w_", "_", "Max height" },
	{ "<leader>w>", ">", "Increase width" },
	{ "<leader>w<", "<", "Decrease width" },
	{ "<leader>w|", "|", "Max width" },
	{ "<leader>w=", "=", "Equal height and width" },
}
for _, item in ipairs(wincmds) do
	map({ "n", "v" }, item[1], "<cmd>wincmd " .. item[2] .. "<CR>", { desc = item[3] })
end

nmap("<leader>hv", ":vert help ", { desc = "Open help (vertical split)" })
nmap("<leader>hh", ":help ", { desc = "Open help (horizontal split)" })
nmap("<leader>ta", function()
	local agy_bin = vim.fn.executable("agy") == 1 and "agy" or vim.fn.expand("~/.local/bin/agy")
	if vim.fn.executable(agy_bin) == 0 then
		vim.notify("agy executable not found", vim.log.levels.ERROR)
		return
	end
	local dir = require("ui.utils").get_git_root() or vim.fn.getcwd()
	local buf = vim.api.nvim_create_buf(false, true)
	vim.cmd("botright vsplit")
	local win = vim.api.nvim_get_current_win()
	vim.api.nvim_win_set_buf(win, buf)
	vim.bo[buf].buflisted = false
	vim.wo[win].number = false
	vim.wo[win].relativenumber = false
	vim.wo[win].signcolumn = "no"
	vim.fn.jobstart({ agy_bin }, {
		term = true,
		cwd = dir,
		on_exit = function()
			vim.schedule(function()
				if vim.api.nvim_buf_is_valid(buf) then
					pcall(vim.api.nvim_buf_delete, buf, { force = true })
				end
			end)
		end,
	})
	vim.cmd.startinsert()
end, { desc = "Open Antigravity (vertical split)" })
nmap("<c-s-R>", "<cmd>restart<CR>", { desc = "Restart Neovim" })
nmap("<c-j>", "<cmd>m .+1<CR>==")
nmap("<c-k>", "<cmd>m .-2<CR>==")
vmap("<c-j>", ":m '>+1<CR>gv=gv")
vmap("<c-k>", ":m '<-2<CR>gv=gv")
vmap(";", ":")

imap("<c-k>", "<Esc>:m .-2<CR>==gi")
imap("<c-j>", "<Esc>:m .+1<CR>==gi")
imap("<c-d>", "<cmd>normal! db<CR>")

map("x", "/", "<C-\\><C-n>`</\\%V", { desc = "Search forward within visual selection" })
map("x", "?", "<C-\\><C-n>`>?\\%V", { desc = "Search backward within visual selection" })
