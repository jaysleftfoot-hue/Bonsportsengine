class_name FactCheck
extends RefCounted
## A test tool: reads an article against its fact sheet and lists everything in it the sheet does not support,
## such as a number or a name that is nowhere in the game's records. The game itself never runs it; the tests run it
## over every article the writer makes.

const GAME_WORDS: Array[int] = [90, 520]
const WEEK_WORDS: Array[int] = [80, 620]
const HEADLINE_LETTERS := 110
## Words that begin with a capital without being names from the sheet.
const KNOWN_WORDS: Array[String] = [
	"Game", "Division", "Conference", "League", "No", "OT", "I", "The", "A", "An", "It", "He", "His", "They", "Their", "In", "On", "At", "With", "After", "Before", "But", "And", "For", "That", "This",
]
const NUMBER_WORDS := {
	"two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12,
	"twice": 2, "fourth": 4, "fifth": 5, "sixth": 6, "seventh": 7, "eighth": 8, "ninth": 9, "tenth": 10, "pair": 2, "trio": 3,
}
const FORBIDDEN: Array[String] = ["{", "}", "[", "]", "<", ">", "**", "##", "fact sheet"]

static var _numbers := RegEx.create_from_string("\\d+(?::\\d+)?")
static var _words := RegEx.create_from_string("[\\p{L}][\\p{L}\\p{M}'’\\-]*")
static var _asked := {}


## Everything wrong with an article, in plain words. Empty when it may be printed.
static func problems(text: Dictionary, facts: Dictionary) -> Array[String]:
	var wrong: Array[String] = []
	if text.is_empty():
		return ["The answer could not be read"]
	var is_week: bool = facts.get("kind", "game") == "week"
	var headline := str(text["headline"])
	var paragraphs: Array = text["paragraphs"]
	var whole := "%s. %s. %s" % [headline, text["subhead"], " ".join(paragraphs)]
	var words := whole.split(" ", false).size()
	var limits := WEEK_WORDS if is_week else GAME_WORDS
	if headline == "" or headline.length() > HEADLINE_LETTERS:
		wrong.append("The headline is missing or too long")
	if paragraphs.size() < 2 or paragraphs.size() > 10:
		wrong.append("It has %d paragraphs" % paragraphs.size())
	if words < limits[0] or words > limits[1]:
		wrong.append("It is %d words long" % words)
	var lower := whole.to_lower()
	for mark in FORBIDDEN:
		if lower.contains(mark):
			wrong.append("It contains %s" % mark)
	var allowed := _allowed(facts)
	var numbers: Dictionary = allowed["numbers"]
	for found in _numbers.search_all(whole):
		if not numbers.has(found.get_string()):
			wrong.append("The number %s is not on the fact sheet" % found.get_string())
	# Numbers written as words count too, from three up: "one" and "two", "first" and "second" are also plain words.
	for value in range(3, PaperText.NUMBERS.size()):
		for word: String in [PaperText.NUMBERS[value], PaperText.ORDINALS[value]]:
			if not numbers.has(str(value)) and _has_word(lower, word) and not (value == 3 and word == "third"):
				wrong.append("The number %s is not on the fact sheet" % word)
	var names: Dictionary = allowed["words"]
	var starts := _sentence_starts(whole)
	var found_words := _words.search_all(whole)
	for index in found_words.size():
		var word := found_words[index].get_string()
		var plain := word.trim_suffix("'s").trim_suffix("’s").trim_suffix("'").trim_suffix("’")
		if NUMBER_WORDS.has(plain.to_lower()) and not numbers.has(str(NUMBER_WORDS[plain.to_lower()])):
			wrong.append("The number %s is not on the fact sheet" % plain)
		if plain.left(1) == plain.left(1).to_lower() or names.has(plain) or plain in KNOWN_WORDS:
			continue
		var known_parts := true
		for part in plain.split("-"):
			known_parts = known_parts and (names.has(part) or part in KNOWN_WORDS)
		if known_parts:
			continue
		# The first word of a sentence has a capital anyway. It is only a name if another capital follows it.
		if starts.has(found_words[index].get_start()):
			var next := found_words[index + 1].get_string() if index + 1 < found_words.size() else ""
			var follows := index + 1 < found_words.size() and found_words[index + 1].get_start() == found_words[index].get_end() + 1
			if not (follows and next.left(1) != next.left(1).to_lower() and not names.has(next) and not next in KNOWN_WORDS):
				continue
		wrong.append("The name %s is not on the fact sheet" % plain)
	if not is_week:
		var goals: Array = facts["goals"]
		var score := "%d-%d" % [maxi(int(goals[0]), int(goals[1])), mini(int(goals[0]), int(goals[1]))]
		if not whole.contains(score):
			wrong.append("The final score %s is missing" % score)
		for team: Dictionary in facts["teams"]:
			var name := str(team["name"]) if str(team["name"]) != "" else str(team["city"])
			if not whole.contains(name):
				wrong.append("%s are not mentioned" % name)
	return wrong


## Where sentences begin in a text, as positions of their first letters.
static func _sentence_starts(text: String) -> Dictionary:
	var starts := {}
	var open := true
	for index in text.length():
		var letter := text[index]
		if open and letter != " " and letter != "\n" and letter != "\"":
			starts[index] = true
			open = false
		if letter in [".", "!", "?", ":", ";", "\n"]:
			open = true
	return starts


## Every number and every word with a capital that an article about this sheet may use.
static func _allowed(facts: Dictionary) -> Dictionary:
	var key := hash([facts.get("kind"), facts.get("year"), facts.get("day"), facts.get("league")])
	if _asked.get("key") == key and is_same(_asked.get("facts"), facts):
		return _asked["allowed"]
	var numbers := {}
	var words := {}
	_collect(facts, numbers, words)
	for name: String in PaperText.MONTHS + PaperText.DAYS:
		words[name] = true
	if facts.get("kind", "game") != "week":
		_derive(facts, numbers)
	else:
		# A goalie's save percentage for the week, as ".955".
		for star: Dictionary in facts.get("stars", []):
			if bool(star.get("goalie", false)) and int(star.get("shots", 0)) > 0:
				numbers[PaperText.rate(float(int(star["sv"])) / int(star["shots"])).trim_prefix(".").trim_prefix("1.")] = true
	_asked = {"key": key, "facts": facts, "allowed": {"numbers": numbers, "words": words}}
	return _asked["allowed"]


static func _collect(value: Variant, numbers: Dictionary, words: Dictionary) -> void:
	if value is Dictionary:
		for key: Variant in value:
			# A sweater number is not a fact for an article; the number of a milestone is.
			if not str(key) in ["color", "color2", "id", "overall", "size"] and not (str(key) == "number" and (value as Dictionary).has("position")):
				_collect(value[key], numbers, words)
	elif value is Array:
		for item: Variant in value:
			_collect(item, numbers, words)
	elif value is int or value is float:
		numbers[str(int(value))] = true
	elif value is String:
		for found in _words.search_all(value):
			var word := found.get_string().trim_suffix("'s").trim_suffix("’s")
			words[word] = true
			words[word.trim_suffix("'").trim_suffix("’")] = true
			for part in word.split("-"):
				words[part] = true
		for found in _numbers.search_all(value):
			numbers[found.get_string()] = true
			for part in found.get_string().split(":"):
				numbers[part] = true


## Numbers that follow from the sheet: goal times, time left, margins, totals and points.
static func _derive(facts: Dictionary, numbers: Dictionary) -> void:
	var goals: Array = facts["goals"]
	var shots: Array = facts["shots"]
	var length := int(facts.get("period_seconds", 1200))
	for value: int in [absi(int(goals[0]) - int(goals[1])), int(goals[0]) + int(goals[1]), absi(int(shots[0]) - int(shots[1])), int(shots[0]) + int(shots[1]), length / 60, 1, 0]:
		numbers[str(value)] = true
	var all: Array = facts["scoring"]
	for goal: Dictionary in all:
		var time := int(goal["time"])
		var spans: Array[int] = [time, length - time]
		# How long after an earlier goal of the same period it came.
		for earlier: Dictionary in all:
			if int(earlier["period"]) == int(goal["period"]) and int(earlier["time"]) < time:
				spans.append(time - int(earlier["time"]))
		for seconds: int in spans:
			numbers[PaperText.clock(seconds)] = true
			numbers[str(seconds / 60)] = true
			numbers[str(seconds % 60)] = true
			numbers["%02d" % (seconds % 60)] = true
		numbers[str(absi(int(goal["home"]) - int(goal["away"])))] = true
	var saves := 0
	for side: Array in facts.get("goalies", []):
		if not side.is_empty() and facts["players"].has(str(side[0])):
			saves += int(facts["players"][str(side[0])].get("sv", 0))
	numbers[str(saves)] = true
	for key: String in facts["players"]:
		var player: Dictionary = facts["players"][key]
		numbers[str(int(player["g"]) + int(player["a"]))] = true
		if player.has("sv"):
			numbers[str(int(player["sv"]) + int(player["ga"]))] = true


## Whether the text holds the word on its own, not as part of a longer one.
static func _has_word(text: String, word: String) -> bool:
	var at := text.find(word)
	while at >= 0:
		var before := text.substr(at - 1, 1) if at > 0 else " "
		var after := text.substr(at + word.length(), 1)
		if not _is_letter(before) and not _is_letter(after):
			return true
		at = text.find(word, at + 1)
	return false


static func _is_letter(character: String) -> bool:
	return character != "" and character.to_lower() != character.to_upper()
