pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services

// This screen's workspaces. Static: those in use, as chips with their numbers in Roman numerals;
// in the theme's colours: the one you're on in the accent, one showing on a screen without the
// focus in a dimmer accent, the others on the theme's surface; an urgent one in its error colour. Island: only those in use, as short capsules
// across the bar, the one showing a taller one; a capsule grows in as a workspace appears and
// shrinks away as it goes. An urgent one is red.
Line {
	id: root

	property ShellScreen screen: null // set by the bar
	readonly property var here: WindowManager.workspaces.filter(ws => ws.output === screen?.name)
	readonly property bool chips: !Config.island
	// the chips are capsules of their own (Section draws none round them)
	readonly property bool ownCapsule: chips && Config.bar.capsules
	readonly property real thick: Config.bar.size - 2 * Theme.barInset
	readonly property real dot: Math.round(Config.bar.size * 0.3)

	vertical: Config.vertical
	spacing: chips ? Theme.barInset : 8

	// ---- static: the Roman numeral chips
	readonly property var numbers: here.map(ws => ws.num).sort((a, b) => a - b)
	readonly property var romans: ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

	function numeral(n: int): string {
		return romans[n] || String(n);
	}

	Line {
		visible: root.chips
		vertical: root.vertical
		spacing: Theme.barInset

		Repeater {
			model: root.chips ? root.numbers : []

			delegate: Rectangle {
				id: chip

				required property int modelData
				readonly property var workspace: root.here.find(ws => ws.num === modelData)
				readonly property bool focused: workspace?.focused ?? false
				readonly property bool shown: workspace?.visible ?? false
				readonly property bool urgent: (workspace?.urgent ?? false) && !focused

				implicitWidth: root.vertical ? root.thick : Math.max(root.thick + 12, label.implicitWidth + 20)
				implicitHeight: root.thick
				radius: Theme.radiusSmall
				color: urgent ? Theme.error : focused ? Theme.primary : shown ? Qt.alpha(Theme.primary, 0.55) : hover.containsMouse ? Theme.overlay : Theme.surface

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
					color: chip.focused || chip.shown || chip.urgent ? Theme.primaryText : Theme.fgMuted
					font.family: Theme.fontBar
					font.pixelSize: Theme.size(root.vertical ? Theme.barFontSize - 2 : Math.round(root.thick * 0.72)) // as tall as the kanji were
					font.weight: Theme.weight(Font.Bold)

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
	}

	// ---- island: the dots. A plain row, not a ListView: that measured itself without a dot on its
	// way out, so the island shrank before the dot did. A dot leaving stays in `dots` until it has
	// shrunk away; each is keyed by its number, so the others keep their delegates
	property var dots: []

	function sync(): void {
		const all = [...new Set(dots.concat(here.map(ws => ws.num)))].sort((a, b) => a - b);
		if (all.join() !== dots.join())
			dots = all;
	}

	function drop(num: int): void {
		if (!here.some(ws => ws.num === num))
			dots = dots.filter(n => n !== num);
	}

	onHereChanged: sync()
	Component.onCompleted: sync()

	Line {
		visible: !root.chips
		vertical: root.vertical

		Repeater {
			model: ScriptModel {
				values: root.chips ? [] : root.dots
			}

			delegate: Item {
				id: slot

				required property int modelData // its number
				readonly property var live: root.here.find(ws => ws.num === modelData)
				// the live state; a dot on its way out keeps the last it had
				property var workspace: ({ num: modelData })
				readonly property bool shown: !!workspace.visible
				// along the bar and across it: a small capsule, the one showing wider and taller
				readonly property real tallest: Math.min(root.thick - 8, Math.round(root.dot * 2.2))
				property real along: shown ? root.dot : Math.round(root.dot * 0.75)
				property real across: shown ? tallest : Math.round(root.dot * 1.3)
				readonly property real gap: 6
				property real grow: 0 // 0 to 1 as it comes, back to 0 as it goes

				implicitWidth: root.vertical ? tallest : (along + gap) * grow
				implicitHeight: root.vertical ? (along + gap) * grow : tallest

				property real goal: -1

				// grow towards 1 or 0, started by hand: a Behavior skipped the first one (made while the
				// delegate was being built), so a new dot appeared at full size
				function aim(value: real): void {
					if (goal === value)
						return;
					goal = value;
					growing.to = value;
					growing.restart();
				}

				onLiveChanged: {
					if (live)
						workspace = live;
					aim(live ? 1 : 0);
				}
				Component.onCompleted: {
					if (live)
						workspace = live;
					aim(live ? 1 : 0);
				}

				NumberAnimation {
					id: growing

					target: slot
					property: "grow"
					duration: Theme.slow
					easing.type: Easing.InOutCubic
					onFinished: if (slot.goal === 0 && !slot.live) root.drop(slot.modelData)
				}

				// a switch is quick off the mark (the shell's normal speed and curve); only a workspace
				// coming or going takes the island's slower easing
				Behavior on along {
					NumberAnimation {
						duration: Theme.normal
						easing.type: Theme.curve
					}
				}

				Behavior on across {
					NumberAnimation {
						duration: Theme.normal
						easing.type: Theme.curve
					}
				}

				Rectangle {
					anchors.centerIn: parent
					width: (root.vertical ? slot.across : slot.along) * slot.grow
					height: (root.vertical ? slot.along : slot.across) * slot.grow
					radius: Math.min(width, height) / 2
					opacity: slot.grow
					color: slot.workspace.urgent ? Theme.error : slot.shown ? (slot.workspace.focused ? Theme.primary : Qt.alpha(Theme.primary, 0.55)) : hover.containsMouse ? Theme.fg : Qt.alpha(Theme.fg, 0.55)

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
					anchors.margins: -3
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: WindowManager.switchTo(slot.modelData)
				}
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
			font.pixelSize: Theme.size(Theme.barFontSize - 3)
			font.weight: Theme.barWeight
		}
	}
}
