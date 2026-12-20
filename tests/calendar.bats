#!/usr/bin/env bats
# The calendar's quick add (services/when.js): an event, reminder or alarm typed in plain words
# ("standup tomorrow 10:30 weekdays"), read into a day, a time, how often and what it is. The file is
# QML's JavaScript, read here without its ".pragma library" line. "Now" is Sunday 20 Dec 2026, 09:00.

when() {
	node -e '
const fs = require("fs");
const src = fs.readFileSync(process.argv[1], "utf8").replace(/^\.pragma library.*$/m, "");
const parse = new Function(src + "; return parse;")();
const r = parse(process.argv[2], new Date(2026, 11, 20, 9, 0));
console.log([r.date, r.time, r.repeat, r.text].join("|"));' "$BATS_TEST_DIRNAME/../.config/quickshell/desktop/services/when.js" "$1"
}

@test "a day, a time and how often, the rest is what" {
	[ "$(when 'standup tomorrow 10:30 weekdays')" = "2026-12-21|10:30|weekdays|standup" ]
}

@test "days: today, tomorrow, a weekday (the next one), in N days, a date" {
	[ "$(when 'call mum today')" = "2026-12-20|||call mum" ]
	[ "$(when 'gym tomorrow')" = "2026-12-21|||gym" ]
	[ "$(when 'review fri')" = "2026-12-25|||review" ]
	[ "$(when 'review on friday')" = "2026-12-25|||review" ]
	[ "$(when 'review sunday')" = "2026-12-27|||review" ] # today is Sunday: the next one
	[ "$(when 'renew in 3 days')" = "2026-12-23|||renew" ]
	[ "$(when 'party 31 dec')" = "2026-12-31|||party" ]
	[ "$(when 'party dec 31')" = "2026-12-31|||party" ]
	[ "$(when 'taxes 15 jan')" = "2027-01-15|||taxes" ] # a date gone by this year: next year's
	[ "$(when 'trip 2027-02-03')" = "2027-02-03|||trip" ]
}

@test "times: 24-hour, a span, am and pm, at" {
	[ "$(when 'dentist 14:30')" = "2026-12-20|14:30||dentist" ]
	[ "$(when 'meeting 10:30-11:15 tomorrow')" = "2026-12-21|10:30-11:15||meeting" ]
	[ "$(when 'lunch at 1pm')" = "2026-12-20|13:00||lunch" ]
	[ "$(when 'wake 7am weekdays')" = "2026-12-20|07:00|weekdays|wake" ]
	[ "$(when 'call 9:15pm')" = "2026-12-20|21:15||call" ]
	[ "$(when 'standup at 9')" = "2026-12-20|09:00||standup" ]
}

@test "how often: daily, every day, weekdays, weekly, every week, monthly" {
	[ "$(when 'vitamins 08:00 daily')" = "2026-12-20|08:00|daily|vitamins" ]
	[ "$(when 'vitamins every day 8am')" = "2026-12-20|08:00|daily|vitamins" ]
	[ "$(when 'backup weekly sat')" = "2026-12-26||weekly|backup" ]
	[ "$(when 'backup every week')" = "2026-12-20||weekly|backup" ]
	[ "$(when 'rent monthly 1 jan')" = "2027-01-01||monthly|rent" ]
}

@test "plain text stays itself, today and untimed; words inside it aren't taken" {
	[ "$(when 'buy milk')" = "2026-12-20|||buy milk" ]
	[ "$(when 'read the daily planet 14:00')" = "2026-12-20|14:00||read the daily planet" ]
	[ "$(when 'mondays are hard')" = "2026-12-20|||mondays are hard" ]
	[ "$(when 'meet at the cafe')" = "2026-12-20|||meet at the cafe" ]
}

@test "describe: what it understood, for the hint under the field" {
	run node -e '
const fs = require("fs");
const src = fs.readFileSync(process.argv[1], "utf8").replace(/^\.pragma library.*$/m, "");
const { parse, describe } = new Function(src + "; return { parse, describe };")();
const now = new Date(2026, 11, 20, 9, 0);
console.log(describe(parse("standup tomorrow 10:30 weekdays", now), now));
console.log(describe(parse("buy milk", now), now));' "$BATS_TEST_DIRNAME/../.config/quickshell/desktop/services/when.js"
	[ "${lines[0]}" = "Mon 21 Dec, 10:30, weekdays" ]
	[ "${lines[1]}" = "Today" ]
}
