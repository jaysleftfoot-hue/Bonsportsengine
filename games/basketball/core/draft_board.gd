class_name DraftBoard
extends RefCounted
## Who may be drafted by the pros, as the papers see it: a big board of the best, and a mock draft of the first round.
## It uses only what everybody can see, and never the league's own luck.

const MANY := 50
## How much the mood of a week counts, in points of a player's worth.
const SWING := 1.5
## The clubs of the pro league, the same ones as in the pro basketball franchise.
const CLUBS: Array = [
	["Boston", "Minutemen"], ["Brooklyn", "Brownstones"], ["New York", "Cabbies"], ["Philadelphia", "Founders"], ["Toronto", "Loons"],
	["Chicago", "Deep Dish"], ["Cleveland", "Rust"], ["Detroit", "Assembly"], ["Indianapolis", "Bricklayers"], ["Madison", "Cheddarheads"],
	["Atlanta", "Peachtrees"], ["Charlotte", "Bankers"], ["Miami", "Flamingos"], ["Tampa", "Stormchasers"], ["Washington", "Filibusters"],
	["Denver", "Fourteeners"], ["Minneapolis", "Icicles"], ["Oklahoma City", "Twisters"], ["Portland", "Lumberjacks"], ["Salt Lake City", "Seagulls"],
	["Los Angeles", "Paparazzi"], ["Hollywood", "Stuntmen"], ["San Francisco", "Fog"], ["Sacramento", "Gold Rush"], ["Phoenix", "Roadrunners"],
	["Dallas", "Wranglers"], ["Houston", "Boosters"], ["Memphis", "Pitmasters"], ["New Orleans", "Brass"], ["San Antonio", "Armadillos"],
]


## After the playoffs the class is gone, and the papers look at who stays.
static func is_next(league: League) -> bool:
	return league.phase in [League.LEAVING, League.PORTAL]


static func year(league: League) -> int:
	return league.year + (2 if is_next(league) else 1)


## { thing: Player, team, place, move }, the best first.
static func board(league: League) -> Array[Dictionary]:
	var teams := {}
	for team in league.teams:
		for player in team.roster:
			if not is_next(league) or player.years_left() > 0:
				teams[player] = team
	var worth := {}
	for player: Player in teams:
		worth[player] = player.overall() + player.potential_level() * 0.25
	var best := teams.keys()
	best.sort_custom(func(a: Player, b: Player) -> bool: return worth[a] > worth[b] if worth[a] != worth[b] else a.id < b.id)
	var ranked := BsePress.rank(best.slice(0, 90), func(player: Player) -> float: return worth[player], func(player: Player) -> int: return player.id, league.day / 7, SWING)
	for row in ranked:
		row["team"] = teams[row["thing"]]
	return ranked


## { number, team: its city and name, row, why }. The pro league has a season of its own, so its order isn't known here.
static func mock(league: League, ranked: Array[Dictionary]) -> Array[Dictionary]:
	var clubs := CLUBS.duplicate()
	clubs.sort_custom(func(a: Array, b: Array) -> bool: return _lot(league, a) < _lot(league, b))
	var picks := BsePress.mock(ranked, clubs, func(club: Array, player: Player) -> float: return rand_from_seed(hash("%s/%s/%d" % [club[1], player.position, year(league)]))[0] % 1001 / 1000.0 * 3.4 - 1.6, "%d/%d" % [year(league), league.day / 7])
	for pick in picks:
		pick["why"] = BsePress.why(pick, str(JOBS.get(pick["row"]["thing"].position, "his position")))
	return picks


static func _lot(league: League, club: Array) -> int:
	return rand_from_seed(hash("%s/%s/%d" % [club[1], league.user_team.id if league.user_team else "", year(league)]))[0]


const JOBS := {"PG": "point guard", "SG": "shooting guard", "SF": "small forward", "PF": "power forward", "C": "center"}


## One line on top of the list.
static func words(league: League, ranked: Array[Dictionary], picks: Array[Dictionary]) -> String:
	if ranked.size() < 2:
		return ""
	var parts: Array[String] = []
	if is_next(league):
		parts.append("This year's class has turned pro. Here is an early look at the %d draft." % year(league))
	var mine: Array[String] = []
	if picks.is_empty():
		parts.append("%s of %s is number one." % [ranked[0]["thing"].full_name(), ranked[0]["team"].school])
		for way: int in [1, -1]:
			var found := ranked.slice(0, 30).filter(func(row: Dictionary) -> bool: return int(row["move"]) * way > 0)
			found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["move"]) * way > int(b["move"]) * way)
			if not found.is_empty():
				parts.append("%s: %s, now number %d." % ["Up the most" if way > 0 else "Down the most", found[0]["thing"].full_name(), found[0]["place"]])
		for row in ranked.slice(0, MANY):
			if row["team"] == league.user_team:
				mine.append("%s, number %d" % [row["thing"].full_name(), row["place"]])
	else:
		parts.append("Our guess: %s goes first, to the %s." % [picks[0]["row"]["thing"].full_name(), " ".join(picks[0]["team"])])
		for pick in picks:
			if pick["row"]["team"] == league.user_team:
				mine.append("%s, pick %d" % [pick["row"]["thing"].full_name(), pick["number"]])
	parts.append("Yours: %s." % "; ".join(mine.slice(0, 3)) if not mine.is_empty() else "None of your players is on it.")
	return " ".join(parts)
