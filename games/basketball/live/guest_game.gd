class_name GuestGame
extends RefCounted
## A game from another program of the family, played on this floor: pro basketball has no 3D engine of its own and starts this one
## with "-- guest=<file>". The file says who plays and by which rules, and next to it, with ".out" at the end, comes how it ended.
## Whoever asks reads his own ratings. Here they already are the ones a Player has.
##
## The file is a dictionary from store_var(): { rules "pro" or "college", neutral, seed, shown (for the TV graphics, with places in
## sides instead of teams), sides: [home, away] }. A side is { id, school, name, primary, secondary, wins, losses, rank, edge, plan
## (Tactics), crest (PNG), men }, and a man { id, first, last, number, age, hand, height, weight, position, face, ratings, minutes }.
## The first five of men start.

const WORD := "guest="
const OUT := ".out"
## If this file shows up next to it, the rest is played by the odds.
const STOP := ".stop"
## Everybody on the bench has to fit next to his coach.
const MOST := 13

var file := ""
var data := {}
var league := League.new()
var fixture := Fixture.new()
var rules := GameRules.new()


## The file this program was started with, or "".
static func asked() -> String:
	for word in OS.get_cmdline_user_args():
		if word.begins_with(WORD):
			return word.trim_prefix(WORD)
	return ""


## Null when it can't be read.
static func read(path: String) -> GuestGame:
	var from := FileAccess.open(path, FileAccess.READ)
	var found: Variant = from.get_var() if from else null
	if not found is Dictionary or (found as Dictionary).get("sides", []).size() != 2 or not (found["sides"] as Array).all(func(side: Dictionary) -> bool: return (side.get("men", []) as Array).size() >= 5):
		return null
	var made := GuestGame.new()
	made.file = path
	made.data = found
	made._set_up()
	return made


func _set_up() -> void:
	if data.get("rules", "") == "pro":
		rules = GameRules.pro()
	var pack: Dictionary = BseMods.read_json(BseMods.main_file(LeagueLoader.DEFAULT_PACK))["data"]
	league.sponsors = Sponsors.complete(pack.get("sponsors", []))
	var teams: Array[Team] = []
	for side: Dictionary in data["sides"]:
		teams.append(_team(side))
	league.teams = teams
	league.user_team = teams[int(data.get("mine", 0))]
	fixture.home = teams[0]
	fixture.away = teams[1]
	fixture.neutral = data.get("neutral", false)


func _team(side: Dictionary) -> Team:
	var team := Team.new()
	for key: String in ["id", "school", "name", "primary", "secondary", "wins", "losses", "rank", "edge"]:
		team.set(key, side.get(key, team.get(key)))
	team.plan.merge(side.get("plan", {}), true)
	for man: Dictionary in (side["men"] as Array).slice(0, MOST):
		var player := _player(man)
		team.roster.append(player)
		team.order.append(player.id)
		rules.minutes[player.id] = float(man.get("minutes", 0.0))
	team.auto_order = false
	var crest := Image.new()
	if side.has("crest") and crest.load_png_from_buffer(side["crest"]) == OK:
		UiKit.guests[team.id] = ImageTexture.create_from_image(crest)
	return team


func _player(man: Dictionary) -> Player:
	var player := Player.new()
	player.id = int(man["id"])
	player.first_name = man["first"]
	player.last_name = man["last"]
	for key: String in ["number", "age", "hand", "height", "weight", "position"]:
		player.set(key, man[key])
	player.wingspan = player.height + 3
	player.year = Player.LAST_YEAR
	player.ratings = (man["ratings"] as Dictionary).duplicate()
	dress(player, int(man.get("face", 0)))
	return player


## The 26 faces of the pro game are pictures of these men, so on the floor they have to be the same ones. What they wear is their own,
## except what a picture shows on the head.
static func dress(player: Player, face: int) -> void:
	for again in 40:
		player.looks = {}
		player.gear = {}
		PlayerRandomizer.fill(player, "bon pro %d/%d" % [face, again])
		# About three of four have darker skin, as in the pro league.
		if (int(player.looks["skin"]) >= 6) == (face % 4 != 2):
			break
	var worn := player.gear
	player.gear = {}
	PlayerRandomizer.fill(player, "pro gear %d" % player.id)
	for key: String in ["headband", "headband_color", "eyewear"]:
		player.gear[key] = worn[key]
	if player.gear["headband_color"] in ["team", "uniform"]:
		player.gear["headband_color"] = "white" if face % 2 else "black"
	if player.looks["hair_tips"] == "team":
		player.looks["hair_tips"] = "none"


## What television shows, see Networks.plan().
func shown() -> Dictionary:
	var made: Dictionary = (data.get("shown", {}) as Dictionary).duplicate(true)
	if made.has("teams"):
		made["teams"] = (made["teams"] as Array).map(func(i: int) -> Team: return league.teams[i])
	return made


func view() -> LiveView:
	var made := LiveView.new()
	made.league = league
	made.fixture = fixture
	made.game_seed = int(data.get("seed", 0))
	made.sim = LiveGame.new()
	made.sim.rules = rules
	made.shown_by = shown()
	made.size = 2
	return made


func is_stopped() -> bool:
	return FileAccess.file_exists(file + STOP)


## How it ended, for whoever asked: { score [home, away], periods [[home, away]...], box { id: line } }.
func write(sim: LiveGame) -> Error:
	sim.by_odds()
	var box := {}
	for side in 2:
		for man in sim.squad(side).men:
			if sim.result.box.has(str(man.player.id)):
				var line: Dictionary = (sim.result.box[str(man.player.id)] as Dictionary).duplicate()
				line["pm"] = man.pm
				box[man.player.id] = line
	# Under another name first, so that nobody reads half of it.
	var to := FileAccess.open(file + ".part", FileAccess.WRITE)
	if to == null:
		return FileAccess.get_open_error()
	to.store_var({"score": sim.result.score, "periods": sim.result.periods, "box": box})
	to.close()
	return DirAccess.rename_absolute(file + ".part", file + OUT)


## Without a picture, for tests: the whole game on the floor, or only by the odds.
func play(by_odds := false) -> LiveGame:
	var sim := LiveGame.new()
	sim.rules = rules
	sim.quick = true
	sim.begin(fixture.home, fixture.away, fixture.neutral, int(data.get("seed", 0)), false)
	while not by_odds and sim.phase != LiveGame.Phase.OVER and sim.time < 12000.0:
		sim.step()
	return sim
