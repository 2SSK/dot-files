-- mini: icons now (tabline, oil, pickers); text objects, pairs, surround, move, git diff signs and
-- todo/hex highlights right after startup
local later = require("config.plugins.util").later
local map = vim.keymap.set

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
