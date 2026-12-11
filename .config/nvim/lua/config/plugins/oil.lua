-- oil: directories as editable buffers (- parent directory, Space - floating); the sidebar
-- explorer is snacks' (Space e e)
local map = vim.keymap.set

require("oil").setup({
	columns = { "icon" },
	keymaps = { ["<C-h>"] = false, ["<M-h>"] = "actions.select_split" },
	view_options = { show_hidden = true },
	float = { border = "rounded" },
	preview = { border = "rounded" },
})
map("n", "-", "<cmd>Oil<CR>", { desc = "Parent directory" })
map("n", "<leader>-", require("oil").toggle_float, { desc = "Parent directory (float)" })
