class_name Replays
extends RefCounted
## Which goals and penalties are shown again by themselves. LiveReplays shows them.

const SETTINGS := "user://settings.cfg"
const CHOICES: Array[String] = ["off", "goals", "all"]


## Which replays start by themselves: "all", "goals" or "off".
static func choice() -> String:
	var file := ConfigFile.new()
	if file.load(SETTINGS) != OK:
		return "all"
	var chosen := str(file.get_value("match", "replays", "all"))
	return chosen if chosen in CHOICES else "all"


static func set_choice(chosen: String) -> void:
	var file := ConfigFile.new()
	# Keeps any other settings stored in the same file.
	file.load(SETTINGS)
	file.set_value("match", "replays", chosen)
	file.save(SETTINGS)
