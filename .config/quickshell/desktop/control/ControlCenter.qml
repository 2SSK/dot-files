pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.widgets

// The control center (a HangingPanel): one page, Home, headed by the date and the battery (a click opens
// the calendar) with the bell, Settings and Power beside it. Its tiles open the other pages (Wi-Fi,
// Bluetooth, To-do, Notes; the bell the notifications), which slide in over it with a way back; the
// bar's widgets and keys open them too (Panel.controlPage). Ctrl+Tab steps through the main ones.
HangingPanel {
	id: root

	readonly property var pages: [
		{ key: "home", component: home },
		{ key: "calendar", component: calendar },
		{ key: "notifications", component: notifications },
		{ key: "wifi", component: wifi },
		{ key: "bluetooth", component: bluetooth },
		{ key: "todo", component: todo, step: false },
		{ key: "notes", component: notes, step: false }
	]
	// the pages Ctrl+Tab steps through, in turn
	readonly property var tabs: pages.filter(p => p.step !== false)

	readonly property string pageKey: pages.some(p => p.key === Panel.controlPage) ? Panel.controlPage : pages[0].key
	property Loader page: null // the page showing: its title and buttons go in the header

	name: "control center"
	open: Panel.controlOpen
	panelWidth: Panel.sizes.control.width
	// as tall as the page showing (a player coming, a device list opening), up to the panel's size, so
	// there's no empty foot; a page that fills it (Notes) takes it all, one that fills to Home
	// (Notifications) is as tall as Home. 76: the header and margins
	readonly property real homeHeight: Math.min(Panel.sizes.control.height, Math.max(320, 76 + Math.ceil(homePage?.implicitHeight ?? 0)))
	property Item homePage: null
	panelHeight: page?.item?.fill === "home" && homePage ? homeHeight : page?.item?.fill === true ? Panel.sizes.control.height : Math.min(Panel.sizes.control.height, Math.max(320, 76 + Math.ceil(page?.item?.implicitHeight ?? 0)))

	Behavior on panelHeight {
		NumberAnimation {
			duration: Theme.normal
			easing.type: Theme.curve
		}
	}
	onDismissed: Panel.controlOpen = false
	function turn(by: int): void {
		const at = tabs.findIndex(p => p.key === Panel.controlPage);
		Panel.controlPage = tabs[(Math.max(0, at) + by + tabs.length) % tabs.length].key;
	}

	// shortcuts, as Settings has: they come before anything inside takes the keys (with Shift held, Tab
	// often arrives as Backtab, Shift still down). The whole shell's, while the panel is open: on
	// Wayland it's a layer surface, which Qt never counts as the active window, so a window's own
	// shortcut never fired there; Ctrl+Tab still reached onKeyPressed, but Qt keeps Ctrl+Shift+Tab
	// from it, so going back did nothing
	Shortcut {
		enabled: Panel.controlOpen
		context: Qt.ApplicationShortcut
		sequences: ["Ctrl+Tab", "Ctrl+PgDown"]
		onActivated: root.turn(1)
	}

	Shortcut {
		enabled: Panel.controlOpen
		context: Qt.ApplicationShortcut
		sequences: ["Ctrl+Shift+Tab", "Ctrl+Shift+Backtab", "Ctrl+Backtab", "Ctrl+PgUp"]
		onActivated: root.turn(-1)
	}

	onKeyPressed: event => {
		const ctrl = event.modifiers & Qt.ControlModifier;
		// with Ctrl held, Shift+Tab arrives as Tab and Shift, not as Backtab
		const back = event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier));
		if (ctrl && (back || event.key === Qt.Key_PageUp)) {
			turn(-1);
			event.accepted = true;
			return;
		}
		if (ctrl && (event.key === Qt.Key_Tab || event.key === Qt.Key_PageDown)) {
			turn(1);
			event.accepted = true;
			return;
		}
		// Backspace or Alt+Left: back to Home
		if (Panel.controlPage !== "home" && (event.key === Qt.Key_Backspace && !(event.modifiers & Qt.ControlModifier) || (event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Left)) {
			Panel.controlPage = "home";
			event.accepted = true;
			return;
		}
		const player = Media.player;
		if (Panel.controlPage !== "home" || !player)
			return;
		if (event.key === Qt.Key_Space && player.canTogglePlaying)
			player.togglePlaying();
		else if (event.key === Qt.Key_Left && player.canGoPrevious)
			player.previous();
		else if (event.key === Qt.Key_Right && player.canGoNext)
			player.next();
		else
			return;
		event.accepted = true;
	}

	onOpened: if (Panel.controlPage === "notifications") Notifications.unread = 0

	Connections {
		target: Panel

		function onControlPageChanged(): void {
			if (Panel.controlPage === "notifications")
				Notifications.unread = 0;
		}
	}

	Item {
		id: header

		x: 14
		y: 14
		width: parent.width - 28
		height: 34

		// Home: the date and the battery, a click opening the calendar
		UiText {
			visible: root.pageKey === "home"
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width - actions.width - 12
			text: root.page?.item?.summary ?? ""
			elide: Text.ElideRight
			color: dateHover.hovered ? Theme.fg : Theme.fgMuted
			font.pixelSize: Theme.textLabel
			font.weight: Font.Medium
			font.features: ({ tnum: 1 })

			HoverHandler {
				id: dateHover

				cursorShape: Qt.PointingHandCursor
			}

			TapHandler {
				onTapped: Panel.controlPage = "calendar"
			}
		}

		// another page: the way back, and its name
		Row {
			visible: root.pageKey !== "home"
			anchors.verticalCenter: parent.verticalCenter
			spacing: 10

			IconButton {
				anchors.verticalCenter: parent.verticalCenter
				size: 30
				radius: Theme.radiusCard
				glyph: Icons.g("chevron-left")
				glyphSize: 16
				onClicked: Panel.controlPage = "home"
			}

			UiText {
				anchors.verticalCenter: parent.verticalCenter
				text: root.page?.item?.title ?? ""
				font.family: Theme.fontHeading
				font.pixelSize: Theme.px(16)
				font.weight: Font.DemiBold
			}
		}

		Row {
			id: actions

			anchors.right: parent.right
			anchors.verticalCenter: parent.verticalCenter
			spacing: 4

			Repeater {
				// Settings and Power on the home page only; the other pages' own buttons in their place
				model: [...(root.page?.item?.actions ?? []).filter(a => a.show !== false),
					...(root.pageKey !== "home" ? [] : [
						{ glyph: Icons.g("settings"), act: () => { Panel.controlOpen = false; Panel.settingsOpen = true; } },
						{ glyph: Icons.g("power"), act: () => { Panel.controlOpen = false; Panel.openPower(); } }])]

				delegate: IconButton {
					required property var modelData

					size: 32
					radius: Theme.radiusCard
					glyph: modelData.glyph
					glyphSize: 16
					on: modelData.on ?? false
					hoverAlpha: 0.08
					onClicked: modelData.act()
				}
			}
		}
	}

	Flickable {
		id: view

		ScrollBoost {}

		anchors.left: header.left
		anchors.right: header.right
		anchors.top: header.bottom
		anchors.topMargin: 12
		anchors.bottom: parent.bottom
		contentHeight: (root.page?.height ?? 0) + 16
		clip: true
		boundsBehavior: Flickable.StopAtBounds

		// Each page made the first time it shows and then kept, so neither opening nor switching builds
		// one; a page's scans and polling run only while it's visible. It sizes to its content, or with
		// fill (Notes) takes the whole panel.
		Repeater {
			model: root.pages

			delegate: Loader {
				required property var modelData
				readonly property bool current: modelData.key === root.pageKey
				property bool used: current

				onCurrentChanged: if (current) {
					used = true;
					root.page = this;
					slideIn.restart();
				}
				Component.onCompleted: if (current) root.page = this
				width: view.width
				height: item?.fill ? Math.max(item.implicitHeight, view.height - 16) : (item?.implicitHeight ?? 0)
				active: used
				visible: current
				sourceComponent: modelData.component
				onLoaded: if (modelData.key === "home") root.homePage = item

				// in from the right (back to Home from the left), settling as it fades in
				NumberAnimation on x {
					id: slideIn

					running: false
					from: modelData.key === "home" ? -24 : 32
					to: 0
					duration: Theme.normal
					easing.type: Theme.curve
				}

				NumberAnimation on opacity {
					running: slideIn.running
					from: 0
					to: 1
					duration: Theme.normal
					easing.type: Theme.curve
				}
			}
		}
	}

	Component {
		id: home

		HomePage {}
	}

	Component {
		id: calendar

		CalendarPage {}
	}

	Component {
		id: notifications

		NotificationsPage {}
	}

	Component {
		id: wifi

		WifiPage {}
	}

	Component {
		id: bluetooth

		BluetoothPage {}
	}

	Component {
		id: todo

		TodoPage {}
	}

	Component {
		id: notes

		NotesPage {}
	}
}
