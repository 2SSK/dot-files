#!/usr/bin/env bats
# desktop thock: Klack (a fake recording what it's asked) on every keyboard in a fake by-path folder,
# and mechsim packs cut into Klack's layout (a fake curl serving a local pack; ffmpeg for real).

setup() {
	THOCK="$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/thock"
	export CALLS="$BATS_TEST_TMPDIR/calls" HOME="$BATS_TEST_TMPDIR/home"
	export XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state" XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/run" # never the real ones
	export DESKTOP_INPUT_BY_PATH="$BATS_TEST_TMPDIR/by-path"
	bin="$BATS_TEST_TMPDIR/bin" && mkdir -p "$bin" "$DESKTOP_INPUT_BY_PATH" "$XDG_RUNTIME_DIR" "$XDG_DATA_HOME/klack/mechanical"
	# shellcheck disable=SC2016 # expands when the fake runs
	printf '#!/bin/sh\necho "klack $*" >>"$CALLS"\n' >"$bin/klack"
	# the watcher's udevadm monitor: quiet until stopped
	printf '#!/bin/sh\nexec sleep 30\n' >"$bin/udevadm"
	# no real process is looked for or stopped (the machine's own key sounds may be on)
	printf '#!/bin/sh\nexit 1\n' >"$bin/pgrep"
	# shellcheck disable=SC2016
	printf '#!/bin/sh\necho "pkill $*" >>"$CALLS"\n' >"$bin/pkill"
	chmod +x "$bin"/*
	export PATH="$bin:$PATH"
}

teardown() { "$THOCK" off >/dev/null 2>&1 || true; }

keyboard() { touch "$DESKTOP_INPUT_BY_PATH/$1"; }

@test "on: a Klack for each keyboard, the laptop's and a Bluetooth one; mice left alone" {
	keyboard platform-i8042-serio-0-event-kbd
	keyboard bluetooth-c4:b1:41:5e:c8:4d-event-kbd
	keyboard pci-0000:00:15.0-platform-i2c_designware.0-event-mouse
	run "$THOCK" on
	[ "$status" -eq 0 ]
	[ "$output" = "thock on: mechanical, 2 keyboards" ]
	grep -qx "klack -s $XDG_DATA_HOME/klack/mechanical -v 0.7 -d platform-i8042-serio-0-event-kbd -b" "$CALLS"
	grep -qx "klack -s $XDG_DATA_HOME/klack/mechanical -v 0.7 -d bluetooth-c4:b1:41:5e:c8:4d-event-kbd -b" "$CALLS"
	[ "$(wc -l <"$CALLS")" -eq 2 ]
}

@test "on: Cherry MX Blue PBT once it's there, else mechanical; a pack by name or path" {
	keyboard platform-i8042-serio-0-event-kbd
	mkdir -p "$XDG_DATA_HOME/klack/cherrymx-blue-pbt" "$BATS_TEST_TMPDIR/mine"
	"$THOCK" on
	grep -q "klack -s $XDG_DATA_HOME/klack/cherrymx-blue-pbt " "$CALLS"
	"$THOCK" off
	: >"$CALLS"
	"$THOCK" on "$BATS_TEST_TMPDIR/mine"
	grep -q "klack -s $BATS_TEST_TMPDIR/mine " "$CALLS"
	run "$THOCK" on nope
	[ "$status" -eq 1 ]
	[[ $output == *"no pack $XDG_DATA_HOME/klack/nope"* ]]
}

@test "on with no keyboard says so; off stops the watcher and every Klack" {
	run "$THOCK" on
	[ "$status" -eq 1 ]
	[[ $output == *"no keyboard found"* ]]
	keyboard platform-i8042-serio-0-event-kbd
	"$THOCK" on
	for _ in $(seq 50); do
		[ -s "$XDG_RUNTIME_DIR/desktop/thock-watch.pid" ] && break
		sleep 0.05
	done
	pid="$(cat "$XDG_RUNTIME_DIR/desktop/thock-watch.pid")"
	kill -0 "$pid"
	run "$THOCK" off
	[ "$output" = "thock off" ]
	grep -qx "pkill -u $UID -x klack" "$CALLS"
	sleep 0.2
	! kill -0 "$pid" 2>/dev/null
	[ ! -e "$XDG_RUNTIME_DIR/desktop/thock-watch.pid" ]
}

@test "pack: a mechsim pack cut into one sound per key, named as Klack names keys" {
	command -v ffmpeg >/dev/null || skip 'ffmpeg not installed'
	local src="$BATS_TEST_TMPDIR/src/cherrymx-blue-pbt"
	mkdir -p "$src"
	ffmpeg -nostdin -loglevel error -f lavfi -i "sine=frequency=440:duration=2" -c:a libvorbis "$src/sound.ogg"
	# a (30), Enter (28), Up (extended 0xE048), Right Ctrl (extended 0x0E1D), and an unknown code
	echo '{"sound":"sound.ogg","key_define_type":"single","defines":{"30":[100,150],"28":[400,200],"57416":[700,100],"3613":[900,100],"9999":[1000,50]}}' >"$src/config.json"
	# curl -fsSL --max-time N -o <out> <url>: the url's last two parts from $src's folder
	# shellcheck disable=SC2016 # expands when the fake runs
	printf '#!/bin/sh\nfor a; do last=$a; done\nwhile [ "$1" != -o ]; do shift; done\ncp "%s/../${last#*/audio/}" "$2"\n' "$src" >"$bin/curl"
	chmod +x "$bin/curl"
	run "$THOCK" pack cherrymx-blue-pbt
	[ "$status" -eq 0 ]
	local out="$XDG_DATA_HOME/klack/cherrymx-blue-pbt"
	[ "$(ls "$out" | LC_ALL=C sort | tr '\n' ' ')" = "01.wav README.md key_a.wav key_enter.wav key_rightctrl.wav key_up.wav " ]
	duration="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out/key_enter.wav")"
	[[ $duration == 0.2* ]]
	cmp -s "$out/01.wav" "$out/key_a.wav" # keys without their own sound
	run "$THOCK" pack '../etc'
	[ "$status" -eq 2 ]
}

@test "on: the pack picked last is the one plain thock uses; a deleted one falls back" {
	keyboard platform-i8042-serio-0-event-kbd
	export XDG_STATE_HOME="$HOME/.local/state"
	mkdir -p "$XDG_DATA_HOME/klack/cherrymx-brown-abs" "$XDG_DATA_HOME/klack/cherrymx-blue-pbt"
	"$THOCK" on cherrymx-brown-abs
	"$THOCK" off
	: >"$CALLS"
	"$THOCK" on
	grep -q "klack -s $XDG_DATA_HOME/klack/cherrymx-brown-abs " "$CALLS"
	"$THOCK" off
	rm -r "$XDG_DATA_HOME/klack/cherrymx-brown-abs"
	: >"$CALLS"
	"$THOCK" on
	grep -q "klack -s $XDG_DATA_HOME/klack/cherrymx-blue-pbt " "$CALLS"
}

@test "pack: one already here is picked (and switched to while on), no download" {
	keyboard platform-i8042-serio-0-event-kbd
	mkdir -p "$XDG_DATA_HOME/klack/clicky"
	printf '#!/bin/sh\necho "curl $*" >>"$CALLS"\nexit 22\n' >"$BATS_TEST_TMPDIR/bin/curl" && chmod +x "$BATS_TEST_TMPDIR/bin/curl"
	run "$THOCK" pack clicky
	[ "$status" -eq 0 ]
	[[ $output == *"clicky"* ]]
	! grep -q "^curl" "$CALLS"
	[ "$(cat "$HOME/.local/state/desktop/thock-pack")" = clicky ]
}

@test "install: Klack from the private release, through gh; without a signed-in gh it says how" {
	# shellcheck disable=SC2016
	printf '#!/bin/sh\necho "gh $*" >>"$CALLS"\ncase "$1" in auth) exit "${GH_AUTH:-0}" ;; api) echo "echo installer-ran" ;; esac\n' >"$BATS_TEST_TMPDIR/bin/gh"
	chmod +x "$BATS_TEST_TMPDIR/bin/gh"
	run "$THOCK" install
	[ "$status" -eq 0 ]
	[[ $output == *installer-ran* ]]
	grep -q "^gh api repos/2SSK/klack-desktop/contents/install.sh" "$CALLS"
	GH_AUTH=1 run "$THOCK" install
	[ "$status" -eq 1 ]
	[[ $output == *"gh auth login"* ]]
}

@test "pack: a near name (cherry-brown-abs) picks the one pack it fits (cherrymx-brown-abs), no download" {
	mkdir -p "$XDG_DATA_HOME/klack/cherrymx-brown-abs" "$XDG_DATA_HOME/klack/cherrymx-blue-pbt"
	printf '#!/bin/sh\necho "curl $*" >>"$CALLS"\nexit 22\n' >"$BATS_TEST_TMPDIR/bin/curl" && chmod +x "$BATS_TEST_TMPDIR/bin/curl"
	run "$THOCK" pack cherry-brown-abs
	[ "$status" -eq 0 ]
	[[ $output == *"cherrymx-brown-abs"* ]]
	! grep -q "^curl" "$CALLS" 2>/dev/null
	[ "$(cat "$XDG_STATE_HOME/desktop/thock-pack")" = cherrymx-brown-abs ]
}
