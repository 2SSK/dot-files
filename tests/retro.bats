#!/usr/bin/env bats
# desktop retro: kitty's CRT and TFT shaders on and off. pkill and kitten are fakes recording what
# they're asked (no real kitty is reloaded).

setup() {
	RETRO="$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/retro"
	export CALLS="$BATS_TEST_TMPDIR/calls" XDG_STATE_HOME="$BATS_TEST_TMPDIR/state" XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/run"
	CONF="$XDG_STATE_HOME/desktop/kitty-retro.conf"
	bin="$BATS_TEST_TMPDIR/bin" && mkdir -p "$bin" "$XDG_RUNTIME_DIR" "$XDG_STATE_HOME/desktop/theme"
	echo 'family=rosepine mode=dark' | tr ' ' '\n' >"$XDG_STATE_HOME/desktop/theme/current"
	for tool in pkill kitten; do
		# shellcheck disable=SC2016 # expands when the fake runs
		printf '#!/bin/sh\necho "%s $*" >>"$CALLS"\n' "$tool" >"$bin/$tool"
	done
	chmod +x "$bin"/*
	export PATH="$bin:$PATH"
	# an open kitty's remote-control socket
	python3 -c 'import socket,sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "$XDG_RUNTIME_DIR/kitty-42"
}

@test "on: the theme's retro pipeline and an opaque background, open kittys reloaded" {
	run "$RETRO" on
	[ "$output" = "retro on" ]
	grep -qx "custom_shaders $XDG_STATE_HOME/desktop/theme/kitty-retro.pipeline" "$CONF"
	grep -qx "background_opacity 1" "$CONF"
	grep -qx "pkill -USR1 -u $UID -x kitty" "$CALLS"
	grep -qx "kitten @ --to unix:$XDG_RUNTIME_DIR/kitty-42 set-background-opacity --all 1" "$CALLS"
	[ "$("$RETRO" status)" = on ]
}

@test "off: the file gone, and the theme's see-through background back (dark)" {
	"$RETRO" on
	: >"$CALLS"
	run "$RETRO" off
	[ "$output" = "retro off" ]
	[ ! -e "$CONF" ]
	grep -qx "kitten @ --to unix:$XDG_RUNTIME_DIR/kitty-42 set-background-opacity --all 0.9" "$CALLS"
	[ "$("$RETRO" status)" = off ]
}

@test "toggle flips it; an unknown word is refused" {
	"$RETRO" toggle
	[ -e "$CONF" ]
	"$RETRO" toggle
	[ ! -e "$CONF" ]
	run "$RETRO" sideways
	[ "$status" -eq 2 ]
}

@test "kitty.conf includes the retro file, after the theme (its opacity wins)" {
	local conf="$BATS_TEST_DIRNAME/../.config/kitty/kitty.conf"
	[ "$(grep -n 'theme/kitty.conf' "$conf" | cut -d: -f1)" -lt "$(grep -n 'kitty-retro.conf' "$conf" | cut -d: -f1)" ]
}

@test "on: the desktop's mono font, a size up (16 pt), no font of its own" {
	"$RETRO" on
	grep -qx "font_size 16" "$CONF"
	! grep -q "^font_family\|^bold_font\|Fixedsys" "$CONF"
}
