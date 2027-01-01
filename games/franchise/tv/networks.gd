class_name Networks
extends RefCounted
## The TV networks that show the games of every league in here, and which of them shows which game. They are the same as in
## the other games of the family, see BseNetworks in the engine. data/networks.json has them once for all sports, and under
## "editions" what differs in one: the name of the playoffs and the final, and how many games a week are in prime time.
## Nothing here uses the league's luck or changes the league, and nothing is saved.

const FILE := BseNetworks.FILE
const HOME := "res://data/networks.json"
const PRIME_TIME_PER_WEEK := 4
const WEEK := BseNetworks.WEEK
## Only used if even the game's own file can't be read.
const SPARE := {"id": "tv", "name": "BonSports TV", "short": "TV", "role": "regional", "design": "pill"}
## What the later rounds of the Bon Cup are called. Its groups are games like any other.
const CUP := {"group": "Group game", "quarterfinal": "Quarterfinal", "semifinal": "Semifinal", "final": "Final", "play-in": "Play-in"}

static var _kept := {}


# --- Reading the file ---

## What a regional network lists: "teams" in the pros, "conferences" in college.
static func groups(edition: String) -> String:
	return "conferences" if edition.ends_with("college") else "teams"


## The ids that exist for groups(), in a league as Mods.read() has it. A conference goes by its name.
static func ids(edition: String, data: Dictionary) -> Array:
	return data["groups"] if edition.ends_with("college") else data["clubs"].map(func(one: Dictionary) -> String: return str(one["id"]))


## The game's own networks for an edition.
static func usual(edition: String) -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HOME))
	var own: Dictionary = data["editions"].get(edition, {})
	for network: Dictionary in data["networks"]:
		network.merge(own.get(network["id"], {}), true)
	return {"prime_time_per_week": own.get("prime_time_per_week", PRIME_TIME_PER_WEEK), "networks": data["networks"]}


## The networks in a mod for an edition, as { data, error }. data is null if it has none. They are in a networks.json next to
## league.json, or under "networks" in the league itself. A file for several games has one block for each.
static func modded(pack: String, edition: String, block: Dictionary) -> Dictionary:
	if not BseMods.is_file(pack) and FileAccess.file_exists(pack.path_join(FILE)):
		var file := BseMods.read_json(pack.path_join(FILE))
		if file["error"] != "":
			return {"data": null, "error": file["error"]}
		var data: Dictionary = file["data"]
		if data.has(edition):
			return {"data": data[edition], "error": ""}
		for other: String in Mods.usual():
			if data.has(other):
				return {"data": null, "error": ""}
		return {"data": data, "error": ""}
	if not block.has("networks"):
		return {"data": null, "error": ""}
	return {"data": block["networks"] if block["networks"] is Dictionary else {"networks": block["networks"]}, "error": ""}


## What is wrong with the networks of a mod, or "". `data` is the league it makes.
static func problem_in(pack: String, edition: String, block: Dictionary, data: Dictionary) -> String:
	var own := modded(pack, edition, block)
	if own["error"] != "" or own["data"] == null:
		return own["error"]
	return BseNetworks.problem(own["data"], groups(edition), ids(edition, data))


## The networks of a league by role: { regional, prime_time, playoffs, per_week }. A role that a mod leaves out keeps the
## game's own networks, and so does a league whose mod is gone.
static func read(edition: String, pack := "") -> Dictionary:
	var key := "%s/%s" % [edition, pack]
	if not _kept.has(key):
		var sources: Array = [usual(edition)]
		var pictures: Array = []
		if pack != "":
			var file := BseMods.read_json(BseMods.main_file(pack))
			var block: Variant = Mods._block(file["data"], edition) if file["error"] == "" else null
			var own := modded(pack, edition, block if block is Dictionary else {})
			if own["error"] == "" and own["data"] != null:
				sources.push_front(own["data"])
			if not BseMods.is_file(pack):
				pictures = [pack.path_join("graphics/networks")]
		_kept[key] = BseNetworks.gather(sources, groups(edition), PRIME_TIME_PER_WEEK, pictures)
	return _kept[key]


## Mods can have changed: everything is read again.
static func forget() -> void:
	_kept.clear()
	FranchiseBug.forget()


# --- Who shows what ---

## Everything the TV graphics need to know about a game: { network, design }, and with a title of its own also { round (its
## name), is_final, show (of what), special }. In the playoffs of leagues that play series also { teams, wins (before this
## game), best_of, game }, and { seeds } by club.
static func plan(w: World, game: Dictionary) -> Dictionary:
	var networks := read(w.edition(), w.pack)
	var index := _index(w, game)
	if index < 0:
		var found := _playoff_plan(w, game, networks)
		if not found.is_empty():
			return found
	var network := _own(w, game, _regional(w, networks))
	if index >= 0 and _week(game) <= w.today / WEEK:
		network = _weeks(w, _week(game), _week(game), networks).get(index, network)
	return _titled(w, game, _cup_network(w, game, index, networks, network) if game.has("cup") else network)


## The network of every game of a club in the season: [[game, network]...]. Prime time is only chosen for the weeks that have
## come, so a game can still move there.
static func season(w: World, club: Club) -> Array:
	var networks := read(w.edition(), w.pack)
	var homes := _regional(w, networks)
	var prime := _weeks(w, 0, w.today / WEEK, networks)
	var found: Array = []
	for i in w.games.size():
		var game := w.games[i]
		if game["home"] == club or game["away"] == club:
			var network: Dictionary = prime.get(i, _own(w, game, homes))
			found.append([game, _cup_network(w, game, i, networks, network) if game.has("cup") else network])
	return found


## The week's prime time games: number in w.games -> network. No club is on twice, and no network has two games on a day. Only
## results from before the week count, so the choice stays the same all week and after it.
static func prime_time(w: World, week: int) -> Dictionary:
	return _weeks(w, week, week, read(w.edition(), w.pack))


static func _week(game: Dictionary) -> int:
	return int(game["day"]) / WEEK


static func _weeks(w: World, from: int, to: int, networks: Dictionary) -> Dictionary:
	var picked := {}
	var stations: Array = networks["prime_time"]
	if stations.is_empty() or int(networks["per_week"]) <= 0:
		return picked
	var weeks := {}
	for i in w.games.size():
		var week := _week(w.games[i])
		if week <= to:
			(weeks.get_or_add(week, []) as Array).append(i)
	# Everyone starts at even, so that the first few games don't decide everything.
	var won := {}
	var played := {}
	for club in w.clubs:
		won[club] = 2.5
		played[club] = 5.0
	# The big nights of the Bon Cup have the national networks for themselves. Other games are only added to those days once
	# the groups are over, which would change the choice in the middle of a week.
	var cup: Array = w.finals.get("days", [])
	var cup_from := -1
	var cup_to := -1
	if not cup.is_empty():
		var flat: Array = []
		for day: Variant in cup:
			flat.append_array(day if day is Array else [day])
		cup_from = flat.min()
		cup_to = flat.max()
	for week in to + 1:
		var choices: Array[Array] = []
		for i: int in weeks.get(week, []) if week >= from else []:
			var game := w.games[i]
			if game.get("cup", "group") != "group" or game.has("title") or game["day"] >= cup_from and game["day"] <= cup_to:
				continue
			var home: Club = game["home"]
			var away: Club = game["away"]
			var rivals := home.group == away.group and (w.college or home.division == away.division)
			var name := "%d/%d/%d/%s/%s" % [w.luck, w.year, game["day"], home.id, away.id]
			choices.append([BseNetworks.appeal(won[home] / played[home] + home.level * 0.003, won[away] / played[away] + away.level * 0.003, 0.1 if rivals else 0.0, name, 0.15), i, i, game["day"], home, away])
		picked.merge(BseNetworks.pick(choices, stations, int(networks["per_week"])))
		for i: int in weeks.get(week, []):
			var game := w.games[i]
			if game["played"]:
				won[game["home"] if game["home_score"] > game["away_score"] else game["away"]] += 1.0
				played[game["home"]] += 1.0
				played[game["away"]] += 1.0
	return picked


## The regional network of every club, or in college of every conference.
static func _regional(w: World, networks: Dictionary) -> Dictionary:
	var all: Array = w.groups if w.college else w.clubs.map(func(club: Club) -> String: return club.id)
	return BseNetworks.share_out(all, networks["regional"], groups(w.edition()))


## The one that shows a game when nobody else does: the home team's.
static func _own(w: World, game: Dictionary, homes: Dictionary) -> Dictionary:
	var home: Club = game["home"]
	return homes.get(w.groups[home.group] if w.college else home.id, BseNetworks.complete(SPARE, groups(w.edition())))


## The big nights of the Bon Cup go to the national networks, as far as they are free on that day.
static func _cup_network(w: World, game: Dictionary, index: int, networks: Dictionary, own: Dictionary) -> Dictionary:
	if game["cup"] == "group" or index < 0:
		return own
	var free: Array = (networks["prime_time"] as Array).duplicate()
	var taken := _weeks(w, _week(game), _week(game), networks)
	for i: int in taken:
		if w.games[i]["day"] == game["day"]:
			free.erase(taken[i])
	var place := 0
	for i in index:
		place += int(w.games[i]["day"] == game["day"] and w.games[i].get("cup", "group") != "group")
	return free[place] if place < free.size() else own


## With the title of a game that has one.
static func _titled(w: World, game: Dictionary, network: Dictionary) -> Dictionary:
	var made := {"network": network, "design": network["design"][0]}
	if game.has("cup"):
		var is_play_in: bool = game["cup"] == "play-in"
		made.merge({"round": CUP.get(game["cup"], "Bon Cup"), "is_final": game["cup"] == "final", "show": str(read(w.edition(), w.pack)["playoffs"][0]["event"]) if is_play_in else "Bon Cup", "special": ""})
	elif game.has("title"):
		made.merge({"round": "Title game" if w.sport == Sport.FOOTBALL else "Conference tournament", "is_final": false, "show": w.groups[(game["home"] as Club).group].trim_prefix("The "), "special": ""})
	return made


## The number of a game in the season's list, or -1.
static func _index(w: World, game: Dictionary) -> int:
	for i in w.games.size():
		var one := w.games[i]
		if one["day"] == game["day"] and one["home"] == game["home"] and one["away"] == game["away"]:
			return i
	return -1


## A game of the playoffs or a bowl. Empty if it isn't in this year's.
static func _playoff_plan(w: World, game: Dictionary, networks: Dictionary) -> Dictionary:
	var mine := Campus.series_of(w, w.user) if w.college else 0
	for tree: Array in [[w.bracket, w.seeding, mine], [w.other_bracket, w.other_seeding, 1 - mine]]:
		var bracket: Array = tree[0]
		for r in range(bracket.size() - 1, -1, -1):
			for tie: Dictionary in bracket[r]:
				if _is_of(tie, game):
					return _round_plan(w, tie, game, networks, r, Campus.round_names(w, tree[2], (tree[1] as Array).size()) if w.college else Season.round_names(w), tree[2])
	var stations: Array = networks["prime_time"] + networks["regional"]
	for i in w.bowls.size():
		if _is_of(w.bowls[i], game) and not stations.is_empty():
			# The best two go to the national networks and the others around the country.
			var national := (networks["prime_time"] as Array).size()
			var at := i if i < national or stations.size() == national else national + (i - national) % (stations.size() - national)
			var network: Dictionary = (stations[at % stations.size()] as Dictionary).duplicate()
			network["event"] = w.bowls[i]["name"]
			return {"network": network, "design": network["design"][0], "round": w.bowls[i]["name"], "is_final": false, "show": w.bowls[i]["name"], "special": w.bowls[i]["name"]}
	return {}


## Whether a game belongs to a tie: the same two, and the next game or one that ended like this.
static func _is_of(tie: Dictionary, game: Dictionary) -> bool:
	if not (game["home"] in [tie["a"], tie["b"]] and game["away"] in [tie["a"], tie["b"]]):
		return false
	var number := int(game.get("series", 0))
	var games: Array = tie["games"]
	if not game["played"]:
		return number == games.size()
	return number < games.size() and games[number][0] == game["away"] and int(games[number][1]) == int(game["away_score"]) and int(games[number][3]) == int(game["home_score"]) or tie.has("next") and is_same(tie["next"], game)


static func _round_plan(w: World, tie: Dictionary, game: Dictionary, networks: Dictionary, r: int, names: Array[String], series: int) -> Dictionary:
	var stations: Array = networks["playoffs"]
	var network: Dictionary = stations[0] if not stations.is_empty() else BseNetworks.complete(SPARE, groups(w.edition()))
	var index := clampi(r, 0, names.size() - 1)
	if w.college and series == 1:
		# The second championship has a name of its own.
		network = network.duplicate()
		network["event"] = w.series_names[1] if w.series_names.size() > 1 else network["event"]
		network["final"] = names[-1]
	var made := {"network": network, "design": BseNetworks.design_for_round(network["design"], index, names.size()), "round": names[index], "is_final": index == names.size() - 1, "show": network["event"], "special": "",
		"seeds": {tie["a"]: int(tie["seed_a"]), tie["b"]: int(tie["seed_b"])}}
	if int(tie["need"]) > 1:
		var number := int(game.get("series", 0))
		var wins: Array = [0, 0]
		for i in mini(number, (tie["games"] as Array).size()):
			var one: Array = tie["games"][i]
			var winner: Club = one[0] if int(one[1]) > int(one[3]) else one[2]
			wins[0 if winner == tie["a"] else 1] += 1
		made.merge({"teams": [tie["a"], tie["b"]], "wins": wins, "best_of": int(tie["need"]) * 2 - 1, "game": number + 1})
	return made


# --- Words ---

## What a game is called on TV, such as "BLB Playoffs  •  Division series". Empty for one like any other.
static func title(shown: Dictionary) -> String:
	if not shown.has("round"):
		return ""
	if str(shown.get("special", "")) != "":
		return shown["special"]
	return "%s  •  %s" % [shown["show"], BseNetworks.round_text(shown)] if BseNetworks.round_text(shown) != shown["show"] else shown["show"]
