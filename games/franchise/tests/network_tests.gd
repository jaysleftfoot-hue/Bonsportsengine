extends SceneTree
## The TV networks of every edition: the data, who shows what, the playoffs, and that looking at them changes nothing.
## Start: --script res://tests/network_tests.gd -- <edition or all>

var bad := 0
var edition := ""


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func make() -> World:
	return World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", 21)


## Everything a season decides: results, records, ratings, luck.
func sum_up(w: World) -> int:
	var all: Array = [w.rng.state, w.today, w.phase]
	for game in w.games:
		all.append([game["day"], game["home"].id, game["away"].id, game["home_score"], game["away_score"], game["played"]])
	for club in w.clubs:
		for man: Man in club.men + club.pool:
			all.append([man.full(), man.overall, man.ratings.hash(), man.raw.hash(), man.pay])
	return str(all).hash()


func _initialize() -> void:
	var wanted: String = OS.get_cmdline_user_args()[0]
	for one: String in Mods.usual():
		if wanted in ["all", one]:
			edition = one
			print(edition)
			_data()
			_season()
			_mods()
	print("ALL GOOD" if bad == 0 else "%d BAD" % bad)
	quit(mini(bad, 1))


func _data() -> void:
	var league: Dictionary = Mods.read(edition)["data"]
	var own := Networks.usual(edition)
	var wrong := BseNetworks.problem(own, Networks.groups(edition), Networks.ids(edition, league))
	check(wrong == "", "The networks are valid %s" % wrong)
	check(own["networks"].size() == 7, "There are seven")
	# The same as in the other games, as long as they are next to this one.
	for other: String in ["hockey", "basketball"]:
		var path := ProjectSettings.globalize_path("res://").path_join("../%s/leagues/default/networks.json" % other).simplify_path()
		if not FileAccess.file_exists(path):
			print("  --    %s isn't here to compare" % other)
			continue
		var theirs: Array = JSON.parse_string(FileAccess.get_file_as_string(path))["networks"]
		var same: bool = theirs.size() == own["networks"].size()
		for i in theirs.size():
			for key: String in ["id", "name", "short", "role", "mark", "colors"]:
				same = same and theirs[i][key] == own["networks"][i][key]
			same = same and (theirs[i]["role"] == "playoffs" or theirs[i]["design"] == own["networks"][i]["design"] and theirs[i]["slogan"] == own["networks"][i]["slogan"])
		check(same, "They are the ones of %s" % other)
	var words: Dictionary = own["networks"][-1]
	check(words["event"] != "Playoffs" and words["final"] != "Final", "The playoffs have a name here: %s, %s" % [words["event"], words["final"]])


func _season() -> void:
	var w := make()
	var still := make()
	var early := {}
	var failed := {}
	var seen := {}
	var title_names := {}
	# The same league twice. One of them is asked about its networks all the time.
	while w.phase == "season":
		var week := w.today / Networks.WEEK
		if not early.has(week):
			var prime := Networks.prime_time(w, week)
			early[week] = _names(w, prime)
			_nobody_twice(w, prime, failed)
			for row: Array in Networks.season(w, w.user):
				seen[row[1]["id"]] = true
			if week % 4 == 0:
				_plans(w, week, failed, seen)
		Season.step(w)
	while still.phase == "season":
		Season.step(still)
	check(failed.is_empty(), "No club is on twice in a week's prime time, and no network has two games on a day %s" % " ".join(failed.keys()))
	var moved := early.keys().filter(func(week: int) -> bool: return _names(w, Networks.prime_time(w, week)) != early[week])
	check(moved.is_empty(), "The %d weeks look the same afterwards %s" % [early.size(), moved])
	var many := 0
	for week: int in early:
		many += early[week].size()
	check(many > early.size(), "%d games in prime time" % many)
	check(sum_up(w) == sum_up(still), "The season is the same as one that nobody asked about")
	if edition.ends_with("pro"):
		for id: String in ["faux", "xyz", "csb", "nbd", "yapn", "boom"]:
			check(seen.has(id), "%s shows games" % id)
	# The playoffs, round by round.
	var designs: Array = []
	var odd: Array = []
	while w.phase == "playoffs":
		var ahead := [w.bracket, w.other_bracket].map(func(tree: Array) -> int: return tree.size())
		for tie: Dictionary in w.bracket[-1] + (w.other_bracket[-1] if not w.other_bracket.is_empty() else []):
			if tie["winner"] != null:
				continue
			var shown := Networks.plan(w, _next(w, tie))
			if shown["network"]["id"] != "bsn" or not shown.has("round"):
				odd.append("a game on %s" % shown["network"]["id"])
			elif shown.has("wins") and shown["wins"] != [tie["won_a"], tie["won_b"]]:
				odd.append("wins %s instead of %d-%d" % [shown["wins"], tie["won_a"], tie["won_b"]])
			if tie in w.bracket[-1] and (designs.is_empty() or designs[-1][0] != w.bracket.size()):
				designs.append([w.bracket.size(), shown["design"], BseNetworks.round_text(shown)])
			title_names[Networks.title(shown)] = true
		for bowl: Dictionary in w.bowls:
			if bowl["winner"] == null and Networks.plan(w, _next(w, bowl)).get("show", "") != bowl["name"]:
				odd.append("a bowl without its name")
		Season.step(w)
		if not w.last_game.is_empty() and ahead == [w.bracket, w.other_bracket].map(func(tree: Array) -> int: return tree.size()):
			if w.last_game["day"] > w.games[-1]["day"] and Networks.plan(w, w.last_game)["network"]["id"] != "bsn" and not w.bowls.any(func(tie: Dictionary) -> bool: return Networks._is_of(tie, w.last_game)):
				odd.append("the last game on %s" % Networks.plan(w, w.last_game)["network"]["id"])
	while still.phase == "playoffs":
		Season.step(still)
	check(odd.is_empty(), "All of the playoffs are on BonSportsNetwork %s" % [odd.slice(0, 4)])
	check(designs.size() > 2 and designs[-1][1] == "bsn_crown" and designs[0][1] == "bsn_slate", "The graphics grow with the rounds: %s" % [designs.map(func(row: Array) -> String: return "%s (%s)" % [row[2], row[1]])])
	print("        " + "\n        ".join(title_names.keys()))
	check(sum_up(w) == sum_up(still), "The playoffs are the same as well")
	var path := "user://zz_networks_%s.save" % edition
	check(Keeper.save(w, path), "It can be saved")
	var again := Keeper.load(path)
	check(again != null and _names(again, Networks.prime_time(again, 1)) == early[1], "The opened save has the same prime time")
	DirAccess.remove_absolute(path)


## The game a tie plays next, without writing anything into it.
func _next(w: World, tie: Dictionary) -> Dictionary:
	return tie["next"] if tie.has("next") else {"day": w.today, "home": tie["a"], "away": tie["b"], "played": false, "series": tie["won_a"] + tie["won_b"], "home_score": 0, "away_score": 0}


## By day and clubs, because the schedule can be sorted again when the cup goes on.
func _names(w: World, prime: Dictionary) -> Dictionary:
	var names := {}
	for i: int in prime:
		names["%d %s %s" % [w.games[i]["day"], w.games[i]["home"].id, w.games[i]["away"].id]] = prime[i]["id"]
	return names


func _nobody_twice(w: World, prime: Dictionary, failed: Dictionary) -> void:
	var busy := {}
	for i: int in prime:
		var game := w.games[i]
		for key: Variant in [game["home"], game["away"], "%d/%s" % [game["day"], prime[i]["id"]]]:
			if busy.has(key):
				failed["week %d" % (w.today / 7)] = true
			busy[key] = true


## Every game of a week has one network, the same one in the plan of the game and in the schedules of both clubs.
func _plans(w: World, week: int, failed: Dictionary, seen: Dictionary) -> void:
	var count := 0
	for game in w.games:
		if game["day"] / 7 != week or count > 12:
			continue
		count += 1
		var shown := Networks.plan(w, game)
		seen[shown["network"]["id"]] = true
		for club: Club in [game["home"], game["away"]]:
			for row: Array in Networks.season(w, club):
				if is_same(row[0], game) and row[1]["id"] != shown["network"]["id"]:
					failed["%s differs" % club.id] = true


func _mods() -> void:
	var pack := "res://mods/zz_tv_" + edition
	var block := {"edition": edition, "name": "Test"}
	var one := {"id": "abc", "name": "ABC Sports", "role": "prime_time", "design": "ring", "colors": {"main": "#123456"}}
	_write(pack + "/league.json", block)
	_write(pack + "/networks.json", {"networks": [one]})
	check(Mods.read(edition, pack)["error"] == "", "A mod can bring networks")
	Networks.forget()
	var read := Networks.read(edition, pack)
	check(read["prime_time"].size() == 1 and read["prime_time"][0]["name"] == "ABC Sports" and read["regional"].size() == 4, "They take the place of the game's own in their role")
	_write(pack + "/networks.json", {edition: {"networks": [one]}})
	Networks.forget()
	check(Networks.read(edition, pack)["prime_time"][0]["id"] == "abc", "Also in a file for several games")
	for row: Array in [[{"networks": [{"id": "abc", "name": "ABC", "role": "prime_time", "design": "star"}]}, "no design called \"star\""], [{"networks": [{"id": "abc", "name": "ABC", "role": "regional", Networks.groups(edition): ["XX9"]}]}, "has the id \"XX9\""], ["{ \"networks\": [\n}", "line 2"], [{"networks": 5}, "\"networks\" list"]]:
		_write(pack + "/networks.json", row[0])
		var said: String = Mods.read(edition, pack)["error"]
		check(row[1] in said, "Refused: %s" % said)
	# A league whose mod is broken or gone keeps the usual ones.
	Networks.forget()
	var spare := Networks.read(edition, pack)
	check(spare["regional"].size() == 4 and spare["prime_time"].size() == 2, "Without it the game's own are back")
	DirAccess.remove_absolute(pack + "/networks.json")
	block["networks"] = [one]
	_write(pack + "/league.json", block)
	Networks.forget()
	check(Mods.read(edition, pack)["error"] == "" and Networks.read(edition, pack)["prime_time"][0]["id"] == "abc", "They can be in league.json as well")
	DirAccess.remove_absolute(pack + "/league.json")
	DirAccess.remove_absolute(pack)
	Networks.forget()
	check(Networks.read(edition, pack)["prime_time"].size() == 2, "A mod that is gone leaves the usual ones")


func _write(path: String, data: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(data if data is String else JSON.stringify(data))
