class_name HoopGuest
extends RefCounted
## Pro basketball is watched on the floor of the college game, so that there is one 3D engine for both. This writes down a game the way
## GuestGame over there reads it, and puts how it ended into the books here. It only reads the ratings.

const FOLDERS := ["../basketball", "../bonsports-college-basketball"]
const FILE := "user://watch/game.bin"
const OUT := ".out"
const STOP := ".stop"
const DRESSED := 13
## What the same man would be rated over there: [an ordinary one of the rotation, how far apart they are, what of his ratings counts].
## The numbers of an ordinary one are those of college, and UP is how much better the pros are.
const AS := {
	"offensive_iq": [65.2, 8.5, {"Offensive IQ": 1.0}],
	"defensive_iq": [63.9, 8.3, {"Defensive IQ": 1.0}],
	"close_shot": [63.2, 7.9, {"Layup": 0.5, "Post moves": 0.5}],
	"driving_layup": [63.0, 9.7, {"Layup": 1.0}],
	"driving_dunk": [60.1, 10.9, {"Dunk": 1.0}],
	"standing_dunk": [52.6, 15.0, {"Dunk": 0.6, "Strength": 0.4}],
	"post_control": [56.1, 12.0, {"Post moves": 1.0}],
	"mid_range": [61.7, 10.5, {"Mid-range": 1.0}],
	"three_point": [59.3, 13.0, {"Three-point": 1.0}],
	"free_throw": [68.5, 9.4, {"Free throw": 1.0}],
	"pass_accuracy": [58.8, 10.9, {"Passing": 1.0}],
	"ball_handle": [57.5, 13.4, {"Ball handling": 1.0}],
	"speed_with_ball": [58.3, 14.5, {"Ball handling": 0.5, "Speed": 0.5}],
	"interior_defense": [56.9, 10.6, {"Interior defense": 1.0}],
	"perimeter_defense": [61.6, 11.8, {"Perimeter defense": 1.0}],
	"steal": [61.1, 10.0, {"Steal": 1.0}],
	"block": [54.4, 12.2, {"Block": 1.0}],
	"offensive_rebound": [56.3, 11.5, {"Offensive rebound": 1.0}],
	"defensive_rebound": [61.1, 9.9, {"Defensive rebound": 1.0}],
	"speed": [62.7, 11.8, {"Speed": 1.0}],
	"agility": [62.4, 11.6, {"Speed": 0.7, "Perimeter defense": 0.3}],
	"strength": [63.3, 11.7, {"Strength": 1.0}],
	"vertical": [66.6, 10.0, {"Vertical": 1.0}],
	"stamina": [68.3, 7.3, {"Stamina": 1.0}],
	"durability": [74.3, 9.9, {"Durability": 1.0}],
	"discipline": [71.8, 14.4, {"Discipline": 1.0}],
}
const UP := {"three_point": 30.0, "mid_range": 5.0, "driving_layup": -14.0, "close_shot": -14.0, "post_control": -10.0, "free_throw": 12.0, "driving_dunk": 4.0, "standing_dunk": 4.0, "speed": 3.0, "agility": 3.0, "vertical": 5.0, "strength": 5.0, "stamina": 6.0, "interior_defense": 20.0, "block": 10.0, "offensive_iq": 4.0, "defensive_iq": 4.0, "perimeter_defense": 5.0, "ball_handle": 17.0, "pass_accuracy": 12.0, "steal": -22.0, "defensive_rebound": 16.0, "offensive_rebound": 4.0}
## Players differ less here than over there, or every game would be a rout.
const APART := 0.7
## Tired legs and a bad mood show in these.
const LEGS: Array[String] = ["close_shot", "driving_layup", "driving_dunk", "standing_dunk", "mid_range", "three_point", "perimeter_defense", "speed"]


## Where the college game is, or "".
static func folder() -> String:
	for one: String in FOLDERS:
		var whole := ProjectSettings.globalize_path("res://").path_join(one).simplify_path()
		if FileAccess.file_exists(whole.path_join("project.godot")) and FileAccess.file_exists(whole.path_join("live/guest_game.gd")):
			return whole
	return ""


# --- Before the game ---

static func write(w: World, game: Dictionary, by_odds := false) -> Error:
	DirAccess.make_dir_recursive_absolute(FILE.get_base_dir())
	clear()
	var to := FileAccess.open(FILE, FileAccess.WRITE)
	if to == null:
		return FileAccess.get_open_error()
	to.store_var(pack(w, game).merged({"by_odds": by_odds}))
	return OK


static func clear() -> void:
	for end: String in ["", OUT, STOP, OUT + ".part", ".part"]:
		if FileAccess.file_exists(FILE + end):
			DirAccess.remove_absolute(FILE + end)


static func pack(w: World, game: Dictionary) -> Dictionary:
	var clubs: Array[Club] = [game["home"], game["away"]]
	var on_tv := Networks.plan(w, game).duplicate(true)
	var sides: Array = []
	for i in 2:
		var side := _side(w, clubs[i], clubs[1 - i], i == 0, game)
		if on_tv.has("seeds"):
			side["rank"] = int(on_tv["seeds"].get(clubs[i], 0))
		elif not on_tv.get("ranked", true):
			side["rank"] = 0
		sides.append(side)
	on_tv.erase("seeds")
	if on_tv.has("teams"):
		on_tv["teams"] = (on_tv["teams"] as Array).map(func(club: Club) -> int: return clubs.find(club))
	var network: Dictionary = on_tv["network"]
	network["pictures"] = (network.get("pictures", []) as Array).map(func(one: String) -> String: return ProjectSettings.globalize_path(one))
	return {"rules": "pro", "seed": w.rng.randi(), "shown": on_tv, "sides": sides, "mine": maxi(clubs.find(w.user), 0)}


static func _side(w: World, club: Club, other: Club, at_home: bool, game: Dictionary) -> Dictionary:
	var made := {"id": club.id, "school": club.city, "name": club.name, "primary": club.primary, "secondary": club.secondary, "wins": club.won, "losses": club.lost, "rank": club.rank}
	made["edge"] = HoopSim.HOME * (Coaches.edge(club, other, at_home, game) + 2.0 * (Coaches.gives(club, "shoot") - Coaches.gives(other, "guard")))
	var crest := EmblemPicture.of(club, w.sport).get_image()
	if crest:
		made["crest"] = crest.save_png_to_buffer()
	made["plan"] = plan(Hoops.plan_of(w, club))
	# The starters in their places, and the others by how much they play.
	var minutes := {}
	var spots := {}
	var order: Array = []
	var rows := Hoops.rotation(club)
	for k in 5:
		if not rows[k][0][0] in order:
			order.append(rows[k][0][0])
			spots[rows[k][0][0]] = Hoops.PLACES[k]
		for row: Array in rows[k]:
			minutes[row[0]] = float(minutes.get(row[0], 0.0)) + float(row[1])
			spots.get_or_add(row[0], Hoops.PLACES[k])
	var bench: Array = minutes.keys().filter(func(man: Man) -> bool: return not man in order)
	bench.sort_custom(func(a: Man, b: Man) -> bool: return minutes[a] > minutes[b])
	order.append_array(bench)
	var rest: Array = club.men.filter(func(man: Man) -> bool: return not man in order and man.weeks_out <= 0)
	rest.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	order.append_array(rest)
	made["men"] = order.slice(0, DRESSED).map(func(man: Man) -> Dictionary: return _man(w, man, spots.get(man, man.place), float(minutes.get(man, 0.0)), game["day"]))
	return made


static func _man(w: World, man: Man, place: String, minutes: float, day: int) -> Dictionary:
	return {"id": man.id, "first": man.first, "last": man.last, "number": maxi(man.number, 0), "age": man.age, "hand": man.hand, "height": man.height, "weight": man.weight, "position": place, "face": man.face, "minutes": minutes, "ratings": ratings(w, man, day)}


static func ratings(w: World, man: Man, day := 999) -> Dictionary:
	var made := {}
	# As in HoopSim: yesterday's game, and how he feels.
	var less := (0.24 - w.z(man, "Stamina") * 0.05 if day - man.last_day == 1 else 0.0) - (man.mood - 65) * 0.0025
	for key: String in AS:
		var how: Array = AS[key]
		var far := 0.0
		for name: String in how[2]:
			far += w.z(man, name) * float(how[2][name])
		if key in LEGS:
			far -= less
		made[key] = clampi(roundi(float(how[0]) + float(UP.get(key, 0.0)) + far * float(how[1]) * APART), 25, 99)
	return made


## The coach's choices here in the words of Tactics over there.
static func plan(own: Array) -> Dictionary:
	return {"pace": [1, 2, 3][own[0]], "shots": own[1], "star": [2, 1, 0][own[2]], "defense": 1 if own[3] == 0 else 0, "boards": own[5]}


# --- After it ---

## Puts the result into the books. False when there is none, such as when the other program stopped.
static func settle(w: World, game: Dictionary) -> bool:
	var from := FileAccess.open(FILE + OUT, FileAccess.READ)
	var found: Variant = from.get_var() if from else null
	if from:
		from.close()
	if not found is Dictionary:
		return false
	var told: Dictionary = found
	var score: Array = told.get("score", [0, 0])
	if score[0] == score[1]:
		return false
	game["home_score"] = int(score[0])
	game["away_score"] = int(score[1])
	var line: Array = [[], []]
	for part: Array in told["periods"]:
		line[0].append(int(part[1]))
		line[1].append(int(part[0]))
	for club: Club in [game["away"], game["home"]]:
		for man in club.men:
			if not told["box"].has(man.id):
				continue
			var its: Dictionary = told["box"][man.id]
			man.last_day = game["day"]
			man.add("g", 1)
			for name: String in ["gs", "sec", "pts", "fgm", "fga", "tpm", "tpa", "ftm", "fta", "orb", "drb", "ast", "stl", "blk", "tov", "pf", "pm"]:
				if int(its.get(name, 0)) != 0:
					man.add(name, int(its[name]))
	game["box"] = {"line": line, "extra": line[0].size() - 4}
	return true
