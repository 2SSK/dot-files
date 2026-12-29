pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.widgets

// A theme in the launcher's list, a full-width row in the shell's own tones (the mockup's): a tick
// and the name, "dark only" / "light only" for a one-mode theme, then the theme's background as a
// swatch and four of its accents as dots. The one in use is the pill; the one picked a shade up.
Rectangle {
	id: card

	property var colours: ({}) // the theme's ui colours, in the mode shown
	property string name
	property string only: "" // "dark" or "light" when the theme has that mode alone
	property bool applied
	property bool selected
	property bool hovered

	readonly property color ink: applied ? Theme.primaryText : Theme.fg

	radius: Theme.radiusSmall
	color: applied ? Theme.primary : selected || hovered ? Theme.overlay : "transparent"

	UiText {
		id: tick

		x: 12
		anchors.verticalCenter: parent.verticalCenter
		width: 16
		text: card.applied ? "✓" : ""
		color: card.ink
		font.weight: Font.Bold
	}

	Row {
		anchors.left: tick.right
		anchors.leftMargin: 4
		anchors.right: dots.left
		anchors.rightMargin: 8
		anchors.verticalCenter: parent.verticalCenter
		spacing: 8

		UiText {
			text: card.name
			elide: Text.ElideRight
			color: card.ink
			font.family: Theme.fontHeading
			font.weight: Font.DemiBold
		}

		UiText {
			visible: card.only !== ""
			anchors.baseline: parent.children[0].baseline
			text: card.only + " only"
			color: card.applied ? Qt.alpha(Theme.primaryText, 0.7) : Theme.fgMuted
			font.pixelSize: Theme.textCaption
		}
	}

	Row {
		id: dots

		anchors.right: parent.right
		anchors.rightMargin: 12
		anchors.verticalCenter: parent.verticalCenter
		spacing: 5

		// the theme's page, so light and dark show at a glance
		Rectangle {
			width: 18
			height: 12
			radius: Theme.radiusTiny
			color: card.colours.bg ?? "transparent"
			border.width: 1
			border.color: Qt.alpha(card.ink, 0.35)
		}

		Repeater {
			model: ["primary", "secondary", "success", "error"]

			delegate: Rectangle {
				required property string modelData

				y: 1 // centred on the 12 px swatch (a Row's repeated child can't anchor: no parent yet)
				width: 10
				height: 10
				radius: 5
				color: card.colours[modelData] ?? "transparent"
			}
		}
	}
}
