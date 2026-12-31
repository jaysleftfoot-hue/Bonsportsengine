extends "base.gd"
## The five games each have a baseline of their own:  -- <root of the workspace> lock|check <edition>, such as football_pro.
## Leagues are made from a seed, so what is kept are the players that two seeds make.


func _collect() -> void:
	var args := OS.get_cmdline_user_args()
	var edition := args[2] if args.size() > 2 else ""
	if not edition in ["baseball_pro", "baseball_college", "football_pro", "football_college", "basketball_pro"]:
		problems.append("which edition? " + edition)
		return
	game = "franchise_" + edition
	for number in [1, 2]:
		var w := World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", number)
		var name := "league%d" % number
		_all(name, w)
		var path := "user://ratings_check_%d.bon" % OS.get_process_id()
		if not Keeper.save(w, path):
			problems.append("saving failed")
			return
		var again := Keeper.load(path)
		DirAccess.remove_absolute(path)
		_all(name + "_saved", again)
		same(name, name + "_saved")


func _all(source: String, w: World) -> void:
	# A player who wants to leave his school is in its team too, so the portal isn't asked.
	for man in w.everybody():
		add(source, man.id, _fields(w, man))


func _fields(w: World, man: Man) -> Dictionary:
	var kept := {}
	for key: String in ["place", "also", "height", "weight", "hand", "bats", "year", "redshirt", "age", "ratings", "overall", "ceiling", "doubt", "scouted", "stars", "badge", "mood"]:
		kept[key] = man.get(key)
	kept["club"] = man.club.id if man.club else ""
	# An empty badge says nothing, and letters are worked out, not stored.
	kept["worked_out"] = {"potential": man.potential, "today": man.today(), "kind": Sport.kind(w.sport, man.place)}
	return kept


func _scripts() -> Array[String]:
	return ["res://core/man.gd", "res://core/sport.gd", "res://core/ball_sim.gd", "res://core/grid_sim.gd"]


func _files() -> Array[String]:
	return ["res://core/man.gd", "res://core/sport.gd", "res://core/world.gd", "res://data/clubs.json", "res://data/names.json"]
