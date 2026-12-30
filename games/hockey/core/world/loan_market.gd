class_name LoanMarket
extends RefCounted
## Loans by computer teams: a prospect who would learn clearly more at another club goes there, and comes back when his team
## runs out of healthy players. They follow the same rules as the GM, see Loans. No luck is involved.
## The "computer_loans" rule turns this on. A league without the rule has it off, so older saves stay as they were.

const RULE := "computer_loans"
## The most players a computer team has on loan at once.
const MOST_AWAY := 2
const OLDEST := 23
## Each team thinks about it this often, not all on the same day.
const DAYS_BETWEEN := 14
## How much more than now he has to learn, 0.1 being a tenth of a usual year.
const LEAST_GAIN := 0.1
## Clubs this close to the best one are as good, so he can stay nearer to home.
const ABOUT_AS_MUCH := 0.05
## How many prospects a team looks into each time.
const TRIES := 2
## What the club he leaves still needs without him.
const CLUB_NEEDS := {"F": WorldTeam.FORWARDS, "D": WorldTeam.DEFENDERS, "G": 1}


static func is_on(league: League) -> bool:
	return bool(league.rules.get(RULE, false))


## Counts from now on. Players who are on loan finish their season there.
static func set_on(league: League, on: bool) -> void:
	if on:
		league.rules[RULE] = true
	else:
		league.rules.erase(RULE)


## Called after each day of the main league. The user's team is left alone.
static func daily(league: League) -> void:
	var looks := is_on(league) and league.phase == League.SEASON
	for i in league.teams.size():
		var team := league.teams[i]
		if team == league.user_team:
			continue
		_recall(league, team)
		if looks and (league.day + i) % DAYS_BETWEEN == 0:
			_look_around(league, team)


## Gets players back when nobody else can fill a place in the lineup. Those with the farm team are called up first, see World.
static func _recall(league: League, team: Team) -> void:
	var away := team.reserves.filter(Loans.is_away)
	if away.is_empty():
		return
	away.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall() if a.overall() != b.overall() else a.id < b.id)
	for player: Player in away:
		if _count_healthy(team.roster, player.position) >= int(Rosters.MINIMUM[player.position]) or _count_healthy(team.reserves, player.position) > 0:
			continue
		var club := Loans.club_of(league.world, player)
		if Rosters.call_up(league, team, player) == "":
			Loans.tell(league, team, player, "%s called %s back from his loan to the %s." % [team.name, player.full_name(), club.full_name()])


static func _count_healthy(players: Array[Player], position: String) -> int:
	var count := 0
	for player in players:
		count += 1 if player.position == position and player.is_healthy() and not Loans.is_away(player) else 0
	return count


## Sends at most one prospect to a club where he learns more than where he is now. Only those who could become regulars in the
## main league are worth the trouble.
static func _look_around(league: League, team: Team) -> void:
	if team.reserves.filter(Loans.is_away).size() >= MOST_AWAY:
		return
	var found: Array[Dictionary] = []
	for player in team.reserves:
		if player.age > OLDEST or player.scouted_potential() < Draft.standard(league, player.group()) or not LoanOutlook.is_growing(player) or not _can_be_spared(league, team, player):
			continue
		var now := LoanOutlook.learning(league, player, league.world.club_of(player))
		# Those who learn little now and still have far to go gain the most.
		found.append({"player": player, "now": now, "worth": (1.2 - now) * (player.scouted_potential() - player.overall())})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["worth"] > b["worth"] if a["worth"] != b["worth"] else a["player"].id < b["player"].id)
	for entry in found.slice(0, TRIES):
		var player: Player = entry["player"]
		var club := _pick_club(league, team, player, entry["now"] + LEAST_GAIN)
		if club and Loans.send(league, team, player, club) == "":
			return


## The club closest to his home among those where he learns about as much as anywhere, or null when none reaches `least`.
static func _pick_club(league: League, team: Team, player: Player, least: float) -> WorldTeam:
	var most_games := LoanOutlook.GOALIE_GAMES[0] if player.is_goalie() else 1.0
	var chances: Array[Dictionary] = []
	for world_league in league.world.leagues:
		if world_league.kind == "farm" or world_league.teams.is_empty() or Loans.league_problem(league, player, world_league) != "":
			continue
		# What a place in the lineup is worth there, whatever the club.
		var hoped := LoanOutlook.learning(league, player, world_league.teams[0], most_games)
		if hoped >= least:
			chances.append({"league": world_league, "learning": hoped, "distance": league.world.league_distance(player.nationality, world_league)})
	chances.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["learning"] > b["learning"] if a["learning"] != b["learning"] else a["league"].id < b["league"].id)
	var best: WorldTeam = null
	var most := 0.0
	var shortest := INF
	for chance in chances:
		if best and (chance["learning"] < most - ABOUT_AS_MUCH or chance["distance"] >= shortest):
			continue
		var club := _place_in(league, team, player, chance["league"], most_games)
		if club:
			best = club
			most = maxf(most, chance["learning"])
			shortest = chance["distance"]
	return best


## The club of a league where he would be highest in the lineup, or null when he would play for none. Clubs that already have
## someone on loan are left out, so that nobody is pushed out of the place he was promised.
static func _place_in(league: League, team: Team, player: Player, world_league: WorldLeague, most_games: float) -> WorldTeam:
	var best: WorldTeam = null
	var highest := 99
	for club in world_league.teams:
		var at := LoanOutlook.place(player, club)
		if at < highest and LoanOutlook.games_share(player, club) >= most_games and not club.roster.any(Loans.is_away) \
				and Loans.club_problem(league, team, player, club) == "":
			best = club
			highest = at
	return best


## Whether his team has somebody else to call up, and his club can still fill its lineup.
static func _can_be_spared(league: League, team: Team, player: Player) -> bool:
	if Loans.is_away(player) or Loans.player_problem(league, team, player) != "" or _count_healthy(team.reserves, player.position) < 2:
		return false
	var club := league.world.club_of(player)
	return club != null and club.count_group(player.group()) > int(CLUB_NEEDS[player.group()])
