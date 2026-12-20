pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.widgets

// Wallpapers, dropping out of the bar (a HangingPanel): search by name, a rotate chip for how often a
// new one comes, and shuffle; under them a chip for each folder (~/Wallpaper-Bank/<family>, the theme's
// first) and All, four to a row. On sway "All" lists the
// live ones (videos, GIFs) too: one plays over the still wallpaper, picked again it stops, and picking
// a still one stops it as well.
HangingPanel {
	id: root

	readonly property var rotations: [
		{ value: "off", label: "Never" },
		{ value: "5m", label: "Every 5 min" },
		{ value: "1h", label: "Hourly" },
		{ value: "1d", label: "Daily" },
		{ value: "boot", label: "Each boot" }
	]
	// the folders holding wallpapers, by name (a theme's family names its own), the theme's first
	readonly property var folders: {
		const names = [...new Set(Wallpaper.files.map(f => f.split("/").slice(-2, -1)[0]))].filter(n => n && n !== "wallpapers" && n !== "Wallpaper-Bank").sort();
		return names.includes(Wallpaper.family) ? [Wallpaper.family, ...names.filter(n => n !== Wallpaper.family)] : names;
	}
	// the folder shown, or "" for all of them
	property string folder: Wallpaper.themeFiles.length > 0 ? Wallpaper.family : ""
	readonly property bool all: folder === ""
	readonly property var shown: {
		const words = search.text.toLowerCase().split(/\s+/).filter(w => w);
		return (all ? Wallpaper.files.concat(Wallpaper.liveFiles) : Wallpaper.files.filter(f => f.split("/").slice(-2, -1)[0] === folder)).filter(f => {
			const name = Format.fileName(f).toLowerCase();
			return words.every(w => name.includes(w));
		});
	}
	property int current: Math.max(0, shown.indexOf(Wallpaper.current))

	function choose(path: string): void {
		if (!path)
			return;
		if (Wallpaper.isLive(path)) {
			Wallpaper.setLive(path);
		} else {
			Wallpaper.stopLive();
			Wallpaper.set(path);
		}
	}

	function label(path: string): string {
		return Format.fileName(path).replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ");
	}

	name: "wallpaper"
	open: Panel.wallpaperOpen
	panelWidth: Panel.sizes.wallpaper.width
	panelHeight: Panel.sizes.wallpaper.height
	onDismissed: Panel.wallpaperOpen = false
	onShownChanged: current = Math.max(0, Math.min(current, shown.length - 1))
	// rescan, for images deleted, added or moved since the last look
	onOpened: {
		Wallpaper.scan();
		search.text = "";
		search.focusField();
	}

	Row {
		id: header

		x: 16
		y: 16
		width: parent.width - 32
		spacing: 8

		TextField {
			id: search

			width: parent.width - rotate.width - buttons.width - 16
			height: 38
			placeholder: "Search wallpapers"
			onAccepted: root.choose(root.shown[root.current] ?? "")
			onTextChanged: root.current = 0
			Keys.onUpPressed: grid.moveCurrentIndexUp()
			Keys.onDownPressed: grid.moveCurrentIndexDown()
			Keys.onTabPressed: grid.moveCurrentIndexRight()
			Keys.onBacktabPressed: grid.moveCurrentIndexLeft()
		}

		Rectangle {
			id: rotate

			readonly property bool on: Config.wallpaper.rotate !== "off"

			width: rotateRow.implicitWidth + 26
			height: 38
			radius: Theme.radiusCard
			color: menu.open ? Qt.alpha(Theme.fg, 0.1) : rotateHover.hovered ? Qt.alpha(Theme.fg, 0.08) : Qt.alpha(Theme.surface, 0.7)
			border.width: 1
			border.color: rotate.on ? Qt.alpha(Theme.primary, 0.7) : Qt.alpha(Theme.border, 0.7)

			Row {
				id: rotateRow

				anchors.centerIn: parent
				spacing: 8

				Glyph {
					anchors.verticalCenter: parent.verticalCenter
					glyph: Icons.g("refresh")
					font.pixelSize: 14
					color: rotate.on ? Theme.primary : Theme.fgMuted
				}

				UiText {
					anchors.verticalCenter: parent.verticalCenter
					text: (root.rotations.find(r => r.value === Config.wallpaper.rotate) ?? root.rotations[0]).label
					color: rotate.on ? Theme.fg : Theme.fgMuted
				}

				Glyph {
					anchors.verticalCenter: parent.verticalCenter
					glyph: Icons.g("chevron-down")
					font.pixelSize: 12
					color: Theme.fgMuted
					rotation: menu.open ? 180 : 0

					Behavior on rotation {
						NumberAnimation {
							duration: Theme.quick
							easing.type: Theme.curve
						}
					}
				}
			}

			HoverHandler {
				id: rotateHover
			}

			MouseArea {
				anchors.fill: parent
				cursorShape: Qt.PointingHandCursor
				onClicked: menu.open = !menu.open
			}
		}

		Row {
			id: buttons

			spacing: 8

			Repeater {
				model: [
					{ glyph: Icons.g("arrows-shuffle"), act: () => Wallpaper.shuffle() },
					{ glyph: Icons.g("x"), act: () => Panel.wallpaperOpen = false }
				]

				delegate: Rectangle {
					id: button

					required property var modelData

					width: 38
					height: 38
					radius: Theme.radiusCard
					color: buttonHover.hovered ? Qt.alpha(Theme.fg, 0.1) : Qt.alpha(Theme.surface, 0.7)
					border.width: 1
					border.color: Qt.alpha(Theme.border, 0.7)

					Glyph {
						anchors.centerIn: parent
						glyph: button.modelData.glyph
						font.pixelSize: 15
						font.weight: Font.Normal
					}

					HoverHandler {
						id: buttonHover
					}

					MouseArea {
						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						onClicked: button.modelData.act()
					}
				}
			}
		}
	}

	// only what's on screen is loaded
	// the folders: All, then each family's (the theme's first)
	Flow {
		id: chips

		x: header.x
		y: header.y + header.height + 10
		width: header.width
		spacing: 6

		Repeater {
			model: ["", ...root.folders]

			delegate: Chip {
				required property string modelData

				label: modelData === "" ? "All" : modelData[0].toUpperCase() + modelData.slice(1)
				on: root.folder === modelData
				onClicked: {
					root.folder = modelData;
					root.current = 0;
					search.focusField();
				}
			}
		}
	}

	GridView {
		id: grid

		ScrollBoost {}

		x: 10
		y: chips.y + chips.height + 10
		width: parent.width - 20
		height: parent.height - y - 10
		clip: true
		cellWidth: width / 4
		cellHeight: Math.round(cellWidth * 0.62)
		model: root.shown
		currentIndex: root.current
		onCurrentIndexChanged: root.current = currentIndex
		keyNavigationWraps: true
		highlightFollowsCurrentItem: false
		boundsBehavior: Flickable.StopAtBounds

		delegate: WallpaperTile {
			picked: root.current === index
			label: root.label(modelData)
			searching: search.text !== ""
			onChosen: {
				root.current = index;
				root.choose(modelData);
			}
		}
	}

	UiText {
		anchors.centerIn: grid
		visible: root.shown.length === 0
		width: grid.width - 40
		horizontalAlignment: Text.AlignHCenter
		wrapMode: Text.Wrap
		text: Wallpaper.files.length ? "Nothing matches." : "No images in " + Wallpaper.folders.join(", ")
		color: Theme.fgMuted
	}

	MouseArea {
		anchors.fill: parent
		visible: menu.open
		onClicked: menu.open = false
	}

	RotateMenu {
		id: menu

		x: header.x + rotate.x
		y: header.y + header.height + (open ? 6 : 0)
		width: Math.max(rotate.width, 150)
		choices: root.rotations
	}
}
