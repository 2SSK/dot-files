local opt = vim.opt

opt.relativenumber = true
opt.number = true

opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.autoindent = true

opt.wrap = true

opt.ignorecase = true
opt.smartcase = true

opt.cursorline = false

opt.termguicolors = true
opt.signcolumn = "yes"

opt.backspace = "indent,eol,start"

opt.clipboard:append("unnamedplus")

opt.splitright = true
opt.splitbelow = true

vim.o.winborder = "rounded" -- every floating window: hover, signature help, diagnostics


-- No remote plugins in Python, Ruby, Perl or Node: skip their providers (Python's alone took
-- ~150 ms at startup)
for _, provider in ipairs({ "python3", "ruby", "perl", "node" }) do
	vim.g["loaded_" .. provider .. "_provider"] = 0
end
