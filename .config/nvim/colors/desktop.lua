-- The desktop theme's palette as a base16 colourscheme (applied by config/theme.lua). Built once
-- per palette and saved: later starts set the saved highlights instead of running mini.base16
-- (722 :highlight commands, ~20 ms). The cache's name is a hash of the palette and this file.
local cache = require("config.theme").cache()
if cache.load() then
	return
end
local theme = require("config.theme").read()
if not theme then
	error("no desktop theme rendered yet (run `theme`)")
end
vim.o.background = theme.background
require("mini.base16").setup({
	palette = theme.palette,
	plugins = { default = true },
})

local ui = theme.ui
for group, spec in pairs({
	FloatBorder = { fg = ui.border },
	FloatTitle = { fg = ui.primary, bold = true },
	WinSeparator = { fg = ui.border },
	-- status and tab bars (core/ui.lua): no background, the theme's colours
	StatusLine = { fg = ui.fg },
	StatusLineNC = { fg = ui.fg_muted },
	StatusLineFile = { fg = ui.fg, bold = true },
	StatusLineModified = { fg = ui.warning, bold = true },
	StatusLineSep = { fg = ui.border },
	StatusLineError = { fg = ui.error },
	StatusLineWarn = { fg = ui.warning },
	StatusLineInfo = { fg = ui.primary },
	StatusLineHint = { fg = ui.success },
	TabLine = { fg = ui.fg_muted },
	TabLineSel = { fg = ui.warning, bold = true, italic = true },
	TabLineSep = { fg = ui.border },
	TabLineFill = {},
	-- which-key
	WhichKey = { fg = ui.primary },
	WhichKeyGroup = { fg = ui.accent },
	WhichKeyDesc = { fg = ui.fg },
	WhichKeySeparator = { fg = ui.fg_muted },
	WhichKeyValue = { fg = ui.fg_muted },
	WhichKeyBorder = { fg = ui.border },
	WhichKeyTitle = { fg = ui.primary, bold = true },
}) do
	vim.api.nvim_set_hl(0, group, spec)
end
-- the statusline (core/ui.lua) on one solid background, the theme's surface, as TJ DeVries's
for _, group in ipairs({ "StatusLine", "StatusLineNC", "StatusLineFile", "StatusLineModified", "StatusLineSep",
	"StatusLineError", "StatusLineWarn", "StatusLineInfo", "StatusLineHint" }) do
	local spec = vim.api.nvim_get_hl(0, { name = group })
	spec.bg = ui.surface
	vim.api.nvim_set_hl(0, group, spec)
end
vim.g.colors_name = "desktop"
cache.save()
