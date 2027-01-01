class_name OverHeads
extends RefCounted
## What is written above the players while a game is watched: their numbers, their names, both, only the name of whoever has the puck, or nothing. The choice is
## kept for every game. See SkaterFigure.write_over_head().

const SETTINGS := "user://settings.cfg"
const CHOICES: Array[String] = ["off", "numbers", "names", "both", "carrier"]
const WORDS: Array[String] = ["Off", "Numbers", "Names", "Both", "Puck carrier"]

## The choice, or "" until it has been read from the settings.
static var _now := ""


static func choice() -> String:
	if _now == "":
		var file := ConfigFile.new()
		_now = str(file.get_value("match", "over_heads", "numbers")) if file.load(SETTINGS) == OK else "numbers"
		if not _now in CHOICES:
			_now = "numbers"
	return _now


static func set_choice(chosen: String) -> void:
	_now = chosen
	var file := ConfigFile.new()
	# Keeps any other settings stored in the same file.
	file.load(SETTINGS)
	file.set_value("match", "over_heads", chosen)
	file.save(SETTINGS)


## Goes on to the next choice and returns it.
static func turn() -> String:
	set_choice(CHOICES[(CHOICES.find(choice()) + 1) % CHOICES.size()])
	return choice()


static func word() -> String:
	return WORDS[CHOICES.find(choice())]


static func text_for(player: Player) -> String:
	match choice():
		"off": return ""
		"names", "carrier": return player.last_name
		"both": return "%d %s" % [player.number, player.last_name]
	return str(player.number)
