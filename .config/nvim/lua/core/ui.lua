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

-- Statusline: icon, file and [+] when it has unsaved changes on the left; diagnostics, git branch
-- and line/lines on the right; other windows' plain and muted. The mode shows in the command line.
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
	if win ~= vim.api.nvim_get_current_win() then
		return " " .. name .. (modified and " [+]" or "") .. "%=%l/%L "
	end

	local icon, icon_hl = icon_for(vim.fn.fnamemodify(path, ":t"))
	local left = " " .. hl(icon_hl, icon .. " ") .. hl("StatusLineFile", name)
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
	local branch = vim.b[buf].git_branch
	if branch and branch ~= "" then
		right[#right + 1] = hl("StatusLineBranch", "\u{e725} " .. escape(branch))
	end
	right[#right + 1] = hl("StatusLine", "%l/%L")
	return left .. "%<%=" .. table.concat(right, hl("StatusLineSep", "  \u{2502}  ")) .. " "
end
vim.o.laststatus = 2
vim.o.statusline = "%!v:lua.MinimalStatusline()"

-- The branch of the file's directory, kept per buffer (b:git_branch)
local function update_branch(buf)
	if vim.bo[buf].buftype ~= "" then
		return
	end
	local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":p:h")
	if vim.fn.isdirectory(dir) == 0 then
		return
	end
	vim.system({ "git", "-C", dir, "branch", "--show-current" }, { text = true }, function(out)
		vim.schedule(function()
			if vim.api.nvim_buf_is_valid(buf) then
				vim.b[buf].git_branch = out.code == 0 and vim.trim(out.stdout) or ""
				vim.cmd.redrawstatus()
			end
		end)
	end)
end
vim.api.nvim_create_autocmd({ "BufEnter", "FocusGained", "DirChanged" }, {
	group = vim.api.nvim_create_augroup("statusline-branch", { clear = true }),
	callback = function(ev)
		update_branch(ev.buf)
	end,
})

-- Tabline: icon and file name per tab ([+] when unsaved), the current one bold in the theme's
-- colour with its icon coloured, the others muted, thin separators; shown with two or more tabs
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
vim.o.showtabline = 1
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
