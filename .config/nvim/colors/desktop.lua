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
-- Code in the theme's own syntax colours (its official scheme's, softened and made readable by the
-- renderer) over base16's fixed table, which put keywords and brackets in the error red: every
-- group a role; text-like roles plain, punctuation dimmed, red left to errors
local syntax = theme.syntax
local roles = {
	comment = { "Comment", "@comment" },
	keyword = { "Keyword", "@keyword", "@keyword.function", "@keyword.type", "@keyword.import", "@keyword.modifier",
		"@keyword.coroutine", "@keyword.operator", "Include", "StorageClass", "Structure", "Typedef", "Define", "PreProc" },
	conditional = { "Statement", "Conditional", "Repeat", "Label", "Exception", "@keyword.conditional",
		"@keyword.conditional.ternary", "@keyword.repeat", "@keyword.exception", "@label" },
	["return"] = { "@keyword.return" },
	["function"] = { "Function", "@function", "@function.macro", "@lsp.type.function" },
	call = { "@function.call" },
	method = { "@function.method", "@function.method.call", "@lsp.type.method" },
	builtin = { "@function.builtin", "@variable.builtin", "@constant.builtin", "@module.builtin" },
	string = { "String", "Character", "@string", "@string.special", "@character" },
	escape = { "SpecialChar", "@string.escape", "@string.regexp", "@character.special" },
	type = { "Type", "@type", "@type.definition", "@constructor", "@lsp.type.type", "@lsp.type.class", "@lsp.type.struct",
		"@lsp.type.interface", "@lsp.type.enum" },
	type_builtin = { "@type.builtin" },
	constant = { "Constant", "@constant", "@constant.macro", "@lsp.type.enumMember" },
	number = { "Number", "Float", "@number", "@number.float" },
	boolean = { "Boolean", "@boolean" },
	operator = { "Operator", "@operator" },
	punctuation = { "Delimiter", "@punctuation", "@punctuation.delimiter", "@punctuation.bracket", "@punctuation.special" },
	variable = { "Identifier", "@variable", "@module", "@lsp.type.variable", "@lsp.type.namespace" },
	parameter = { "@variable.parameter", "@lsp.type.parameter" },
	member = { "@variable.member", "@property", "@field", "@lsp.type.property", "@tag.attribute" },
	tag = { "Tag", "@tag", "@tag.builtin" },
}
for role, groups in pairs(roles) do
	local c = syntax[role]
	if c then
		for _, group in ipairs(groups) do
			vim.api.nvim_set_hl(0, group, { fg = c.fg, italic = c.italic or nil })
		end
	end
end
vim.g.colors_name = "desktop"
cache.save()
