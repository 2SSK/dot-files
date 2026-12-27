import QtQuick
import QtQuick.Effects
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
	readonly property int band: Theme.frameWidth // the frame's width along the sides without the bar (12)
	readonly property int radius: Theme.frameRadius // concentric with the windows' corners
	// how far in the rounded screen starts from each edge: the bar's edge as deep as the bar (while it
	// shows), the others the band
	readonly property int barInset: Panel.barShown ? Config.bar.size : band
	readonly property int top: Config.position === "top" ? barInset : band
	readonly property int bottom: Config.position === "bottom" ? barInset : band
	readonly property int left: Config.position === "left" ? barInset : band
	readonly property int right: Config.position === "right" ? barInset : band
	readonly property color tint: Theme.bg // solid, as the bar is with it: one colour
	// its shadow on the wallpaper: lighter on a light theme
	readonly property color shadow: Qt.rgba(0, 0, 0, Theme.light ? 0.22 : 0.5)

	screen: modelData
	anchors.top: true
	anchors.bottom: true
	anchors.left: true
	anchors.right: true
	exclusionMode: ExclusionMode.Ignore // the strips below reserve its room
	WlrLayershell.layer: WlrLayer.Bottom // above the wallpaper, under the windows
	// its own namespace, so SwayFX doesn't blur behind it: in the shell's ("quickshell", blurred for the
	// bar) the whole screen's wallpaper came out blurred through the frame's clear middle
	WlrLayershell.namespace: "desktop-frame"
	color: "transparent"
	mask: Region {} // clicks go through to what's below

	// the frame itself, drawn once per change on the CPU: only a fill and a cut-out (a blurred shadow
	// drawn here too took seconds a paint and froze the shell on every theme switch)
	Canvas {
		id: canvas

		anchors.fill: parent
		visible: false // shown through the effect below
		onPaint: {
			const ctx = getContext("2d");
			ctx.reset();
			ctx.fillStyle = root.tint;
			ctx.fillRect(0, 0, width, height);
			// the screen inside: cut out, its corners rounded
			const x = root.left, y = root.top, w = width - root.left - root.right, h = height - root.top - root.bottom, r = root.radius;
			const hole = () => {
				ctx.moveTo(x + r, y);
				ctx.arcTo(x + w, y, x + w, y + h, r);
				ctx.arcTo(x + w, y + h, x, y + h, r);
				ctx.arcTo(x, y + h, x, y, r);
				ctx.arcTo(x, y, x + w, y, r);
				ctx.closePath();
			};
			ctx.globalCompositeOperation = "destination-out";
			ctx.beginPath();
			hole();
			ctx.fill();
			// the frame's shadow, falling inwards onto the wallpaper as a raised bezel's would: the frame
			// drawn again with a blur, clipped to the screen inside, so only its shadow lands there
		}
	}

	// its shadow, on the GPU: falling inwards onto the wallpaper as a raised bezel's would
	MultiEffect {
		anchors.fill: parent
		source: canvas
		shadowEnabled: true
		shadowColor: root.shadow
		shadowBlur: 0.7
		blurMax: 32
		shadowHorizontalOffset: 0
		shadowVerticalOffset: 0
	}

	// The frame's room, kept from the windows as the bar keeps its own: a clear strip along each edge
	// without the bar, as wide as the band, so sway lays windows out inside the frame and its gaps
	// come out even on every side (as OgloTheNerd's frame reserves it)
	component Strip: PanelWindow {
		required property string edge

		screen: root.modelData
		visible: Config.position !== edge
		anchors.top: edge !== "bottom"
		anchors.bottom: edge !== "top"
		anchors.left: edge !== "right"
		anchors.right: edge !== "left"
		implicitWidth: root.band
		implicitHeight: root.band
		exclusiveZone: root.band
		WlrLayershell.layer: WlrLayer.Bottom
		WlrLayershell.namespace: "desktop-frame"
		color: "transparent"
		mask: Region {}
	}

	Strip {
		edge: "top"
	}

	Strip {
		edge: "bottom"
	}

	Strip {
		edge: "left"
	}

	Strip {
		edge: "right"
	}

	onTintChanged: canvas.requestPaint()
	onShadowChanged: canvas.requestPaint()
	onTopChanged: canvas.requestPaint()
	onBottomChanged: canvas.requestPaint()
	onLeftChanged: canvas.requestPaint()
	onRightChanged: canvas.requestPaint()
	onWidthChanged: canvas.requestPaint()
	onHeightChanged: canvas.requestPaint()
}
