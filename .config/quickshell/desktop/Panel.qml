pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Shell state: the bar, the levels shown in the clock, and the hanging panels. While the power menu is
// open i3 or sway is in mode "power" and sends its keys back over IPC.
Singleton {
	id: root

	property bool barShown: true
	property bool peek: false // the hidden bar showing while the pointer is at the edge
	property bool osdShown: false
	property bool settingsOpen: false
	property string settingsPage: "appearance"
	property bool controlOpen: false
	property string controlPage: "home"
	property bool clipboardOpen: false
	property bool authOpen: false // the polkit password prompt
	property bool captureOpen: false
	property string captureAsk: "" // "shot" or "record": the panel only asks which screen
	property bool launcherOpen: false
	property string launcherMode: "apps" // apps, emoji, files or themes
	property bool wallpaperOpen: false
	property bool powerOpen: false
	property var islands: ({}) // screen name -> the bar's rect on it (screen coordinates from its origin)

	// One panel open at a time (a panel takes the keyboard only while open, not while it folds away)
	readonly property var panels: ["control", "clipboard", "capture", "launcher", "wallpaper", "power"]

	// each panel's size, centred under the bar, which opens its outline there (hangingWidth)
	readonly property var sizes: ({
			control: Qt.size(760, 720), // the home page whole, two players and all, at 115% text
			clipboard: Qt.size(920, 580),
			wallpaper: Qt.size(860, 600),
			launcher: Qt.size(640, 560),
			capture: Qt.size(520, 414),
			power: Qt.size(680, 142),
			auth: Qt.size(480, 250)
		})
	readonly property int fillet: 18
	readonly property string hanging: authOpen ? "auth" : panels.find(p => root[p + "Open"]) ?? ""
	readonly property int hangingWidth: sizes[hanging]?.width ?? 0
	property string hangingScreen: "" // the screen a panel hangs on (pinned as it opens: HangingPanel)

	function opened(name: string): void {
		if (name === "auth" ? authOpen : root[name + "Open"])
			panels.forEach(p => {
				if (p !== name)
					root[p + "Open"] = false;
			});
	}

	onControlOpenChanged: opened("control")
	onClipboardOpenChanged: opened("clipboard")
	onCaptureOpenChanged: opened("capture")
	onLauncherOpenChanged: opened("launcher")
	onWallpaperOpenChanged: opened("wallpaper")
	onAuthOpenChanged: opened("auth")
	// another panel can close it too, so its keys go back here
	onPowerOpenChanged: {
		opened("power");
		armed = -1;
		WindowManager.command(powerOpen ? 'mode "power"' : 'mode "default"');
	}

	// ask is "shot" or "record" to go straight to choosing a screen
	function openCapture(ask: string): void {
		captureAsk = ask === "shot" || ask === "record" ? ask : "";
		captureOpen = true;
	}

	function toggleLauncher(mode: string): void {
		if (launcherOpen && launcherMode === mode) {
			launcherOpen = false;
			return;
		}
		launcherMode = mode || "apps";
		launcherOpen = true;
	}

	function showing(page: string): bool {
		return controlOpen && controlPage === page;
	}

	function toggleControl(page: string): void {
		if (controlOpen && controlPage === page) {
			controlOpen = false;
			return;
		}
		controlPage = page;
		controlOpen = true;
	}

	property string osdKind: "volume" // volume, mic, brightness, caps or num
	property real osdValue: 0
	property bool osdMuted: false
	property int selected: 0
	property int armed: -1 // the action counting down to run (power.confirm), or -1

	// Lock keeps the laptop running (closing the lid only locks too); nothing hibernates. Actions
	// that end the session count down 3 s while power.confirm is on: a second press runs one at once,
	// moving to another tile or closing the menu (Escape) calls it off.
	readonly property var actions: [
		{ id: "lock", glyph: "lock", label: "Lock", confirm: false },
		{ id: "logout", glyph: "logout", label: "Log Out", confirm: true },
		{ id: "suspend", glyph: "zzz", label: "Lock & Suspend", confirm: false },
		{ id: "reboot", glyph: "refresh", label: "Reboot", confirm: true },
		{ id: "poweroff", glyph: "power", label: "Shut Down", confirm: true }
	]

	function osd(kind: string, value: real, muted: bool): void {
		osdKind = kind;
		osdValue = value;
		osdMuted = muted;
		osdShown = true;
		osdTimer.restart();
	}

	function toggleBar(): void {
		barShown = !barShown;
		peek = false;
	}

	function openPower(): void {
		selected = 0;
		powerOpen = true;
	}

	function closePower(): void {
		powerOpen = false;
	}

	function togglePower(): void {
		powerOpen ? closePower() : openPower();
	}

	function move(step: int): void {
		selected = (selected + step + actions.length) % actions.length;
		armed = -1;
	}

	function activate(index: int): void {
		if (index < 0 || index >= actions.length)
			return;
		selected = index;
		if (Config.power.confirm && actions[index].confirm && armed !== index) {
			armed = index;
			armTimer.restart();
			return;
		}
		armed = -1;
		closePower();
		pending = actions[index].id;
		run.restart(); // once the menu has folded away, so the lock screen's blur doesn't catch it
	}

	property string pending: ""

	Timer {
		id: run

		interval: 340
		onTriggered: root.execute(root.pending)
	}

	function execute(id: string): void {
		if (id === "suspend")
			return Lock.suspend();
		// the locker (desktop lock, run by xss-lock on X11) locks for lock-session and before sleep
		Quickshell.execDetached({
			lock: ["loginctl", "lock-session"],
			logout: [WindowManager.msg, "exit"],
			reboot: ["systemctl", "reboot"],
			poweroff: ["systemctl", "poweroff"]
		}[id]);
	}

	Timer {
		id: osdTimer

		interval: Config.osd.timeout
		onTriggered: root.osdShown = false
	}

	// the countdown: when it ends, the armed action runs (unless it was called off meanwhile)
	Timer {
		id: armTimer

		interval: 3000
		onTriggered: if (root.armed >= 0 && root.powerOpen) root.activate(root.armed)
	}
}
