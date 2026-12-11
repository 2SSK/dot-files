-- blink.cmp: the completion menu (with snippets), set up on first insert or command line;
-- lazydev: Neovim's Lua API for lua_ls and the menu

vim.api.nvim_create_autocmd({ "InsertEnter", "CmdlineEnter" }, {
	group = vim.api.nvim_create_augroup("blink-setup", { clear = true }),
	once = true,
	callback = function()
		require("blink.cmp").setup({
			keymap = {
				preset = "default", -- Ctrl+Space open, Ctrl+y accept, Ctrl+n/p move, Ctrl+b/f scroll docs
				["<C-j>"] = { "select_next", "fallback" },
				["<C-k>"] = { "select_prev", "fallback" },
				["<CR>"] = { "accept", "fallback" },
				["<C-e>"] = { "hide", "fallback" },
				["<Tab>"] = { "snippet_forward", "fallback" },
			},
			completion = {
				list = { selection = { preselect = false, auto_insert = false } },
				menu = { border = "rounded" },
				documentation = { auto_show = true, window = { border = "rounded" } },
			},
			sources = {
				default = { "lsp", "path", "snippets", "buffer" },
				per_filetype = { lua = { inherit_defaults = true, "lazydev" } },
				providers = {
					lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
				},
			},
			fuzzy = { implementation = "prefer_rust_with_warning" },
		})
	end,
})

require("config.plugins.util").on_filetype("lua", function()
	require("lazydev").setup({ library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } } })
end)
