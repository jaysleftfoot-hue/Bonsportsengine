class_name LoanOutlook
extends RefCounted
## What a player can expect at a club: his place in the lineup and what the season does for his development. The numbers follow
## the same rules as the season itself, see WorldTeam.dress() and World.learning().

## The share of the games that the first and the second goalie play.
const GOALIE_GAMES: Array[float] = [0.72, 0.28]
const FORWARD_ROLES: Array[String] = ["First line", "Second line", "Third line", "Fourth line"]
const DEFENSE_ROLES: Array[String] = ["First pair", "Second pair", "Third pair"]
const GOALIE_ROLES: Array[String] = ["Starting goalie", "Backup goalie"]
const NO_ROLE := "Would hardly play"


## His place among the club's healthy players of his group, 0 being the best.
static func place(player: Player, club: WorldTeam) -> int:
	var better := 0
	var own := WorldTeam._value(player)
	for other in club.roster:
		if other == player or other.group() != player.group() or not other.is_healthy():
			continue
		var value := WorldTeam._value(other)
		if value > own or (value == own and other.id < player.id):
			better += 1
	return better


static func role(player: Player, club: WorldTeam) -> String:
	var at := place(player, club)
	match player.group():
		"F":
			return FORWARD_ROLES[at / 3] if at < WorldTeam.FORWARDS else NO_ROLE
		"D":
			return DEFENSE_ROLES[at / 2] if at < WorldTeam.DEFENDERS else NO_ROLE
	return GOALIE_ROLES[at] if at < GOALIE_ROLES.size() else NO_ROLE


## The share of the club's games he would play.
static func games_share(player: Player, club: WorldTeam) -> float:
	var at := place(player, club)
	if player.is_goalie():
		return GOALIE_GAMES[at] if at < GOALIE_GAMES.size() else 0.0
	return 1.0 if at < (WorldTeam.FORWARDS if player.group() == "F" else WorldTeam.DEFENDERS) else 0.0


## How much he would learn this year if he spent the rest of the season there, 1 being the usual. `share` is the part of the
## games he plays, worked out from the lineup when it is left out.
static func learning(league: League, player: Player, club: WorldTeam, share := -1.0) -> float:
	var world := league.world
	var games := {}
	for row: Array in player.path:
		if int(row[World.PATH_YEAR]) == league.year:
			_add_games(games, row[World.PATH_CLUB], float(row[World.PATH_STATS]))
	var now := world.club_of(player)
	if now:
		now.count_games()
		_add_games(games, now.id, float(player.club_stats.get("gp", 0)))
	var world_league := world.league_of(club)
	_add_games(games, club.id, (share if share >= 0.0 else games_share(player, club)) * world_league.games * (1.0 - Loans.share_played(world_league)))
	return learning_from(league, player, games, player.stat("gp"))


static func _add_games(games: Dictionary, club: String, more: float) -> void:
	games[club] = float(games.get(club, 0.0)) + more


## What World.learning() says about someone like him who played these games: { club id: games }, and some in the main league.
static func learning_from(league: League, player: Player, games: Dictionary, main_games := 0) -> float:
	var stand_in := Player.new()
	stand_in.position = player.position
	stand_in.ratings = player.ratings
	for club: String in games:
		stand_in.path.append([league.year - 1, club, player.age, player.overall(), games[club]])
	if main_games > 0:
		stand_in.career.append({"year": league.year - 1, "stats": {"gp": main_games}})
	return league.world.learning(league, stand_in)


## Whether playing still makes him better. Goes by what the scouts say, like everything the GM is shown.
static func is_growing(player: Player) -> bool:
	return player.age - (Development.GOALIE_EXTRA_YEARS if player.is_goalie() else 0) < 27 and player.scouted_potential() > player.overall()


## How fast he would develop, in words.
static func learning_text(league: League, player: Player, club: WorldTeam) -> String:
	if not is_growing(player):
		return "Done growing"
	var speed := learning(league, player, club)
	if speed >= 1.08:
		return "Much faster"
	if speed >= 1.02:
		return "Faster"
	if speed > 0.96:
		return "As usual"
	return "Slower" if speed > 0.86 else "Much slower"


## How he compares with the usual player of a league.
static func comparison(player: Player, world_league: WorldLeague) -> String:
	var ahead := player.overall() - world_league.level
	if ahead >= 8.0:
		return "One of the best"
	if ahead >= 3.0:
		return "Better than most"
	if ahead > -3.0:
		return "About average"
	return "Below average" if ahead > -8.0 else "Would struggle"


## Every league as { league, club, problem, score }, the best for him first and the closed ones last. `club` is the one that
## suits him best, or null when the league is closed, and `problem` says why it is.
static func options(league: League, team: Team, player: Player) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var farm := league.world.farm_of(team)
	var not_now := Loans.player_problem(league, team, player)
	for world_league in league.world.leagues:
		var entry := {"league": world_league, "club": null, "problem": not_now, "score": -INF}
		if farm and farm in world_league.teams:
			entry["problem"] = Loans.problem(league, team, player, farm)
			if entry["problem"] == "":
				entry["club"] = farm
				entry["score"] = score(league, player, farm)
		elif not_now == "":
			entry["problem"] = Loans.league_problem(league, player, world_league)
			if entry["problem"] == "":
				_find_club(league, team, player, entry)
		found.append(entry)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["score"] != b["score"]:
			return a["score"] > b["score"]
		return a["league"].level > b["league"].level if a["league"].level != b["league"].level else a["league"].id < b["league"].id)
	return found


static func _find_club(league: League, team: Team, player: Player, entry: Dictionary) -> void:
	var reasons := {}
	for club: WorldTeam in entry["league"].teams:
		var reason := Loans.club_problem(league, team, player, club)
		if reason != "":
			reasons[reason] = int(reasons.get(reason, 0)) + 1
			continue
		var here := score(league, player, club)
		if here > entry["score"]:
			entry["club"] = club
			entry["score"] = here
	if entry["club"] == null:
		var most := ""
		for reason: String in reasons:
			if most == "" or reasons[reason] > reasons[most]:
				most = reason
		entry["problem"] = "No club has room for him. " + most


## How good a choice a club is. Someone who is growing goes where he learns most, others where they play at the highest level.
static func score(league: League, player: Player, club: WorldTeam) -> float:
	var world_league := league.world.league_of(club)
	var total := learning(league, player, club) if is_growing(player) else games_share(player, club)
	# Between equals: a stronger league, closer to the top of the lineup, and at home.
	total += world_league.level * 0.001 - place(player, club) * 0.0005
	return total + (0.003 if world_league.kind == "farm" or league.world.is_home(player, world_league) else 0.0)
