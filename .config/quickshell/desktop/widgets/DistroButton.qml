import QtQuick
import Quickshell.Io
import qs

// The bar's menu: the distro's small logo (Nerd Font, from /etc/os-release's ID) on a pill-coloured
// chip, as the first thing on the bar; opens the control center.
Text {
	id: root

	// Nerd Font's nf-linux logos by os-release ID; Tux for the rest
	readonly property var logos: ({
			arch: "\uf303", endeavouros: "\uf322", manjaro: "\uf312", cachyos: "\uf303", artix: "\uf31f",
			ubuntu: "\uf31b", debian: "\uf306", fedora: "\uf30a", nixos: "\uf313", opensuse: "\uf314",
			"opensuse-tumbleweed": "\uf314", linuxmint: "\uf30e", pop: "\uf32a", gentoo: "\uf30d",
			void: "\uf32e", alpine: "\uf300", centos: "\uf304", rhel: "\uef5d"
		})
	property string distro: ""
	// the chip Section draws round it: the pill colour, as on or active things are
	readonly property color capsule: Panel.controlOpen ? Theme.chipHover : Theme.primary

	text: logos[distro] ?? "\uf31a"
	color: Panel.controlOpen ? Theme.fg : Theme.primaryText
	font.family: Theme.fontIcons
	font.pixelSize: Theme.barIconSize
	verticalAlignment: Text.AlignVCenter

	FileView {
		path: "/etc/os-release"
		onLoaded: root.distro = (text().match(/^ID="?([^"\n]+)"?$/m) ?? [, ""])[1]
	}

	MouseArea {
		anchors.fill: parent
		anchors.margins: -8
		cursorShape: Qt.PointingHandCursor
		onClicked: Panel.toggleControl("home")
	}
}
