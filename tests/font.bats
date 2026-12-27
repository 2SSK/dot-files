#!/usr/bin/env bats
# desktop font: one font collection for the whole desktop. A fake fc-list says which fonts are
# installed; a fake theme records the re-render instead of touching the real desktop.

setup() {
	FONT="$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/font"
	export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/config" CALLS="$BATS_TEST_TMPDIR/calls"
	export INSTALLED="Inter
Inter Display
JetBrainsMono Nerd Font
Geist"
	mkdir -p "$XDG_CONFIG_HOME/desktop" "$BATS_TEST_TMPDIR/bin"
	printf '{\n    "bar": {\n        "frame": true\n    },\n    "fonts": {\n        "scale": 1.15\n    }\n}\n' >"$XDG_CONFIG_HOME/desktop/shell.json"
	# shellcheck disable=SC2016 # expands when the fake runs
	printf '#!/bin/sh\ncase "$*" in *spacing=mono*) printf "%%s\\n" "$MONO" ;; *) printf "%%s\\n" "$INSTALLED" ;; esac\n' >"$BATS_TEST_TMPDIR/bin/fc-list"
	export MONO="JetBrainsMono Nerd Font"
	# shellcheck disable=SC2016
	printf '#!/bin/sh\necho "theme $*" >>"$CALLS"\n[ "$1" = current ] && echo "gruvbox light"\nexit 0\n' >"$BATS_TEST_TMPDIR/bin/theme"
	# shellcheck disable=SC2016
	printf '#!/bin/sh\necho "pkill $*" >>"$CALLS"\n' >"$BATS_TEST_TMPDIR/bin/pkill"
	chmod +x "$BATS_TEST_TMPDIR"/bin/*
	export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

collection() { python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["fonts"].get("collection", ""))' "$XDG_CONFIG_HOME/desktop/shell.json"; }

@test "list: every collection, the current one marked, and what's missing" {
	run "$FONT" list
	[ "$status" -eq 0 ]
	[[ $output == *"* inter"*"Inter + JetBrains Mono"* ]]
	[[ $output == *"  geist"*"missing: GeistMono Nerd Font"* ]]
	[ "$(grep -c '^[* ] ' <<<"$output")" -eq 5 ] # inter, geist, iosevka, ubuntu and 3270
	[[ $output == *"  iosevka"*"missing: Iosevka Aile, Iosevka Nerd Font"* ]]
}

@test "current: the saved collection, inter when none is" {
	run "$FONT" current
	[ "$output" = inter ]
}

@test "set: saves it in shell.json, keeps the rest, renders the current theme again, reloads kitty" {
	export INSTALLED="$INSTALLED
GeistMono Nerd Font"
	run "$FONT" set geist
	[ "$status" -eq 0 ]
	[ "$(collection)" = geist ]
	python3 -c '
import json, sys
c = json.load(open(sys.argv[1]))
assert c["fonts"]["scale"] == 1.15 and c["bar"] == {"frame": True}, c' "$XDG_CONFIG_HOME/desktop/shell.json"
	grep -q '^    "fonts": {' "$XDG_CONFIG_HOME/desktop/shell.json" # four spaces, as the shell writes it
	grep -qx "theme set gruvbox --mode light" "$CALLS"
	grep -qx "pkill -USR1 -x kitty" "$CALLS" # kitty reads its config again: the new font
}

@test "set: a collection whose fonts aren't installed is refused, nothing changed" {
	run "$FONT" set geist
	[ "$status" -eq 1 ]
	[[ $output == *"GeistMono Nerd Font"* && $output == *"otf-geist-mono-nerd"* ]]
	[ -z "$(collection)" ]
	[ ! -e "$CALLS" ]
}

@test "set: an unknown collection or no name is a usage error" {
	run "$FONT" set comic
	[ "$status" -eq 2 ]
	run "$FONT" set
	[ "$status" -eq 2 ]
}

font_of() { python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["fonts"].get(sys.argv[2], ""))' "$XDG_CONFIG_HOME/desktop/shell.json" "$1"; }

@test "families: every installed family once, sorted; mono: the monospaced ones" {
	run "$FONT" families
	[ "$status" -eq 0 ]
	[ "$output" = "$(printf 'Geist\nInter\nInter Display\nJetBrainsMono Nerd Font')" ]
	run "$FONT" families mono
	[ "$output" = "JetBrainsMono Nerd Font" ]
}

@test "ui / mono: any installed family, saved in shell.json, the theme rendered again" {
	run "$FONT" ui "Inter Display"
	[ "$status" -eq 0 ]
	[ "$(font_of ui)" = "Inter Display" ]
	run "$FONT" mono "JetBrainsMono Nerd Font"
	[ "$(font_of mono)" = "JetBrainsMono Nerd Font" ]
	grep -qx "theme set gruvbox --mode light" "$CALLS"
	grep -qx "pkill -USR1 -x kitty" "$CALLS"
}

@test "ui / mono: a family not installed is refused, nothing saved" {
	run "$FONT" ui "Comic Sans MS"
	[ "$status" -eq 1 ]
	[[ $output == *"Comic Sans MS isn't installed"* ]]
	[ -z "$(font_of ui)" ]
	run "$FONT" mono "Inter" # installed, but not monospaced
	[ "$status" -eq 1 ]
	[ -z "$(font_of mono)" ]
}

@test "ui -: back to the collection's font" {
	"$FONT" ui "Inter Display"
	run "$FONT" ui -
	[ "$status" -eq 0 ]
	[ -z "$(font_of ui)" ]
}

@test "save through a link (a stowed shell.json): the link kept, its file updated, written beside it" {
	mkdir -p "$BATS_TEST_TMPDIR/repo"
	mv "$XDG_CONFIG_HOME/desktop/shell.json" "$BATS_TEST_TMPDIR/repo/shell.json"
	ln -s "$BATS_TEST_TMPDIR/repo/shell.json" "$XDG_CONFIG_HOME/desktop/shell.json"
	chmod a-w "$XDG_CONFIG_HOME/desktop" # the link's folder (another disk in the VM) isn't where it writes
	run "$FONT" ui "Inter Display"
	chmod u+w "$XDG_CONFIG_HOME/desktop"
	[ "$status" -eq 0 ]
	[ -L "$XDG_CONFIG_HOME/desktop/shell.json" ]
	[ "$(font_of ui)" = "Inter Display" ]
}
