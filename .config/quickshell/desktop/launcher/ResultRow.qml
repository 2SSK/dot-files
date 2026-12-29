pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.services
import qs.widgets

// A row of the launcher's list: an app, a file (with open, attach and copy buttons while picked or
// hovered), or with a path search a folder, which a click opens a terminal in.
Item {
	id: row

	required property var modelData
	required property int index
	property bool selected
	signal moved // the pointer moved over it: select it
	signal picked(string action) // open (an app, or a file in its app), file, path or content
	readonly property bool convert: modelData?.convert === true // a time converted or a sum worked out: Enter copies it
	readonly property bool app: typeof modelData !== "string" && !convert
	readonly property string path: typeof modelData === "string" ? modelData : ""
	readonly property bool folder: path.endsWith("/")
	readonly property string fileName: Format.fileName(path.replace(/\/$/, ""))
	readonly property string ext: fileName.includes(".") ? fileName.slice(fileName.lastIndexOf(".") + 1).toLowerCase() : ""
	// a file's icon from the icon theme (Tela's mimetypes), by its extension, as apps get theirs
	readonly property var mimeIcons: [
		[/^(png|jpe?g|webp|gif|svg|bmp|avif|heic|tiff?|ico)$/, "image-x-generic"],
		[/^(mp4|mkv|webm|mov|avi|m4v)$/, "video-x-generic"],
		[/^(mp3|flac|ogg|opus|wav|m4a|aac)$/, "audio-x-generic"],
		[/^pdf$/, "application-pdf"],
		[/^(md|markdown)$/, "text-markdown"],
		[/^(sh|bash|zsh|fish)$/, "text-x-script"],
		[/^py$/, "text-x-python"],
		[/^go$/, "text-x-go"],
		[/^(c|h|cc|cpp|hpp|cxx)$/, "text-x-csrc"],
		[/^(js|mjs|cjs|ts|tsx|jsx)$/, "application-javascript"],
		[/^json$/, "application-json"],
		[/^html?$/, "text-html"],
		[/^(zip|tar|gz|tgz|xz|zst|bz2|7z|rar)$/, "application-x-archive"],
		[/^(deb|rpm|appimage|iso|img)$/, "package-x-generic"],
		[/^(docx?|odt|rtf)$/, "x-office-document"],
		[/^(xlsx?|ods|csv|tsv)$/, "x-office-spreadsheet"],
		[/^(pptx?|odp)$/, "x-office-presentation"],
		[/^(ttf|otf|woff2?)$/, "font-x-generic"],
		[/^(db|sqlite3?)$/, "application-x-sqlite3"]
	]
	readonly property string mimeIcon: folder ? "folder" : (mimeIcons.find(m => m[0].test(ext)) ?? [null, "text-x-generic"])[1]

	width: ListView.view.width
	height: 50

	PointerPick {
		id: rowHover

		onMoved: row.moved()
	}

	MouseArea {
		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		onClicked: row.picked(row.app || row.convert || row.folder ? "open" : "file")
	}

	IconImage {
		id: icon

		visible: !row.convert
		x: 12
		anchors.verticalCenter: parent.verticalCenter
		implicitSize: 30
		source: row.app ? Quickshell.iconPath(row.modelData.icon, "application-x-executable") : row.path ? Quickshell.iconPath(row.mimeIcon, "text-x-generic") : ""
		asynchronous: true
	}

	Glyph {
		visible: row.convert // a time or a sum: a glyph; apps and files have their icon theme's icons
		x: 16
		anchors.verticalCenter: parent.verticalCenter
		glyph: Icons.g(row.modelData?.glyph ?? "clock-hour-4")
		font.pixelSize: 20
		color: Theme.primary
	}

	Column {
		x: 54
		anchors.verticalCenter: parent.verticalCenter
		width: parent.width - x - (tools.visible ? tools.width + 16 : 12)
		spacing: 2

		UiText {
			width: parent.width
			text: row.app || row.convert ? row.modelData.name : row.fileName
			elide: Text.ElideRight
			font.weight: Font.Medium
		}

		UiText {
			width: parent.width
			visible: text !== ""
			text: row.convert ? row.modelData.detail : row.app ? (row.modelData.genericName || row.modelData.comment || "") : Format.folder(row.path.replace(/\/$/, ""))
			elide: row.app || row.convert ? Text.ElideRight : Text.ElideMiddle
			color: Theme.fgMuted
			font.pixelSize: Theme.textLabel
		}
	}

	Row {
		id: tools

		visible: !row.app && !row.convert && (rowHover.hovered || row.selected)
		anchors.right: parent.right
		anchors.rightMargin: 10
		anchors.verticalCenter: parent.verticalCenter
		spacing: 4

		Repeater {
			model: [
				{ glyph: "external-link", action: "open" },
				{ glyph: "paperclip", action: "file" },
				{ glyph: "link", action: "path" },
				{ glyph: "copy", action: "content" }
			]

			delegate: Rectangle {
				id: tool

				required property var modelData

				width: 30
				height: 30
				radius: Theme.radiusSmall
				color: toolHover.hovered ? Qt.alpha(Theme.fg, 0.12) : "transparent"

				Glyph {
					anchors.centerIn: parent
					glyph: Icons.g(tool.modelData.glyph)
					font.pixelSize: 15
				}

				HoverHandler {
					id: toolHover
				}

				MouseArea {
					anchors.fill: parent
					cursorShape: Qt.PointingHandCursor
					onClicked: row.picked(tool.modelData.action)
				}
			}
		}
	}
}
