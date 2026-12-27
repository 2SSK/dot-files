pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.widgets

// The widgets named for one part of the bar in shell.json. With capsules (bar.capsules) each widget sits
// in a chip of its own; without them a thin bar separates them, as polybar did.
Item {
	id: root

	property var names: []
	property ShellScreen screen: null

	readonly property var files: ({
			menu: "DistroButton",
			launcher: "Launcher",
			workspaces: "Workspaces",
			clock: "Clock",
			stats: "SystemStats",
			volume: "VolumeLevel",
			brightness: "BrightnessLevel",
			battery: "BatteryLevel",
			tray: "Tray",
			power: "PowerButton",
			recorder: "RecorderButton",
			notifications: "NotificationButton",
			scratchpad: "ScratchpadButton",
			controls: "ControlButton",
			wifi: "WifiButton",
			bluetooth: "BluetoothButton",
			notes: "NotesButton",
			todo: "TodoButton",
			tools: "Tools",
			clipboard: "ClipboardButton"
		})
	readonly property bool vertical: Config.vertical
	readonly property bool chips: Config.bar.capsules
	readonly property real thick: Config.bar.size - 2 * Theme.barInset

	implicitWidth: line.implicitWidth
	implicitHeight: line.implicitHeight
	width: implicitWidth
	height: implicitHeight

	Line {
		id: line

		anchors.centerIn: parent
		vertical: root.vertical
		spacing: root.chips ? Theme.barInset : 18

		Repeater {
			id: slots

			model: root.names

			delegate: Line {
				id: slot

				required property string modelData
				required property int index

				// a widget that hasn't loaded (or failed to) takes no room and draws no empty chip
				readonly property bool present: widget.item ? (widget.item.present ?? true) : false
				// a present widget somewhere before this one, which the separator divides it from
				readonly property bool follows: {
					for (let i = 0; i < index; i++)
						if (slots.itemAt(i)?.present)
							return true;
					return false;
				}

				visible: present // a missing battery or backlight leaves no gap
				vertical: root.vertical
				spacing: line.spacing

				Label {
					font.family: Theme.fontBar
					visible: !root.chips && slot.present && slot.follows
					text: root.vertical ? "—" : "|"
					color: Theme.border
					font.weight: Theme.barWeight
				}

				Item {
					// a chip of its own, unless the widget draws its own (workspaces, the levels)
					readonly property bool chip: root.chips && !(widget.item?.ownCapsule ?? false)

					implicitWidth: root.vertical ? (chip ? root.thick : widget.width) : widget.width + (chip ? 32 : 0)
					implicitHeight: root.vertical ? widget.height + (chip ? 24 : 0) : chip ? root.thick : widget.height

					Rectangle {
						visible: parent.chip
						anchors.fill: parent
						radius: Theme.radiusSmall
						color: widget.item?.capsule ?? Theme.chip
					}

					Loader {
						id: widget

						anchors.centerIn: parent
						source: root.files[slot.modelData] ? Qt.resolvedUrl(`../widgets/${root.files[slot.modelData]}.qml`) : ""
						// widgets that care which screen they're on (workspaces) get it
						onLoaded: if ("screen" in item) item.screen = Qt.binding(() => root.screen)
					}
				}
			}
		}
	}
}
