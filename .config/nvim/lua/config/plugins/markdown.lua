-- render-markdown: rendered headings, lists and code in markdown buffers
require("config.plugins.util").on_filetype("markdown", function()
	vim.cmd.packadd("render-markdown.nvim")
	require("render-markdown").setup({})
end)
