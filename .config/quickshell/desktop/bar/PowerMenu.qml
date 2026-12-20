pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.widgets

// The power menu, a HangingPanel like the control center: a row of tiles unfolds from the bar. Arrows or
// a click pick, Enter or a click runs (Log Out, Reboot and Shut Down count down 3 s on the tile first:
// again runs it at once, Escape or another tile calls it off),
// 1–5 jump. The keys come through the compositor's "power" mode (Panel), on i3 and sway alike.
HangingPanel {
	id: root

	name: "power"
	open: Panel.powerOpen
	panelWidth: Panel.sizes.power.width
	panelHeight: Panel.sizes.power.height
	onDismissed: Panel.closePower()

	Column {
		anchors.fill: parent
		anchors.margins: 16
		anchors.topMargin: 14
		spacing: 10

		Item {
			id: tiles

			// whole pixels: text on a fraction of one comes out blurred
			readonly property int gap: 7
			readonly property int tile: Math.floor((width - 4 * gap) / 5)

			width: parent.width
			height: 86

			Repeater {
				model: Panel.actions

				delegate: Rectangle {
					id: action

					required property var modelData
					required property int index

					readonly property bool armed: Panel.armed === index
					readonly property bool picked: Panel.selected === index

					x: index * (tiles.tile + tiles.gap)
					width: tiles.tile
					height: tiles.height
					radius: Theme.radiusPanel
					color: armed ? Qt.tint(Theme.surface, Qt.alpha(Theme.error, 0.28)) : Theme.surface
					clip: true

					Behavior on color {
						enabled: !Theme.switching
						ColorAnimation {
							duration: Theme.quick
							easing.type: Theme.curve
						}
					}

					Column {
						anchors.centerIn: parent
						spacing: 8

						Glyph {
							anchors.horizontalCenter: parent.horizontalCenter
							glyph: Icons.g(action.modelData.glyph)
							font.pixelSize: 25
							color: action.armed ? Theme.error : action.picked ? Theme.primary : Theme.fg

							Behavior on color {
								enabled: !Theme.switching
								ColorAnimation {
									duration: Theme.normal
									easing.type: Theme.curve
								}
							}
						}

						UiText {
							anchors.horizontalCenter: parent.horizontalCenter
							text: action.armed ? "Now" : action.modelData.label
							color: action.armed ? Theme.error : Theme.fg
							font.pixelSize: Theme.textCaption
							font.weight: Font.DemiBold
						}
					}

					// the countdown, filling along the tile's foot over the 3 s
					Rectangle {
						anchors.bottom: parent.bottom
						height: 4
						color: Theme.error
						width: 0

						NumberAnimation on width {
							running: action.armed
							from: 0
							to: action.width
							duration: 3000
						}

						visible: action.armed
					}

					MouseArea {
						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						onClicked: Panel.activate(action.index)
					}
				}
			}

			// one highlight that slides to the picked tile (a tint and a thin edge; clicks pass through)
			Rectangle {
				x: Panel.selected * (tiles.tile + tiles.gap)
				width: tiles.tile
				height: tiles.height
				radius: Theme.radiusPanel
				color: Qt.alpha(Theme.primary, 0.14)
				border.width: 1
				border.color: Qt.alpha(Theme.primary, 0.26)
				opacity: Panel.armed >= 0 ? 0 : 1

				Behavior on x {
					enabled: root.progress === 1 // at the first tile from its first frame
					NumberAnimation {
						duration: Theme.normal
						easing.type: Easing.InOutCubic
					}
				}

				Behavior on opacity {
					NumberAnimation {
						duration: Theme.quick
						easing.type: Theme.curve
					}
				}
			}
		}

		UiText {
			text: Panel.armed >= 0 ? `${Panel.actions[Panel.armed].label} in 3 s  ·  again for now  ·  Esc calls it off` : "← → pick  ·  Enter runs  ·  1–5 jump"
			color: Panel.armed >= 0 ? Theme.error : Theme.fgMuted
			font.pixelSize: Theme.textCaption
			font.weight: Font.DemiBold
		}
	}
}
