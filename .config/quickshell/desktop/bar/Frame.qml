import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// The bar carried on round the screen, as OgloTheNerd's frame: a thin band in the bar's colour along
// the other three edges, and the screen inside it rounded at every corner, so the bar, the frame and
// the desktop read as one shape. Under the windows (they keep their gaps) and click-through; Wayland
// only (on i3 the bar draws its own inverse corners).
PanelWindow {
	id: root

	required property ShellScreen modelData
	readonly property int band: 8 // the frame's width along the sides without the bar
	readonly property int radius: Theme.radiusPanel
	// how far in the rounded screen starts from each edge: the bar's edge as deep as the bar (while it
	// shows), the others the band
	readonly property int barInset: Panel.barShown ? Config.bar.size : band
	readonly property int top: Config.position === "top" ? barInset : band
	readonly property int bottom: Config.position === "bottom" ? barInset : band
	readonly property int left: Config.position === "left" ? barInset : band
	readonly property int right: Config.position === "right" ? barInset : band
	readonly property color tint: Theme.bg // solid, as the bar is with it: one colour

	screen: modelData
	anchors.top: true
	anchors.bottom: true
	anchors.left: true
	anchors.right: true
	exclusionMode: ExclusionMode.Ignore // the windows' gaps already leave it room
	WlrLayershell.layer: WlrLayer.Bottom // above the wallpaper, under the windows
	// its own namespace, so SwayFX doesn't blur behind it: in the shell's ("quickshell", blurred for the
	// bar) the whole screen's wallpaper came out blurred through the frame's clear middle
	WlrLayershell.namespace: "desktop-frame"
	color: "transparent"
	mask: Region {} // clicks go through to what's below

	Canvas {
		id: canvas

		anchors.fill: parent
		onPaint: {
			const ctx = getContext("2d");
			ctx.reset();
			ctx.fillStyle = root.tint;
			ctx.fillRect(0, 0, width, height);
			// the screen inside: cut out, its corners rounded
			const x = root.left, y = root.top, w = width - root.left - root.right, h = height - root.top - root.bottom, r = root.radius;
			ctx.globalCompositeOperation = "destination-out";
			ctx.beginPath();
			ctx.moveTo(x + r, y);
			ctx.arcTo(x + w, y, x + w, y + h, r);
			ctx.arcTo(x + w, y + h, x, y + h, r);
			ctx.arcTo(x, y + h, x, y, r);
			ctx.arcTo(x, y, x + w, y, r);
			ctx.closePath();
			ctx.fill();
		}
	}

	onTintChanged: canvas.requestPaint()
	onTopChanged: canvas.requestPaint()
	onBottomChanged: canvas.requestPaint()
	onLeftChanged: canvas.requestPaint()
	onRightChanged: canvas.requestPaint()
	onWidthChanged: canvas.requestPaint()
	onHeightChanged: canvas.requestPaint()
}
