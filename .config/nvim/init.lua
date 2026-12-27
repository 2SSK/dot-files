-- Neovim: built-in plugin manager (vim.pack), statusline, tabline, folds and sessions; see docs/nvim.md
vim.loader.enable() -- byte-compiled Lua modules, cached
require("core.options")
require("core.keymaps")
require("core.terminal")
require("core.ui") -- statusline, tabline, folds
require("core.sessions")
require("core.preview") -- Space m d: markdown / HTML in the browser

require("config.plugins") -- vim.pack
require("config.lsp")
require("config.theme").setup()

vim.api.nvim_create_autocmd("TextYankPost", {
	group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
	callback = function()
		vim.hl.hl_op()
	end,
})
