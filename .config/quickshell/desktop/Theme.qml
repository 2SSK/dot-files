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
	// the theme's shape ([style] in its .toml, defaults in theme_render.py)
	readonly property var style: palette.style ?? ({})
	readonly property bool light: palette.mode === "light"

	// One rule, as OgloTheNerd's shell: the frame, the bar and the panels in one colour (the bar's,
	// level 0); everything on them a shade towards the text (level 1: chips, cards); controls inside
	// those a shade more (level 2). On or active things are a pill in the theme's pill colour.
	property color fg: ui.fg ?? "#c0caf5"
	property color bg: style.bar ?? ui.bg ?? "#1a1b26"
	property color surface: level(1)
	property color overlay: level(2)
	property color fgMuted: ui.fg_muted ?? "#737aa2"
	property color primary: style.pill ?? ui.primary ?? "#7aa2f7"
	property color primaryText: style.on_pill ?? ui.on_primary ?? "#1a1b26"
	// the theme's own accent (focus rings, links), where the pill colour is the text's (ink)
	property color accent: ui.primary ?? primary
	// the windows' own background (terminals, editors): ink's page, lighter than its bar
	property color page: ui.bg ?? bg

	function level(n: int): color {
		return Qt.tint(bg, Qt.alpha(fg, [0, light ? 0.07 : 0.08, light ? 0.13 : 0.14, 0.2][n]));
	}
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
		if (palette.fonts?.own) // the theme's own fonts (retro's 3270, Ubuntu's) win over the collection
			return palette.fonts;
		const chosen = (palette.fonts?.all ?? {})[Config.fonts.collection];
		const base = chosen ? Object.assign({ collection: Config.fonts.collection }, chosen) : Object.assign({}, palette.fonts ?? {});
		// your own picks (Settings → Look, desktop font ui|mono) over the collection's
		if (Config.fonts.ui)
			base.ui = base.display = Config.fonts.ui;
		if (Config.fonts.mono)
			base.mono = Config.fonts.mono;
		return base;
	}
	readonly property string fontSans: fonts.ui || "Inter"
	readonly property string fontHeading: fonts.display || fontSans
	readonly property string fontMono: fonts.mono || "JetBrainsMono Nerd Font"
	// Nerd Font icons (the RAM stick, the distro logo) always from a font that has them: a text font
	// without them (Fixedsys) left Qt to borrow the glyph from any font, distorted
	readonly property string fontIcons: "JetBrainsMono Nerd Font"
	// the bar's text in the monospace font, as OgloTheNerd's bar has it; a theme with its own fonts in
	// its interface font (Ubuntu); the weight the theme's (3270 has no bold)
	readonly property string fontBar: palette.fonts?.own ? fontSans : fontMono
	readonly property int barWeight: style.bar_weight ?? 800
	// every text asks for vertical hinting, as fontconfig's hintslight gives GTK apps (Qt on Wayland
	// ignores fontconfig): crisp horizontals and baselines without bending the letters sideways, so the
	// spacing stays even (full hinting snapped Inter's stems and widths, unevenly at 12-14 px)
	readonly property int hinting: Font.PreferVerticalHinting
	// body text a step heavier than regular: Qt blends text linearly (kitty boosts its contrast), so
	// regular strokes at 12-14 px read thin and faint beside the terminal; headings set their own
	readonly property int textWeight: Config.fonts.weight || Font.Medium
	// Text sizes scale with textScale to match the desktop: the terminal is 14 pt (about 19 px), GTK
	// apps Inter 11 at 125%. The bar's own text follows the bar's height instead.
	readonly property real textScale: (Config.fonts.scale ?? 1.15) * (style.font_scale ?? 1) * (palette.fonts?.ui_scale ?? 1)
	// Motion: three speeds and one curve (quick off the mark, settling gently, as macOS moves) for every
	// animation: quick for hovers and presses, normal for fades and panels, slow for the lock and pictures
	readonly property int quick: 120
	readonly property int normal: 220
	readonly property int slow: 400
	readonly property int curve: Easing.OutCubic

	// Shape: corners shrink as things nest (the theme's radii, 8 / 5 / 2 by default): cards and chips,
	// the controls inside them, the marks inside those; panels and the frame's inner corner round more
	readonly property var radii: style.radii ?? [8, 5, 2]
	readonly property int radiusCard: radii[0] // cards, chips, tiles, rows
	readonly property int radiusSmall: radii[1] // buttons, fields, controls inside a card
	readonly property int radiusTiny: radii[2] // marks inside a control: a segment, a progress fill
	readonly property int radiusPanel: style.panel_radius ?? 18 // the panels
	readonly property int frameWidth: style.frame_width ?? 12
	// the frame's inner corner: the windows' corner plus the gap to them, so the two curves run parallel
	readonly property int frameRadius: style.frame_radius ?? 28

	readonly property int textCaption: px(12)
	readonly property int textLabel: px(13)
	readonly property int textBody: px(14)

	function px(size: real): int {
		return Math.round(size * textScale);
	}
	readonly property int fontSize: Math.round(Config.bar.size * 0.4) // 16 px at a 40 px bar
	// the bar's own text and icons (15 px at a 44 px bar)
	// (in the code font: larger for one drawn small, as fonts.toml's [scale] has it: Fixedsys 19 px)
	readonly property int barFontSize: Math.round(Config.bar.size * 0.35 * (palette.fonts?.mono_scale ?? 1))
	// the bar's chips: level 1, a shade more (level 2) under the pointer
	readonly property color chip: surface
	readonly property color chipHover: overlay
	// the bar's chips sit this far inside it on every side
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
