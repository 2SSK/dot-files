# Neovim

nvim is the main editor; vim (`~/.vimrc`) is a light fallback with the same basic keys. Both
follow the desktop theme live with a transparent background: run `theme set <family>` and
every open nvim and vim switches.

The config is small on purpose: Neovim's own plugin manager (`vim.pack`), statusline, tabline,
folds and sessions; plugins only where they add a lot. It needs Neovim 0.13+.

## Layout

| Path | Purpose |
| --- | --- |
| `~/.config/nvim/init.lua` | Loads `core`, the plugins, the language servers, then the theme |
| `lua/core/options.lua`, `keymaps.lua`, `terminal.lua` | Options and keys (no plugins needed) |
| `lua/core/ui.lua` | Statusline, tabline and folds |
| `lua/core/sessions.lua` | Per-directory sessions (`mksession`) |
| `lua/core/preview.lua` | Markdown / HTML preview in the browser |
| `lua/config/plugins/init.lua` | Every plugin (`vim.pack.add`), then each one's module |
| `lua/config/plugins/*.lua` | One setup per plugin or concern: `mini`, `snacks`, `oil`, `completion`, `format`, `git`, … |
| `lua/config/lsp.lua` | Language servers, diagnostics, LSP keys, Mason |
| `lua/config/theme.lua`, `colors/desktop.lua` | Desktop theme: palette → mini.base16, transparency, live reload |
| `plugin/floatterminal.lua` | Floating terminal |
| `nvim-pack-lock.json` | Pinned plugin versions |
| `~/.vimrc`, `~/.vim/colors/desktop.vim` | vim: options, keys, netrw; the theme's colours |

Both build their colorscheme `desktop` from the theme's `palette.json`
(`~/.local/state/desktop/theme/`): nvim as base16, reloaded on SIGUSR1 from `theme`; vim checks the
file once a second.

### Plugins

mini.nvim (text objects, pairs, surround, move, git diff signs, highlights, icons), snacks.nvim
(pickers, explorer sidebar, notifications, input, dashboard, zen), oil.nvim, blink.cmp with friendly-snippets,
nvim-lspconfig, mason.nvim, lazydev.nvim, conform.nvim, nvim-treesitter (+ textobjects),
diffview.nvim, which-key.nvim, render-markdown.nvim, vim-tmux-navigator, nvim-silicon.

`vim.pack` loads everything at startup, so what the first screen doesn't need is set up right after
it (`later()` in `plugins/util.lua`, like lazy.nvim's VeryLazy) or on its filetype; diffview and
render-markdown aren't even on the runtimepath until then. Startup is about 160 ms.

`:lua vim.pack.update()` updates the plugins: review the changes, `:w` to apply (`:q` to cancel),
then commit `nvim-pack-lock.json`. In a read-only checkout (the test VM's share) the lockfile is
copied to the state dir.

## Look

- Colours from the desktop palette; transparent background. Built once per palette and saved in
  `~/.cache/nvim/desktop-colors-*.lua`; later starts read that. Lua modules are byte-compiled and
  cached (`vim.loader`).
- Every floating window has rounded borders (`winborder`).
- Statusline: file icon and path, `[+]` when unsaved; diagnostics and `line/lines` on
  the right, on one solid background (the theme's surface). The mode shows in the command line, as in Vim.
- Tabline (with 2+ open files): icon and name per file, the current one bold in the theme's colour;
  `tab n/N` on the right with 2+ tabs.
- Only the indent line of the scope under the cursor is drawn; folds show an arrow in the fold
  column.
- Notifications as pop-ups, prompts in floating windows, a start dashboard.

## Features

**Finding** (snacks picker, ivy layout at the bottom, 70% of the screen)
- Files (dotfiles included; gitignored files and junk left out), recent files, live grep with glob
  filters (`pattern -- -g *.lua`), word under cursor, buffers, TODOs, help, lines in the buffer.
- Explorer: a file tree in a sidebar on the right (`Space e e` toggles; `a` add, `d` delete, `r`
  rename, `H` hidden, `I` gitignored); oil (`-`, floating with `Space -`) edits a directory like a
  buffer.

**Editing**
- Completion menu (blink.cmp): LSP, paths, snippets (friendly-snippets), buffer words, with docs.
- Auto pairs, surround (`sa` add, `sd` delete, `sr` replace), move lines with `Alt+h/j/k/l`.
- Text objects: `af`/`if` function, `ac`/`ic` class, `aa`/`ia` argument, quotes and brackets
  (mini.ai).
- TODO/FIXME/HACK/NOTE highlighted; hex colours shown in their colour.
- Folds from the language server where it has them, else treesitter; all open to start.

**Code**
- Language servers: Go (`gopls`), C/C++ (`clangd`), TS/JS (`ts_ls`), Bash (`bashls`), YAML
  (`yamlls`), Python (`pyright`), Prisma (`prismals`), Lua (`lua_ls`, for this config). Each starts
  only if its program is installed: gopls, clangd and typescript-language-server from the system,
  the rest from Mason (`:MasonEnsure` installs them).
- Format on save, one formatter per language:

  | Language | Formatter |
  | --- | --- |
  | Go | gofmt |
  | C, C++ | clang-format |
  | JS, TS, JSON, YAML, CSS, HTML, Markdown, GraphQL | prettier |
  | Bash | shfmt (tabs, or the project's `.editorconfig`) |
  | Python | ruff |
  | Lua | stylua |
  | Prisma, anything else | the language server |

- Treesitter highlighting and indentation for 28 languages.

**Git**
- Changed lines in the sign column; inline diff overlay.
- Status, log and file history pickers; blame for the current line; GitHub issues and PRs.
- Merge conflicts in diffview: ours | result | theirs, the result editable in the middle.

**Workflow**
- Splits, tabs, a terminal below or floating; `Ctrl+h/j/k/l` crosses nvim splits and tmux panes.
- Per-project sessions, zen mode, markdown rendered in place plus a browser preview.
- Code screenshots of a selection in the theme's colours (saved to the current directory).

## Keys

Leader is `Space`. Press it and wait to see every group (which-key); `Space ?` lists the
keys of the current buffer.

### Everyday

| Key | Action |
| --- | --- |
| `jk` | Leave insert mode (also in the terminal) |
| `Esc` | Clear the search highlight and notifications |
| `Space w` / `q` / `Q` | Save / quit / quit all |
| `-` / `Space -` | Parent directory in oil / in a float |
| `Ctrl+h/j/k/l` | Move between splits and tmux panes |
| `Alt+h/j/k/l` | Move the line or selection |
| `]t` / `[t` | Next / previous TODO |
| `za` / `zR` / `zM` | Toggle a fold / open all / close all |

### Find `Space f`, explorer `Space e`

| Key | Action |
| --- | --- |
| `ff` / `fr` | Files / recent files |
| `fs` / `fc` | Grep / grep the word under the cursor |
| `fb` / `ft` / `fh` | Buffers / TODOs / help |
| `Space /` | Lines in this buffer |
| `ee` / `en` | File tree sidebar (toggle) / nvim config files |

In a picker: type to filter, `Ctrl+j/k` or arrows to move, `Enter` open, `Ctrl+v` / `Ctrl+s`
open in a vertical / horizontal split, `Tab` select several, `Esc` close.

### Code `Space c`, lists `Space x`

| Key | Action |
| --- | --- |
| `gd` / `gD` / `gR` / `gi` / `gt` | Definition / declaration / references / implementation / type |
| `K` | Hover docs |
| `[d` / `]d` | Previous / next diagnostic |
| `ca` / `cr` | Code action / rename |
| `cf` | Format (file or selection) |
| `xd` / `cs` | Line diagnostics / symbols |
| `cR` / `cx` | Restart LSP / run `./run.sh` on this file |
| `xx` / `xX` | Diagnostics / this buffer's diagnostics |
| `xL` / `xQ` | Location list / quickfix list |

### Git `Space g`

| Key | Action |
| --- | --- |
| `gs` / `gl` / `gf` | Status / log / this file's history |
| `gb` / `gd` | Blame line / diff overlay |
| `gi` / `gI` | GitHub issues: open / all |
| `gp` / `gP` | Pull requests: open / all |
| `gm` | Merge / diff view (diffview), toggle |

In diffview's merge view: `]x` / `[x` next / previous conflict; `Space co` / `ct` / `cb` / `ca`
keep ours / theirs / base / all, `dx` none; `Space cO` / `cT` / `cA`, `dX` for the whole file;
`g Ctrl+x` cycles the layouts.

### Insert mode

| Key | Action |
| --- | --- |
| `Tab` | Jump to the snippet's next field |
| `Ctrl+Space` | Open the completion menu |
| `Ctrl+j/k`, `Enter`, `Ctrl+e` | Move, accept, close the menu |
| `Ctrl+b/f` | Scroll the docs |

### Windows `Space s`, tabs `Space t`, UI `Space u`

| Key | Action |
| --- | --- |
| `sv` / `sh` / `se` / `sx` | Split vertically / horizontally, equalise, close |
| `Ctrl+arrows` | Resize the split |
| `to` / `tx` / `tf` | New tab / close tab / this buffer in a new tab |
| `Shift+h` / `Shift+l` | Previous / next tab |
| `tt` / `st` / `Ctrl+t` | Floating terminal / terminal below / terminal on the right |
| `un` / `uh` | Dismiss notifications / notification history |
| `zn` | Zen mode |
| `Sr` / `Ss` | Restore / save the session for this directory |
| `md` | Preview in the browser: markdown rendered (follows your edits), HTML as it is |
| `ss` *(visual)* | Screenshot the selection |

## vim

The same options and most keys as nvim (`jk`, `Space w/q`, splits `Space s…`, tabs
`Space t…`, `Tab` / `Shift+Tab` buffers, `Space e` netrw explorer), no plugins.

## First start on a new machine

nvim installs its plugins on the first start (from `nvim-pack-lock.json`), and the treesitter
parsers with them: `tree-sitter-cli` and a C compiler (both in the `cli` package layer) build them.
Then `:MasonEnsure` installs the Mason tools (bash, YAML, Python, Prisma and Lua servers, prettier,
stylua, ruff). The browser preview needs `cmark-gfm` (also in `cli`).
