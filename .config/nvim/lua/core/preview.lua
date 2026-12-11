-- Preview in the browser, no plugin (replacing markdown-preview.nvim), Space m d:
-- an HTML file opens as it is; a markdown file is rendered with cmark-gfm (GitHub-flavoured:
-- tables, task lists, strikethrough, autolinks) to $XDG_RUNTIME_DIR/nvim-preview/, opened,
-- and rendered again as you type; the page reloads itself, keeping its scroll position.
local dir = (vim.env.XDG_RUNTIME_DIR or vim.fn.stdpath("run")) .. "/nvim-preview"

local head = [[<!doctype html>
<html><head><meta charset="utf-8"><title>%s</title><base href="file://%s/">
<style>
:root { color-scheme: light dark; }
body { max-width: 860px; margin: 2rem auto; padding: 0 1.5rem; line-height: 1.6;
  font: 16px/1.6 system-ui, sans-serif; }
pre, code { font-family: ui-monospace, monospace; font-size: 0.9em; }
pre { padding: 1rem; overflow: auto; border-radius: 6px; background: rgba(127,127,127,.12); }
:not(pre) > code { padding: .15em .35em; border-radius: 4px; background: rgba(127,127,127,.15); }
table { border-collapse: collapse; } th, td { border: 1px solid rgba(127,127,127,.4); padding: .35em .8em; }
blockquote { margin: 0; padding-left: 1rem; border-left: 4px solid rgba(127,127,127,.4); opacity: .85; }
img { max-width: 100%%; } h1, h2 { border-bottom: 1px solid rgba(127,127,127,.3); padding-bottom: .3em; }
li:has(> input[type=checkbox]) { list-style: none; margin-left: -1.4em; }
</style>
<script>setInterval(() => { if (!document.hidden) location.reload() }, 1500)</script>
</head><body>
]]

local function render(buf, out, done)
	local src = vim.api.nvim_buf_get_name(buf)
	local lines = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
	local cmd = { "cmark-gfm", "--unsafe", "-e", "table", "-e", "tasklist", "-e", "strikethrough", "-e", "autolink" }
	vim.system(cmd, { stdin = lines, text = true }, function(res)
		if res.code ~= 0 then
			return
		end
		local title = vim.fn.fnamemodify(src, ":t")
		local html = head:format(title, vim.fn.fnamemodify(src, ":p:h")) .. res.stdout .. "</body></html>\n"
		vim.schedule(function()
			vim.fn.writefile(vim.split(html, "\n"), out)
			if done then
				done()
			end
		end)
	end)
end

local function preview()
	local buf = vim.api.nvim_get_current_buf()
	local file = vim.api.nvim_buf_get_name(buf)
	local ft = vim.bo[buf].filetype
	if ft == "html" then
		if vim.bo[buf].modified then
			vim.cmd.write()
		end
		vim.ui.open(file)
	elseif ft == "markdown" then
		if vim.fn.executable("cmark-gfm") == 0 then
			vim.notify("Markdown preview needs cmark-gfm (pacman -S cmark-gfm)", vim.log.levels.WARN)
			return
		end
		vim.fn.mkdir(dir, "p")
		local out = ("%s/%s-%s.html"):format(dir, vim.fn.fnamemodify(file, ":t:r"), vim.fn.sha256(file):sub(1, 8))
		render(buf, out, function()
			vim.ui.open(out)
		end)
		-- keep it current while the buffer is open
		local group = vim.api.nvim_create_augroup("preview-" .. buf, { clear = true })
		vim.api.nvim_create_autocmd({ "TextChanged", "InsertLeave", "BufWritePost" }, {
			group = group,
			buffer = buf,
			callback = function()
				render(buf, out)
			end,
		})
	else
		vim.notify("Preview works for markdown and HTML", vim.log.levels.WARN)
	end
end

vim.keymap.set("n", "<leader>md", preview, { desc = "Preview in browser (markdown / HTML)" })
vim.api.nvim_create_user_command("Preview", preview, { desc = "Preview in browser (markdown / HTML)" })
