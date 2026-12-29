#!/usr/bin/env bash
# The README's screenshots (docs/screens), taken in a hidden headless sway at 1920x1200, so nothing
# private shows: the repo's shell (a throwaway copy, with a demo Wi-Fi and Bluetooth name), a demo
# home (files, settings), the repo in the terminals, a wallpaper from ~/Wallpaper-Bank.
#   tests/qs/readme-shots.sh          every shot, Tokyo Night dark and Ink light, as WebP into docs/screens
#   tests/qs/readme-shots.sh <family> <mode> <out dir> <shot...>   some, as PNG (WALL=<image> picks the wallpaper)
# shots: desktop (first: it opens the terminals) empty control launcher files emoji themes wallpapers
#        capture settings keys bottom light
set -uo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
if (($# == 0)); then # all of them, as the README shows them
	tmp=$(mktemp -d)
	WALL=$HOME/Wallpaper-Bank/tokyonight/ocean-dusk-horizon.png "$0" tokyonight dark "$tmp" \
		desktop empty control launcher files emoji themes wallpapers capture settings keys bottom
	WALL=$HOME/Wallpaper-Bank/ink/cliff-forest-dusk.png "$0" ink light "$tmp" light
	for f in "$tmp"/*.png; do magick "$f" -quality 82 "$repo/docs/screens/$(basename "$f" .png).webp"; done
	# the README's links get today's version, or GitHub's image cache keeps showing the old pictures
	sed -i -E "s#(docs/screens/[a-z-]+\.webp)(\?v=[0-9-]+)?\)#\1?v=$(date +%F))#g" "$repo/README.md"
	rm -rf "$tmp"
	exit
fi
family=$1 mode=$2 out=$3
shift 3
D=$(mktemp -d)
H=$D/home
run=$D/run && mkdir -p "$run" && chmod 700 "$run"
export XDG_RUNTIME_DIR=$run
mkdir -p "$out"

# --- a demo home --------------------------------------------------------------------------------
mkdir -p "$H/.config/desktop" "$H/.local/state" "$H/projects/platform/internal/api" "$H/projects/platform/deploy" "$H/Documents" "$H/Pictures"
for f in README.md Makefile go.mod Dockerfile internal/api/server.go internal/api/server_test.go deploy/prometheus-rules.yaml deploy/values.yaml; do
	printf 'demo\n' >"$H/projects/platform/$f"
done
printf 'demo\n' >"$H/Documents/quarterly-report.pdf"
cp "$repo/docs/screens/desktop.webp" "$H/Pictures/desk.webp" 2>/dev/null || true
ln -s "$HOME/Wallpaper-Bank" "$H/Wallpaper-Bank"
cp "$repo/.config/desktop/shell.json" "$H/.config/desktop/shell.json"
ln -s "$repo/.config/i3" "$H/.config/i3" # the keys page reads the keybindings from it
XDG_STATE_HOME=$H/.local/state XDG_CONFIG_HOME=$H/.config python3 "$repo/.local/lib/desktop/theme_render.py" render "$family" "$mode"
state=$H/.local/state/desktop/theme
# the wallpaper: the first of the theme's own folder
wall=${WALL:-$(find -L "$HOME/Wallpaper-Bank/$family" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.webp' \) | sort | head -1)}
ln -s "$wall" "$H/.local/state/desktop/wallpaper"

# --- the shell, a throwaway copy with demo names ---------------------------------------------------
cp -R "$repo/.config/quickshell/desktop" "$D/cfg"
sed -i 's|^\(\treadonly property string network:\).*|\1 "Home Wi-Fi"|' "$D/cfg/services/Connectivity.qml"
sed -i 's|^\(\treadonly property string device:\).*|\1 "Headphones"|' "$D/cfg/services/Connectivity.qml"

# --- sway ----------------------------------------------------------------------------------------
cat >"$D/sway.conf" <<EOF
output HEADLESS-1 resolution 1920x1200 bg $wall fill
include $state/i3.conf
include $state/sway-style.conf
gaps inner 16
gaps outer 0
default_border pixel 2
blur disable
font pango:Inter 11
for_window [title="^Desktop settings\$"] floating enable, resize set 920 640, move position center
EOF
env -u WAYLAND_DISPLAY -u SWAYSOCK -u DISPLAY WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 sway -c "$D/sway.conf" >"$D/sway.log" 2>&1 &
sway_pid=$!
for _ in $(seq 100); do
	sock=$(find "$run" -maxdepth 1 -name 'sway-ipc.*.sock' | head -1)
	disp=$(find "$run" -maxdepth 1 -name 'wayland-[0-9]' -printf '%f\n' | head -1)
	[[ -n $sock && -n $disp ]] && break
	sleep 0.1
done
export SWAYSOCK=$sock WAYLAND_DISPLAY=$disp

qs_env=(env HOME="$H" XDG_CONFIG_HOME="$H/.config" XDG_STATE_HOME="$H/.local/state" QT_QPA_PLATFORM=wayland)
"${qs_env[@]}" dbus-run-session -- qs -p "$D/cfg" >"$D/qs.log" 2>&1 &
sleep 5
ipc() { "${qs_env[@]}" timeout 10 qs -p "$D/cfg" ipc call "$@" >/dev/null 2>&1; }

# --- terminals: the repo, in the theme's kitty --------------------------------------------------
printf 'include %s/kitty.conf\nfont_size 11\nbackground_opacity 1\nwindow_padding_width 12\nconfirm_os_window_close 0\n' "$state" >"$D/kitty.conf"
term() { # <command...>: a kitty with the real nvim config but this theme's palette
	swaymsg -q "exec env XDG_STATE_HOME=$H/.local/state XDG_CACHE_HOME=$D/cache LIBGL_ALWAYS_SOFTWARE=1 kitty -c $D/kitty.conf --directory $repo $*"
}
windows() {
	term nvim .config/quickshell/desktop/bar/BarContent.qml
	sleep 6
	term "bash -c 'git log --oneline --decorate --color=always -45 | cat; sleep 3600'"
	sleep 16 # kitty draws in software here: its first frames come slowly
}
shot() { sleep "${2:-1.5}"; grim "$out/$1.png"; }

for s in "$@"; do
	case $s in
	desktop) windows; shot desktop 2 ;;
	empty) swaymsg -q "workspace 2"; shot desktop-static; swaymsg -q "workspace 1" ;;
	control) ipc control open home; shot control-center 2; ipc control close ;;
	launcher) ipc launcher toggle apps; shot launcher; ipc launcher close ;;
	files) ipc launcher toggle files; shot files 2.5; ipc launcher close ;;
	emoji) ipc launcher toggle emoji; shot emoji; ipc launcher close ;;
	themes) ipc launcher toggle themes; shot themes; ipc launcher close ;;
	wallpapers) ipc wallpaper toggle; shot wallpapers 3; ipc wallpaper toggle ;;
	capture) ipc capture toggle; shot capture; ipc capture toggle ;;
	settings) ipc settings page appearance; shot settings 2; ipc settings toggle ;;
	keys) ipc settings page keys; sleep 1; swaymsg -q '[title="^Desktop settings$"] move position center'; shot keys 2; ipc settings toggle ;;
	light) windows; shot light-theme 2 ;;
	bottom)
		jq '.bar.position = "bottom"' "$H/.config/desktop/shell.json" >"$D/s.json" && mv "$D/s.json" "$H/.config/desktop/shell.json"
		sleep 2; shot bar-bottom 2 ;;
	esac
	sleep 0.8
done
grep -iE 'ReferenceError|TypeError|is not a type' "$D/qs.log" | sort | uniq -c | head -5
kill "$sway_pid" 2>/dev/null; wait 2>/dev/null
rm -rf "$D"
