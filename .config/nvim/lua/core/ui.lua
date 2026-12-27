-- Built-in statusline, tabline and folds (replacing lualine, bufferline and nvim-ufo)

-- Statusline and tabline share one look: no background, the theme's colours (colors/desktop.lua),
-- file icons from mini.icons, thin separators
local function hl(group, text)
	return "%#" .. group .. "#" .. text
end
local function escape(text)
	return (text:gsub("%%", "%%%%"))
end
local function icon_for(name)
	if not _G.MiniIcons then
		return "", "StatusLine"
	end
	return MiniIcons.get("file", name)
end

-- Statusline: icon, file and [+] when it has unsaved changes on the left; diagnostics and
-- line/lines on the right, on one solid background (colors/desktop.lua). The mode shows in the
-- command line.

-- the file icon's colour on the statusline's background: a group per icon colour, made once
local on_bar = {}
vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("statusline-icons", { clear = true }),
	callback = function()
		on_bar = {}
	end,
})
local function bar_hl(group)
	if not on_bar[group] then
		local name = "StatusLineIcon" .. group
		vim.api.nvim_set_hl(0, name, {
			fg = vim.api.nvim_get_hl(0, { name = group, link = false }).fg,
			bg = vim.api.nvim_get_hl(0, { name = "StatusLine", link = false }).bg,
		})
		on_bar[group] = name
	end
	return on_bar[group]
end
local diagnostic_parts = {
	{ "StatusLineError", "\u{f057}" },
	{ "StatusLineWarn", "\u{f071}" },
	{ "StatusLineInfo", "\u{f05a}" },
	{ "StatusLineHint", "\u{f0820}" },
}
function _G.MinimalStatusline()
	local win = vim.g.statusline_winid
	local buf = vim.api.nvim_win_get_buf(win)
	local path = vim.api.nvim_buf_get_name(buf)
	local name = escape(path == "" and "[No Name]" or vim.fn.fnamemodify(path, ":~:."))
	local modified = vim.bo[buf].modified
	local icon, icon_hl = icon_for(vim.fn.fnamemodify(path, ":t"))
	local left = hl("StatusLine", " ") .. hl(bar_hl(icon_hl), icon .. " ") .. hl("StatusLineFile", name)
		.. (modified and hl("StatusLineModified", " [+]") or "") .. hl("StatusLine", "%h%r")

	local right = {}
	local counts, diagnostics = vim.diagnostic.count(buf), {}
	for severity, part in ipairs(diagnostic_parts) do
		if (counts[severity] or 0) > 0 then
			diagnostics[#diagnostics + 1] = hl(part[1], part[2] .. " " .. counts[severity])
		end
	end
	if #diagnostics > 0 then
		right[#right + 1] = table.concat(diagnostics, " ")
	end
	right[#right + 1] = hl("StatusLine", "%l/%L")
	return left .. "%<%=" .. table.concat(right, hl("StatusLineSep", "  \u{2502}  ")) .. " "
end
vim.o.laststatus = 2
vim.o.statusline = "%!v:lua.MinimalStatusline()"

-- Tabline: icon and file name per tab ([+] when unsaved), the current one bold in the theme's
-- colour with its icon coloured, the others muted, thin separators; always shown
function _G.MinimalTabline()
	local parts = {}
	local current = vim.fn.tabpagenr()
	for tab = 1, vim.fn.tabpagenr("$") do
		local buf = vim.fn.tabpagebuflist(tab)[vim.fn.tabpagewinnr(tab)]
		local path = vim.api.nvim_buf_get_name(buf):gsub("/+$", "")
		local name = path == "" and "[No Name]" or vim.fn.fnamemodify(path, ":t")
		local icon, icon_hl = icon_for(name)
		local selected = tab == current
		parts[#parts + 1] = ("%%%dT"):format(tab)
			.. hl(selected and icon_hl or "TabLine", " " .. icon .. " ")
			.. hl(selected and "TabLineSel" or "TabLine", escape(name) .. (vim.bo[buf].modified and " [+]" or "") .. " ")
	end
	return table.concat(parts, hl("TabLineSep", " \u{2502} ")) .. "%#TabLineFill#%T"
end
vim.o.showtabline = 2
vim.o.tabline = "%!v:lua.MinimalTabline()"

-- Folds: treesitter by default, the language server's where it offers them (LspAttach in
-- config/lsp.lua); everything open to start, the fold's first line kept highlighted
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldtext = ""
vim.o.foldcolumn = "1"
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
vim.opt.fillchars:append({ fold = " ", foldopen = "\u{f078}", foldclose = "\u{f054}", foldsep = " ", foldinner = " ", eob = " " }) -- foldinner: no level digits
