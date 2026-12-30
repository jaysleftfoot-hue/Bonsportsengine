class_name PaperSettings
extends RefCounted
## The player's choices about the newspaper, kept with the other settings and never in a save.

const PATH := "user://paper.cfg"


static func _read(key: String, usual: Variant) -> Variant:
	var file := ConfigFile.new()
	return file.get_value("paper", key, usual) if file.load(PATH) == OK else usual


static func _store(key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("paper", key, value)
	file.save(PATH)


## Whether the paper opens by itself after a game of the user's team.
static func opens_after_games() -> bool:
	return bool(_read("after_games", true))


static func set_opens_after_games(on: bool) -> void:
	_store("after_games", on)
