import QtQuick
import qs
import qs.widgets

// One setting: its name and a line about it on the left, the control on the right. A control too wide
// to leave the text room (a choice of four, a long slider) goes on a line of its own below, so the
// text never wraps a word to a line.
Rectangle {
	id: root

	property string label
	property string hint
	default property alias control: slot.data

	readonly property int pad: 16
	// the text needs about this much beside the control
	readonly property bool stacked: width - 2 * pad - slot.width - pad < 220

	width: parent?.width ?? 0
	height: stacked ? text.height + slot.height + 34 : Math.max(56, text.height + 24, slot.height + 20)
	radius: Theme.radiusCard
	color: Qt.alpha(Theme.surface, 0.55)

	Column {
		id: text

		x: root.pad
		y: root.stacked ? 12 : (root.height - height) / 2
		width: root.stacked ? root.width - 2 * root.pad : root.width - 3 * root.pad - slot.width
		spacing: 4

		UiText {
			width: parent.width
			text: root.label
			wrapMode: Text.Wrap
			font.weight: Font.Medium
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

		x: root.stacked ? root.pad : root.width - root.pad - width
		y: root.stacked ? text.y + text.height + 10 : (root.height - height) / 2
		width: childrenRect.width
		height: childrenRect.height
	}
}
