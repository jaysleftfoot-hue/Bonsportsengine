class_name SandboxMoves
extends RefCounted
## Moving players in sandbox mode, one or many at once and both ways, without asking anybody. Afterwards every team can still
## play. The last moves can be taken back. See Sandbox.

## The group of everybody without a team.
const FREE := "free"
const KEPT := 20
## What a move can change about a player.
const FIELDS: Array[String] = ["number", "salary", "contract_years", "extension", "favour", "price_factor", "signed_year", "loan", "since", "mentor", "lessons", "club_stats", "path"]

## The quick moves that can be taken back, the last one at the end. Each belongs to one league.
static var _past: Array[Dictionary] = []


static func men_of(league: League, group: String) -> Array[Player]:
	if group == FREE:
		return league.free_agents
	var team := league.team_by_id(group)
	return team.everyone() if team else [] as Array[Player]


static func group_of(league: League, player: Player) -> String:
	var team := league.team_of(player)
	return team.id if team else FREE


## The line under the list of a team.
static func about(league: League, group: String) -> String:
	var team := league.team_by_id(group) if group != FREE else null
	if team == null:
		return "1 player" if league.free_agents.size() == 1 else "%d players" % league.free_agents.size()
	var cap := int(league.rules["salary_cap"])
	return "%d of %d active, %d in reserve  ·  %s%s" % [team.roster.size(), Rosters.active_limit(league), team.reserves.size(), Contracts.money(league.payroll(team)), " of %s" % Contracts.money(cap) if cap > 0 else ""]


## Puts him on any team, or on none.
static func move(league: League, player: Player, to: String) -> String:
	var from := group_of(league, player)
	if from == to:
		return ""
	quick(league, [player], from, [], to)
	return ""


## Sends players both ways at once and returns words for the user.
static func quick(league: League, left: Array, from: String, right: Array, to: String) -> String:
	var teams: Array[Team] = []
	for id: String in [from, to]:
		if id != FREE:
			teams.append(league.team_by_id(id))
	var was := _state(league, teams, left + right)
	for one: Array in [[left, to], [right, from]]:
		for player: Player in one[0]:
			_shift(league, player, one[1])
	var new := settle(league, teams)
	var words: Array[String] = []
	for one: Array in [[left, to], [right, from]]:
		if not one[0].is_empty():
			words.append("%s %s" % [one[0][0].full_name() if one[0].size() == 1 else "%d players" % one[0].size(), "to the %s" % league.team_by_id(one[1]).name if one[1] != FREE else "to free agency"])
	var said := ", ".join(words) + "."
	league.add_news("Moved by the commissioner: " + said, teams)
	_past = _past.filter(_is_of.bind(league))
	_past.append({"league": league.get_instance_id(), "was": was, "after": _places(league, teams), "left": left, "right": right, "from": from, "to": to, "teams": teams})
	while _past.size() > KEPT:
		_past.pop_front()
	return said + (" %d new to fill a hole." % new.size() if not new.is_empty() else "")


static func _is_of(one: Dictionary, league: League) -> bool:
	return one["league"] == league.get_instance_id()


## Takes the last quick move back. Exactly, if the teams are still as it left them. Otherwise just the players go back.
static func take_back(league: League) -> String:
	_past = _past.filter(_is_of.bind(league))
	if _past.is_empty():
		return "There is nothing to take back."
	var last: Dictionary = _past.pop_back()
	if last["after"] == _places(league, last["teams"]):
		_restore(league, last["was"])
		return "Taken back."
	for one: Array in [[last["left"], last["from"], last["to"]], [last["right"], last["to"], last["from"]]]:
		for player: Player in one[0]:
			# Whoever has gone on to somewhere else, or retired, stays there.
			if men_of(league, one[2]).has(player):
				var held: Dictionary = last["was"]["men"][player]["fields"]
				_shift(league, player, one[1])
				if one[1] != FREE and int(held["contract_years"]) > 0:
					player.salary = held["salary"]
	settle(league, last["teams"])
	return "They are back where they were."


static func _shift(league: League, player: Player, to: String) -> void:
	var from := league.team_of(player)
	if from:
		Rosters.leave(from, player)
	league.free_agents.erase(player)
	if to == FREE:
		Rosters.to_free_agents(league, player)
		return
	if player.contract_years <= 0:
		player.contract_years = 1
		player.salary = maxi(Contracts.market_value(league, player), int(league.rules["minimum_salary"]))
		player.price_factor = 1.0
	Rosters.join(league, league.team_by_id(to), player)


## Puts everything around these teams in order after a change, and returns whoever had to be found so that they can play.
static func settle(league: League, teams: Array[Team]) -> Array[Player]:
	var new: Array[Player] = []
	for team in teams:
		new.append_array(_fill_holes(league, team))
		Captains.settle(team)
	league.bids.assign(league.bids.filter(func(bid: Dictionary) -> bool: return bid["player"] in league.free_agents))
	Trades.remove_stale_offers(league)
	tell_world(league, teams)
	return new


## The farm and junior teams of these teams. League.sim_day() does it for everybody.
static func tell_world(league: League, teams: Array[Team]) -> void:
	if league.world:
		for team in teams:
			league.world.sync_team(league, team)


## A computer team picks its active roster anew. Then the best reserves come up, and after them somebody who costs the minimum.
static func _fill_holes(league: League, team: Team) -> Array[Player]:
	var new: Array[Player] = []
	if team != league.user_team:
		Rosters._pick_active(league, team)
	for position: String in Rosters.MINIMUM:
		while team.depth(position).size() < int(Rosters.MINIMUM[position]):
			var ready := Team.sorted_at(team.reserves, position).filter(func(player: Player) -> bool: return not Loans.is_away(player))
			if not ready.is_empty():
				team.reserves.erase(ready[0])
				team.roster.append(ready[0])
				continue
			var player := _filler(league, position)
			league.free_agents.erase(player)
			player.salary = int(league.rules["minimum_salary"])
			player.contract_years = 1
			player.price_factor = 1.0
			team.roster.append(player)
			Negotiation.joined(league, player, team)
			Rosters.give_number(team, player)
			new.append(player)
	# Too many now: the last man where there are more than enough goes down.
	while team.roster.size() > Rosters.active_limit(league):
		var worst: Player = null
		for position: String in Rosters.MINIMUM:
			var here := team.depth(position)
			if here.size() > int(Rosters.MINIMUM[position]) and (worst == null or here[-1].overall() < worst.overall()):
				worst = here[-1]
		if worst == null:
			break
		team.roster.erase(worst)
		team.reserves.append(worst)
	return new


## The best free agent who would play for the minimum, or somebody from a lower league.
static func _filler(league: League, position: String) -> Player:
	var least := int(league.rules["minimum_salary"])
	for player in Team.sorted_at(league.free_agents, position):
		if Contracts.market_value(league, player) <= least:
			return player
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("sandbox/new/%d" % league._next_player_id)
	return PlayerGenerator.new(league.names, dice, league.odds).create_replacement(league, position)


## Somebody new at "C", "LW", "RW", "LD", "RD" or "G".
static func add(league: League, team: Team, slot: String) -> Player:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("sandbox/new/%d" % league._next_player_id)
	var player := PlayerGenerator.new(league.names, dice, league.odds).create_replacement(league, "D" if slot in Team.DEFENSE_SLOTS else slot)
	if player.position == "D":
		player.side = slot
		player.others.erase(slot)
	Rosters.join(league, team, player)
	settle(league, [team])
	return player


## Takes him out of the league for good.
static func remove(league: League, player: Player) -> void:
	var team := league.team_of(player)
	if team:
		Rosters.leave(team, player)
	league.free_agents.erase(player)
	if league.world:
		league.world.move(player, null)
	var teams: Array[Team] = []
	if team:
		teams.append(team)
	settle(league, teams)


# --- Taking moves back ---

## Everything a move can change, as it is now.
static func _state(league: League, teams: Array[Team], moved: Array) -> Dictionary:
	var men := {}
	var clubs := {}
	var all: Array[Player] = league.free_agents.duplicate()
	for team in teams:
		all.append_array(team.everyone())
	for player: Player in all + moved:
		var held := {}
		for key in FIELDS:
			var value: Variant = player.get(key)
			held[key] = value.duplicate(true) if value is Dictionary or value is Array else value
		men[player] = {"fields": held, "club": league.world.club_of(player) if league.world else null}
	if league.world:
		for world_league in league.world.leagues:
			for club in world_league.teams:
				clubs[club] = club.roster.duplicate()
	return {"places": _places(league, teams), "men": men, "clubs": clubs, "bids": league.bids.duplicate(), "offers": league.trade_offers.duplicate(), "news": league.news.duplicate(), "next_id": league._next_player_id}


static func _places(league: League, teams: Array[Team]) -> Dictionary:
	var made := {"day": [league.year, league.phase, league.day], "free": league.free_agents.duplicate(), "teams": {}}
	for team in teams:
		made["teams"][team] = [team.roster.duplicate(), team.reserves.duplicate(), team.captain, team.alternates.duplicate()]
	return made


static func _restore(league: League, was: Dictionary) -> void:
	league.free_agents.assign(was["places"]["free"])
	for team: Team in was["places"]["teams"]:
		var place: Array = was["places"]["teams"][team]
		team.roster.assign(place[0])
		team.reserves.assign(place[1])
		team.captain = place[2]
		team.alternates.assign(place[3])
	for player: Player in was["men"]:
		for key: String in was["men"][player]["fields"]:
			player.set(key, was["men"][player]["fields"][key])
	if league.world:
		league.world.put_back(was["clubs"])
	league.bids.assign(was["bids"])
	league.trade_offers.assign(was["offers"])
	league.news.assign(was["news"])
	league._next_player_id = was["next_id"]
