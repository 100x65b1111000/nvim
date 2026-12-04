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
	local git_diff = package.loaded["ui.statusline.modules.git_diff"]
	if git_diff then
		git_diff.clear()
	end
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
