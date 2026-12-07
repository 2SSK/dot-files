import QtQuick
import qs
import qs.widgets

// One setting: its name and a line about it on the left, the control on the right.
Rectangle {
	id: root

	property string label
	property string hint
	default property alias control: slot.data

	width: parent?.width ?? 0
	height: Math.max(56, text.implicitHeight + 24, slot.childrenRect.height + 20)
	radius: Theme.radiusCard
	color: Qt.alpha(Theme.surface, 0.55)

	Column {
		id: text

		anchors.left: parent.left
		anchors.leftMargin: 16
		anchors.right: slot.left
		anchors.rightMargin: 16
		anchors.verticalCenter: parent.verticalCenter
		spacing: 4

		UiText {
			text: root.label
			font.weight: Theme.weight(Font.Medium)
		}

		UiText {
			width: parent.width
			visible: root.hint !== ""
			text: root.hint
			wrapMode: Text.Wrap
			color: Theme.fgMuted
			font.pixelSize: Theme.textLabel
		}
	}

	Item {
		id: slot

		anchors.right: parent.right
		anchors.rightMargin: 16
		anchors.verticalCenter: parent.verticalCenter
		width: childrenRect.width
		height: childrenRect.height
	}
}
