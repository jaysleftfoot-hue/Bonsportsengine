class_name Sandbox
extends RefCounted
## What sandbox mode can do to a league: who is where, and everything that has to fit again after a change. What can be changed
## about somebody is in SandboxSheets, and the page is the engine's BseSandboxBoard.

const KINDS: Array = [["players", "Players", true], ["teams", "Teams", false], ["coaches", "Coaches", true], ["league", "League", false], ["move", "Quick move", false]]
## A team with fewer players, or with fewer who can play, gets somebody new at once.
const FEWEST := 8
const FEWEST_READY := 7
## There are only so many jersey numbers.
const MOST := 25
## How many quick moves can be taken back.
const KEPT := 20

## The quick moves so far, the last one at the end.
static var _past: Array = []


# What there is

static func teams(league: League) -> Array:
	var all: Array = league.teams.filter(func(team: Team) -> bool: return team != league.user_team).map(func(team: Team) -> Array: return [team.id, team.full_name()])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return [[league.user_team.id, "%s (you)" % league.user_team.full_name()]] + all


static func groups(league: League, kind: String) -> Array:
	var all := teams(league)
	if kind == "players":
		if league.recruits.any(func(one: Recruit) -> bool: return one.from == ""):
			all.insert(1, ["class", "Recruits"])
		if league.recruits.any(func(one: Recruit) -> bool: return one.from != ""):
			all.insert(1, ["portal", "Transfer portal"])
	return all


static func things(league: League, kind: String, of: Variant) -> Array:
	match kind:
		"teams":
			return teams(league).map(func(one: Array) -> Array: return [league.team_by_id(one[0]), one[1], league.team_by_id(one[0]).overall()])
		"coaches":
			var team := league.team_by_id(str(of))
			return [] if team == null else range(team.staff.size()).map(func(job: int) -> Array: return [team.staff[job], "%s, %s" % [team.staff[job]["name"], str(Bench.tree(league).jobs[job]).to_lower()], BseCoachTree.level(team.staff[job])])
		"league":
			return [[league, league.name, ""]]
	var players: Array = []
	if of in ["class", "portal"]:
		for one in league.recruits:
			if (one.from == "") == (of == "class"):
				players.append(one.player)
	elif league.team_by_id(str(of)):
		players = league.team_by_id(str(of)).roster.duplicate()
	players.sort_custom(func(a: Player, b: Player) -> bool: return a.exact_overall() > b.exact_overall())
	return players.map(func(player: Player) -> Array: return [player, "%s, %s" % [player.full_name(), player.position], player.overall()])


static func title(league: League, kind: String, thing: Variant) -> Array:
	match kind:
		"teams":
			return [thing.full_name(), "%s  ·  overall %d  ·  %s" % [thing.record_text(), thing.overall(), league.conference(thing.conference)["name"]]]
		"coaches":
			return [thing["name"], "Level %d" % BseCoachTree.level(thing)]
		"league":
			return [league.name, "%d teams, season %s" % [league.teams.size(), league.season_text()]]
	var player: Player = thing
	var one := league.recruit(player.id)
	var team := league.team_of(player)
	var place := team.full_name() if team else "no team"
	if one:
		place = "says yes to %s" % league.team_by_id(one.committed).school if one.committed != "" else "undecided"
	return [player.full_name(), "%s  ·  overall %d  ·  %s" % [Player.POSITION_NAMES[player.position], player.overall(), place]]


## The line under the list of a team.
static func crowd(league: League, id: Variant) -> String:
	var team := league.team_by_id(str(id))
	return "%d players, %d scholarships" % [team.roster.size(), int(league.rules["scholarships"])] if team else ""


# Keeping it all together

## A player was changed: his overall, the order of his team and what others know about it are worked out again.
static func again(league: League, player: Player) -> void:
	player.forget()
	player.potential = clampi(player.potential, player.overall(), 99)
	var team := league.team_of(player)
	if team:
		mend(league, team)
	else:
		forget(league)


## Everything that is only worked out now and then.
static func forget(league: League) -> void:
	league._mean = -1.0
	league._places.clear()
	if league.trail:
		league.trail.forget()
		(league.trail.host as CourtDesk).forget()


## A team after its players have changed: it can play, everybody has a number of his own, and the order has everybody in it.
static func mend(league: League, team: Team) -> Array[Player]:
	var new := _fill(league, team)
	PlayerMaker.give_numbers(team)
	team.forget()
	if team.auto_order or team != league.user_team:
		team.set_order()
	else:
		_fit_order(team)
	forget(league)
	return new


## The user's own order stays as it is. Who is gone is taken out, and who is new comes last.
static func _fit_order(team: Team) -> void:
	var fit: Array[int] = []
	for id in team.order:
		if team.find(id) and not id in fit:
			fit.append(id)
	for player in team.roster:
		if not player.id in fit:
			fit.append(player.id)
	team.order = fit


static func ready_count(team: Team, without: Player = null) -> int:
	return team.roster.filter(func(player: Player) -> bool: return player.can_play() and player != without).size()


## Somebody from the campus gym for a team that could not play any more.
static func _fill(league: League, team: Team) -> Array[Player]:
	var new: Array[Player] = []
	while team.roster.size() < FEWEST or ready_count(team) < FEWEST_READY:
		var place := Player.POSITIONS[0]
		for one in Player.POSITIONS:
			if _at(team, one) < _at(team, place):
				place = one
		new.append(_newcomer(league, team, place, PlayerMaker.level_at(team.prestige) - 13.0, 1))
	return new


static func _at(team: Team, position: String) -> int:
	return team.roster.filter(func(player: Player) -> bool: return player.position == position and player.can_play()).size()


static func _newcomer(league: League, team: Team, position: String, level: float, year: int) -> Player:
	var player := PlayerMaker.make(league, level, position, year)
	player.scouted = 1.0
	Recruiting.tiers(league, [player] as Array[Player])
	team.roster.append(player)
	return player


# Players

## Makes him exactly this good: what counts at his position goes up or down together.
static func set_overall(league: League, player: Player, wanted: int) -> void:
	var keys: Array = (Player.WEIGHTS[player.position] as Dictionary).keys()
	BseSandbox.make_overall(player.ratings, keys, wanted, func() -> int:
		for key: String in keys:
			player.ratings[key] = clampi(player.rating(key), 25, 99)
		player.forget()
		return player.overall())
	again(league, player)


## Puts him on any team. Nobody is asked. Returns what is wrong, or "".
static func move(league: League, player: Player, to: Team) -> String:
	var from := league.team_of(player)
	if from == null or to == null:
		return "He has no team to leave."
	if from == to:
		return ""
	if to.roster.size() >= MOST:
		return "%s is full. A team can have %d players." % [to.school, MOST]
	_shift(league, player, from, to)
	mend(league, from)
	mend(league, to)
	league.add_news("%s goes from %s to %s." % [player.full_name(), from.school, to.school], [from, to])
	return ""


static func _shift(league: League, player: Player, from: Team, to: Team) -> void:
	from.roster.erase(player)
	to.roster.append(player)
	league.leaving = league.leaving.filter(func(entry: Array) -> bool: return entry[1] != player)
	if from == league.user_team:
		league.farewell = league.farewell.filter(func(entry: Dictionary) -> bool: return int(entry["id"]) != player.id)
	elif to == league.user_team and league.phase >= League.LEAVING and player.years_left() <= 0:
		league.farewell.append(_finished(player))


static func _finished(player: Player) -> Dictionary:
	return {"id": player.id, "name": player.full_name(), "why": "finished"}


## Sends players both ways at once. A team only gets somebody new when it could not play afterwards.
static func quick(league: League, left: Array, from: Variant, right: Array, to: Variant) -> String:
	var sides: Array[Team] = [league.team_by_id(str(from)), league.team_by_id(str(to))]
	for i in 2:
		var size := sides[i].roster.size() + (right if i == 0 else left).size() - (left if i == 0 else right).size()
		if size > MOST:
			return "%s would have %d players. A team can have %d." % [sides[i].school, size, MOST]
	var numbers := {}
	for team in sides:
		for player in team.roster:
			numbers[player] = player.number
	var was := {"league": league.get_instance_id(), "year": league.year, "men": left + right, "new": [] as Array[Player], "numbers": numbers,
		"teams": sides.map(func(team: Team) -> Array: return [team, team.roster.duplicate(), team.order.duplicate()]),
		"leaving": league.leaving.duplicate(), "farewell": league.farewell.duplicate(), "luck": [league.rng.state, league._next_id]}
	for player: Player in left:
		_shift(league, player, sides[0], sides[1])
	for player: Player in right:
		_shift(league, player, sides[1], sides[0])
	for team in sides:
		was["new"].append_array(mend(league, team))
	was["luck_after"] = [league.rng.state, league._next_id]
	_past = _mine(league).slice(-KEPT + 1) + [was]
	var words: Array[String] = []
	for one: Array in [[left, sides[1]], [right, sides[0]]]:
		if not one[0].is_empty():
			words.append("%s to %s" % [one[0][0].full_name() if one[0].size() == 1 else "%d players" % one[0].size(), one[1].school])
	var said := ", ".join(words) + "."
	league.add_news(said, sides)
	was["news"] = league.news[-1]
	var many: int = was["new"].size()
	return said + (" %d new to fill a hole." % many if many > 0 else "")


static func _mine(league: League) -> Array:
	return _past.filter(func(one: Dictionary) -> bool: return one["league"] == league.get_instance_id())


## Takes the last quick move back. Nothing else may have happened for it to be exactly as before, but it works later in the season too.
static func take_back(league: League) -> String:
	_past = _mine(league)
	if _past.is_empty():
		return "There is nothing to take back."
	var last: Dictionary = _past.pop_back()
	var men: Array = last["men"]
	if last["year"] != league.year or men.any(func(player: Player) -> bool: return league.team_of(player) == null):
		return "Too much has changed since then."
	var touched := {}
	for player: Player in men + last["new"]:
		var at := league.team_of(player)
		if at:
			at.roster.erase(player)
			touched[at] = true
	for side: Array in last["teams"]:
		var team: Team = side[0]
		var before: Array = side[1]
		touched[team] = true
		for player: Player in men:
			if player in before:
				team.roster.append(player)
		# Where everybody was on the list, and whoever came later at the end.
		var order: Array[Player] = []
		order.assign(before.filter(func(player: Player) -> bool: return player in team.roster))
		order.append_array(team.roster.filter(func(player: Player) -> bool: return not player in before))
		team.roster = order
		for player in team.roster:
			player.number = last["numbers"].get(player, player.number)
	for entry: Array in last["leaving"]:
		if entry[1] in men and league.phase == League.LEAVING and not entry in league.leaving:
			league.leaving.append(entry)
	_as_before(league.leaving, last["leaving"])
	for entry: Dictionary in last["farewell"]:
		if not entry in league.farewell:
			league.farewell.append(entry)
	league.farewell = league.farewell.filter(func(entry: Dictionary) -> bool: return entry in last["farewell"] or not men.any(func(player: Player) -> bool: return player.id == int(entry["id"])))
	_as_before(league.farewell, last["farewell"])
	league.news = league.news.filter(func(entry: Dictionary) -> bool: return not is_same(entry, last["news"]))
	if [league.rng.state, league._next_id] == last["luck_after"]:
		league.rng.state = last["luck"][0]
		league._next_id = last["luck"][1]
	for side: Array in last["teams"]:
		(side[0] as Team).order.assign(side[2])
	for team: Team in touched:
		mend(league, team)
	for side: Array in last["teams"]:
		if (side[0] as Team).roster == side[1]:
			(side[0] as Team).order.assign(side[2])
	return "Taken back."


## Sorts a list the way it was. What is new in it stays at the end.
static func _as_before(list: Array, before: Array) -> void:
	var order := before.filter(func(one: Variant) -> bool: return one in list) + list.filter(func(one: Variant) -> bool: return not one in before)
	list.clear()
	list.append_array(order)


## Takes him out of the league for good.
static func remove(league: League, player: Player) -> void:
	var team := league.team_of(player)
	if team == null:
		return
	team.roster.erase(player)
	league.leaving = league.leaving.filter(func(entry: Array) -> bool: return entry[1] != player)
	league.farewell = league.farewell.filter(func(entry: Dictionary) -> bool: return int(entry["id"]) != player.id)
	league.lied_to.erase(player.id)
	mend(league, team)


## Somebody new at this position, or null when the team is full.
static func add(league: League, team: Team, position: String) -> Player:
	if team.roster.size() >= MOST:
		return null
	var player := _newcomer(league, team, position, PlayerMaker.level_at(team.prestige), 2)
	mend(league, team)
	return player


static func heal(league: League, all: Array) -> void:
	for team: Team in all:
		for player in team.roster:
			player.injury = ""
			player.injury_days = 0
		mend(league, team)


# Recruits

## He says yes to a school, or to nobody yet. Nobody is asked. Returns what is wrong, or "".
static func commit(league: League, one: Recruit, school: String) -> String:
	var race := one.race
	if race.school == school:
		return ""
	if school != "":
		if school == race.from:
			return "That is the school he leaves."
		var there := league.team_by_id(school)
		var stay := there.roster.filter(func(player: Player) -> bool: return player.years_left() > 0).size()
		if stay + league.trail.class_of(school).size() >= MOST:
			return "%s is full. A team can have %d players." % [there.school, MOST]
	var signed := race.stage == BseRace.SIGNED
	if school == "":
		league.trail.class_of(race.school).erase(race)
		race.school = ""
		race.firm = 0.0
		race.wavers = false
		race.stage = BseRace.TOP_8
		# Who had signed is no longer looked at in spring, unless he is open again.
		if race in league.trail.done:
			league.trail.done.erase(race)
			league.trail.races.append(race)
	else:
		league.trail.commit(race, school)
		if signed:
			race.stage = BseRace.SIGNED
	forget(league)
	return ""


# Teams and coaches

## The user leaves his school to the computer and coaches another one. He takes his coach along.
static func take_over(league: League, team: Team) -> void:
	var before := league.user_team
	if before == team:
		return
	if league.trail:
		# His plan for the recruits was for the old school.
		for race in league.trail.races:
			race.effort = 0
			race.scouting = 0
			race.listed = false
			race.pitch = ""
	league.take_over(team)
	before.auto_order = true
	mend(league, before)
	mend(league, team)
	if league.trail:
		league.trail.spent = 0
		league.trail.visits_left = league.trail.host.visits()
	league.farewell.clear()
	if league.phase >= League.LEAVING:
		for player in team.roster:
			if player.years_left() <= 0:
				league.farewell.append(_finished(player))


static func team_of_coach(league: League, coach: Dictionary) -> Team:
	for team in league.teams:
		if team.staff.any(func(one: Dictionary) -> bool: return is_same(one, coach)):
			return team
	return null


## Whether he is the head coach.
static func is_head(league: League, coach: Dictionary) -> bool:
	var team := team_of_coach(league, coach)
	return team != null and is_same(team.staff[0], coach)


static func set_level(league: League, coach: Dictionary, level: int) -> void:
	var tree := Bench.tree(league)
	coach["xp"] = BseCoachTree.xp_for(clampi(level, 1, BseCoachTree.TOP))
	if tree.points(coach) < 0:
		coach["lost"] = 0
		coach["owned"].clear()
		coach["opened"].clear()
	# The user spends his own points.
	if league.coach_decides or not is_same(coach, league.user_team.staff[0]):
		Bench.picks(league, coach)
	Bench.measure(league)
	forget(league)


## How far he is in a skill, without paying for it or getting anything back.
static func set_skill(league: League, coach: Dictionary, kind: String, skill: String, step: int) -> void:
	var tree := Bench.tree(league)
	var had := tree.points(coach)
	if step > 0:
		if not tree.is_open(coach, kind):
			coach["opened"].append(kind)
		coach["owned"][skill] = step
	else:
		coach["owned"].erase(skill)
	coach["lost"] = int(coach.get("lost", 0)) + tree.points(coach) - had
	Bench.measure(league)
	forget(league)
