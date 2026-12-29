pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Shell settings: ~/.config/desktop/shell.json, stowed from the repo so they're versioned. Keys
// missing from the file keep the defaults below.
Singleton {
	id: root

	readonly property JsonObject bar: adapter.bar
	readonly property JsonObject osd: adapter.osd
	readonly property JsonObject notifications: adapter.notifications
	readonly property JsonObject calendar: adapter.calendar
	readonly property JsonObject audio: adapter.audio
	readonly property JsonObject brightness: adapter.brightness
	readonly property JsonObject power: adapter.power
	readonly property JsonObject nightLight: adapter.nightLight
	readonly property JsonObject idle: adapter.idle
	readonly property JsonObject wallpaper: adapter.wallpaper
	readonly property JsonObject fonts: adapter.fonts
	readonly property JsonObject clipboard: adapter.clipboard
	// i3 docks a bar only at the top or bottom, so on X11 a side position falls back to the top
	readonly property bool wayland: !!Quickshell.env("WAYLAND_DISPLAY")
	readonly property string position: wayland || bar.position === "top" || bar.position === "bottom" ? bar.position : "top"
	readonly property bool vertical: position === "left" || position === "right"
	// the frame round the screen (Frame.qml): Wayland only, i3's bar draws its own corners
	readonly property bool frame: wayland && bar.frame

	// write shell.json soon after the last change (sliders change many times a second)
	function set(group: string, key: string, value: var): void {
		root[group][key] = value;
		save();
	}

	function save(): void {
		saveTimer.restart();
	}

	Timer {
		id: saveTimer

		interval: 400
		onTriggered: file.writeAdapter()
	}

	FileView {
		id: file

		path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/desktop/shell.json"
		watchChanges: true
		onFileChanged: reload()
		atomicWrites: false // write through the stow link into the repo instead of replacing it
		printErrors: false

		JsonAdapter {
			id: adapter

			property JsonObject bar: JsonObject {
				property bool frame: true // the bar carried on round the screen as a frame (Frame.qml)
				property bool capsules: true
				property string position: "top" // top, bottom, left or right
				property int size: 44
				property real opacity: 0.85
				// as OgloTheNerd's bar, balanced: notifications, the scratchpad and the system on the left,
				// the workspaces in the middle, the tray, battery and clock on the right ("menu", the
				// distro logo opening the control center, can go on it too)
				property var left: ["notifications", "scratchpad", "stats"]
				property var center: ["workspaces"]
				property var right: ["tray", "battery", "clock"]
			}
			property JsonObject fonts: JsonObject {
				property real scale: 1.15 // the shell's text against its base sizes
				property string collection: "inter" // the whole desktop's fonts (desktop font set): inter, geist or iosevka
				property string ui: "" // any installed family over the collection's (desktop font ui); "" the collection's
				property string mono: "" // the same for code (desktop font mono)
				property int weight: 500 // body text: 400 regular, 500 medium, 600 semibold
			}
			property JsonObject clipboard: JsonObject {
				property bool persist: true // the history outlasts a reboot
				property int max: 200 // entries kept, newest first
				property int days: 30 // older ones go
				property int images: 30 // of them pictures (each a file)
			}
			property JsonObject notifications: JsonObject {
				property int timeout: 5000 // ms a popup stays, unless the app sets its own
			}
			property JsonObject calendar: JsonObject {
				property int lead: 10 // minutes before a timed event its heads-up comes (0: only at the time)
				property int nextUp: 15 // minutes before one that the bar's clock names it
			}
			property JsonObject osd: JsonObject {
				property int timeout: 3000 // ms the OSD stays
			}
			property JsonObject audio: JsonObject {
				property int step: 5 // percent
				property bool recordMic: true // screen recordings include the microphone
			}
			property JsonObject brightness: JsonObject {
				property int step: 5
			}
			property JsonObject wallpaper: JsonObject {
				property var folders: ["~/.local/share/desktop/wallpapers", "~/Wallpaper-Bank"]
				property string rotate: "off" // off, 5m, 1h, 1d or boot
			}
			property JsonObject idle: JsonObject {
				property int dim: 4 // minutes alone until the screen dims (0: never)
				property int lock: 5 // until it locks
				property int off: 10 // until the screen switches off
			}
			property JsonObject nightLight: JsonObject {
				property int temperature: 4000 // K: lower is warmer
				property bool schedule: false // on by itself between from and to
				property string from: "19:00"
				property string to: "07:00"
			}
			property JsonObject power: JsonObject {
				property bool confirm: true // a second press runs the action
				property int batteryLow: 25 // % at which the battery turns red and warns
			}
		}
	}
}
