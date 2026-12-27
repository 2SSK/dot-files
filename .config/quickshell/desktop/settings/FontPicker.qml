pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs
import qs.widgets

// Any installed font for one role (ui or mono): a button with the font in use, opening a list of
// every installed family (the monospaced ones for code) to search and pick, each name drawn in its
// own font. "Collection's" first, back to the collection's font. `desktop font <role>` checks the
// font, saves it in shell.json and renders the theme again.
Column {
	id: root

	required property string role // "ui" or "mono"
	readonly property string current: role === "ui" ? Theme.fontSans : Theme.fontMono
	readonly property bool custom: (Config.fonts[role] ?? "") !== ""
	property bool open: false
	property var families: []

	spacing: 6

	Process {
		id: list

		command: ["desktop", "font", "families"].concat(root.role === "mono" ? ["mono"] : [])
		stdout: StdioCollector {
			onStreamFinished: root.families = text.split("\n").filter(f => f)
		}
	}

	Process {
		id: pick
	}

	function choose(family: string): void {
		pick.command = ["desktop", "font", root.role, family];
		pick.running = true;
		open = false;
	}

	// the button: the font in use, in itself
	Rectangle {
		width: parent.width
		height: 38
		radius: Theme.radiusSmall
		color: hover.hovered || root.open ? Theme.overlay : Theme.surface

		HoverHandler {
			id: hover
		}

		UiText {
			x: 12
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width - 44
			text: root.current + (root.custom ? "" : "  · collection's")
			elide: Text.ElideRight
			font.family: root.current
		}

		Glyph {
			anchors.right: parent.right
			anchors.rightMargin: 12
			anchors.verticalCenter: parent.verticalCenter
			glyph: Icons.g("chevron-down")
			rotation: root.open ? 180 : 0
			color: Theme.fgMuted
		}

		MouseArea {
			anchors.fill: parent
			cursorShape: Qt.PointingHandCursor
			onClicked: {
				root.open = !root.open;
				if (root.open) {
					list.running = true;
					search.text = "";
					search.focusField();
				}
			}
		}
	}

	// the list: search, then the families
	Rectangle {
		visible: root.open
		width: parent.width
		height: 280
		radius: Theme.radiusCard
		color: Theme.surface

		TextField {
			id: search

			x: 8
			y: 8
			width: parent.width - 16
			height: 34
			placeholder: root.role === "mono" ? "Search monospaced fonts" : "Search fonts"
			onAccepted: if (shown.count > 0) root.choose(shown.model[0])
		}

		ListView {
			id: shown

			x: 8
			y: search.y + search.height + 6
			width: parent.width - 16
			height: parent.height - y - 8
			clip: true
			spacing: 2
			model: ["-"].concat(root.families.filter(f => f.toLowerCase().includes(search.text.toLowerCase())))

			delegate: Rectangle {
				id: row

				required property string modelData
				readonly property bool on: modelData === "-" ? !root.custom : root.custom && modelData === root.current

				width: ListView.view.width
				height: 32
				radius: Theme.radiusSmall
				color: on ? Theme.primary : rowHover.hovered ? Theme.overlay : "transparent"

				HoverHandler {
					id: rowHover
				}

				UiText {
					x: 10
					anchors.verticalCenter: parent.verticalCenter
					width: parent.width - 20
					elide: Text.ElideRight
					text: row.modelData === "-" ? "The collection's" : row.modelData
					font.family: row.modelData === "-" ? Theme.fontSans : row.modelData
					color: row.on ? Theme.primaryText : Theme.fg
				}

				MouseArea {
					anchors.fill: parent
					cursorShape: Qt.PointingHandCursor
					onClicked: root.choose(row.modelData)
				}
			}
		}
	}
}
