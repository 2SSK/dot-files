import QtQuick
import Quickshell
import qs

// The bar's three parts as shell.json names them: start (left, or top on a side bar), centre and end
// (right, or bottom). The centre sits in the middle of the screen, the other two at the ends.
Item {
	id: root

	required property ShellScreen screen
	readonly property bool vertical: Config.vertical
	// room at the ends: with chips a little more than above and below them
	readonly property int pad: Config.bar.capsules ? Theme.barInset + 6 : Math.round(Config.bar.size / 3)

	Section {
		names: Config.bar.left
		screen: root.screen
		x: root.vertical ? (root.width - width) / 2 : root.pad
		y: root.vertical ? root.pad : (root.height - height) / 2
	}

	Section {
		names: Config.bar.center
		screen: root.screen
		x: (root.width - width) / 2
		y: (root.height - height) / 2
	}

	Section {
		names: Config.bar.right
		screen: root.screen
		x: root.vertical ? (root.width - width) / 2 : root.width - width - root.pad
		y: root.vertical ? root.height - height - root.pad : (root.height - height) / 2
	}
}
