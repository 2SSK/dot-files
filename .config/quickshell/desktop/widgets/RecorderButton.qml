import QtQuick
import Quickshell
import qs
import qs.services

// Screen recording: a click opens the capture panel; while recording the camera turns red and pulses
// on a soft red pill with the time, and a click stops it.
Item {
	id: root

	implicitWidth: line.implicitWidth
	implicitHeight: line.implicitHeight

	// on a side bar the pill is as wide as fits (padding the clock's width made it wider than the bar)
	Rectangle {
		anchors.centerIn: parent
		width: Config.vertical ? Config.bar.size - Theme.barInset : parent.width + 16
		height: parent.height + (Config.vertical ? 16 : 10)
		radius: Math.min(width, height) / 2
		color: Qt.alpha(Theme.error, 0.18)
		border.width: 1
		border.color: Qt.alpha(Theme.error, 0.5)
		opacity: Recorder.recording ? 1 : 0

		Behavior on opacity {
			NumberAnimation {
				duration: Theme.normal
				easing.type: Theme.curve
			}
		}
	}

	Line {
		id: line

		vertical: Config.vertical
		spacing: Recorder.recording ? 6 : 0 // no gap for the hidden timer, so the camera sits centred

		Glyph {
			id: dot

			glyph: Icons.g("video")
			filled: Recorder.recording
			color: Recorder.recording ? Theme.error : Theme.fg
			font.pixelSize: Theme.barIconSize

			SequentialAnimation on opacity {
				running: Recorder.recording
				loops: Animation.Infinite
				onStopped: dot.opacity = 1

				NumberAnimation {
					to: 0.4
					duration: 700
				}

				NumberAnimation {
					to: 1
					duration: 700
				}
			}
		}

		Label {
			font.family: Theme.fontBar
			font.weight: Theme.barWeight
			visible: Recorder.recording
			text: Format.clock(Recorder.seconds)
			color: Theme.error
			font.pixelSize: Theme.size(Config.vertical ? Theme.barFontSize - 5 : Theme.barFontSize) // "10:00" fits a side bar's pill
		}
	}

	MouseArea {
		anchors.fill: parent
		anchors.margins: -4
		cursorShape: Qt.PointingHandCursor
		onClicked: Recorder.toggle()
	}
}
