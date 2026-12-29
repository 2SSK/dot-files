-- Follow the desktop theme: colors/desktop.lua builds a base16 scheme from the theme's palette
-- (~/.local/state/desktop/theme/palette.json); `theme` sends SIGUSR1 and every nvim reloads it.
local M = {}

local state = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/desktop/theme/palette.json"
M.path = state

-- { background, palette (base00..base0F), ui (the theme's roles) }, or nil without a theme
function M.read()
	local ok, p = pcall(function()
		return vim.json.decode(table.concat(vim.fn.readfile(state), "\n"))
	end)
	if not ok or type(p) ~= "table" or type(p.ui) ~= "table" then
		return nil
	end
	local u, a = p.ui, p.ansi or {}
	return {
		background = p.mode,
		palette = {
			base00 = u.bg, base01 = u.surface, base02 = u.selection, base03 = u.fg_muted,
			base04 = u.fg_muted, base05 = u.fg, base06 = u.fg, base07 = u.fg,
			base08 = u.error, base09 = u.accent, base0A = u.warning, base0B = u.success,
			base0C = a.c6, base0D = u.primary, base0E = u.secondary, base0F = a.c9,
		},
		ui = u,
		syntax = p.syntax or {}, -- the theme's code colours, tuned by the renderer (role -> { fg, italic })
	}
end

-- The colour scheme's saved highlights (colors/desktop.lua): load() sets them if they're saved for
-- this palette and this colour scheme; save() writes the current ones, dropping older saves.
function M.cache()
	local function read(path)
		local f = io.open(path, "rb")
		if not f then
			return ""
		end
		local text = f:read("*a")
		f:close()
		return text
	end
	local dir = vim.fn.stdpath("cache")
	local source = vim.api.nvim_get_runtime_file("colors/desktop.lua", false)[1] or ""
	local key = vim.fn.sha256(read(state) .. read(source)):sub(1, 16)
	local file = dir .. "/desktop-colors-" .. key .. ".lua"
	local C = {}

	function C.load()
		local chunk = loadfile(file)
		if not chunk then
			return false
		end
		vim.cmd.highlight("clear")
		chunk()
		return true
	end

	function C.save()
		local lines = {
			"-- saved by config/theme.lua: the desktop colour scheme's highlights for one palette",
			"vim.o.background = " .. ("%q"):format(vim.o.background),
			"local h = vim.api.nvim_set_hl",
		}
		for name, spec in pairs(vim.api.nvim_get_hl(0, {})) do
			lines[#lines + 1] = ("h(0, %q, %s)"):format(name, vim.inspect(spec, { newline = "", indent = "" }))
		end
		for i = 0, 15 do
			local color = vim.g["terminal_color_" .. i]
			if color then
				lines[#lines + 1] = ("vim.g.terminal_color_%d = %q"):format(i, color)
			end
		end
		lines[#lines + 1] = 'vim.g.colors_name = "desktop"'
		vim.fn.mkdir(dir, "p")
		for _, old in ipairs(vim.fn.glob(dir .. "/desktop-colors-*.lua", true, true)) do
			os.remove(old)
		end
		vim.fn.writefile(lines, file)
	end

	return C
end

function M.apply()
	if not pcall(vim.cmd.colorscheme, "desktop") then
		vim.cmd.colorscheme("default")
	end
end

function M.setup()
	-- Transparent background in dark mode, so the terminal's opacity shows through; in light mode
	-- the terminal is opaque and nvim keeps the theme's background
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = vim.api.nvim_create_augroup("desktop-theme", { clear = true }),
		callback = function()
			if vim.o.background ~= "dark" then
				return
			end
			for _, group in ipairs({
				"Normal", "NormalNC", "NormalFloat", "FloatBorder", "SignColumn", "FoldColumn", "EndOfBuffer",
				"LineNr", "LineNrAbove", "LineNrBelow", "CursorLineNr", -- the tab and status bars stay solid
				"Pmenu", "PmenuExtra", "PmenuKind", "PmenuSbar", -- completion menu (blink.cmp links here)
			}) do
				local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
				hl.bg = nil
				vim.api.nvim_set_hl(0, group, hl)
			end
		end,
	})
	vim.api.nvim_create_autocmd("Signal", {
		group = "desktop-theme",
		pattern = "SIGUSR1",
		nested = true, -- so :colorscheme fires ColorScheme (transparency above)
		callback = function()
			M.apply()
			vim.cmd.redraw({ bang = true })
		end,
	})
	M.apply()
end

return M
