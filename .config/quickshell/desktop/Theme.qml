pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The active desktop theme's palette (palette.json, rendered by `theme`). A switch swaps the whole
// state directory, so besides watching the file, theme calls `qs -c desktop ipc call theme reload`.
Singleton {
	id: root

	property var palette: ({})
	readonly property var ui: palette.ui ?? ({})

	property color bg: ui.bg ?? "#1a1b26"
	property color surface: ui.surface ?? "#292e42"
	property color overlay: ui.overlay ?? "#3b4261"
	property color fg: ui.fg ?? "#c0caf5"
	property color fgMuted: ui.fg_muted ?? "#737aa2"
	property color primary: ui.primary ?? "#7aa2f7"
	property color primaryText: ui.on_primary ?? "#1a1b26"
	property color border: ui.border ?? "#3b4261"
	property color error: ui.error ?? "#f7768e"
	property color success: ui.success ?? "#9ece6a"
	property color warning: ui.warning ?? "#e0af68"
	property color secondary: ui.secondary ?? "#bb9af7"

	// a theme or mode switch shows in one frame, at once with the terminals and apps (the shell fading
	// over 400 ms showed it behind them, light against dark); while it lands, the colour fades of hovers
	// and presses (Behavior on color, enabled: !Theme.switching) stand aside
	property bool switching: false


	// the desktop's font collection (desktop font set, Settings → Appearance): the one shell.json names,
	// its fonts from the palette's list of them all, so the shell switches as soon as the choice is saved
	// (the apps follow once the theme has rendered it); the interface font for text and the bar, the
	// display font for headings and the clocks
	readonly property var fonts: {
		const chosen = (palette.fonts?.all ?? {})[Config.fonts.collection];
		return chosen ? Object.assign({ collection: Config.fonts.collection }, chosen) : (palette.fonts ?? {});
	}
	readonly property string fontSans: fonts.ui || "Inter"
	readonly property string fontHeading: fonts.display || fontSans
	readonly property string fontMono: fonts.mono || "JetBrainsMono Nerd Font"
	readonly property string fontBar: fontSans
	readonly property int barWeight: weight(Config.fonts.barWeight || Font.DemiBold)
	// Terminess is Terminus, a bitmap font in outlines: sharp only at the sizes it was drawn at, on the
	// pixel grid, and it has only regular and bold. So with it every text goes through size() and
	// weight(): a step up (its letters run small) to the nearest size it has, and bold for anything
	// medium or heavier (its regular strokes are a single pixel); with any other font both leave it be
	readonly property bool pixelFont: fontSans.startsWith("Terminess")
	readonly property var pixelSizes: [12, 14, 16, 18, 20, 22, 24, 28, 32]

	function size(px: real): int {
		if (!pixelFont)
			return px;
		const want = px * 1.15;
		if (want > 32)
			return Math.round(want / 8) * 8;
		return pixelSizes.reduce((a, b) => Math.abs(b - want) < Math.abs(a - want) ? b : a);
	}

	function weight(w: int): int {
		return !pixelFont ? w : w >= Font.Medium ? Font.Bold : Font.Normal;
	}
	// every text asks for vertical hinting, as fontconfig's hintslight gives GTK apps (Qt on Wayland
	// ignores fontconfig): crisp horizontals and baselines without bending the letters sideways, so the
	// spacing stays even (full hinting snapped Inter's stems and widths, unevenly at 12-14 px); a
	// bitmap font wants the full grid
	readonly property int hinting: pixelFont ? Font.PreferFullHinting : Font.PreferVerticalHinting
	// body text a step heavier than regular: Qt blends text linearly (kitty boosts its contrast), so
	// regular strokes at 12-14 px read thin and faint beside the terminal; headings set their own
	readonly property int textWeight: weight(Config.fonts.weight || Font.Medium)
	// Text sizes scale with textScale to match the desktop: the terminal is 14 pt (about 19 px), GTK
	// apps Inter 11 at 125%. The bar's own text follows the bar's height instead.
	readonly property real textScale: Config.fonts.scale ?? 1.15
	// Motion: three speeds and one curve (quick off the mark, settling gently, as macOS moves) for every
	// animation: quick for hovers and presses, normal for fades and panels, slow for the lock and pictures
	readonly property int quick: 120
	readonly property int normal: 220
	readonly property int slow: 400
	readonly property int curve: Easing.OutCubic

	// Shape and space: three corner sizes (controls, cards, panels) and a 4/8 px grid for gaps
	readonly property int radiusSmall: 8 // buttons, chips, fields
	readonly property int radiusCard: 12 // rows, cards, tiles
	readonly property int radiusPanel: 18 // the panels themselves

	readonly property int textCaption: size(px(12))
	readonly property int textLabel: size(px(13))
	readonly property int textBody: size(px(14))

	function px(size: real): int {
		return Math.round(size * textScale);
	}
	readonly property int fontSize: Math.round(Config.bar.size * 0.4) // 16 px at a 40 px bar
	// the bar's own text and icons: the island's as fontSize; the static bar a size up (16 px at its 35)
	readonly property int barFontSize: Config.island ? fontSize : Math.round(Config.bar.size * 0.46)
	// capsules sit this far inside the bar on every side, so their round ends run parallel to the
	// island's: a capsule's radius is the bar's less this gap
	readonly property int barInset: Math.round(Config.bar.size * 0.15)
	readonly property int iconSize: fontSize + 4
	readonly property int barIconSize: barFontSize + 4

	FileView {
		id: file

		path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/desktop/theme/palette.json"
		watchChanges: true
		onFileChanged: reload()
		onLoaded: {
			root.switching = true;
			root.palette = JSON.parse(text());
			settled.restart();
		}
	}

	Timer {
		id: settled

		interval: 60 // a frame or three
		onTriggered: root.switching = false
	}

	IpcHandler {
		target: "theme"

		function reload(): void {
			file.reload();
		}
	}
}
