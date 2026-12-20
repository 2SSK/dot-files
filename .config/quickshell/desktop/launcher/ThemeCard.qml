pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.widgets

// A theme in the launcher's list, a full-width row: in its own background, its name in its
// own text colour, its five accents as dots, and a tick on the one applied.
Rectangle {
	id: card

	property var colours: ({}) // the theme's ui colours, in the mode shown
	property string name
	property bool applied
	property bool selected
	property bool hovered

	radius: Theme.radiusSmall
	color: card.colours.bg ?? "transparent"
	border.width: card.applied || card.selected ? 2 : 1
	border.color: card.applied ? Theme.primary : card.selected ? Qt.alpha(Theme.fg, 0.6) : Qt.alpha(Theme.border, 0.8)

	UiText {
		id: tick

		x: 12
		anchors.verticalCenter: parent.verticalCenter
		width: 14
		text: card.applied ? "✓" : ""
		color: card.colours.primary ?? Theme.primary
		font.weight: Font.Bold
	}

	UiText {
		anchors.left: tick.right
		anchors.leftMargin: 6
		anchors.right: dots.left
		anchors.rightMargin: 8
		anchors.verticalCenter: parent.verticalCenter
		text: card.name
		elide: Text.ElideRight
		color: card.colours.fg ?? Theme.fg
		font.family: Theme.fontHeading
		font.weight: Font.DemiBold
	}

	Row {
		id: dots

		anchors.right: parent.right
		anchors.rightMargin: 12
		anchors.verticalCenter: parent.verticalCenter
		spacing: 4

		Repeater {
			model: ["primary", "secondary", "accent", "success", "error"]

			delegate: Rectangle {
				required property string modelData

				width: 9
				height: 9
				radius: 5
				color: card.colours[modelData] ?? "transparent"
			}
		}
	}
}
