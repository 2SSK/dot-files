# dot-files

My Arch Linux desktop: **sway (swayfx)** with a [Quickshell](https://quickshell.org) desktop shell,
and a minimal **i3** (polybar, rofi, dunst) on the same keys, with one theme that colours everything.

![The desktop: Neovim and git log under the bar, in the frame](docs/screens/desktop.webp?v=2026-12-29)

| | |
|:---:|:---:|
| ![The bar and frame](docs/screens/desktop-static.webp?v=2026-12-29) The bar, carried on round the screen as a frame | ![The control center](docs/screens/control-center.webp?v=2026-12-29) The control center, one shape with the bar |
| ![Launcher](docs/screens/launcher.webp?v=2026-12-29) Launcher | ![File search](docs/screens/files.webp?v=2026-12-29) Files, as Nautilus finds them; the ones you pick come first |
| ![Emoji](docs/screens/emoji.webp?v=2026-12-29) Emoji | ![Wallpapers](docs/screens/wallpapers.webp?v=2026-12-29) Wallpapers |
| ![Themes](docs/screens/themes.webp?v=2026-12-29) Themes | ![Screenshot and recording](docs/screens/capture.webp?v=2026-12-29) Screenshot and recording |
| ![Settings](docs/screens/settings.webp?v=2026-12-29) Settings | ![Bar at the bottom](docs/screens/bar-bottom.webp?v=2026-12-29) The bar, full width at the bottom |
| ![A light theme](docs/screens/light-theme.webp?v=2026-12-29) Ink, a light theme to code in | ![Keys](docs/screens/keys.webp?v=2026-12-29) Every key, searchable |

- **Desktop shell** on sway (`qs -c desktop`): a bar per screen (full width, workspace chips, CPU and
  memory, carried on round the screen as a thin frame), control center (Wi-Fi, Bluetooth, power profiles, media, calendar),
  launcher, clipboard history, notifications, screenshots and recording, wallpapers, lock screen
  and settings ([docs/desktop-shell.md](docs/desktop-shell.md)).
- **Minimal i3**: polybar, rofi menus for everything (clipboard, capture, wallpapers, themes,
  power, notifications), dunst and a light picom ([docs/i3.md](docs/i3.md)).
- **Notes and to-dos**: the shell's pages on sway; on i3, Markdown files behind rofi menus
  ([docs/notes.md](docs/notes.md)).
- **One theme**: pick a palette (8 families, dark and light) and kitty, foot, nvim, tmux, GTK, Qt,
  i3/sway, the shell, polybar, rofi, dunst, the login screen and the boot menu follow it live.
- **Terminal**: zsh, tmux (sessions restored at login), Neovim with LSP and Copilot, yazi.
- **System**: TLP power profiles and an 80% charge limit, zram and systemd-oomd, Timeshift
  snapshots, a minimal themed boot menu (GRUB) and login screen (SDDM).

## Install

Runs on **Arch** (and derivatives such as EndeavourOS) and **Fedora 43+**. `setup.sh` checks
this before changing anything.

```sh
git clone https://github.com/2SSK/dot-files ~/dot-files
cd ~/dot-files
./setup.sh   # asks first: packages, shell plugins, links into ~, the theme, zsh, and the system
             # parts (zram, laptop power and lid, Timeshift, boot menu and login screen, VMs, docker)
```

The system parts run as one: `packages/system.sh` sets up everything that applies to the machine
(`--plan` lists it), or name parts to run just those (`packages/system.sh power grub`).

`setup.sh --help` lists its options (`--wm sway|i3|both`, `--dev`, `-y`). Everything is linked
with [GNU Stow](https://www.gnu.org/software/stow/): `stow .` links, `stow -R .` restows,
`stow -D .` unlinks.

## Docs

| | |
|---|---|
| [desktop-shell](docs/desktop-shell.md) | sway's shell: the bar, panels, keys and settings |
| [i3](docs/i3.md) · [notes](docs/notes.md) | the minimal i3 session; notes and to-dos |
| [theme](docs/theme.md) | how a theme is rendered and applied |
| [shell](docs/shell.md) · [tmux](docs/tmux.md) · [nvim](docs/nvim.md) · [emacs](docs/emacs.md) · [git](docs/git.md) | the terminal side |
| [vscodium](docs/vscodium.md) | the GUI editor: minimal, vim keys, the desktop theme |
| [ai](docs/ai.md) · [music](docs/music.md) · [postgres](docs/postgres.md) · [vm](docs/vm.md) | tools |

## License

[MIT](LICENSE)
