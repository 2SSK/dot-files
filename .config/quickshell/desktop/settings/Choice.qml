pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.widgets

// Segmented buttons: one of `options` ({ value, label }) is `value`; a click calls picked(value).
Rectangle {
	id: root

	property var options: []
	property var value
	signal picked(var value)

	implicitWidth: row.implicitWidth + 6
	implicitHeight: 34
	radius: Theme.radiusCard
	color: Qt.alpha(Theme.overlay, 0.7)

	Row {
		id: row

		anchors.centerIn: parent
		spacing: 2

		Repeater {
			model: root.options

			delegate: Rectangle {
				id: option

				required property var modelData
				readonly property bool on: root.value === modelData.value

				// whole pixels throughout: a fractional width would shift every option after it
				width: Math.max(64, Math.ceil(label.implicitWidth) + 24)
				height: 28
				radius: Theme.radiusSmall
				color: on ? Theme.primary : hover.hovered ? Qt.alpha(Theme.fg, 0.08) : "transparent"

				Behavior on color {
					enabled: !Theme.switching
					ColorAnimation {
						duration: Theme.quick
						easing.type: Theme.curve
					}
				}

				UiText {
					id: label

					x: Math.round((parent.width - width) / 2)
					y: Math.round((parent.height - height) / 2)
					text: option.modelData.label
					color: option.on ? Theme.primaryText : Theme.fg
					font.weight: Theme.weight(Font.Medium)
				}

				HoverHandler {
					id: hover
				}

				MouseArea {
					anchors.fill: parent
					cursorShape: Qt.PointingHandCursor
					onClicked: root.picked(option.modelData.value)
				}
			}
		}
	}
}
