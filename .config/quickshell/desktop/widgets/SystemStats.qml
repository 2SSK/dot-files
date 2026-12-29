pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services

// CPU and memory as chips, an icon and the number, their colour saying how busy: the bar's chip when
// it's normal, the theme's warning colour from medium (CPU 50%, memory 70%), its error colour from
// alert (80%, 85%), with dark text on them; with the bar's chips off (bar.capsules), no chip, the level
// in the number's colour instead. The heat
// joins them, red, only while it runs hot.
Line {
	id: root

	// each level draws its own chip (Section draws none round them)
	readonly property bool ownCapsule: true
	readonly property real thick: Config.bar.size - 2 * Theme.barInset
	readonly property bool chips: Config.bar.capsules

	vertical: Config.vertical
	spacing: Theme.barInset

	// "normal", "medium" or "alert" for a 0-1 value and its two thresholds
	function level(value: real, medium: real, alert: real): string {
		return value >= alert ? "alert" : value >= medium ? "medium" : "normal";
	}

	TextMetrics {
		id: widest

		font.family: Theme.fontBar
		font.weight: Theme.barWeight
		font.pixelSize: Theme.barFontSize
		text: "100%"
	}

	Repeater {
		model: [
			{ glyph: "cpu", value: Math.round(Stats.cpu * 100) + "%", level: root.level(Stats.cpu, 0.5, 0.8) },
			// a RAM stick: Tabler has none, so Nerd Font's (nf-fa-memory), in the bar's Nerd Font
			{ nerd: "\uefc5", value: Math.round(Stats.mem * 100) + "%", level: root.level(Stats.mem, 0.7, 0.85) },
			...(Stats.tempHot ? [{ glyph: "flame", value: Math.round(Stats.temp) + "°C", level: "alert" }] : [])
		]

		delegate: Rectangle {
			id: chip

			required property var modelData

			implicitWidth: Config.vertical ? root.thick : widest.width + Theme.barIconSize + 34
			implicitHeight: Config.vertical ? reading.implicitHeight + 16 : root.thick
			radius: Theme.radiusSmall
			color: !root.chips ? "transparent" : modelData.level === "alert" ? Theme.error : modelData.level === "medium" ? Theme.warning : Theme.chip

			Behavior on color {
				enabled: !Theme.switching
				ColorAnimation {
					duration: Theme.slow
					easing.type: Theme.curve
				}
			}

			Grid {
				id: reading

				// on a chip: dark on the level's colour; without: the level's colour itself
				readonly property color level: chip.modelData.level === "alert" ? Theme.error : Theme.warning
				readonly property color tint: chip.modelData.level === "normal" ? Theme.fg : root.chips ? Theme.bg : level

				anchors.centerIn: parent
				columns: Config.vertical ? 1 : 2
				spacing: 6
				horizontalItemAlignment: Grid.AlignHCenter
				verticalItemAlignment: Grid.AlignVCenter

				// the icon as the number: the text colour, the level's colour only when it's up
				Glyph {
					glyph: chip.modelData.nerd ?? Icons.g(chip.modelData.glyph)
					font.family: chip.modelData.nerd ? Theme.fontIcons : Icons.family
					color: reading.tint
					font.pixelSize: Theme.barIconSize - 2
				}

				Label {
					text: chip.modelData.value
					color: reading.tint
					font.family: Theme.fontBar
					font.weight: Theme.barWeight
					font.pixelSize: Config.vertical ? Theme.barFontSize - 3 : Theme.barFontSize
				}
			}
		}
	}
}
