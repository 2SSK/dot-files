-- Plugins, with Neovim's own manager (vim.pack): :lua vim.pack.update() to update, versions
-- pinned in nvim-pack-lock.json beside init.lua
local function gh(repo)
	return "https://github.com/" .. repo
end
local map = vim.keymap.set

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

-- Run once, right after startup (what lazy.nvim calls VeryLazy): for what the first screen
-- doesn't need
local function later(fn)
	vim.schedule(fn)
end
-- Run once, on the first buffer of one of these filetypes
local function on_filetype(filetypes, fn)
	vim.api.nvim_create_autocmd("FileType", { pattern = filetypes, once = true, callback = fn })
end

-- Treesitter parsers: installed with the plugin and on its updates, not checked on every start
local parsers = {
	"bash", "c", "cpp", "css", "diff", "dockerfile", "go", "gomod", "gosum", "html", "javascript",
	"json", "lua", "luadoc", "make", "markdown", "markdown_inline", "prisma", "python", "query",
	"regex", "sql", "toml", "tsx", "typescript", "vim", "vimdoc", "yaml",
}
vim.api.nvim_create_autocmd("PackChanged", { -- before vim.pack.add, so it also runs on install
	group = vim.api.nvim_create_augroup("pack-hooks", { clear = true }),
	callback = function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if name == "nvim-treesitter" and (kind == "install" or kind == "update") then
			if not ev.data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			require("nvim-treesitter").install(parsers)
			if kind == "update" then
				vim.cmd("TSUpdate")
			end
		end
	end,
})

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
-- Installed, but loaded (:packadd) only when first needed, below
vim.pack.add({
	gh("sindrets/diffview.nvim"),
	gh("MeanderingProgrammer/render-markdown.nvim"),
}, { confirm = false, load = function() end }) -- not even on the runtimepath yet

-- mini: icons now (tabline, oil, pickers); text objects, pairs, surround, move, git diff signs and
-- todo/hex highlights right after startup
later(function()
	local ai = require("mini.ai")
	ai.setup({
		custom_textobjects = {
			f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
			c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
		},
	})
	require("mini.indentscope").setup({
		draw = { delay = 0, animation = require("mini.indentscope").gen_animation.none() },
	})
	require("mini.pairs").setup()
	require("mini.surround").setup()
	require("mini.move").setup() -- Alt+h/j/k/l moves the line or selection
	require("mini.diff").setup()
	map("n", "<leader>gd", function()
		MiniDiff.toggle_overlay(0)
	end, { desc = "Diff overlay" })
	local hipatterns = require("mini.hipatterns")
	local function word(w)
		return "%f[%w]()" .. w .. "()%f[%W]"
	end
	hipatterns.setup({
		highlighters = {
			fixme = { pattern = word("FIXME"), group = "MiniHipatternsFixme" },
			hack = { pattern = word("HACK"), group = "MiniHipatternsHack" },
			todo = { pattern = word("TODO"), group = "MiniHipatternsTodo" },
			note = { pattern = word("NOTE"), group = "MiniHipatternsNote" },
			hex_color = hipatterns.gen_highlighter.hex_color(),
		},
	})
	local todo = [[\v<(TODO|FIXME|HACK|NOTE|WARN|PERF)>]]
	map("n", "]t", function()
		vim.fn.search(todo)
	end, { desc = "Next todo comment" })
	map("n", "[t", function()
		vim.fn.search(todo, "b")
	end, { desc = "Previous todo comment" })
end)
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

-- Treesitter: highlighting and indentation per buffer, when a parser is installed
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
	callback = function(ev)
		if pcall(vim.treesitter.start, ev.buf) then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})

-- snacks: picker, notifications, input, dashboard, zen
require("snacks").setup({
	-- the default sections without "startup", which reads lazy.nvim's stats (not used here); a crash
	-- there left the status and tab bars hidden
	dashboard = { enabled = true, sections = { { section = "header" }, { section = "keys", gap = 1, padding = 1 } } },
	input = { enabled = true },
	notifier = { enabled = true },
	zen = { enabled = true },
	picker = {
		reverse = false,
		layout = { preset = "ivy", layout = { height = 0.7 } },
		sources = {
			files = {
				layout = { preview = false },
				hidden = true,
				ignored = true,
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

-- which-key: the keys that can follow a prefix, after a pause; Space ? those of this buffer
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

-- oil: the file explorer (- parent directory, Space - or Space e e floating)
require("oil").setup({
	columns = { "icon" },
	keymaps = { ["<C-h>"] = false, ["<M-h>"] = "actions.select_split" },
	view_options = { show_hidden = true },
	float = { border = "rounded" },
	preview = { border = "rounded" },
})
map("n", "-", "<cmd>Oil<CR>", { desc = "Parent directory" })
map("n", "<leader>-", require("oil").toggle_float, { desc = "Parent directory (float)" })
map("n", "<leader>ee", require("oil").toggle_float, { desc = "File explorer" })

-- blink.cmp: the completion menu (with snippets), set up on first insert or command line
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

on_filetype("lua", function()
	require("lazydev").setup({ library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } } })
end)

-- conform: one formatter per language, on save; the language server's where none is listed
-- (prisma)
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

-- diffview: merge conflicts as ours | result | theirs, the result editable in the middle
later(function()
	vim.cmd.packadd("diffview.nvim")
	require("diffview").setup({ view = { merge_tool = { layout = "diff3_horizontal" } } })
end)
map("n", "<leader>gm", function()
	vim.cmd(require("diffview.lib").get_current_view() and "DiffviewClose" or "DiffviewOpen")
end, { desc = "Merge / diff view (toggle)" })

on_filetype("markdown", function()
	vim.cmd.packadd("render-markdown.nvim")
	require("render-markdown").setup({})
end)

-- silicon: screenshot of the selection, in the desktop theme's colours
local silicon_theme = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/desktop/theme/silicon.tmTheme"
local function silicon_background()
	local theme = require("config.theme").read()
	return theme and theme.palette.base00 or nil
end
local silicon_ready = false
map("x", "<leader>ss", function()
	local silicon = require("nvim-silicon")
	if not silicon_ready then
		silicon_ready = true
		silicon.setup({
			font = "JetBrains Mono Nerd Font=34;Noto Color Emoji=34",
			theme = silicon_theme,
			window_title = function()
				return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":t")
			end,
		})
	end
	silicon.shoot(vim.tbl_extend("force", silicon.options, { background = silicon_background() }))
end, { desc = "Screenshot selection" })
