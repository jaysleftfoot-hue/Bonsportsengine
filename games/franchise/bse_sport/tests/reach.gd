extends "res://bse/tools/bse_reach.gd"
## Which ratings the simmed games use. Every second club gets the rating changed, since games are played against what is
## ordinary in the league: changed for all, nothing would differ. Overalls stay as they are, because they decide who plays.
## Only the regular season counts.  -- <workspace> <part> <parts> <1 to 4, see trace.gd> <steps>

const Trace := preload("res://bse_sport/tests/trace.gd")


func _init() -> void:
	game_name = "franchise"
	super()


func reader() -> BseReader:
	var made := FranchiseReader.new()
	made.only_results = true
	return made


func step_length() -> float:
	return 1.0


func fields() -> Array[String]:
	var all: Array[String] = ["age", "height", "weight", "hand", "bats", "mood"]
	for club in Trace.make(number).clubs:
		for man in club.men:
			for key: String in man.ratings:
				if not "ratings." + key in all:
					all.append("ratings." + key)
	return all


func new_game(field: String) -> Object:
	var w := Trace.make(number)
	if field != "":
		for i in range(0, w.clubs.size(), 2):
			for man in w.clubs[i].men:
				if field.begins_with("ratings."):
					var key := field.trim_prefix("ratings.")
					if man.ratings.has(key):
						man.ratings[key] = roundi(moved(man.ratings[key], 25, 99))
				elif field in ["hand", "bats"]:
					man.set(field, "L" if man.get(field) == "R" else "R")
				else:
					man.set(field, int(man.get(field)) + (30 if field in ["weight", "mood"] else 3))
	for club in w.clubs:
		club.forget_orders()
	w.measure()
	return w


func one_step(game: Object) -> bool:
	Season.step(game)
	return (game as World).phase == "season"
