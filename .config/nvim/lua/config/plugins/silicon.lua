-- silicon: screenshot of the selection, in the desktop theme's colours
local map = vim.keymap.set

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
