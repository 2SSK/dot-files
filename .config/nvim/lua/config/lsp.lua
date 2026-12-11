-- Language servers: configs from nvim-lspconfig, started with vim.lsp.enable. Each one starts only
-- if its binary is installed: from the system (go, clang, node toolchains) or from Mason
-- (:MasonEnsure installs the Mason ones).

-- Mason's bin/ on PATH now (servers start from it); Mason itself (:Mason) right after startup
vim.env.PATH = vim.fn.stdpath("data") .. "/mason/bin:" .. vim.env.PATH
vim.schedule(function()
	require("mason").setup({
		PATH = "skip",
		ui = {
			icons = { package_installed = "✓", package_pending = "➜", package_uninstalled = "✗" },
			border = "rounded",
		},
	})
end)
-- System: gopls (go), clangd and clang-format (clang), typescript-language-server, shfmt
local mason_tools = {
	"bash-language-server", "yaml-language-server", "pyright", "prisma-language-server",
	"lua-language-server", "prettier", "stylua", "ruff",
}
vim.api.nvim_create_user_command("MasonEnsure", function()
	local registry = require("mason-registry")
	registry.refresh(function()
		for _, name in ipairs(mason_tools) do
			local pkg = registry.get_package(name)
			if not pkg:is_installed() then
				vim.notify("Mason: installing " .. name)
				pkg:install()
			end
		end
	end)
end, { desc = "Install the Mason tools this config uses" })

vim.diagnostic.config({
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "\u{f057} ",
			[vim.diagnostic.severity.WARN] = "\u{f071} ",
			[vim.diagnostic.severity.HINT] = "\u{f0820} ",
			[vim.diagnostic.severity.INFO] = "\u{f05a} ",
		},
	},
	underline = true,
	update_in_insert = false,
	virtual_text = true,
})

-- Built in: K hover, [d / ]d diagnostics, grn rename, gra action, grr references
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
	callback = function(ev)
		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
		end
		map("n", "gd", function() Snacks.picker.lsp_definitions() end, "Definition")
		map("n", "gD", vim.lsp.buf.declaration, "Declaration")
		map("n", "gR", function() Snacks.picker.lsp_references() end, "References")
		map("n", "gi", function() Snacks.picker.lsp_implementations() end, "Implementation")
		map("n", "gt", function() Snacks.picker.lsp_type_definitions() end, "Type definition")
		map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
		map("n", "<leader>cr", vim.lsp.buf.rename, "Rename")
		map("n", "<leader>xd", vim.diagnostic.open_float, "Line diagnostics")
		map("n", "<leader>cR", "<cmd>lsp restart<CR>", "Restart LSP")

		-- Folds from the server where it has them (else treesitter's, core/ui.lua)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if client and client:supports_method("textDocument/foldingRange") then
			for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
				vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
			end
		end
	end,
})

local servers = {
	gopls = {},
	clangd = { init_options = { clangdFileStatus = true } },
	ts_ls = {},
	bashls = {},
	yamlls = {},
	pyright = {},
	prismals = {},
	lua_ls = {
		settings = {
			Lua = {
				runtime = { version = "LuaJIT" },
				workspace = { checkThirdParty = false },
				completion = { callSnippet = "Replace" },
				telemetry = { enable = false },
			},
		},
	},
}
for server, config in pairs(servers) do
	if next(config) then
		vim.lsp.config(server, config)
	end
	local cmd = vim.lsp.config[server] and vim.lsp.config[server].cmd
	if type(cmd) ~= "table" or vim.fn.executable(cmd[1]) == 1 then
		vim.lsp.enable(server)
	end
end
