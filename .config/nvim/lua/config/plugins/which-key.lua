-- which-key: the keys that can follow a prefix, after a pause; Space ? those of this buffer
local later = require("config.plugins.util").later
local map = vim.keymap.set

later(function()
	require("which-key").setup({
		preset = "helix",
		delay = 300,
		icons = { rules = false, breadcrumb = " ", separator = "\u{f19b0}  ", group = "\u{f0e4d} " },
		plugins = { spelling = { enabled = false } },
		win = { border = "rounded", height = { max = math.huge } },
		spec = {
			{
				mode = { "n", "v" },
				{ "<leader>f", group = "Find" },
				{ "<leader>e", group = "Explorer" },
				{ "<leader>c", group = "Code" },
				{ "<leader>x", group = "Diagnostics / lists" },
				{ "<leader>g", group = "Git" },
				{ "<leader>u", group = "UI" },
				{ "<leader>z", group = "Zen" },
				{ "<leader>s", group = "Splits / screenshot" },
				{ "<leader>t", group = "Tabs / terminal" },
				{ "<leader>S", group = "Session" },
				{ "<leader>m", group = "Markdown / preview" },
				{ "[", group = "prev" },
				{ "]", group = "next" },
				{ "g", group = "goto" },
			},
		},
	})
end)
map("n", "<leader>?", function()
	require("which-key").show({ global = false })
end, { desc = "Buffer keymaps" })
