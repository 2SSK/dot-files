-- Plugins, with Neovim's own manager (vim.pack): :lua vim.pack.update() to update, versions
-- pinned in nvim-pack-lock.json beside init.lua. Each plugin's setup is in its own module here.
local function gh(repo)
	return "https://github.com/" .. repo
end

-- The tracked lockfile pins plugin versions. In a read-only checkout (the test VM's share),
-- vim.pack keeps its own copy in the state dir, seeded from the tracked one.
local lockfile = vim.fn.stdpath("config") .. "/nvim-pack-lock.json"
if vim.fn.filereadable(lockfile) == 1 and vim.fn.filewritable(lockfile) ~= 1 then
	local copy = vim.fn.stdpath("state") .. "/nvim-pack-lock.json"
	if vim.fn.filereadable(copy) == 0 then
		vim.fn.mkdir(vim.fn.fnamemodify(copy, ":h"), "p")
		vim.fn.writefile(vim.fn.readfile(lockfile), copy)
	end
	vim.o.packlockfile = copy
end

-- before vim.pack.add: its install hook also runs on the first install
require("config.plugins.treesitter")

vim.pack.add({
	gh("nvim-mini/mini.nvim"),
	gh("folke/snacks.nvim"),
	gh("stevearc/oil.nvim"),
	{ src = gh("saghen/blink.cmp"), version = vim.version.range("1.*") }, -- prebuilt fuzzy matcher
	gh("rafamadriz/friendly-snippets"),
	gh("neovim/nvim-lspconfig"),
	gh("mason-org/mason.nvim"),
	gh("folke/lazydev.nvim"),
	gh("stevearc/conform.nvim"),
	{ src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
	{ src = gh("nvim-treesitter/nvim-treesitter-textobjects"), version = "main" },
	gh("christoomey/vim-tmux-navigator"),
	gh("michaelrommel/nvim-silicon"),
	gh("folke/which-key.nvim"),
}, { confirm = false })
-- Installed, but loaded (:packadd) only when first needed (git.lua, markdown.lua)
vim.pack.add({
	gh("sindrets/diffview.nvim"),
	gh("MeanderingProgrammer/render-markdown.nvim"),
}, { confirm = false, load = function() end }) -- not even on the runtimepath yet

require("config.plugins.mini") -- icons first: snacks and oil use them
require("config.plugins.snacks")
require("config.plugins.which-key")
require("config.plugins.oil")
require("config.plugins.completion")
require("config.plugins.format")
require("config.plugins.git")
require("config.plugins.markdown")
require("config.plugins.silicon")
