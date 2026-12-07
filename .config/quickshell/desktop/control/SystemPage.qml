import QtQuick
import qs
import qs.services
import qs.widgets

// System monitor: CPU, memory and temperature with their last two minutes, then disk, uptime,
// load, and last the GPU and the network.
Column {
	id: root

	readonly property string title: "System monitor"
	readonly property var actions: []
	readonly property bool fill: true // the whole height of the control center (ControlCenter)
	// the graphs share what the two rows of small cards leave, never under their own minimum
	readonly property int graphs: [true, true, Stats.temp >= 0].filter(v => v).length
	readonly property real graphHeight: Math.max(104, (height - smallCards.height - wideCards.height - spacing * (graphs + 1)) / graphs)

	// the NVIDIA card is only queried while this page is open (Stats.detail)
	// the detailed stats are read while it shows (the page is kept: hidden while the panel is closed)
	onVisibleChanged: Stats.detail += visible ? 1 : -1
	Component.onCompleted: if (visible) Stats.detail++
	Component.onDestruction: if (visible) Stats.detail--

	function speed(bytes: real): string {
		return bytes >= 1048576 ? (bytes / 1048576).toFixed(1) + " MB/s" : bytes >= 1024 ? Math.round(bytes / 1024) + " KB/s" : Math.round(bytes) + " B/s";
	}

	function uptime(seconds: real): string {
		const d = Math.floor(seconds / 86400), h = Math.floor(seconds % 86400 / 3600), m = Math.floor(seconds % 3600 / 60);
		return d > 0 ? `${d}d ${h}h ${m}m` : h > 0 ? `${h}h ${m}m` : `${m}m`;
	}

	// fixed keys for the Repeaters, so a tick updates the cards in place instead of rebuilding their graphs
	readonly property var cards: ({
			cpu: { glyph: Icons.g("gauge"), label: "CPU", value: Math.round(Stats.cpu * 100) + "%", history: Stats.cpuHistory, max: 1, show: true },
			memory: { glyph: Icons.g("cpu"), label: "Memory", value: `${Stats.memUsed.toFixed(1)} / ${Stats.memTotal.toFixed(1)} GiB`, history: Stats.memHistory, max: 1, show: true },
			temperature: { glyph: Icons.g("flame"), label: "Temperature", value: Math.round(Stats.temp) + " °C", history: Stats.tempHistory, max: 100, show: Stats.temp >= 0 },
			disk: { label: "Disk", value: `${Stats.diskUsed.toFixed(0)} / ${Stats.diskTotal.toFixed(0)} GiB`, ratio: Stats.diskTotal > 0 ? Stats.diskUsed / Stats.diskTotal : 0 },
			up: { label: "Up", value: root.uptime(Stats.uptime) },
			load: { label: "Load", value: Stats.load },
			gpu: { glyph: Icons.g("device-desktop"), label: "GPU", value: Stats.gpuName ? `${Stats.gpuName}  ${Math.round(Stats.gpu * 100)}%` : "None found", detail: (Stats.gpuName === "Intel" ? `${Math.round(Stats.gpuFreq)} MHz` : "") + (Stats.dgpuStatus ? `${Stats.gpuName === "Intel" ? "  ·  " : ""}NVIDIA ${Stats.dgpuAwake ? (Stats.dgpu || "awake") : "asleep"}` : ""), history: Stats.gpuHistory, second: [], max: 1 },
			network: { glyph: Icons.g("wifi"), label: "Network", value: "↓ " + root.speed(Stats.netDown), detail: "↑ " + root.speed(Stats.netUp), history: Stats.netDownHistory, second: Stats.netUpHistory, max: Math.max(65536, ...Stats.netDownHistory, ...Stats.netUpHistory) }
		})

	spacing: 12

	Repeater {
		model: ["cpu", "memory", "temperature"]

		delegate: Rectangle {
			id: card

			required property string modelData
			readonly property var info: root.cards[modelData]

			visible: info.show
			width: parent.width
			height: root.graphHeight
			radius: Theme.radiusCard
			color: Qt.alpha(Theme.surface, 0.8)
			clip: true

			Graph {
				anchors.left: parent.left
				anchors.right: parent.right
				anchors.bottom: parent.bottom
				height: 56
				values: card.info.history
				max: card.info.max
			}

			Row {
				x: 16
				y: 14
				spacing: 12

				Glyph {
					glyph: card.info.glyph
					font.pixelSize: 18
					color: Theme.primary
				}

				UiText {
					anchors.verticalCenter: parent.verticalCenter
					text: card.info.label
					color: Theme.fgMuted
					font.weight: Theme.weight(Font.Medium)
				}
			}

			Label {
				anchors.right: parent.right
				anchors.rightMargin: 16
				y: 14
				text: card.info.value
				font.pixelSize: Theme.size(Theme.px(15))
			}
		}
	}

	Row {
		id: smallCards

		width: parent.width
		spacing: 12

		Repeater {
			model: ["disk", "up", "load"]

			delegate: Rectangle {
				id: tile

				required property string modelData
				readonly property var info: root.cards[modelData]

				width: (parent.width - 24) / 3
				height: 76
				radius: Theme.radiusCard
				color: Qt.alpha(Theme.surface, 0.8)

				Column {
					x: 14
					anchors.verticalCenter: parent.verticalCenter
					width: parent.width - 28
					spacing: 6

					UiText {
						text: tile.info.label
						color: Theme.fgMuted
						font.pixelSize: Theme.textLabel
					}

					Label {
						width: parent.width
						horizontalAlignment: Text.AlignLeft
						elide: Text.ElideRight
						text: tile.info.value
						font.pixelSize: Theme.textBody
					}

					Rectangle {
						visible: tile.info.ratio !== undefined
						width: parent.width
						height: 4
						radius: 2
						color: Qt.alpha(Theme.overlay, 0.9)

						Rectangle {
							width: parent.width * (tile.info.ratio ?? 0)
							height: parent.height
							radius: 2
							color: Theme.primary
						}
					}
				}
			}
		}
	}

	Row {
		id: wideCards

		width: parent.width
		spacing: 12

		Repeater {
			model: ["gpu", "network"]

			delegate: Rectangle {
				id: half

				required property string modelData
				readonly property var info: root.cards[modelData]

				width: (parent.width - 12) / 2
				height: 118
				radius: Theme.radiusCard
				color: Qt.alpha(Theme.surface, 0.8)
				clip: true

				Graph {
					anchors.left: parent.left
					anchors.right: parent.right
					anchors.bottom: parent.bottom
					height: 48
					values: half.info.history
					max: half.info.max
				}

				Graph {
					visible: half.info.second.length > 0
					anchors.left: parent.left
					anchors.right: parent.right
					anchors.bottom: parent.bottom
					height: 48
					values: half.info.second
					max: half.info.max
					tint: Theme.secondary
				}

				Row {
					x: 16
					y: 14
					spacing: 12

					Glyph {
						glyph: half.info.glyph
						font.pixelSize: 18
						color: Theme.primary
					}

					UiText {
						anchors.verticalCenter: parent.verticalCenter
						text: half.info.label
						color: Theme.fgMuted
						font.weight: Theme.weight(Font.Medium)
					}
				}

				Label {
					anchors.right: parent.right
					anchors.rightMargin: 16
					y: 14
					text: half.info.value
					font.pixelSize: Theme.textBody
				}

				UiText {
					anchors.right: parent.right
					anchors.rightMargin: 16
					y: 40
					text: half.info.detail
					color: Theme.fgMuted
					font.pixelSize: Theme.textLabel
				}
			}
		}
	}
}
