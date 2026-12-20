pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory and temperature every 2 s, for the bar's level chips (SystemStats).
Singleton {
	id: root

	property real cpu: 0 // 0–1
	property real memUsed: 0 // GiB
	property real memTotal: 0
	readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0 // 0–1
	property real temp: -1 // °C; -1 without a sensor
	property string tempFile: ""
	// running hot, for the bar: on at 85 °C, off a little below (no flicker)
	property bool tempHot: false
	onTempChanged: tempHot = temp >= 85 || (tempHot && temp >= 80)
	property var previous: null

	function update(): void {
		const times = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
		const idle = times[3] + times[4]; // idle + iowait
		const total = times.reduce((sum, t) => sum + t, 0);
		if (previous && total > previous.total)
			cpu = 1 - (idle - previous.idle) / (total - previous.total);
		previous = { idle, total };

		const kib = key => Number((meminfo.text().match(new RegExp(`^${key}:\\s+(\\d+)`, "m")) ?? [0, 0])[1]);
		memTotal = kib("MemTotal") / 1048576;
		memUsed = memTotal - kib("MemAvailable") / 1048576;

		if (tempFile) {
			thermal.reload();
			temp = Number(thermal.text().trim()) / 1000;
		}
	}

	FileView {
		id: stat

		path: "/proc/stat"
		blockLoading: true
	}

	FileView {
		id: meminfo

		path: "/proc/meminfo"
		blockLoading: true
	}

	// the CPU's sensor: the package temperature from hwmon, else the thermal zone
	Process {
		running: true
		command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in coretemp|k10temp|zenpower|cpu_thermal) echo $h/temp1_input; exit;; esac; done; for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat $z/type)\" = x86_pkg_temp ] && echo $z/temp && exit; done"]
		stdout: StdioCollector {
			onStreamFinished: root.tempFile = text.trim()
		}
	}

	FileView {
		id: thermal

		path: root.tempFile
		blockLoading: true
		printErrors: false
	}

	Timer {
		interval: 2000
		running: true
		repeat: true
		triggeredOnStart: true
		onTriggered: {
			stat.reload();
			meminfo.reload();
			root.update();
		}
	}
}
