-- Built-in sessions (replacing auto-session), one per working directory, same keys:
-- Space S s saves, Space S r restores
local dir = vim.fn.stdpath("state") .. "/sessions/"
vim.o.sessionoptions = "buffers,curdir,folds,globals,help,tabpages,winsize"

local function session_file()
	return dir .. (vim.fn.getcwd():gsub("/", "%%")) .. ".vim"
end

vim.keymap.set("n", "<leader>Ss", function()
	vim.fn.mkdir(dir, "p")
	vim.cmd("mksession! " .. vim.fn.fnameescape(session_file()))
	vim.notify("Session saved")
end, { desc = "Save session" })

vim.keymap.set("n", "<leader>Sr", function()
	local file = session_file()
	if vim.fn.filereadable(file) == 0 then
		vim.notify("No session for " .. vim.fn.getcwd(), vim.log.levels.WARN)
		return
	end
	vim.cmd("silent! %bwipeout") -- start from a clean slate, as auto-session does
	vim.cmd("source " .. vim.fn.fnameescape(file))
end, { desc = "Restore session" })
