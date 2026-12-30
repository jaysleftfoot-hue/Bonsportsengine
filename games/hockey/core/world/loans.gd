class_name Loans
extends RefCounted
## Sending a player to a club outside the main league, and getting him back. A player on loan stays in his team's reserves, so
## his contract, the cap and the limits treat him like any other reserve. Only the club he plays for is chosen by hand.
## Player.loan says where he is: { club, year, day }. The club is "" once he is back, which keeps him from going out again that year.
## Functions that can be refused return the reason in plain words, or "" when it worked.

## How many more players than usual a club makes room for.
const SPARE_PLACES := {"F": 2, "D": 1, "G": 1}
## The most players of one main league team that a club takes.
const MOST_PER_CLUB := 2
## Clubs take nobody new once this share of their season is played.
const LAST_CHANCE := 0.75
## Kinds of leagues that are closed to anyone who has played with professionals.
const FOR_STUDENTS: Array[String] = ["college", "school"]
## This much better than the usual regular of the main league is a star.
const STAR := 8.0
const PLURALS := {"F": "forwards", "D": "defensemen", "G": "goalies"}


static func is_away(player: Player) -> bool:
	return str(player.loan.get("club", "")) != ""


## The club a player was sent to, or null.
static func club_of(world: World, player: Player) -> WorldTeam:
	return world.team_by_id(str(player.loan["club"])) if is_away(player) else null


## Whether he has had this season's loan. A change of mind on the same day doesn't count.
static func is_used_up(league: League, player: Player) -> bool:
	return int(player.loan.get("year", 0)) == league.year and int(player.loan["day"]) != league.day


# --- Why not ---

## Why a player can't go to this club, or "". His own farm team is not a loan and has fewer rules.
static func problem(league: League, team: Team, player: Player, club: WorldTeam) -> String:
	if club == league.world.farm_of(team):
		return _farm_problem(league, team, player)
	var reason := player_problem(league, team, player)
	if reason == "":
		reason = league_problem(league, player, league.world.league_of(club))
	if reason == "":
		reason = club_problem(league, team, player, club)
	return reason


static func _farm_problem(league: League, team: Team, player: Player) -> String:
	var farm_age := int(league.world.settings["farm_age"])
	if not team.has_player(player):
		return "He isn't one of your players."
	if player.age < farm_age:
		return "Too young. The farm team takes players from the age of %d." % farm_age
	if player in team.reserves and not is_away(player):
		return "He already plays there."
	return _roster_problem(league, team, player)


## Why a player can't be loaned to anybody now, or "".
static func player_problem(league: League, team: Team, player: Player) -> String:
	if league.world == null:
		return "There are no other leagues."
	if not team.has_player(player):
		return "He isn't one of your players."
	if not league.phase in [League.PRESEASON, League.SEASON]:
		return "Players can go on loan from training camp until late in the regular season."
	if player.contract_years <= 0:
		return "He has no contract."
	if not player.is_healthy():
		return "He is hurt. He can go when he is healthy again."
	if is_used_up(league, player):
		return "He can go on loan only once a season, and he already has."
	return _roster_problem(league, team, player)


## Why a player can't leave the active roster, or "". The same limits as in Rosters.send_down().
static func _roster_problem(league: League, team: Team, player: Player) -> String:
	if not player in team.roster:
		return ""
	if team.reserves.size() >= int(league.rules["reserve_max"]):
		return "The reserves are full (%d players), and players on loan count. Release someone first." % team.reserves.size()
	return Rosters.shortage(team, [player]) if Rosters.limits_apply(league) else ""


## Why a whole league is closed to a player, or "".
static func league_problem(league: League, player: Player, world_league: WorldLeague) -> String:
	if player.age > world_league.oldest:
		return "Too old. Players there are %d to %d." % [world_league.youngest, world_league.oldest]
	if player.age < world_league.youngest:
		return "Too young. Players there are %d to %d." % [world_league.youngest, world_league.oldest]
	if world_league.kind in FOR_STUDENTS and has_played_pro(league, player):
		return "Closed to him, because he has already played with professionals."
	var limit := WorldYear.TOO_WEAK * (1.0 if world_league.is_pro() else 2.0)
	if player.overall() < world_league.level - limit:
		return "Not good enough yet. He is %d and the usual player there is %d." % [player.overall(), roundi(world_league.level)]
	if player.overall() > world_league.level + limit:
		return "Far too good for it. He is %d and the usual player there is %d." % [player.overall(), roundi(world_league.level)]
	if share_played(world_league) >= LAST_CHANCE:
		return "Too late. The clubs take nobody new this far into their season."
	return ""


## Why one club can't take a player, or "".
static func club_problem(league: League, team: Team, player: Player, club: WorldTeam) -> String:
	var world := league.world
	if club.parent != "":
		return "They are another team's farm team."
	if player in club.roster:
		return "He already plays there."
	var group := player.group()
	if club.count_group(group) >= int(world.settings["team_size"][group]) + int(SPARE_PLACES[group]):
		return "Full. They have %d %s already." % [club.count_group(group), PLURALS[group]]
	var yours := 0
	for other in club.roster:
		yours += 1 if other in team.reserves else 0
	if yours >= MOST_PER_CLUB:
		return "They already have %d of your players and take no more from one team." % yours
	var world_league := world.league_of(club)
	if not world.is_home(player, world_league):
		var allowed := most_imports(world, world_league)
		if allowed == 0:
			return "The league takes nobody from elsewhere."
		if imports(world, world_league, club) >= allowed:
			return "Too many imports. The league allows each club %d from elsewhere." % allowed
	return ""


static func imports(world: World, world_league: WorldLeague, club: WorldTeam) -> int:
	var count := 0
	for player in club.roster:
		count += 0 if world.is_home(player, world_league) else 1
	return count


## How many players from elsewhere one club may have.
static func most_imports(world: World, world_league: WorldLeague) -> int:
	var size: Dictionary = world.settings["team_size"]
	return ceili(world_league.imports * (int(size["F"]) + int(size["D"]) + int(size["G"])))


static func share_played(world_league: WorldLeague) -> float:
	return world_league.round_number / maxf(world_league.rounds(), 1.0)


static func has_played_pro(league: League, player: Player) -> bool:
	if not player.career.is_empty() or player.stat("gp") > 0:
		return true
	var club := league.world.club_of(player)
	if club:
		club.count_games()
		if league.world.league_of(club).is_pro() and int(player.club_stats.get("gp", 0)) > 0:
			return true
	return player.path.any(func(row: Array) -> bool:
		var world_league := league.world.league_by_id(str(row[World.PATH_CLUB]).get_slice("/", 0))
		return world_league != null and world_league.is_pro())


# --- There and back ---

## Sends a player to a club, or to his team's own farm team.
static func send(league: League, team: Team, player: Player, club: WorldTeam) -> String:
	var reason := problem(league, team, player, club)
	if reason == "" and player in team.roster:
		reason = Rosters.send_down(league, team, player)
	if reason != "":
		return reason
	if club == league.world.farm_of(team):
		come_back(league, player)
	else:
		player.loan = {"club": club.id, "year": league.year, "day": league.day}
		tell(league, team, player, "%s sent %s on loan to the %s in the %s." % [team.name, player.full_name(), club.full_name(), league.world.league_of(club).name])
	league.world.sync(league)
	return ""


## Ends a loan. He goes to the farm team, or to a league for his age when he is too young for it.
static func bring_back(league: League, team: Team, player: Player) -> String:
	var club := club_of(league.world, player) if league.world else null
	if club == null or not team.has_player(player):
		return "He isn't on loan."
	come_back(league, player)
	league.world._year = league.year
	league.world.move(player, null)
	league.world.sync(league)
	league.add_news("%s ended the loan of %s to the %s." % [team.name, player.full_name(), club.full_name()], [team])
	return ""


## Takes the loan off a player. On the day he left, it is as if nothing happened.
static func come_back(league: League, player: Player) -> void:
	if is_used_up(league, player):
		forget_club(player)
	elif not player.loan.is_empty():
		player.loan = {}


## He belongs to nobody, to another team or on the active roster now. The year stays, so that he can't go out twice.
static func forget_club(player: Player) -> void:
	if is_away(player):
		player.loan["club"] = ""


## Called when all leagues are done. Everybody is free to go again next season.
static func end_season(league: League) -> void:
	for team in league.teams:
		for player in team.everyone():
			var club := club_of(league.world, player)
			if club:
				tell(league, team, player, "The loan of %s to the %s is over%s." % [player.full_name(), club.full_name(), _numbers(league, player, club)])
			if not player.loan.is_empty():
				player.loan = {}


## Loans of other teams are only news when the player could become a star.
static func tell(league: League, team: Team, player: Player, text: String) -> void:
	if team == league.user_team or player.scouted_potential() >= float(league.talent[player.group()]) + STAR:
		league.add_news(text, [team])


## What he did there this season, such as ": 40 GP, 12 G, 20 A".
static func _numbers(league: League, player: Player, club: WorldTeam) -> String:
	if player.path.is_empty() or int(player.path[-1][World.PATH_YEAR]) != league.year or player.path[-1][World.PATH_CLUB] != club.id:
		return ""
	var totals := World.path_stats(player, player.path[-1])
	if player.is_goalie():
		return ": %d GP, %d W, %s" % [totals["gp"], totals["w"], ("%.3f" % Player.save_percentage(totals)).trim_prefix("0")]
	return ": %d GP, %d G, %d A" % [totals["gp"], totals["g"], totals["a"]]
