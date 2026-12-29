#!/usr/bin/env bats
# nvim's desktop colours: built from the theme's palette once, then read from a cache until the
# palette (or the colour scheme) changes; the statusline on a solid background.

setup() {
	command -v nvim >/dev/null || skip "nvim not installed"
	export XDG_CONFIG_HOME="$BATS_TEST_DIRNAME/../.config"
	export XDG_STATE_HOME="$BATS_TEST_TMPDIR/state" XDG_CACHE_HOME="$BATS_TEST_TMPDIR/cache"
	mkdir -p "$XDG_STATE_HOME/desktop/theme"
	palette "#112233"
}

# a palette.json with this background, and the rest fixed
palette() {
	cat >"$XDG_STATE_HOME/desktop/theme/palette.json" <<EOF
{"mode": "light", "ui": {"bg": "$1", "surface": "#223344", "selection": "#334455", "fg": "#ddeeff",
 "fg_muted": "#8899aa", "border": "#445566", "primary": "#0055aa", "secondary": "#aa00aa",
 "accent": "#aa5500", "error": "#cc0000", "warning": "#ccaa00", "success": "#00aa00"},
 "ansi": {"c6": "#00aaaa", "c9": "#ff5555"}}
EOF
}

# a highlight group's attribute, as #rrggbb
hl() {
	nvim --headless -c "lua io.stdout:write(string.format('#%06x', vim.api.nvim_get_hl(0, { name = '$1', link = false }).$2 or 0))" +qa 2>/dev/null
}

cache() { ls "$XDG_CACHE_HOME"/nvim/desktop-colors*.lua 2>/dev/null; }

@test "first start: the colours from the palette, and a cache of them" {
	[ "$(hl Normal bg)" = "#112233" ]
	[ -n "$(cache)" ]
}

@test "the next start: the same colours, read from the cache" {
	hl Normal bg >/dev/null
	before=$(cache)
	echo '-- marked' >>"$before"
	[ "$(hl Normal bg)" = "#112233" ]
	grep -q "^-- marked" "$before" # read, not rebuilt
}

@test "a new palette: new colours, a new cache" {
	hl Normal bg >/dev/null
	palette "#445566"
	[ "$(hl Normal bg)" = "#445566" ]
	[ "$(cache | wc -l)" -eq 1 ] # the old one gone
}

@test "the statusline on a solid background (the theme's surface)" {
	[ "$(hl StatusLine bg)" = "#223344" ]
	[ "$(hl StatusLineFile bg)" = "#223344" ]
	[ "$(hl StatusLineError bg)" = "#223344" ]
}

@test "code in the theme's syntax colours: return as a keyword (not red), brackets as punctuation, comments italic" {
	python3 - "$XDG_STATE_HOME/desktop/theme/palette.json" <<'PY'
import json, sys
p = json.load(open(sys.argv[1]))
p["syntax"] = {"keyword": {"fg": "#7a00aa", "italic": True}, "return": {"fg": "#7a00aa", "italic": True},
               "function": {"fg": "#0000cc", "italic": False}, "punctuation": {"fg": "#555555", "italic": False},
               "comment": {"fg": "#666666", "italic": True}, "variable": {"fg": "#111111", "italic": False}}
json.dump(p, open(sys.argv[1], "w"))
PY
	[ "$(hl @keyword.return fg)" = "#7a00aa" ]
	[ "$(hl @punctuation.bracket fg)" = "#555555" ]
	[ "$(hl @function.call fg)" = "#0000cc" ]
	[ "$(hl @variable fg)" = "#111111" ]
	nvim --headless -c "lua io.stdout:write(tostring(vim.api.nvim_get_hl(0, { name = 'Comment', link = false }).italic))" +qa 2>/dev/null | grep -qx true
}
