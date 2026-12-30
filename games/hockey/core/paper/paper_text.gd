class_name PaperText
extends RefCounted
## Small grammar helpers for the newspaper: numbers as words, possessives, dates and lists.

const NUMBERS: Array[String] = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
const ORDINALS: Array[String] = ["zeroth", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const DAYS: Array[String] = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]


## One to nine as words, the rest as digits, the way sports pages do it.
static func number(value: int) -> String:
	return NUMBERS[value] if value >= 0 and value < 10 else str(value)


## "first", "second", and "23rd" for the big ones.
static func ordinal(value: int) -> String:
	if value >= 0 and value <= 10:
		return ORDINALS[value]
	return ordinal_digits(value)


## "1st", "22nd", "113th".
static func ordinal_digits(value: int) -> String:
	var ending := "th"
	if value % 100 < 11 or value % 100 > 13:
		ending = {1: "st", 2: "nd", 3: "rd"}.get(value % 10, "th")
	return "%d%s" % [value, ending]


## "Breakers'" and "Halifax's".
static func possessive(name: String) -> String:
	return name + ("'" if name.ends_with("s") or name.ends_with("S") else "'s")


## "a" or "an" for a number that is said aloud, such as "an 8-2 win" and "an 11-save night".
static func article(value: int) -> String:
	return "an" if value == 8 or value == 11 or value == 18 or (value >= 80 and value < 90) else "a"


## "A", "A and B", "A, B and C".
static func list(items: Array) -> String:
	if items.size() <= 1:
		return str(items[0]) if items.size() == 1 else ""
	return ", ".join(items.slice(0, -1)) + " and " + str(items[-1])


## "14:32"
static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


## "Wednesday, October 7, 2026" from "2026-10-07".
static func long_date(iso: String) -> String:
	var parts := Time.get_datetime_dict_from_datetime_string(iso, true)
	return "%s, %s %d, %d" % [DAYS[int(parts["weekday"])], MONTHS[int(parts["month"]) - 1], int(parts["day"]), int(parts["year"])]


## "Wednesday" from "2026-10-07".
static func weekday(iso: String) -> String:
	return DAYS[int(Time.get_datetime_dict_from_datetime_string(iso, true)["weekday"])]


## "Oct. 7" style short date: "October 7".
static func short_date(iso: String) -> String:
	var parts := Time.get_datetime_dict_from_datetime_string(iso, true)
	return "%s %d" % [MONTHS[int(parts["month"]) - 1], int(parts["day"])]


## The first letter as a capital, the rest as it is.
static func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## "1 goal", "2 goals".
static func count(value: int, word: String) -> String:
	return "%s %s%s" % [number(value), word, "" if value == 1 else "s"]


## ".917" the way sports pages print a save percentage.
static func rate(value: float) -> String:
	return ("%.3f" % value).trim_prefix("0") if value < 1.0 else "1.000"
