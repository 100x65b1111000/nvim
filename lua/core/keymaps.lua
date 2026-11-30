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
map({ "n", "v" }, "<leader>bd", "<cmd>bdelete<CR>", { desc = "Delete buffer" })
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

local function open_terminal(cmd)
	local name = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
	local dir = name ~= "" and (vim.fn.isdirectory(name) == 1 and name or vim.fn.fnamemodify(name, ":p:h")) or ""
	if dir == "" or vim.fn.isdirectory(dir) == 0 then
		dir = vim.fn.getcwd()
	end
	if cmd then
		vim.cmd(cmd)
	else
		local width = math.floor(vim.o.columns * 0.4)
		local height = math.floor(vim.o.lines * 0.4)
		local buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_open_win(buf, true, {
			relative = "editor",
			width = width,
			height = height,
			col = math.floor((vim.o.columns - width) / 2),
			row = math.floor((vim.o.lines - height) / 2),
			style = "minimal",
			border = "single",
		})
	end
	vim.fn.jobstart(vim.o.shell, { term = true, cwd = dir })
	vim.cmd.startinsert()
end

nmap("<leader>th", function()
	open_terminal("belowright new")
end, { desc = "Open terminal (horizontal split)" })
nmap("<leader>tv", function()
	open_terminal("belowright vnew")
end, { desc = "Open terminal (vertical split)" })
nmap("<leader>tf", function()
	open_terminal()
end, { desc = "Open terminal (float)" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })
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
