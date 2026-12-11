-- conform: one formatter per language, on save; the language server's where none is listed
-- (prisma)
local later = require("config.plugins.util").later
local map = vim.keymap.set

local format_opts = { lsp_format = "fallback", timeout_ms = 2500 } -- prettier (node) can be slow to start
later(function()
	require("conform").setup({
		formatters_by_ft = {
			go = { "gofmt" },
			c = { "clang_format" },
			cpp = { "clang_format" },
			javascript = { "prettier" },
			typescript = { "prettier" },
			javascriptreact = { "prettier" },
			typescriptreact = { "prettier" },
			json = { "prettier" },
			jsonc = { "prettier" },
			yaml = { "prettier" },
			css = { "prettier" },
			html = { "prettier" },
			markdown = { "prettier" },
			graphql = { "prettier" },
			sh = { "shfmt" },
			bash = { "shfmt" },
			python = { "ruff_format" },
			lua = { "stylua" },
		},
		-- shfmt as it is: tabs, or a project's .editorconfig (conform otherwise adds -i <shiftwidth>)
		formatters = { shfmt = { args = { "-filename", "$FILENAME" } } },
		format_on_save = format_opts,
	})
end)
map({ "n", "v" }, "<leader>cf", function()
	require("conform").format(format_opts)
end, { desc = "Format file or selection" })
