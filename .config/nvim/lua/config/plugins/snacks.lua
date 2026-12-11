-- snacks: picker, explorer sidebar, notifications, input, dashboard, zen
local map = vim.keymap.set

require("snacks").setup({
	-- the default sections without "startup", which reads lazy.nvim's stats (not used here); a crash
	-- there left the status and tab bars hidden
	dashboard = { enabled = true, sections = { { section = "header" }, { section = "keys", gap = 1, padding = 1 } } },
	input = { enabled = true },
	notifier = { enabled = true },
	zen = { enabled = true },
	explorer = { replace_netrw = false }, -- oil opens directories
	picker = {
		reverse = false,
		layout = { preset = "ivy", layout = { height = 0.7 } },
		sources = {
			-- a sidebar on the right, full height (not the 70% of the ivy layout above)
			explorer = { hidden = true, layout = { preset = "sidebar", preview = false, layout = { position = "right", height = 0 } } },
			files = {
				layout = { preview = false },
				hidden = true, -- dotfiles yes, gitignored files no
				exclude = { "node_modules", ".git", "dist", "build", "vendor", "*.lock", "*.png", "*.jpg", "*.jpeg", "*.gif", "*.svg" },
			},
		},
	},
	styles = { notification = { wo = { wrap = true } } },
})
-- nvim 0.12+ refuses window sizes that aren't whole numbers, and snacks can make one (the code
-- action menu: min(items, lines * 0.8 - 10)); whole cells, always
local Win = require("snacks.win")
local dim = Win.dim
Win.dim = function(self, parent)
	local d = dim(self, parent)
	for _, k in ipairs({ "height", "width", "row", "col" }) do
		d[k] = math.floor(d[k])
	end
	return d
end

local P = function(name, opts)
	return function()
		Snacks.picker[name](opts)
	end
end
for _, k in ipairs({
	{ "<leader>ff", P("files"), "Files" },
	{ "<leader>fr", P("recent"), "Recent files" },
	{ "<leader>fs", P("grep"), "Grep (pattern -- -g glob)" },
	{ "<leader>fc", P("grep_word"), "Grep word under cursor", { "n", "x" } },
	{ "<leader>fb", P("buffers"), "Buffers" },
	{ "<leader>ft", P("grep", { search = "\\b(TODO|FIXME|HACK|NOTE|WARN|PERF)\\b", regex = true, live = false }), "Todo comments" },
	{ "<leader>fh", P("help"), "Help pages" },
	{ "<leader>/", P("lines"), "Search in buffer" },
	{ "<leader>ee", P("explorer"), "File explorer (sidebar, toggle)" },
	{ "<leader>en", P("files", { cwd = vim.fn.stdpath("config") }), "Neovim config" },
	{ "<leader>xx", P("diagnostics"), "Diagnostics" },
	{ "<leader>xX", P("diagnostics_buffer"), "Buffer diagnostics" },
	{ "<leader>xL", P("loclist"), "Location list" },
	{ "<leader>xQ", P("qflist"), "Quickfix list" },
	{ "<leader>cs", P("lsp_symbols"), "Symbols" },
	{ "<leader>gs", P("git_status"), "Status" },
	{ "<leader>gl", P("git_log"), "Log" },
	{ "<leader>gf", P("git_log_file"), "File history" },
	{ "<leader>gi", P("gh_issue"), "GitHub issues (open)" },
	{ "<leader>gI", P("gh_issue", { state = "all" }), "GitHub issues (all)" },
	{ "<leader>gp", P("gh_pr"), "GitHub pull requests (open)" },
	{ "<leader>gP", P("gh_pr", { state = "all" }), "GitHub pull requests (all)" },
}) do
	map(k[4] or "n", k[1], k[2], { desc = k[3] })
end
map("n", "<leader>gb", function()
	Snacks.git.blame_line()
end, { desc = "Blame line" })
map("n", "<leader>zn", function()
	Snacks.zen()
end, { desc = "Zen mode" })
map("n", "<leader>un", function()
	Snacks.notifier.hide()
end, { desc = "Dismiss notifications" })
map("n", "<leader>uh", function()
	Snacks.notifier.show_history()
end, { desc = "Notification history" })
map("n", "<Esc>", function()
	Snacks.notifier.hide()
	vim.cmd.nohlsearch()
	return "<Esc>"
end, { expr = true, desc = "Clear search and notifications" })
