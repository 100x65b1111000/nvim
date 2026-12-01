return {
	"nvim-treesitter/nvim-treesitter",
	version = "main",
	event = { "BufReadPre", "BufNewFile" },
	cmd = { "TSUpdate", "TSInstall", "TSUninstall" },
	build = ":TSUpdate",
	config = true,
}
