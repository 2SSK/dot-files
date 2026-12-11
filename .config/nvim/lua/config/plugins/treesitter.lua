-- Treesitter: parsers installed with the plugin and on its updates (not checked on every start);
-- highlighting and indentation per buffer, when a parser is installed
local parsers = {
	"bash", "c", "cpp", "css", "diff", "dockerfile", "go", "gomod", "gosum", "html", "javascript",
	"json", "lua", "luadoc", "make", "markdown", "markdown_inline", "prisma", "python", "query",
	"regex", "sql", "toml", "tsx", "typescript", "vim", "vimdoc", "yaml",
}

vim.api.nvim_create_autocmd("PackChanged", {
	group = vim.api.nvim_create_augroup("pack-hooks", { clear = true }),
	callback = function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if name == "nvim-treesitter" and (kind == "install" or kind == "update") then
			if not ev.data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			require("nvim-treesitter").install(parsers)
			if kind == "update" then
				vim.cmd("TSUpdate")
			end
		end
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
	callback = function(ev)
		if pcall(vim.treesitter.start, ev.buf) then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})
