-- diffview: merge conflicts as ours | result | theirs, the result editable in the middle
local later = require("config.plugins.util").later
local map = vim.keymap.set

later(function()
	vim.cmd.packadd("diffview.nvim")
	require("diffview").setup({ view = { merge_tool = { layout = "diff3_horizontal" } } })
end)
map("n", "<leader>gm", function()
	vim.cmd(require("diffview.lib").get_current_view() and "DiffviewClose" or "DiffviewOpen")
end, { desc = "Merge / diff view (toggle)" })
