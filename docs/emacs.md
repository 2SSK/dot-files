# Emacs

A minimal Emacs beside nvim, to try (after bashbunni's setup, without Doom): `.config/emacs`,
about 170 lines. Vim keys everywhere (evil, evil-collection), finding with vertico, orderless,
consult and marginalia, completion with corfu, code with eglot (LSP) and tree-sitter (both built in;
grammars installed when a language first opens), git with magit, Markdown with markdown-mode, and
org for notes, to-dos and the work log. Colours and fonts come from the desktop theme's
`palette.json`, as nvim's (the font collection's monospace for text and code, its interface font
for proportional text), and `theme` recolours a running Emacs; it's see-through in dark mode and opaque in light, as the terminals. Packages
install themselves on the first start into `~/.local/share/emacs/elpa`; backups, history and
`custom.el` go to `~/.local/state/emacs`, so the stowed folder holds only the two config files.

Emacs runs a server, so `emacsclient -c <file>` opens a file in it from a terminal.

## Keys (Space is the leader, as in nvim)

| Key | Does |
| --- | --- |
| `SPC f f` / `SPC f r` | Files in the project / recent files |
| `SPC f s` / `SPC f c` | Grep the project (ripgrep) / the word under the cursor |
| `SPC f b` / `SPC /` | Buffers / search in this buffer |
| `SPC e e` / `SPC e n` | The folder of this file (dired) / this config |
| `SPC x x` / `SPC c s` | Diagnostics / symbols |
| `SPC c a` / `SPC c r` | Code actions / rename (LSP) |
| `SPC g s` / `SPC g l` / `SPC g f` / `SPC g b` | Git: status (magit), log, this file's history, blame |
| `SPC w` / `SPC q` / `SPC t t` | Save / close the buffer / a terminal |
| `SPC f o` / `SPC p p` | Open any file or folder by path / switch project |
| `SPC s v` / `SPC s h` / `SPC s e` / `SPC s x` | Split side by side / stacked / even them out / close one (as nvim) |
| `Ctrl+h/j/k/l` / `Ctrl+arrows` | Move between splits / resize them (as nvim; help is `F1`) |
| `jk` | Leave Insert (as nvim) |
| `SPC o c` | Capture: `t` a to-do (`inbox.org`), `l` a work-log entry, `n` a note (`notes.org`) |
| `SPC o l` | Add to today's work log (`worklog.org`, under today's date, timestamped) |
| `SPC o a` / `SPC o i` / `SPC o f` | The agenda (every org file's to-dos and dates) / the inbox / an org file |

Which keys follow a prefix shows after a moment (which-key).

## Org

Notes, to-dos and the work log live in `~/org`, out of the repo. To-dos go
TODO → DOING → WAITING → DONE (or CANCELLED); done ones get the time they were done. In org files
the Vim keys work as elsewhere (evil-org): `t` cycles a to-do's state, Tab folds a heading.
