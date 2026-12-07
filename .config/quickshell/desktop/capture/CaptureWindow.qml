pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.widgets

// Capture, a HangingPanel: a screenshot or recording of a region, the focused window or a screen.
// R, W, S act at once (with Shift they record); a screenshot is saved and copied to the clipboard.
// T drags a region and copies the text in it; C copies a clicked pixel's colour.
// Screen sharing (a call) asks here too what to share: SharePicker.
HangingPanel {
	id: root

	property string asking: Panel.captureAsk // "shot" or "record": which screen?
	readonly property bool sharing: Share.dir !== ""
	property int source: 0 // the source picked when sharing
	readonly property var modes: [
		{ mode: "region", label: "Region", glyph: "crop", key: Qt.Key_R },
		{ mode: "window", label: "Window", glyph: "app-window", key: Qt.Key_W },
		{ mode: "screen", label: "Screen", glyph: "device-desktop", key: Qt.Key_S }
	]
	property int selected: 0 // 0–2 screenshot, 3–5 record, 6 copy text, 7 pick colour
	property int monitor: 0 // the screen picked when asking which
	readonly property var sortedScreens: [...Quickshell.screens].sort((a, b) => a.x - b.x || a.y - b.y)

	function pick(kind: string, mode: string): void {
		if (mode === "screen" && Quickshell.screens.length > 1)
			asking = kind;
		else
			Capture.take(kind, mode, null);
	}

	name: "capture"
	open: Panel.captureOpen
	panelWidth: Panel.sizes.capture.width
	panelHeight: Panel.sizes.capture.height
	onDismissed: Panel.captureOpen = false
	onAskingChanged: monitor = Math.max(0, sortedScreens.findIndex(s => s.name === screen.name))
	onOpened: monitor = Math.max(0, sortedScreens.findIndex(s => s.name === screen.name))
	onSharingChanged: source = 0
	onKeyPressed: event => {
		const k = event.key;
		if (sharing) {
			const n = Share.sources.length;
			if (k === Qt.Key_Up || k === Qt.Key_Backtab)
				source = (source + n - 1) % n;
			else if (k === Qt.Key_Down || k === Qt.Key_Tab)
				source = (source + 1) % n;
			else if (k >= Qt.Key_1 && k <= Qt.Key_9 && k - Qt.Key_1 < n)
				Share.take(Share.sources[k - Qt.Key_1].line);
			else if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) && n)
				Share.take(Share.sources[source].line);
			else
				return;
			event.accepted = true;
			return;
		}
		if (asking) {
			const n = sortedScreens.length;
			if (k === Qt.Key_Left || k === Qt.Key_Up)
				monitor = (monitor + n - 1) % n;
			else if (k === Qt.Key_Right || k === Qt.Key_Down || k === Qt.Key_Tab)
				monitor = (monitor + 1) % n;
			else if (k >= Qt.Key_1 && k <= Qt.Key_9 && k - Qt.Key_1 < n)
				Capture.take(asking, "screen", sortedScreens[k - Qt.Key_1]);
			else if (k === Qt.Key_A)
				Capture.take(asking, "screen", null);
			else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
				Capture.take(asking, "screen", sortedScreens[monitor]);
			else if (k === Qt.Key_Backspace || k === Qt.Key_Escape)
				asking = "";
			else
				return;
			event.accepted = true;
			return;
		}
		if (!asking && (k === Qt.Key_Left || k === Qt.Key_Right)) {
			if (selected < 6)
				selected = Math.floor(selected / 3) * 3 + (selected % 3 + (k === Qt.Key_Left ? 2 : 1)) % 3;
			else // the last row: copy text and pick colour
				selected = selected === 6 ? 7 : 6;
			event.accepted = true;
			return;
		}
		if (!asking && (k === Qt.Key_Up || k === Qt.Key_Down)) {
			const row = (Math.floor(selected / 3) + (k === Qt.Key_Up ? 2 : 1)) % 3;
			selected = row === 2 ? (selected % 3 === 0 ? 6 : 7) : row * 3 + selected % 3;
			event.accepted = true;
			return;
		}
		if (!asking && (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)) {
			if (selected >= 6) {
				pick(selected === 6 ? "text" : "colour", "region");
			} else if (selected >= 3 && Recorder.recording) {
				Recorder.stop();
				Panel.captureOpen = false;
			} else {
				pick(selected < 3 ? "shot" : "record", modes[selected % 3].mode);
			}
			event.accepted = true;
			return;
		}
		if ((k === Qt.Key_T || k === Qt.Key_C) && !asking) {
			pick(k === Qt.Key_T ? "text" : "colour", "region");
			event.accepted = true;
			return;
		}
		const m = modes.find(m => m.key === event.key);
		if (!m || asking)
			return;
		const record = event.modifiers & Qt.ShiftModifier;
		if (record && Recorder.recording)
			Recorder.stop();
		else
			pick(record ? "record" : "shot", m.mode);
		event.accepted = true;
	}

	component Heading: Row {
		property string glyph
		property string label

		spacing: 8

		Glyph {
			anchors.verticalCenter: parent.verticalCenter
			glyph: Icons.g(parent.glyph)
			font.pixelSize: 15
			color: Theme.primary
		}

		UiText {
			anchors.verticalCenter: parent.verticalCenter
			text: parent.label
			font.family: Theme.fontHeading
			font.weight: Theme.weight(Font.DemiBold)
		}
	}


	Column {
		visible: !root.asking && !root.sharing
		x: 16
		y: 16
		width: parent.width - 32
		spacing: 12

		Heading {
			glyph: "camera"
			label: "Screenshot"
		}

		Row {
			width: parent.width
			spacing: 8

			Repeater {
				model: root.modes

				delegate: CaptureTile {
					required property var modelData
					required property int index

					width: (parent.width - 16) / 3
					glyph: modelData.glyph
					label: modelData.label
					chosen: root.selected === index
					onClicked: root.pick("shot", modelData.mode)
				}
			}
		}

		Item {
			width: 1
			height: 4
		}

		Heading {
			glyph: "video"
			label: "Record"
		}

		Row {
			visible: !Recorder.recording
			width: parent.width
			spacing: 8

			Repeater {
				model: root.modes

				delegate: CaptureTile {
					required property var modelData
					required property int index

					width: (parent.width - 16) / 3
					glyph: modelData.glyph
					label: modelData.label
					chosen: root.selected === index + 3
					onClicked: root.pick("record", modelData.mode)
				}
			}
		}

		CaptureTile {
			visible: Recorder.recording
			width: parent.width
			danger: true
			chosen: root.selected >= 3 && root.selected < 6
			glyph: "player-stop"
			label: `Stop recording  ·  ${Format.clock(Recorder.seconds)}`
			onClicked: {
				Recorder.stop();
				Panel.captureOpen = false;
			}
		}

		Row {
			width: parent.width
			spacing: 8

			CaptureTile {
				width: (parent.width - 8) / 2
				chosen: root.selected === 6
				glyph: "file-text"
				label: "Copy text"
				onClicked: root.pick("text", "region")
			}

			CaptureTile {
				width: (parent.width - 8) / 2
				chosen: root.selected === 7
				glyph: "palette"
				label: "Pick colour"
				onClicked: root.pick("colour", "region")
			}
		}
	}


	ScreenPicker {
		visible: root.asking !== "" && !root.sharing
		x: 16
		y: 16
		width: parent.width - 32
		height: parent.height - 52
		asking: root.asking
		screens: root.sortedScreens
		monitor: root.monitor
		onBack: root.asking = ""
		onTake: screen => Capture.take(root.asking, "screen", screen)
	}

	SharePicker {
		visible: root.sharing
		x: 16
		y: 16
		width: parent.width - 32
		height: parent.height - 52
		selected: root.source
		onPointed: index => root.source = index
	}

	UiText {
		x: 16
		anchors.bottom: parent.bottom
		anchors.bottomMargin: 10
		text: root.sharing ? "↑↓ or 1–9 pick · Enter shares it · Esc declines" : root.asking ? "←→ or 1–9 pick · Enter takes it · A all screens · Esc back" : "←→↑↓ · Enter · R W S shot · ⇧ record · T text · C colour"
		color: Theme.fgMuted
		font.pixelSize: Theme.textCaption
	}
}
