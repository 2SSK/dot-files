#!/usr/bin/env bats
# .local/lib/desktop/bin/shell: which EGL driver the shell gets. A fake qs prints what it was given; fake
# sysfs cards say which GPU the screen hangs off.

setup() {
	bin="$BATS_TEST_TMPDIR/bin" && mkdir -p "$bin"
	# shellcheck disable=SC2016 # expands when the fake runs
	printf '#!/bin/sh\necho "egl=$__EGL_VENDOR_LIBRARY_FILENAMES"\n' >"$bin/qs" && chmod +x "$bin/qs"
	export PATH="$bin:$PATH" DESKTOP_DRM_DIR="$BATS_TEST_TMPDIR/drm" DESKTOP_EGL_DIR="$BATS_TEST_TMPDIR/egl"
	mkdir -p "$DESKTOP_EGL_DIR" && touch "$DESKTOP_EGL_DIR/50_mesa.json"
	unset __EGL_VENDOR_LIBRARY_FILENAMES SWAYSOCK
}

card() { # card <n> <driver> <boot_vga>
	mkdir -p "$DESKTOP_DRM_DIR/card$1/device" "$BATS_TEST_TMPDIR/drivers/$2"
	ln -sfn "$BATS_TEST_TMPDIR/drivers/$2" "$DESKTOP_DRM_DIR/card$1/device/driver"
	echo "$3" >"$DESKTOP_DRM_DIR/card$1/device/boot_vga"
}

@test "screen on Intel, NVIDIA beside it: Mesa only" {
	card 1 nvidia 0 && card 2 i915 1
	run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell"
	[ "$output" = "egl=$DESKTOP_EGL_DIR/50_mesa.json" ]
}

@test "screen on NVIDIA: left to glvnd" {
	card 0 nvidia 1
	run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell"
	[ "$output" = "egl=" ]
}

@test "no Mesa installed: left to glvnd" {
	card 0 amdgpu 1 && rm "$DESKTOP_EGL_DIR/50_mesa.json"
	run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell"
	[ "$output" = "egl=" ]
}

# After a logout the service (Restart=always) keeps restarting with the old session's environment:
# a shell on a dead sway socket sees no workspaces and no focused screen.
sock() { python3 -c 'import socket,sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "$1"; }

@test "a sway socket that's gone: the shell doesn't start" {
	export SWAYSOCK="$BATS_TEST_TMPDIR/gone.sock"
	run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell"
	[ "$status" -ne 0 ] && [[ $output != egl=* ]]
}

@test "a live sway socket, or none (i3): the shell starts" {
	sock "$BATS_TEST_TMPDIR/live.sock"
	SWAYSOCK="$BATS_TEST_TMPDIR/live.sock" run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell"
	[[ $output == egl=* ]]
	unset SWAYSOCK
	run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell"
	[[ $output == egl=* ]]
}

# `shell start`, from sway's startup: restarts a shell another session's socket, starts one otherwise
fake_service() { # fake_service <the running shell's SWAYSOCK>
	printf '#!/bin/sh\ncase "$*" in *MainPID*) echo 42 ;; *) echo "$*" >>"%s/calls" ;; esac\n' "$BATS_TEST_TMPDIR" >"$bin/systemctl"
	chmod +x "$bin/systemctl"
	export DESKTOP_PROC_DIR="$BATS_TEST_TMPDIR/proc" && mkdir -p "$DESKTOP_PROC_DIR/42"
	printf 'PATH=/usr/bin\0SWAYSOCK=%s\0' "$1" >"$DESKTOP_PROC_DIR/42/environ"
}

@test "start: a shell on the old session's socket is restarted" {
	fake_service /run/user/1000/sway-ipc.old.sock
	SWAYSOCK=/run/user/1000/sway-ipc.new.sock run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell" start
	grep -qx -- "--user restart desktop-shell.service" "$BATS_TEST_TMPDIR/calls"
}

@test "start: a shell on this session's socket is left (a config reload)" {
	fake_service /run/user/1000/sway-ipc.same.sock
	SWAYSOCK=/run/user/1000/sway-ipc.same.sock run "$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/shell" start
	grep -qx -- "--user start desktop-shell.service" "$BATS_TEST_TMPDIR/calls"
	! grep -q restart "$BATS_TEST_TMPDIR/calls"
}
