pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services

// This screen's workspaces in use, as chips with their numbers in Roman numerals, as OgloTheNerd's bar
// draws them, in the theme's colours: each a chip a shade lighter than the bar; the one you're on
// filled in the theme's main colour; one showing on a screen without the focus outlined in it; an
// urgent one red. With the bar's chips off (bar.capsules) they're numerals alone, as the other widgets
// are then: the one you're on in the main colour, the rest muted, one showing elsewhere underlined.
Line {
	id: root

	property ShellScreen screen: null // set by the bar
	readonly property var here: WindowManager.workspaces.filter(ws => ws.output === screen?.name)
	// the chips are capsules of their own (Section draws none round them)
	readonly property bool ownCapsule: Config.bar.capsules
	readonly property real thick: Config.bar.size - 2 * Theme.barInset
	readonly property bool chips: Config.bar.capsules

	vertical: Config.vertical
	spacing: Theme.barInset

	readonly property var numbers: here.map(ws => ws.num).sort((a, b) => a - b)
	readonly property var romans: ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

	function numeral(n: int): string {
		return romans[n] || String(n);
	}

	Repeater {
		model: root.numbers

		delegate: Rectangle {
			id: chip

			required property int modelData
			readonly property var workspace: root.here.find(ws => ws.num === modelData)
			readonly property bool focused: workspace?.focused ?? false
			readonly property bool shown: (workspace?.visible ?? false) && !focused
			readonly property bool urgent: (workspace?.urgent ?? false) && !focused

			implicitWidth: root.vertical ? root.thick : Math.max(root.thick + 16, label.implicitWidth + 28)
			implicitHeight: root.thick
			radius: Theme.radiusSmall
			color: !root.chips ? "transparent" : urgent ? Theme.error : focused ? Theme.primary : hover.containsMouse ? Theme.chipHover : Theme.chip
			border.width: shown && root.chips ? 1.5 : 0
			border.color: Theme.primary

			Behavior on color {
				enabled: !Theme.switching
				ColorAnimation {
					duration: Theme.normal
					easing.type: Theme.curve
				}
			}

			UiText {
				id: label

				anchors.centerIn: parent
				// a side bar's chips are as wide as the bar: VIII shrinks to fit
				width: root.vertical ? root.thick - 4 : implicitWidth
				horizontalAlignment: Text.AlignHCenter
				fontSizeMode: root.vertical ? Text.HorizontalFit : Text.FixedSize
				minimumPixelSize: 8
				text: root.numeral(chip.modelData)
				color: !root.chips ? (chip.urgent ? Theme.error : chip.focused ? Theme.primary : hover.containsMouse ? Theme.fg : Theme.fgMuted) : chip.urgent ? Theme.bg : chip.focused ? Theme.primaryText : Theme.fg
				font.underline: !root.chips && chip.shown
				font.family: Theme.fontBar
				font.pixelSize: root.vertical ? Theme.barFontSize - 2 : Theme.barFontSize
				font.weight: Font.Bold

				Behavior on color {
					enabled: !Theme.switching
					ColorAnimation {
						duration: Theme.normal
						easing.type: Theme.curve
					}
				}
			}

			MouseArea {
				id: hover

				anchors.fill: parent
				hoverEnabled: true
				cursorShape: Qt.PointingHandCursor
				onClicked: WindowManager.switchTo(chip.modelData)
			}
		}
	}

	// i3's mode, where it changes what the keys do: keys passed through to a VM, or resizing
	Rectangle {
		readonly property string label: ({ passthrough: "VM keys", resize: "Resize" })[WindowManager.mode] ?? ""

		visible: label !== ""
		implicitWidth: modeLabel.implicitWidth + 16
		implicitHeight: Math.round(Config.bar.size * 0.5)
		radius: height / 2
		color: Theme.primary

		UiText {
			id: modeLabel

			anchors.centerIn: parent
			text: parent.label
			color: Theme.primaryText
			font.family: Theme.fontBar
			font.pixelSize: Theme.barFontSize - 3
			font.weight: Theme.barWeight
		}
	}
}
