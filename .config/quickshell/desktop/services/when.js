.pragma library

// The calendar's quick add: an event, reminder or alarm in plain words, "standup tomorrow 10:30
// weekdays". The day, time and how often are read off the end of the line, one phrase at a time,
// until a word isn't one of them; the rest is what it is (so "read the daily planet 14:00" keeps its
// "daily"). parse(text, now) gives { date: "yyyy-mm-dd", time: "HH:MM" or "HH:MM-HH:MM" or "",
// repeat: "" or daily, weekdays, weekly, monthly, text }. Days: today, tomorrow, a weekday (the next
// one, never today), "in N days", "21 dec", "dec 21", "2027-02-03" (a day gone by this year is next
// year's). Times: 14:30, 10:30-11:15, 1pm, 9:15pm, at 9. How often: daily (every day), weekdays,
// weekly (every week), monthly (every month).

const MONTHS = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];
const WEEKDAYS = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"];
const MONTH = "(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*";
const WEEKDAY = "(mon|tue|wed|thu|fri|sat|sun)(?:day|s|sday|nesday|rsday|urday|r|rs)?";

function pad(n) {
	return String(n).padStart(2, "0");
}

function key(d) {
	return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

function startOf(now) {
	return new Date(now.getFullYear(), now.getMonth(), now.getDate());
}

function plusDays(d, n) {
	return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
}

// a day and month: this year's, or next year's once it has gone by
function dayMonth(today, day, month) {
	const d = new Date(today.getFullYear(), month, day);
	return d < today ? new Date(today.getFullYear() + 1, month, day) : d;
}

function clock(hour, minute, half) {
	let h = Number(hour);
	if (half === "pm" && h < 12)
		h += 12;
	if (half === "am" && h === 12)
		h = 0;
	return h <= 23 && Number(minute) <= 59 ? `${pad(h)}:${pad(minute)}` : null;
}

// each phrase: a pattern matched at the end of what's left, and what it sets
function phrases(today) {
	return [
		{ re: "(\\d{1,2}):(\\d{2})\\s*-\\s*(\\d{1,2}):(\\d{2})", time: m => {
			const a = clock(m[1], m[2]), b = clock(m[3], m[4]);
			return a && b ? `${a}-${b}` : null;
		} },
		{ re: "(?:at\\s+)?(\\d{1,2})(?::(\\d{2}))?\\s*(am|pm)", time: m => clock(m[1], m[2] ?? 0, m[3]) },
		{ re: "(?:at\\s+)?(\\d{1,2}):(\\d{2})", time: m => clock(m[1], m[2]) },
		{ re: "at\\s+(\\d{1,2})", time: m => clock(m[1], 0) },
		{ re: "today", date: () => today },
		{ re: "tomorrow", date: () => plusDays(today, 1) },
		{ re: "in\\s+(\\d{1,3})\\s+days?", date: m => plusDays(today, Number(m[1])) },
		{ re: `(?:on\\s+)?${WEEKDAY}`, date: m => {
			const want = WEEKDAYS.indexOf(m[1]);
			return plusDays(today, (want - today.getDay() + 7) % 7 || 7);
		} },
		{ re: "(\\d{4})-(\\d{2})-(\\d{2})", date: m => new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3])) },
		{ re: `(?:on\\s+)?(\\d{1,2})\\s+${MONTH}`, date: m => dayMonth(today, Number(m[1]), MONTHS.indexOf(m[2])) },
		{ re: `(?:on\\s+)?${MONTH}\\s+(\\d{1,2})`, date: m => dayMonth(today, Number(m[2]), MONTHS.indexOf(m[1])) },
		{ re: "daily|every\\s+day", repeat: () => "daily" },
		{ re: "weekdays|every\\s+weekday", repeat: () => "weekdays" },
		{ re: "weekly|every\\s+week", repeat: () => "weekly" },
		{ re: "monthly|every\\s+month", repeat: () => "monthly" }
	];
}

function parse(text, now) {
	const today = startOf(now || new Date());
	const found = { date: null, time: "", repeat: "" };
	let rest = String(text).trim();
	const list = phrases(today);
	for (let more = true; more;) {
		more = false;
		for (const p of list) {
			// the phrase as the line's last words (a whole word: "mondays" isn't Monday)
			const m = rest.match(new RegExp(`(?:^|\\s)(?:${p.re})$`, "i"));
			if (!m)
				continue;
			const groups = m.slice(1).map(g => g === undefined ? undefined : g.toLowerCase());
			groups.unshift(m[0]);
			const field = p.time ? "time" : p.date ? "date" : "repeat";
			const value = (p.time || p.date || p.repeat)(groups);
			if (value === null || (field === "date" ? found.date !== null : found[field] !== ""))
				continue; // not a valid one, or that's set already: it stays in the text
			found[field] = value;
			rest = rest.slice(0, m.index).trim();
			more = rest !== "";
			break;
		}
	}
	return { date: key(found.date || today), time: found.time, repeat: found.repeat, text: rest };
}

// what it understood, for a hint under the field: "Mon 21 Dec, 10:30, weekdays", or "Today"
function describe(r, now) {
	const today = key(startOf(now || new Date()));
	const [y, m, d] = r.date.split("-").map(Number);
	const day = new Date(y, m - 1, d);
	const names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
	const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
	const label = r.date === today ? "Today" : `${names[day.getDay()]} ${day.getDate()} ${months[day.getMonth()]}${y !== Number(today.slice(0, 4)) ? " " + y : ""}`;
	return [label, r.time, r.repeat].filter(s => s).join(", ");
}
