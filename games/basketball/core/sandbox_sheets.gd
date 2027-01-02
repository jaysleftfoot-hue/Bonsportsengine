class_name SandboxSheets
extends RefCounted
## Everything that can be changed in sandbox mode, as sheets of fields (see BseSandbox): a player, a recruit, a team, a coach and the
## league. What the game keeps from everybody else is on the sheets called "Hidden".

const PLAN := ["pace", "shots", "star", "defense", "boards"]
const TOTALS := [["gp", "Games"], ["gs", "Starts"], ["sec", "Minutes"], ["pts", "Points"], ["fgm", "Shots made"], ["fga", "Shots tried"], ["tpm", "Threes made"], ["tpa", "Threes tried"], ["ftm", "Free throws made"], ["fta", "Free throws tried"],
	["orb", "Offensive rebounds"], ["drb", "Defensive rebounds"], ["ast", "Assists"], ["stl", "Steals"], ["blk", "Blocks"], ["tov", "Turnovers"], ["pf", "Fouls"]]
## The first of two can't be more than the second.
const WITHIN := [["tpm", "fgm"], ["tpa", "fga"], ["fgm", "fga"], ["tpm", "tpa"], ["ftm", "fta"], ["gs", "gp"]]
const TRAIT_NAMES := {"drive": "Drive", "ambition": "Ambition", "loyalty": "Loyalty", "money": "Money", "leadership": "Leadership", "cool": "Cool head", "spotlight": "Spotlight"}
## A trait this far from the middle shows in how he is.
const CLEAR := 20


static func of(league: League, kind: String, thing: Variant) -> Array:
	match kind:
		"teams":
			return _team(league, thing)
		"coaches":
			return _coach(league, thing)
		"league":
			return _league(league)
	var one := league.recruit(thing.id)
	var made: Array = [["Player", _who(league, thing, one)], ["Ratings", _ratings(league, thing)], ["Hidden", _hidden(league, thing, one)]]
	if one:
		made.append(["Recruiting", _race(league, one)])
	elif league.team_of(thing):
		made.append(["Pay and team", _deal(league, thing)])
		made.append(["This season", TOTALS.map(func(total: Array) -> Dictionary: return _total(thing, total[0], total[1]))])
	return made


static func _put(thing: Object, key: String, value: Variant) -> String:
	thing.set(key, value)
	return ""


static func _states() -> Array:
	var all: Array = BseStates.ALL.keys().map(func(state: String) -> Array: return [state, BseStates.full(state)])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return all


static func _topics(none: String) -> Array:
	return [["", none]] + Team.TOPICS.keys().map(func(topic: String) -> Array: return [topic, Team.TOPICS[topic]])


# A player or a recruit

static func _who(league: League, player: Player, one: Recruit) -> Array:
	var again := func() -> void: Sandbox.again(league, player)
	var list: Array = [BseSandbox.held_words("First name", player, "first_name", 16), BseSandbox.held_words("Last name", player, "last_name", 18),
		BseSandbox.choice("Position", func() -> String: return player.position, func(place: String) -> String:
			player.position = place
			if one:
				one.race.position = place
			again.call()
			return "", Player.POSITIONS.map(func(place: String) -> Array: return [place, Player.POSITION_NAMES[place]]))]
	if one == null:
		list.append(_number(league, player))
	list.append_array([
		BseSandbox.number("Height (inches)", func() -> float: return player.height, func(value: float) -> String:
			var reach := player.wingspan - player.height
			player.height = BodySize.in_limits(value)
			player.wingspan = player.height + reach
			player.weight = BodySize.weight_in_limits(player.weight, player.height)
			return "", BodySize.MIN, BodySize.MAX),
		BseSandbox.number("Wingspan (inches)", func() -> float: return player.wingspan, func(value: float) -> String:
			player.wingspan = clampi(roundi(value), player.height - 3, player.height + 14)
			return "" if player.wingspan == roundi(value) else "At %s his arms can span %d to %d inches." % [player.height_text(), player.height - 3, player.height + 14], BodySize.MIN - 3, BodySize.MAX + 14),
		BseSandbox.number("Weight (pounds)", func() -> float: return player.weight, func(value: float) -> String:
			player.weight = BodySize.weight_in_limits(value, player.height)
			return "" if player.weight == roundi(value) else "At %s he can weigh %d to %d pounds." % [player.height_text(), BodySize.least_weight(player.height), BodySize.most_weight(player.height)], BodySize.least_weight(BodySize.MIN), BodySize.most_weight(BodySize.MAX)),
		BseSandbox.choice("Shoots with", func() -> String: return player.hand, func(side: String) -> String: return _put(player, "hand", side), [["R", "Right hand"], ["L", "Left hand"]]),
		BseSandbox.held("Age", player, "age", 16, 40),
		BseSandbox.held_words("Home town", player, "hometown"),
		BseSandbox.choice("Home state", func() -> String: return player.state, func(state: String) -> String:
			player.state = state
			if one:
				one.race.region = state
				one.race.fits.clear()
			return "", _states())])
	if player.year > 0:
		# In the portal there has to be a year left to play.
		list.append(BseSandbox.choice("Class", func() -> int: return player.year, func(year: int) -> String:
			player.year = year
			if player.years_left() <= 0:
				league.leaving = league.leaving.filter(func(entry: Array) -> bool: return entry[1] != player)
			again.call()
			return "", range(1, Player.LAST_YEAR if one else Player.LAST_YEAR + 1).map(func(year: int) -> Array: return [year, Player.YEAR_NAMES[year]])))
		list.append(BseSandbox.switch("Used his redshirt year", func() -> bool: return player.redshirted, func(on: bool) -> String: return _put(player, "redshirted", on)))
		list.append(BseSandbox.switch("Has transferred before", func() -> bool: return player.transferred, func(on: bool) -> String: return _put(player, "transferred", on)))
	if one == null:
		list.append(BseSandbox.switch("Sits out this season", func() -> bool: return player.redshirting, func(on: bool) -> String:
			if on and _is_needed(league, player):
				return _needed()
			player.redshirting = on
			again.call()
			return ""))
		list.append_array(_health(league, player))
	return list


static func _is_needed(league: League, player: Player) -> bool:
	return player.can_play() and Sandbox.ready_count(league.team_of(player), player) < Sandbox.FEWEST_READY


static func _needed() -> String:
	return "His team needs %d players who can play." % Sandbox.FEWEST_READY


## The digits go up to 5, because referees show them with their hands (see PlayerMaker.give_numbers).
static func _number(league: League, player: Player) -> Dictionary:
	var team := league.team_of(player)
	var worn := team.roster.filter(func(other: Player) -> bool: return other != player).map(func(other: Player) -> int: return other.number) if team else []
	return BseSandbox.choice("Number", func() -> int: return player.number, func(number: int) -> String:
		if league.team_of(player) and league.team_of(player).roster.any(func(other: Player) -> bool: return other != player and other.number == number):
			return "Number %d is taken." % number
		return _put(player, "number", number), range(1, 100).filter(func(number: int) -> bool: return number == player.number or not number in worn and number <= 55 and number % 10 <= 5).map(func(number: int) -> Array: return [number, str(number)]))


static func _health(league: League, player: Player) -> Array:
	var hurt := func(what: String, days: int) -> String:
		if days > 0 and _is_needed(league, player):
			return _needed()
		player.injury = what
		player.injury_days = days
		Sandbox.again(league, player)
		return ""
	var kinds: Array = Injuries.KINDS.map(func(kind: Array) -> Array: return [kind[0], str(kind[0]).capitalize()])
	if player.injury != "" and not kinds.any(func(kind: Array) -> bool: return kind[0] == player.injury):
		kinds.append([player.injury, player.injury.capitalize()])
	return [
		BseSandbox.choice("Injury", func() -> String: return player.injury, func(what: String) -> String:
			var at := Injuries.KINDS.find_custom(func(kind: Array) -> bool: return kind[0] == what)
			return hurt.call(what, 0 if what == "" else maxi(player.injury_days, Injuries.KINDS[at][1] if at >= 0 else 1)), [["", "Healthy"]] + kinds),
		BseSandbox.number("Days he is out", func() -> float: return player.injury_days, func(value: float) -> String:
			var what := player.injury
			if value > 0.0 and what == "":
				# The first one that can take this long.
				what = Injuries.KINDS[maxi(Injuries.KINDS.find_custom(func(kind: Array) -> bool: return kind[2] >= value), 0)][0]
			return hurt.call("" if value <= 0.0 else what, roundi(value)), 0, 300)]


static func _ratings(league: League, player: Player) -> Array:
	var again := func() -> void: Sandbox.again(league, player)
	var list: Array = [BseSandbox.number("Overall", func() -> float: return player.overall(), func(value: float) -> String:
		Sandbox.set_overall(league, player, roundi(value))
		return "" if player.overall() == roundi(value) else "%d is as close as his ratings get." % player.overall(), 25, 99, 1.0, true)]
	for group: String in Player.GROUPS:
		list.append(BseSandbox.heading(group))
		for key: String in Player.GROUPS[group]:
			list.append(BseSandbox.held(Player.TITLES[key], player.ratings, key, 25, 99, again, 1.0, true))
	return list


## What nobody else gets to see: the truth about him, and his character.
static func _hidden(league: League, player: Player, one: Recruit) -> Array:
	var list: Array = [
		BseSandbox.number("True potential", func() -> float: return player.potential, func(value: float) -> String:
			player.potential = clampi(roundi(value), player.overall(), 99)
			return "" if player.potential == roundi(value) else "It can't be lower than his overall.", 25, 99, 1.0, true),
		BseSandbox.choice("Development", func() -> int: return maxi(player.tier, 0), func(tier: int) -> String: return _put(player, "tier", tier), range(Player.TIERS.size()).map(func(i: int) -> Array: return [i, Player.TIERS[i]])),
		BseSandbox.held("Scouts are off by", player, "scout_error", -15.0, 15.0, Callable(), 0.5),
		BseSandbox.number("Scouted (percent)", func() -> float: return roundf(player.scouted * 100.0), func(value: float) -> String: return _put(player, "scouted", value / 100.0), 0, 100, 1.0, true),
		BseSandbox.choice("Gem or bust", func() -> String: return player.verdict, func(verdict: String) -> String: return _put(player, "verdict", verdict), [["", "Neither"], ["gem", "Gem"], ["bust", "Bust"]]),
		BseSandbox.choice("Special body", func() -> String: return player.freak, func(kind: String) -> String: return _put(player, "freak", kind), [["", "None"]] + Freaks.KINDS.keys().map(func(kind: String) -> Array: return [kind, Freaks.KINDS[kind]["title"]]))]
	if one == null and league.team_of(player):
		list.append_array(_feelings(league, player))
	var about := Personality.texts(league)
	list.append(BseSandbox.heading("Character"))
	list.append(BseSandbox.choice("What he is like", func() -> String: return Personality.type_of(league, player.personality), func(type: String) -> String:
		_be(league, player, type)
		return "", [[str(about["plain_type"]), str(about["plain_type"])]] + (about["types"] as Dictionary).keys().map(func(type: String) -> Array: return [type, type])))
	list.append(BseSandbox.action("All of his traits", "Take them away", func() -> String:
		_be(league, player, str(about["plain_type"]))
		return "%s has no special traits now." % player.full_name()))
	for key in Personality.TRAITS:
		var words: Array = about["traits"][key]
		list.append(BseSandbox.choice(TRAIT_NAMES[key], func() -> int: return _side(player, key), func(side: int) -> String:
			if side != _side(player, key):
				player.personality[key] = 50 + side * 40
			return "", [[0, "No trait"], [1, _sentence(words[1])], [-1, _sentence(words[0])]]))
		list.append(BseSandbox.number("%s, 0 to 100" % TRAIT_NAMES[key], func() -> float: return float(player.personality.get(key, 50)), func(value: float) -> String:
			player.personality[key] = roundi(value)
			return "", 0, 100, 1.0, true))
	return list


static func _sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


static func _side(player: Player, key: String) -> int:
	var far := int(player.personality.get(key, 50)) - 50
	return signi(far) if absi(far) > CLEAR else 0


## Gives him exactly the traits of a type, and no others.
static func _be(league: League, player: Player, type: String) -> void:
	var wanted: Dictionary = Personality.texts(league)["types"].get(type, {}).get("traits", {})
	var most := 0.01
	for key: String in wanted:
		most = maxf(most, absf(float(wanted[key])))
	for key in Personality.TRAITS:
		player.personality[key] = 50 + roundi(float(wanted.get(key, 0.0)) / most * 45.0)


## What he holds against his school, or is about to do.
static func _feelings(league: League, player: Player) -> Array:
	var list: Array = [BseSandbox.switch("Feels lied to", func() -> bool: return player.id in league.lied_to, func(on: bool) -> String:
		league.lied_to.erase(player.id)
		if on:
			league.lied_to.append(player.id)
		return "")]
	if league.trail:
		list.append(BseSandbox.switch("Was promised minutes", func() -> bool: return league.trail.promises.any(func(entry: Array) -> bool: return int(entry[0]) == player.id), func(on: bool) -> String:
			league.trail.promises = league.trail.promises.filter(func(entry: Array) -> bool: return int(entry[0]) != player.id)
			if on:
				league.trail.promises.append([player.id, league.team_of(player).id])
			return ""))
	if league.phase == League.LEAVING and player.years_left() > 0:
		list.append(BseSandbox.switch("Wants to transfer", func() -> bool: return league.leaving.any(func(entry: Array) -> bool: return entry[1] == player), func(on: bool) -> String:
			league.leaving = league.leaving.filter(func(entry: Array) -> bool: return entry[1] != player)
			if on:
				league.leaving.append([league.team_of(player), player])
			return ""))
	return list


static func _deal(league: League, player: Player) -> Array:
	return [
		BseSandbox.held("Pay a year ($1,000s)", player, "pay", 0, 20000, Callable(), 5.0),
		BseSandbox.choice("Team", func() -> String: return league.team_of(player).id if league.team_of(player) else "", func(id: String) -> String: return Sandbox.move(league, player, league.team_by_id(id)), Sandbox.teams(league)),
		BseSandbox.action("Out of the league", "Delete player", func() -> String:
			Sandbox.remove(league, player)
			return "%s is gone." % player.full_name(), true)]


static func _total(player: Player, key: String, words: String) -> Dictionary:
	var part := 60.0 if key == "sec" else 1.0
	return BseSandbox.number(words, func() -> float: return roundf(float(player.stats.get(key, 0)) / part), func(value: float) -> String:
		for one in Player.STATS:
			if not player.stats.has(one):
				player.stats[one] = 0
		player.stats[key] = roundi(value * part)
		# Nobody makes more than he tries. Twice, because one change can lead to the next.
		for turn in 2:
			for pair: Array in WITHIN:
				if player.stats[pair[0]] > player.stats[pair[1]]:
					if pair[0] == key or turn > 0 and pair[1] != key:
						player.stats[pair[1]] = player.stats[pair[0]]
					else:
						player.stats[pair[0]] = player.stats[pair[1]]
		return "", 0, 9999)


## How he chooses his school.
static func _race(league: League, one: Recruit) -> Array:
	var race := one.race
	var fresh := func() -> void:
		race.fits.clear()
		Sandbox.forget(league)
	var schools := Sandbox.teams(league).filter(func(team: Array) -> bool: return team[0] != race.from)
	var list: Array = [
		BseSandbox.number("Stars", func() -> float: return race.stars, func(value: float) -> String:
			race.stars = roundi(value)
			one.player.stars = race.stars
			return "", 1, 5),
		BseSandbox.choice("Says yes to", func() -> String: return race.school, func(school: String) -> String: return Sandbox.commit(league, one, school), [["", "Nobody yet"]] + schools),
		BseSandbox.held("How sure he is of it", race, "firm", 0.0, 100.0, Callable(), 1.0, true),
		BseSandbox.held("Money he asks ($1,000s)", race, "asks", 0.0, 20000.0, Callable(), 5.0),
		BseSandbox.choice("How he decides", func() -> String: return race.manner, func(manner: String) -> String: return _put(race, "manner", manner), BseRecruiting.MANNERS.keys().map(func(manner: String) -> Array: return [manner, BseRecruiting.MANNERS[manner][0]])),
		BseSandbox.number("When (0 early, 100 late)", func() -> float: return roundf(race.decides * 100.0), func(value: float) -> String: return _put(race, "decides", value / 100.0), 0, 100, 1.0, true),
		BseSandbox.choice("A must for him", func() -> String: return race.breaker, func(topic: String) -> String: return _put(race, "breaker", topic), _topics("Nothing")),
		BseSandbox.held("And at least this good", race, "breaker_least", 0.0, 99.0, Callable(), 1.0, true),
		_friend(league, race)]
	if league.user_team.id != race.from:
		list.append(BseSandbox.heading("What he thinks of %s" % league.user_team.school))
		for part: Array in [["Likes you", "like", 120], ["Trusts you", "trust", 100]]:
			list.append(BseSandbox.number(part[0], func() -> float: return float(race.sides.get(league.user_team.id, {}).get(part[1], 0.0)), func(value: float) -> String:
				race.side(league.user_team.id)[part[1]] = value
				return "", 0, part[2], 1.0, true))
		list.append(BseSandbox.switch("Has cut you from his list", func() -> bool: return race.sides.get(league.user_team.id, {}).get("out", false), func(out: bool) -> String:
			if out and race.school == league.user_team.id:
				return "He said yes to you."
			race.side(league.user_team.id)["out"] = out
			return ""))
	list.append(BseSandbox.heading("What he cares about (percent of everything)"))
	for topic: String in Team.TOPICS:
		list.append(BseSandbox.number(Team.TOPICS[topic], func() -> float: return float(race.cares.get(topic, 0.0)) * 100.0, func(value: float) -> String:
			_care(race, topic, value / 100.0)
			fresh.call()
			return "", 0, 90, 1.0, true))
	return list


## One topic gets this share and the others divide the rest the way they did.
static func _care(race: BseRace, topic: String, share: float) -> void:
	var rest := 0.0
	for other: String in race.cares:
		rest += race.cares[other] if other != topic else 0.0
	for other: String in race.cares:
		if other != topic:
			race.cares[other] = (race.cares[other] / rest if rest > 0.0 else 1.0 / (race.cares.size() - 1)) * (1.0 - share)
	race.cares[topic] = share


## Somebody from his state he would like to play with. It goes both ways.
static func _friend(league: League, race: BseRace) -> Dictionary:
	var near := league.recruits.filter(func(other: Recruit) -> bool: return other.race != race and (other.race.region == race.region or other.race.id == race.friend))
	near.sort_custom(func(a: Recruit, b: Recruit) -> bool: return a.place < b.place)
	return BseSandbox.choice("Wants to play with", func() -> int: return race.friend, func(id: int) -> String:
		for end: BseRace in [race, league.trail.race(id)]:
			if end and end.friend != 0:
				var old := league.trail.race(end.friend)
				if old:
					old.friend = 0
				end.friend = 0
		race.friend = id
		if league.trail.race(id):
			league.trail.race(id).friend = race.id
		return "", [[0, "Nobody"]] + near.map(func(other: Recruit) -> Array: return [other.race.id, "%s, %s" % [other.player.full_name(), other.player.position]]))


# A team

static func _team(league: League, team: Team) -> Array:
	var fresh := func() -> void: Sandbox.forget(league)
	var list: Array = [
		BseSandbox.held_words("School", team, "school", 20), BseSandbox.held_words("Nickname", team, "name", 20),
		BseSandbox.color("First color", func() -> Color: return team.primary, func(color: Color) -> String: return _put(team, "primary", color)),
		BseSandbox.color("Second color", func() -> Color: return team.secondary, func(color: Color) -> String: return _put(team, "secondary", color)),
		BseSandbox.choice("State", func() -> String: return team.state, func(state: String) -> String:
			team.state = state
			fresh.call()
			return "", _states()),
		BseSandbox.choice("Uniforms by", func() -> String: return team.brand, func(brand: String) -> String: return _put(team, "brand", brand), Brands.all().map(func(brand: Dictionary) -> Array: return [brand["id"], brand["name"]])),
		BseSandbox.held("Prestige", team, "prestige", 5.0, 99.0, fresh, 1.0, true),
		BseSandbox.held("Facilities", team, "facilities", 10, 99, fresh, 1.0, true),
		BseSandbox.held("Campus life", team, "campus", 10, 99, fresh, 1.0, true)]
	list.append(BseSandbox.heading("Roster"))
	var place := ["PG"]
	list.append_array([
		BseSandbox.choice("New player's position", func() -> String: return place[0], func(new: String) -> String:
			place[0] = new
			return "", Player.POSITIONS.map(func(one: String) -> Array: return [one, Player.POSITION_NAMES[one]])),
		BseSandbox.action("Add him to the team", "Add player", func() -> String:
			var player := Sandbox.add(league, team, place[0])
			return "%s is full. A team can have %d players." % [team.school, Sandbox.MOST] if player == null else "%s joins %s. Find him under Players." % [player.full_name(), team.school]),
		BseSandbox.action("Injured players", "Heal everybody", func() -> String:
			Sandbox.heal(league, [team])
			return "Everybody at %s is healthy." % team.school)])
	if team != league.user_team:
		list.append(BseSandbox.action("Coach this team yourself", "Take over", func() -> String:
			Sandbox.take_over(league, team)
			return "You coach %s now." % team.full_name(), true))
	var record: Array = []
	for part: Array in [["Wins", "wins"], ["Losses", "losses"], ["Conference wins", "conference_wins"], ["Conference losses", "conference_losses"], ["Home wins", "home_wins"], ["Home losses", "home_losses"]]:
		record.append(BseSandbox.held(part[0], team, part[1], 0, 60, _fit_record.bind(league, team, part[1])))
	record.append(BseSandbox.held("Points scored", team, "scored", 0, 9999))
	record.append(BseSandbox.held("Points allowed", team, "allowed", 0, 9999))
	var plan: Array = []
	for key: String in PLAN:
		plan.append(_plan(Tactics.CHOICES[key]["title"], team.plan, key))
	plan.append(BseSandbox.switch("Coach picks the lineup", func() -> bool: return team.auto_order, func(on: bool) -> String:
		if not on and team != league.user_team:
			return "Only your own team can have a lineup by hand."
		team.auto_order = on
		Sandbox.mend(league, team)
		return ""))
	var made: Array = [["Team", list], ["Record", record], ["Tactics", plan]]
	if league.trail:
		made.append(["Hidden", _known(league, team)])
	return made


static func _plan(words: String, plan: Dictionary, key: String) -> Dictionary:
	var options: Array = Tactics.CHOICES[key]["options"]
	return BseSandbox.choice(words, func() -> int: return int(plan.get(key, Tactics.usual()[key])), func(which: int) -> String:
		plan[key] = which
		return "", range(options.size()).map(func(i: int) -> Array: return [i, options[i][0]]))


## Conference and home games are part of all games, and the streak goes by as many wins and losses as there are.
static func _fit_record(_league: League, team: Team, key: String) -> void:
	for all: String in ["wins", "losses"]:
		for part: String in ["conference_" + all, "home_" + all]:
			if team.get(part) > team.get(all):
				if key == part:
					team.set(all, team.get(part))
				else:
					team.set(part, team.get(all))
	for one: Array in [["W", team.wins], ["L", team.losses]]:
		while team.results.count(one[0]) < one[1]:
			team.results.push_front(one[0])
		while team.results.count(one[0]) > one[1]:
			team.results.erase(one[0])


## What recruits think of a school before anybody calls them.
static func _known(league: League, team: Team) -> Array:
	var trail := league.trail
	var state := [team.state]
	return [
		BseSandbox.number("Recruits trust its word", func() -> float: return float(trail.word.get(team.id, 70.0)), func(value: float) -> String:
			trail.word[team.id] = value
			Sandbox.forget(league)
			return "", 0, 100, 1.0, true),
		BseSandbox.number("Strength in games", func() -> float: return snappedf(team.power, 0.1), func(value: float) -> String: return _put(team, "power", value), -60, 60, 0.1),
		BseSandbox.heading("How well recruits know the school"),
		BseSandbox.choice("In this state", func() -> String: return state[0], func(new: String) -> String:
			state[0] = new
			return "", _states()),
		BseSandbox.number("Known there", func() -> float: return float(trail.roads.get(team.id, {}).get(state[0], 0.0)), func(value: float) -> String:
			(trail.roads.get_or_add(team.id, {}) as Dictionary)[state[0]] = value
			return "", 0, 100, 1.0, true)]


# A coach

static func _coach(league: League, coach: Dictionary) -> Array:
	var tree := Bench.tree(league)
	var head := Sandbox.is_head(league, coach)
	var team := Sandbox.team_of_coach(league, coach)
	var fresh := func() -> void:
		Bench.measure(league)
		Sandbox.forget(league)
	var both := func(key: String) -> void:
		if head:
			team.coach.set(key, coach[key])
	var list: Array = [
		BseSandbox.held_words("Name", coach, "name", 30, both.bind("name")), BseSandbox.held("Age", coach, "age", 25, 85, both.bind("age")),
		BseSandbox.number("Level", func() -> float: return BseCoachTree.level(coach), func(value: float) -> String:
			Sandbox.set_level(league, coach, roundi(value))
			return "", 1, BseCoachTree.TOP, 1.0, true),
		BseSandbox.number("Points to spend", func() -> float: return tree.points(coach), func(value: float) -> String:
			coach["lost"] = int(coach.get("lost", 0)) + tree.points(coach) - roundi(value)
			return "", 0, 300),
		BseSandbox.held("Years at the school", coach, "years", 0, 60), BseSandbox.held("Career wins", coach, "won", 0, 2000), BseSandbox.held("Career losses", coach, "beaten", 0, 2000)]
	if head:
		list.append(BseSandbox.held("National titles", team.coach, "titles", 0, 60))
		list.append(BseSandbox.heading("Ratings"))
		for key: String in Coach.RATINGS:
			list.append(BseSandbox.held(Coach.RATINGS[key], team.coach, key, 25, 99, fresh, 1.0, true))
	var skills: Array = []
	for kind in tree.kinds:
		skills.append(BseSandbox.heading(kind["name"]))
		for skill: Dictionary in kind["skills"]:
			skills.append(BseSandbox.number(skill["name"], func() -> float: return BseCoachTree.step_of(coach, skill["id"]), func(value: float) -> String:
				Sandbox.set_skill(league, coach, kind["id"], skill["id"], roundi(value))
				return "", 0, BseCoachTree.STEPS, 1.0, true))
	var natures: Array = [["", "Not known yet"]] + tree.natures.map(func(nature: Dictionary) -> Array: return [nature["id"], nature["name"]])
	var kinds: Array = tree.kinds.map(func(kind: Dictionary) -> Array: return [kind["id"], kind["name"]])
	var secret: Array = [
		BseSandbox.choice("What he is like", func() -> String: return str(coach.get("nature", "")), func(nature: String) -> String:
			coach["nature"] = nature
			fresh.call()
			return "", natures),
		BseSandbox.number("Talent (100 is usual)", func() -> float: return roundf(float(coach.get("talent", 1.0)) * 100.0), func(value: float) -> String:
			coach["talent"] = value / 100.0
			return "", 50, 200, 1.0, true),
		BseSandbox.choice("Likes to learn", func() -> String: return coach["kind"], func(kind: String) -> String:
			coach["kind"] = kind
			return "", kinds),
		BseSandbox.choice("And after that", func() -> String: return coach["second"], func(kind: String) -> String:
			coach["second"] = kind
			return "", kinds)]
	if head:
		secret.append(BseSandbox.heading("How he likes to play"))
		for key: String in PLAN:
			secret.append(_plan(Tactics.CHOICES[key]["title"], team.coach.style, key))
	return [["Coach", list], ["Skills", skills], ["Hidden", secret]]


# The league

static func _league(league: League) -> Array:
	var list: Array = [BseSandbox.held_words("League name", league, "name", 40),
		BseSandbox.action("Injured players", "Heal the whole league", func() -> String:
			Sandbox.heal(league, league.teams)
			return "Everybody is healthy.")]
	if not league.recruits.is_empty():
		list.append(BseSandbox.action("Your scouts", "Scout every recruit", func() -> String:
			for one in league.recruits:
				Recruiting.scout(one.player, 1.0)
			return "Your scouts know every recruit."))
	if league.is_fired:
		list.append(BseSandbox.action("You were let go", "Keep your job", func() -> String:
			league.is_fired = false
			return "You still coach %s." % league.user_team.school))
	list.append(BseSandbox.heading("Rules"))
	list.append(BseSandbox.choice("Difficulty", func() -> int: return Difficulty.level(league), func(level: int) -> String:
		league.rules["difficulty"] = level
		return "", range(Difficulty.TITLES.size()).map(func(i: int) -> Array: return [i, Difficulty.TITLES[i]])))
	list.append(BseSandbox.switch("You can be let go", func() -> bool: return bool(league.rules.get("director_can_fire", true)), func(on: bool) -> String:
		league.rules["director_can_fire"] = on
		return ""))
	for rule: Array in [["Injuries (1 is usual)", "injuries", 0.1], ["Transfers (1 is usual)", "transfers", 0.1], ["Character (1 is usual)", "personalities", 0.1], ["Transfers a school (0: all)", "transfer_most", 1.0], ["Scholarships", "scholarships", 1.0], ["Recruiting points", "recruiting_points", 25.0],
		["Campus visits", "visits", 1.0], ["Recruits a school", "recruits_per_team", 1.0], ["Portal weeks", "portal_weeks", 1.0], ["Nonconference games", "games_out_of_conference", 1.0]]:
		var limits: Array = LeagueLoader.RULES[rule[1]]
		list.append(BseSandbox.number(rule[0], func() -> float: return float(league.rules.get(rule[1], 0)), func(value: float) -> String:
			league.rules[rule[1]] = roundi(value) if rule[2] >= 1.0 else value
			Sandbox.forget(league)
			return "", limits[0], limits[1], rule[2]))
	var conferences: Array = []
	for entry in league.conferences:
		conferences.append(BseSandbox.held_words("Conference", entry, "name", 32))
		conferences.append(BseSandbox.held("Strength", entry, "strength", 1, 99, func() -> void: Sandbox.forget(league), 1.0, true))
	var secret: Array = [
		BseSandbox.number("Athletic director's trust", func() -> float: return float(league.director.get("trust", 60.0)), func(value: float) -> String:
			league.director["trust"] = value
			return "", 0, 100, 1.0, true),
		BseSandbox.choice("His goal for you", func() -> int: return int(league.director.get("goal", 1)), func(goal: int) -> String:
			league.director["goal"] = goal
			return "", range(Director.GOALS.size()).map(func(i: int) -> Array: return [i, _goal(league, i)])),
		BseSandbox.held("Level of new classes", league, "recruit_level", 40.0, 80.0, Callable(), 0.5)]
	if league.phase == League.LEAVING:
		secret.append(BseSandbox.held("Talks you have left", league, "talks_left", 0, 50))
	return [["League", list], ["Conferences", conferences], ["Hidden", secret]]


static func _goal(league: League, which: int) -> String:
	var text: String = Director.GOALS[which]["text"]
	return text % league.playoffs_nickname() if "%s" in text else text
