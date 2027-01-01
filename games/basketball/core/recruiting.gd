class_name Recruiting
extends RefCounted
## College basketball's side of recruiting: who is in a class, how fast everybody develops, who leaves for the portal and what the
## screens may show. How recruits are won and lost is in BseRecruiting, which works the same for every college game.

## The staff looks after this many at a time at most.
const BOARD := BseRecruiting.BOARD
## Known this well, the truth about him is out.
const KNOWN := 0.75
const WHIMS: Array[String] = ["playing_time", "winning", "home", "coach", "campus", "facilities", "spotlight", "development"]


static func is_unsure(player: Player) -> bool:
	return player.year == 0 and player.scouted < 0.35


# --- A new class ---

static func new_class(league: League) -> void:
	league.recruits.clear()
	var count := league.teams.size() * int(league.rules.get("recruits_per_team", 4)) * 15 / 16
	var rng := league.rng
	var middle := league.recruit_level
	var players: Array[Player] = []
	# What each of them happens to like, drawn right after he is made. The order of the draws stays as it always was, so that a
	# league with the same seed has the same players in it.
	var whims := {}
	for i in count:
		var position := Player.POSITIONS[i % 5]
		# A few are far better than the rest.
		var skill := middle + rng.randfn(0.0, 5.3) + (maxf(rng.randfn(4.0, 3.0), 0.0) if rng.randf() < 0.03 else 0.0)
		var player := PlayerMaker.make(league, skill, position, 0)
		if rng.randf() < Freaks.SHARE:
			Freaks.make(rng, player)
		players.append(player)
		whims[player] = WHIMS.map(func(_topic: String) -> float: return rng.randfn(0.0, 0.75))
	players.sort_custom(_better)
	for i in count:
		rng.randfn(0.0, 5.0)
		players[i].stars = 5 if i < 28 else (4 if i < 130 else (3 if i < 420 else (2 if i < 740 else 1)))
	tiers(league, players)
	if league.trail == null:
		league.trail = CourtDesk.make(league)
	var races := _races(league, players, {}, whims)
	(league.trail.host as CourtDesk).meet()
	league.trail.open(races)
	_likes(league.trail, races)


static func _better(a: Player, b: Player) -> bool:
	return public_value(a) > public_value(b)


## What people say about somebody: now, later, and how wrong they are.
static func public_value(player: Player) -> float:
	return player.exact_overall() + (player.potential - player.exact_overall()) * 0.55 + player.scout_error


## A race for everybody, the best first. from: the schools they leave, by player.
static func _races(league: League, players: Array[Player], from := {}, whims := {}) -> Array[BseRace]:
	var trail := league.trail
	var races: Array[BseRace] = []
	for i in players.size():
		var player := players[i]
		var race := BseRace.new()
		race.id = player.id
		race.place = i + 1
		race.stars = player.stars
		race.position = player.position
		race.region = player.state
		race.from = from.get(player, "")
		trail.prepare(race, _lean(league, player, race.from != "", whims.get(player, [])))
		# The very best can ask for a fortune, and most are happy with a little.
		race.asks = maxf(snappedf(2300.0 * exp(-i / 105.0) * trail.rng.randf_range(0.7, 1.35), 5.0), 10.0)
		if race.from != "":
			race.stage = BseRace.TOP_8
			race.decides = clampf(race.decides, 0.4, 0.95)
			race.stars = 5 if i < players.size() * 0.03 else (4 if i < players.size() * 0.14 else (3 if i < players.size() * 0.5 else 2))
		races.append(race)
		league.recruits.append(Recruit.make(player, race))
	# Some have played together since they were ten.
	for i in races.size() / 16:
		var one := races[trail.rng.randi_range(0, races.size() - 1)]
		for attempt in 12:
			var other := races[trail.rng.randi_range(0, races.size() - 1)]
			if other != one and other.region == one.region and one.friend == 0 and other.friend == 0:
				one.friend = other.id
				other.friend = one.id
				break
	return races


static func _likes(trail: BseRecruiting, races: Array[BseRace]) -> void:
	for i in races.size():
		trail.first_likes(races[i], float(i) / races.size())


## What somebody cares about, from who he is. Most have two or three things that really matter to them.
static func _lean(league: League, player: Player, leaves: bool, whims: Array) -> Dictionary:
	var by := Personality.strength(league)
	var lean := {
		"playing_time": 1.0 + (0.9 if leaves else 0.0) + Personality.lean(player, "ambition") * 0.3 * by,
		"winning": 1.0 + Personality.lean(player, "ambition") * 0.9 * by,
		"money": 0.8 + Personality.lean(player, "money") * 0.9 * by,
		"home": 0.8 + Personality.lean(player, "loyalty") * 0.8 * by,
		"coach": 0.9 + Personality.lean(player, "loyalty") * 0.4 * by,
		"campus": 0.6 - Personality.lean(player, "drive") * 0.4 * by,
		"facilities": 0.7 + Personality.lean(player, "money") * 0.3 * by,
		"spotlight": 0.7 + Personality.lean(player, "spotlight") * 0.8 * by,
		"development": 0.8 + Personality.lean(player, "drive") * 0.8 * by,
	}
	for key: String in lean:
		lean[key] = maxf(lean[key], 0.1) * exp(whims[WHIMS.find(key)] if key in WHIMS and not whims.is_empty() else league.trail.rng.randfn(0.0, 0.75))
	return lean


## A league that was saved before recruiting was made anew. Who had said yes stays with his word, and the user keeps his board.
static func mend(league: League, saved: Array, board: Array) -> void:
	league.trail = CourtDesk.make(league)
	var from := {}
	var said := {}
	var players: Array[Player] = []
	for entry: Dictionary in saved:
		var player := Player.from_dict(entry["player"])
		players.append(player)
		if entry["from"] != "":
			from[player] = entry["from"]
		said[player.id] = entry["committed"]
	players.sort_custom(_better)
	tiers(league, players)
	var races := _races(league, players, from)
	(league.trail.host as CourtDesk).meet()
	league.trail.open(races)
	_likes(league.trail, races)
	for race in races:
		if league.team_by_id(said[race.id]):
			league.trail.commit(race, said[race.id])
	if league.user_team and not league.staff_recruits and not board.is_empty():
		for id: Variant in board:
			var race := league.trail.race(int(id))
			if race and race.is_open():
				league.trail.set_effort(race, 1)
		league.trail.share_out()


# --- Development ---

## Decides how fast somebody gets better, for everybody who has no tier yet: about half are Normal, three in ten Impact, one in
## seven Star and one in twenty Elite. A gem is Impact or better, a bust Impact at most.
static func tiers(league: League, players: Array[Player]) -> void:
	var new := players.filter(func(player: Player) -> bool: return player.tier < 0)
	if new.is_empty():
		return
	# Its own luck, so that it changes nothing else about a league.
	var luck := RandomNumberGenerator.new()
	luck.seed = hash("tiers %d %d %d" % [league.year, new.size(), new[0].id])
	var worth := {}
	for player: Player in new:
		worth[player] = player.potential + luck.randfn(0.0, 5.0)
	new.sort_custom(func(a: Player, b: Player) -> bool: return worth[a] > worth[b])
	var year := luck.randf_range(0.85, 1.15)
	for i in new.size():
		var player: Player = new[i]
		var share := (i + 0.5) / new.size() / year
		player.tier = 3 if share < 0.05 else (2 if share < 0.19 else (1 if share < 0.48 else 0))
		if player.year == 0:
			player.tier = maxi(player.tier, 1) if truth(player) == "gem" else (mini(player.tier, 1) if truth(player) == "bust" else player.tier)


## What finding out all about him turns up: "gem", "bust" or nothing.
static func truth(player: Player) -> String:
	return "gem" if player.scout_error <= -5.0 else ("bust" if player.scout_error >= 5.0 else "")


## Finding out about a recruit: his grades get closer to the truth, and what he cares about comes out.
static func scout(player: Player, share: float) -> void:
	player.scouted = minf(player.scouted + share, 1.0)
	if player.scouted >= KNOWN and player.verdict == "" and player.year == 0:
		player.verdict = truth(player)


# --- For the screens ---

## Scholarships a team has free for next season.
static func openings(league: League, team: Team) -> int:
	return maxi(league.trail.room(team.id), 0)


static func points_left(league: League) -> int:
	return league.trail.points_left()


## A letter for a grade.
static func letter(value: float) -> String:
	return PotentialGrade.GRADES[clampi(roundi((97.0 - value) / 6.5), 0, PotentialGrade.GRADES.size() - 1)]


## Lets the staff suggest names and plan the week.
static func fill_board(league: League) -> void:
	league.trail.fill_board()


# --- The portal ---

## Whether a player would rather play somewhere else, from 0 to 1.
static func wants_out(league: League, team: Team, player: Player, place: int) -> float:
	var ease := float(league.rules.get("transfers", 1.0))
	if player.id in league.lied_to:
		return minf(0.6 * ease, 0.9)
	var chance := 0.06
	# Sitting on the bench.
	chance += clampf((place - 6) * 0.06, 0.0, 0.36)
	# Too good for a small school.
	chance += clampf((player.exact_overall() - PlayerMaker.level_at(team.prestige) - 4.0) * 0.035, 0.0, 0.4)
	chance -= Personality.lean(player, "loyalty") * 0.2 * Personality.strength(league)
	chance += Personality.lean(player, "ambition") * 0.08 * Personality.strength(league)
	if player.transferred:
		chance *= 0.7
	chance *= clampf(1.0 - Bench.gives(team, "mood"), 0.3, 1.5)
	return minf(clampf(chance, 0.01, 0.8) * ease, 0.9)


## Signing day for the high schools, and then everybody who left a school becomes a recruit again. Seniors who found nothing yet
## can still sign in spring.
static func open_portal(league: League, leaving: Array) -> void:
	var trail := league.trail
	var desk: CourtDesk = trail.host
	desk.forget()
	trail.signing_day()
	var from := {}
	var players: Array[Player] = []
	for entry: Array in leaving:
		var team: Team = entry[0]
		var player: Player = entry[1]
		team.roster.erase(player)
		team.order.erase(player.id)
		player.scouted = 0.5
		from[player] = team.id
		players.append(player)
	var late := league.recruits.filter(func(one: Recruit) -> bool: return one.is_open())
	players.sort_custom(_better)
	var races := _races(league, players, from)
	league.forget_recruits()
	desk.meet()
	_likes(trail, races)
	# One list, the best first.
	for one: Recruit in late:
		one.race.stage = BseRace.TOP_8
		one.race.next_week = false
		one.race.decides = trail.rng.randf_range(0.4, 0.95)
		one.race.fits.clear()
		races.append(one.race)
	var worth := {}
	for race in races:
		race.fits.clear()
		worth[race] = desk.opinion(race)
	races.sort_custom(func(a: BseRace, b: BseRace) -> bool: return worth[a] > worth[b])
	for i in races.size():
		races[i].place = i + 1
	trail.reopen(races, 0)


## The last day: schools with free scholarships take the best of who is left.
static func finish(league: League) -> void:
	var trail := league.trail
	(trail.host as CourtDesk).forget()
	trail.signing_day()
	trail.sign_the_rest()
	trail.close_year(league.year)
