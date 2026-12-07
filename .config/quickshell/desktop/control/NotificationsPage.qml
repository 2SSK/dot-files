pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import qs
import qs.bar
import qs.services
import qs.settings
import qs.widgets

// The notification history, newest first, filtered by day; Do Not Disturb and Clear at the top.
Column {
	id: root

	readonly property string title: "Notifications"
	readonly property var actions: [
		{ glyph: Notifications.dnd ? Icons.g("bell-off") : Icons.g("bell"), on: Notifications.dnd, act: () => Notifications.dnd = !Notifications.dnd },
		{ glyph: Icons.g("trash"), on: false, act: () => Notifications.clear(), show: Notifications.history.length > 0 }
	]
	property string filter: "all"
	readonly property bool fill: true // the whole height of the control center, the empty card to its foot

	// days since midnight today when it arrived: 0 today, 1 yesterday, ...
	function age(notification: var): int {
		const midnight = new Date().setHours(0, 0, 0, 0);
		const when = Notifications.timeOf(notification);
		return when >= midnight ? 0 : Math.ceil((midnight - when) / 86400000);
	}

	readonly property var shown: Notifications.history.filter(n => n && (filter === "all" || (filter === "today" && age(n) === 0) || (filter === "yesterday" && age(n) === 1) || (filter === "older" && age(n) > 1)))

	spacing: 16

	Row {
		id: filters

		width: parent.width
		spacing: 8

		Choice {
			width: parent.width - clearAll.width - 8
			options: [{ value: "all", label: "All" }, { value: "today", label: "Today" }, { value: "yesterday", label: "Yesterday" }, { value: "older", label: "Older" }]
			value: root.filter
			onPicked: value => root.filter = value
		}

		// every notification gone, the ones filtered out too
		Rectangle {
			id: clearAll

			anchors.verticalCenter: parent.verticalCenter
			width: clearLabel.implicitWidth + 44
			height: 34
			radius: Theme.radiusCard
			opacity: Notifications.history.length > 0 ? 1 : 0.45
			color: clearHover.hovered && Notifications.history.length > 0 ? Theme.error : Qt.alpha(Theme.overlay, 0.7)

			Row {
				anchors.centerIn: parent
				spacing: 6

				Glyph {
					anchors.verticalCenter: parent.verticalCenter
					glyph: Icons.g("trash")
					font.pixelSize: 14
					color: clearHover.hovered && Notifications.history.length > 0 ? Theme.bg : Theme.fg
				}

				UiText {
					id: clearLabel

					anchors.verticalCenter: parent.verticalCenter
					text: "Clear all"
					color: clearHover.hovered && Notifications.history.length > 0 ? Theme.bg : Theme.fg
					font.weight: Theme.weight(Font.Medium)
				}
			}

			HoverHandler {
				id: clearHover
			}

			MouseArea {
				anchors.fill: parent
				enabled: Notifications.history.length > 0
				cursorShape: Qt.PointingHandCursor
				onClicked: Notifications.clear()
			}
		}
	}

	Column {
		width: parent.width
		spacing: 8

		Repeater {
			model: root.shown

			delegate: NotificationCard {
				required property var modelData

				width: parent.width
				notification: modelData
				onFinished: Notifications.dismiss(modelData)
			}
		}
	}

	Rectangle {
		visible: root.shown.length === 0
		width: parent.width
		height: Math.max(120, root.height - filters.height - root.spacing)
		radius: Theme.radiusCard
		color: Qt.alpha(Theme.surface, 0.6)

		Column {
			anchors.centerIn: parent
			spacing: 8

			Glyph {
				anchors.horizontalCenter: parent.horizontalCenter
				glyph: Notifications.dnd ? Icons.g("bell-off") : Icons.g("bell")
				font.pixelSize: 26
				font.weight: Font.Normal
				color: Theme.fgMuted
			}

			UiText {
				anchors.horizontalCenter: parent.horizontalCenter
				text: root.filter === "all" ? "No notifications" : "Nothing from " + (root.filter === "older" ? "before yesterday" : root.filter)
				color: Theme.fgMuted
			}
		}
	}
}
