import QtQuick
import Quickshell
import qs
import qs.services

// One screen's bar along a whole edge. The window is only as big as the bar, as i3 reserves a dock's
// full window; hidden, it shrinks to a pixel so i3 gives the room back. Where it meets the screen's
// sides it curves in (inverse corners), and a panel hanging from it (the control center, the
// launcher…) meets it as one shape. With the frame on (Frame.qml) the screen's corners are the
// frame's, so these give way to it.
PanelWindow {
	id: bar

	required property ShellScreen modelData

	readonly property string position: Config.position
	readonly property bool vertical: Config.vertical
	readonly property int size: Config.bar.size
	property bool docked: true // the window at full size; false only once the bar has slid away
	// a panel hanging from this bar: the two are one shape, opaque, the bar's edge open where they meet
	readonly property bool attached: Panel.hangingWidth > 0 && !vertical && (Panel.hangingScreen || WindowManager.focusedOutput) === modelData.name

	screen: modelData
	anchors.top: position !== "bottom"
	anchors.bottom: position !== "top"
	anchors.left: position !== "right"
	anchors.right: position !== "left"
	// the inverse corners hang past it, in room the windows still get (the frame draws its own)
	readonly property int corners: Config.frame ? 0 : Theme.radiusCard
	implicitWidth: vertical ? (docked ? size + corners : 1) : 0
	implicitHeight: vertical ? 0 : docked ? size + corners : 1
	exclusiveZone: docked ? size : 1
	color: "transparent"
	// the bar (picom blurs only inside it), or the one-pixel edge while hidden
	mask: Region {
		item: bar.docked ? shape : edge
	}

	MouseArea {
		id: edge

		anchors.fill: parent
		enabled: !bar.docked
		hoverEnabled: true
		onEntered: Panel.peek = true
	}

	// where the bar is, for the panels to hang from
	readonly property rect island: Qt.rect(shape.x + (anchors.right && !anchors.left ? (modelData?.width ?? 0) - width : 0), shape.y + (anchors.bottom && !anchors.top ? (modelData?.height ?? 0) - height : 0), shape.width, shape.height)
	// no screen for a moment as it goes away (a suspend)
	onIslandChanged: if (modelData) Panel.islands = Object.assign({}, Panel.islands, { [modelData.name]: island })
	Component.onCompleted: if (modelData) Panel.islands = Object.assign({}, Panel.islands, { [modelData.name]: island })

	Connections {
		target: Panel

		function onBarShownChanged(): void {
			if (Panel.barShown)
				bar.docked = true;
			else
				undock.restart();
		}
	}

	Timer {
		id: undock

		interval: 280
		onTriggered: if (!Panel.barShown) bar.docked = false
	}

	Rectangle {
		id: shape

		readonly property real away: Panel.barShown ? 0 : (bar.size + 8) * (bar.position === "top" || bar.position === "left" ? -1 : 1)

		opacity: Panel.barShown ? 1 : 0

		Behavior on x {
			enabled: bar.vertical
			NumberAnimation {
				duration: Theme.normal
				easing.type: Theme.curve
			}
		}

		Behavior on y {
			enabled: !bar.vertical
			NumberAnimation {
				duration: Theme.normal
				easing.type: Theme.curve
			}
		}

		Behavior on opacity {
			NumberAnimation {
				duration: Theme.normal
				easing.type: Theme.curve
			}
		}

		width: bar.vertical ? bar.size : bar.modelData?.width ?? 0
		height: bar.vertical ? bar.modelData?.height ?? 0 : bar.size
		// slid by x/y while hiding, not a transform: the window's shape follows geometry
		x: bar.vertical ? away : 0
		y: bar.vertical ? 0 : away
		// opaque with the frame, as the frame is (see-through, the two showed different things behind
		// them and read as two colours), and while a panel hangs from it, as the panel is
		color: Qt.alpha(Theme.bg, Config.frame || bar.attached ? 1 : Config.bar.opacity)

		Behavior on color {
			enabled: !Theme.switching
			ColorAnimation {
				duration: Theme.normal
				easing.type: Theme.curve
			}
		}

		// inverse corners where the bar meets the screen's sides, as round as the windows' (sway's
		// corner_radius), so the screen below it has rounded corners too; the frame draws them when on
		Repeater {
			model: Config.frame ? [] : [0, 1]

			delegate: Canvas {
				id: corner

				required property int modelData
				readonly property int r: Theme.radiusCard
				readonly property bool far: modelData === 1 // the right end, or the bottom one
				property color tint: shape.color

				width: r
				height: r
				x: bar.vertical ? (bar.position === "left" ? shape.width : -r) : far ? shape.width - r : 0
				y: bar.vertical ? (far ? shape.height - r : 0) : bar.position === "top" ? shape.height : -r
				transform: Scale {
					origin.x: corner.r / 2
					origin.y: corner.r / 2
					xScale: (bar.vertical ? bar.position === "right" : corner.far) ? -1 : 1
					yScale: (bar.vertical ? corner.far : bar.position === "bottom") ? -1 : 1
				}

				onTintChanged: requestPaint()
				// drawn for the left end under a top bar: the square, less a quarter circle
				onPaint: {
					const ctx = getContext("2d");
					ctx.reset();
					ctx.fillStyle = tint;
					ctx.beginPath();
					ctx.moveTo(0, 0);
					ctx.lineTo(r, 0);
					ctx.arc(r, r, r, -Math.PI / 2, Math.PI, true);
					ctx.closePath();
					ctx.fill();
				}
			}
		}

		BarContent {
			anchors.fill: parent
			screen: bar.modelData
		}
	}

	Peek {
		bar: bar
		island: shape
	}

	Switcher {
		bar: bar
	}

	Toasts {
		bar: bar
	}

	AlarmCard {
		bar: bar
		island: shape
	}
}
