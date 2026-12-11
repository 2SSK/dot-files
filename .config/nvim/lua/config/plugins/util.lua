-- Helpers for the plugin modules: when to set a plugin up
local M = {}

-- Run once, right after startup (what lazy.nvim calls VeryLazy): for what the first screen
-- doesn't need
function M.later(fn)
	vim.schedule(fn)
end

-- Run once, on the first buffer of one of these filetypes
function M.on_filetype(filetypes, fn)
	vim.api.nvim_create_autocmd("FileType", { pattern = filetypes, once = true, callback = fn })
end

return M
