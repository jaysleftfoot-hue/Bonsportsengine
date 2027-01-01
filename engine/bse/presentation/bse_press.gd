class_name BsePress
extends RefCounted
## How the press ranks people. Everybody is measured by what is publicly known, and the papers talk some up and others down for a
## few weeks at a time. It comes from who it is and which week it is, never from the league's own luck, so nothing has to be saved.

## Weeks until the papers have a fresh opinion of somebody.
const LASTS := 4


## Between -1 and 1: how the papers feel about him this week.
static func mood(who: int, week: int) -> float:
	var at := float(maxi(week, 0)) / LASTS + absi(hash(who)) % 97 / 97.0
	var from := floori(at)
	return lerpf(_opinion(who, from), _opinion(who, from + 1), at - from)


static func _opinion(who: int, number: int) -> float:
	# Words that look alike have hashes that are alike, so the hash only seeds the draw.
	return rand_from_seed(hash("%d/press/%d" % [who, number]))[0] % 2001 / 1000.0 - 1.0


## The list in the order of the papers: { thing, place, move }, move being how many places he went up since last week.
## `worth` gives what is publicly thought of a thing and `who` its number. `swing` is how much a mood counts for.
static func rank(things: Array, worth: Callable, who: Callable, week: int, swing: float) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for thing: Variant in things:
		var known := float(worth.call(thing))
		var number := int(who.call(thing))
		rows.append({"thing": thing, "who": number, "now": known + mood(number, week) * swing, "before": known + mood(number, week - 1) * swing})
	_sort(rows, "before")
	for i in rows.size():
		rows[i]["move"] = i
	_sort(rows, "now")
	for i in rows.size():
		rows[i]["place"] = i + 1
		rows[i]["move"] = int(rows[i]["move"]) - i if week > 0 else 0
	return rows


static func _sort(rows: Array[Dictionary], by: String) -> void:
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a[by] > b[by] if a[by] != b[by] else a["who"] < b["who"])


## "+3", "-1" or nothing.
static func move_text(move: int) -> String:
	return "%+d" % move if move != 0 else ""


## One of some phrases, always the same one for the same key.
static func say(key: String, phrases: Array) -> String:
	return str(phrases[absi(hash(key)) % phrases.size()])


## A guess at who takes whom, one turn for each team in `teams`: { number, team, row, fit, first }, first being whether he was the best one left.
## `fit(team, thing)` says how much that team needs him, in the same points as his worth. `key` keeps the guess the same all week.
static func mock(ranked: Array[Dictionary], teams: Array, fit: Callable, key: String, reach := 10) -> Array[Dictionary]:
	var left := ranked.duplicate()
	var found: Array[Dictionary] = []
	for i in teams.size():
		var best := {}
		var top := -1e9
		var need := 0.0
		for row: Dictionary in left.slice(0, reach):
			var wish := float(fit.call(teams[i], row["thing"]))
			var value: float = row["now"] + wish + rand_from_seed(hash("%s/%d/%d" % [key, i, row["who"]]))[0] % 1001 / 1000.0 * 2.6
			if value > top:
				top = value
				best = row
				need = wish
		if best.is_empty():
			break
		var is_first: bool = best == left[0]
		left.erase(best)
		found.append({"number": i + 1, "team": teams[i], "row": best, "fit": need, "first": is_first})
	return found


## Why a team would take him there, in a few words. `job` is what he plays, such as "center".
static func why(pick: Dictionary, job: String) -> String:
	var place: int = pick["row"]["place"]
	var number: int = pick["number"]
	var key := "%d/why/%d" % [pick["row"]["who"], number]
	if number - place >= 6:
		return say(key, ["Slides down to them", "Nobody expected him here", "Too good to pass on"])
	if float(pick["fit"]) >= 1.2:
		return say(key, ["They need help at %s" % job, "No sure starter at %s" % job, "Short at %s" % job])
	if place - number >= 5:
		return say(key, ["Earlier than we have him", "A reach, but they like him"])
	if not pick["first"]:
		return say(key, ["They like him more than most", "Fits what they do", "The name we keep hearing"])
	return say(key, ["Best on the board", "Talent comes first", "The plain choice here"])


# Words for stories

const NUMBERS: Array[String] = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]


## One to nine as words, the rest as digits.
static func number(value: int) -> String:
	return NUMBERS[value] if value >= 0 and value < 10 else str(value)


## "an 11", "a 12". For a gap in front of a noun.
static func an(value: int) -> String:
	var word := number(value)
	return ("an " if value in [8, 11, 18] or value / 10 == 8 else "a ") + word


## "a touchdown", "two touchdowns". `one` is the article.
static func count(value: int, word: String, one := "one") -> String:
	return "%s %s" % [one, word] if value == 1 else "%s %ss" % [number(value), word]


static func ordinal(value: int) -> String:
	var words: Array[String] = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth"]
	if value > 0 and value < 10:
		return words[value]
	return "%d%s" % [value, "th" if value % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(value % 10, "th")]


## "A", "A and B", "A, B and C".
static func list(items: Array) -> String:
	return ", ".join(items.slice(0, -1)) + " and " + str(items[-1]) if items.size() > 1 else (str(items[0]) if items.size() == 1 else "")


## A phrase for this key with its gaps filled. Phrases that need something nobody knows are left out.
static func write(key: String, phrases: Array, facts: Dictionary) -> String:
	var fitting := phrases.filter(func(one: String) -> bool:
		for gap: String in one.split("{").slice(1):
			if str(facts.get(gap.get_slice("}", 0), "")) == "":
				return false
		return true)
	return say(key, fitting).format(facts) if not fitting.is_empty() else ""
