class_name Sandbox
extends RefCounted
## What sandbox mode can do to a league: players with everything that is hidden about them, contracts, teams, coaches, scouts and
## the league itself. Nobody is asked and no limit of the salary cap applies. The page is the engine's BseSandboxBoard, which
## SandboxTab gives the look of this game, and what a field is, is in BseSandbox. Moving players is in SandboxMoves.

const KINDS: Array = [["players", "Players", true], ["teams", "Teams", false], ["staff", "Coaches", true], ["league", "League", false], ["move", "Quick move", false]]
## Counted numbers of the season that can be changed, the official ones: [key, name, what one of them is kept as].
const SKATER_NUMBERS: Array = [["gp", "Games", 1], ["g", "Goals", 1], ["a", "Assists", 1], ["pm", "Plus-minus", 1], ["pim", "Penalty minutes", 1], ["ppg", "Power play goals", 1], ["s", "Shots", 1],
	["hit", "Hits", 1], ["blk", "Blocked shots", 1], ["take", "Takeaways", 1], ["give", "Giveaways", 1], ["toi", "Minutes", 60]]
const GOALIE_NUMBERS: Array = [["gp", "Games", 1], ["w", "Wins", 1], ["sv", "Saves", 1], ["ga", "Goals against", 1], ["so", "Shutouts", 1]]
const CHARACTER := {"drive": "Drive", "ambition": "Ambition", "loyalty": "Loyalty", "money": "Wants money", "leadership": "Leadership", "cool": "Keeps his cool", "spotlight": "Likes the spotlight"}
const VERDICTS: Array = [["", "Nothing special"], ["gem", "Gem"], ["bust", "Bust"], [Generational.VERDICT, "Generational talent"], [Generational.GREAT, "Once in a lifetime"]]
## A thousand dollars, which is how money is typed in.
const GRAND := 1000.0

## What a player had before he became a goalie or a skater, so that he can go back: { player: { goalie or not: {part: values} } }.
static var _were := {}


# --- What there is ---

static func groups(league: League, kind: String) -> Array:
	var all: Array = league.teams.map(func(team: Team) -> Array: return [team.id, team.full_name()])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	if league.user_team:
		all = [[league.user_team.id, "%s (you)" % league.user_team.full_name()]] + all.filter(func(one: Array) -> bool: return one[0] != league.user_team.id)
	if kind in ["players", "move"]:
		all.insert(1, [SandboxMoves.FREE, "Free agents"])
	if kind == "players" and league.draft and not league.draft.prospects.is_empty():
		all.insert(2, ["class", "Draft class"])
	return all


## [[thing, words, words on the left of them], ...]
static func things(league: League, kind: String, group: Variant) -> Array:
	match kind:
		"teams":
			return groups(league, kind).map(func(one: Array) -> Array: return [league.team_by_id(one[0]), one[1], ""])
		"league":
			return [[league, league.name, ""]]
		"staff":
			var team := league.team_by_id(str(group))
			var people: Array = []
			for coach in Staff.of(team) if team else []:
				people.append([coach, "%s, %s" % [coach.name, job(team, coach).to_lower()], Staff.level(coach)])
			if team == league.user_team:
				for scout in league.scouts:
					people.append([scout, "%s, scout" % scout.name, Staff.level(scout)])
			return people
	var players: Array[Player] = []
	if str(group) == "class":
		players.assign(league.draft.prospects if league.draft else [])
	else:
		players = SandboxMoves.men_of(league, str(group)).duplicate()
	players.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall() if a.overall() != b.overall() else a.id < b.id)
	return players.map(func(player: Player) -> Array: return [player, "%s, %s" % [player.full_name(), Positions.natural(player)], player.overall()])


static func title(league: League, kind: String, thing: Variant) -> Array:
	match kind:
		"teams":
			return [thing.full_name(), "%s  ·  overall %d" % [thing.record_text(), thing.overall()]]
		"staff":
			return [thing.name, "%s  ·  level %d" % ["Scout" if thing is Scout else job(team_of_coach(league, thing), thing), Staff.level(thing)]]
		"league":
			return [league.name, "%d teams  ·  %s season" % [league.teams.size(), league.season_text()]]
	var player: Player = thing
	var team := league.team_of(player)
	var place := team.full_name() if team else ("draft class" if _is_prospect(league, player) else "free agent")
	return [player.full_name(), "%s  ·  overall %d  ·  %s" % [Positions.NAMES[Positions.natural(player)], player.overall(), place]]


static func sheets(league: League, kind: String, thing: Variant) -> Array:
	match kind:
		"teams":
			return [["Team", _team(league, thing)]]
		"staff":
			return _learner(league, thing)
		"league":
			return [["League", _league(league)]]
	return _player(league, thing)


static func job(team: Team, coach: Learner) -> String:
	if team == null or coach == team.coach:
		return "Head coach"
	return "Offense assistant" if int(coach.book["seat"]) == 1 else "Defense assistant"


static func team_of_coach(league: League, coach: Learner) -> Team:
	for team in league.teams:
		if coach == team.coach or coach in team.assistants:
			return team
	return null


static func _is_prospect(league: League, player: Player) -> bool:
	return league.draft != null and player in league.draft.prospects and league.team_of(player) == null


## Whether he is anywhere in the league and not deleted.
static func is_here(league: League, player: Player) -> bool:
	return league.team_of(player) != null or player in league.free_agents or _is_prospect(league, player)


# --- Players ---

static func _player(league: League, player: Player) -> Array:
	var made: Array = [["Player", _who(league, player)], ["Looks", _looks(league, player)], ["Ratings", _ratings(league, player)], ["Hidden", _hidden(league, player)]]
	if _is_prospect(league, player):
		return made
	made.append(["Contract", _contract(league, player)])
	made.append(["This season", _numbers(player)])
	return made


static func _who(league: League, player: Player) -> Array:
	var fields: Array = []
	for pair: Array in [["First name", "first_name"], ["Last name", "last_name"]]:
		fields.append(BseSandbox.words(pair[0], func() -> String: return str(player.get(pair[1])), func(words: String) -> String:
			if words.strip_edges() == "":
				return "%s can't be empty." % pair[0]
			_keep_legs(player)
			player.set(pair[1], words.strip_edges())
			return ""))
	fields.append(BseSandbox.choice("Position", func() -> String: return Positions.natural(player), func(slot: String) -> String: return new_place(league, player, slot),
		Positions.SLOTS.map(func(slot: String) -> Array: return [slot, Positions.NAMES[slot]])))
	fields.append(BseSandbox.number("Number", func() -> float: return player.number, func(value: float) -> String: return _new_number(league, player, roundi(value)), 1, 98))
	fields.append(BseSandbox.number("Age", func() -> float: return player.age, func(value: float) -> String:
		_keep_legs(player)
		player.age = roundi(value)
		player.stamina_age = player.age
		_touch(league, player)
		return "", 16, 50))
	if player.is_goalie():
		fields.append(BseSandbox.choice("Catches", player.catches, func(side: String) -> String: return _put(player, "shoots", "L" if side == "R" else "R"), [["L", "Left"], ["R", "Right"]]))
	else:
		fields.append(BseSandbox.choice("Shoots", func() -> String: return player.shoots, func(side: String) -> String: return _put(player, "shoots", side), [["L", "Left"], ["R", "Right"]]))
	for key: String in ["height", "weight"]:
		fields.append(_part(player, "looks", key))
	var people := People.of(league.names)
	var countries := people.table.keys().map(func(code: String) -> Array: return [code, people.country_name(code)])
	countries.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	if not countries.is_empty():
		fields.append(BseSandbox.choice("Country", func() -> String: return player.nationality, func(code: String) -> String: return _put(player, "nationality", code), countries))
	fields.append(BseSandbox.held_words("Hometown", player, "hometown", 30))
	if not _is_prospect(league, player):
		fields.append(BseSandbox.heading("Health"))
		fields.append(BseSandbox.choice("Injury", func() -> String: return player.injury if player.injury_days > 0 else "", func(kind: String) -> String:
			player.injury = kind
			player.injury_days = 0 if kind == "" else maxi(player.injury_days, 7)
			_touch(league, player)
			return "", [["", "Healthy"]] + Injuries.KINDS.map(func(kind: String) -> Array: return [kind, kind])))
		fields.append(BseSandbox.number("Days out", func() -> float: return player.injury_days, func(value: float) -> String:
			player.injury_days = roundi(value)
			if player.injury_days == 0:
				player.injury = ""
			elif player.injury == "":
				player.injury = Injuries.KINDS[0]
			_touch(league, player)
			return "", 0, 365))
	if not player.is_goalie():
		fields.append(BseSandbox.heading("Second positions"))
		for slot in Positions.SLOTS:
			if slot != "G" and slot != Positions.natural(player):
				fields.append(BseSandbox.switch(Positions.NAMES[slot], func() -> bool: return slot in Positions.seconds(player), func(on: bool) -> String:
					Positions.fill(player)
					player.others.erase(slot)
					if on and slot != Positions.natural(player):
						player.others.append(slot)
					return ""))
	return fields


## A field for one of the things PlayerRandomizer makes up: a number, or one of a few.
static func _part(player: Player, section: String, key: String, name := "") -> Dictionary:
	var about := PlayerRandomizer.field(section, key)
	name = str(about["title"]) if name == "" else name
	var now := func() -> Variant: return PlayerRandomizer.section_of(player, section).get(key, about["limits"][0] if about.has("limits") else about["options"][0])
	var put := func(value: Variant) -> String: return PlayerRandomizer.set_value(player, section, key, value)
	if about.has("limits"):
		return BseSandbox.number(name, now, put, about["limits"][0], about["limits"][1], 1.0, section != "looks")
	return BseSandbox.choice(name, now, put, about["options"].map(func(option: String) -> Array: return [option, option.capitalize() if option == option.to_lower() and option.length() < 4 else option.left(1).to_upper() + option.substr(1)]))


static func _looks(league: League, player: Player) -> Array:
	var fields: Array = []
	# Players in other leagues are kept without looks until someone sees them.
	World.dress(player, league.odds)
	for section: String in ["looks", "gear"]:
		fields.append(BseSandbox.heading("Looks" if section == "looks" else "Equipment"))
		for key in PlayerRandomizer.fields_for(section, player):
			if not key in ["height", "weight"]:
				fields.append(_part(player, section, key))
	return fields


static func _ratings(league: League, player: Player) -> Array:
	var judged := _judged.bind(league, player)
	var fields: Array = [BseSandbox.number("Overall", func() -> float: return player.overall(), func(value: float) -> String:
		set_overall(league, player, roundi(value))
		return "" if player.overall() == roundi(value) else "%d is as close as his ratings get." % player.overall(), Skills.LOWEST, Skills.HIGHEST, 1.0, true)]
	if player.is_goalie():
		fields.append(BseSandbox.heading("Ratings"))
		for key in Player.GOALIE_RATINGS:
			fields.append(_rating(player, key, judged))
		return fields
	for main: String in Skills.MAIN:
		fields.append(BseSandbox.heading(Skills.title(main)))
		var parts: Array = Skills.MAIN[main]["parts"]
		if parts.is_empty():
			fields.append(_rating(player, main, judged))
			continue
		# His stamina and durability are left alone: one is worked out and the other doesn't count.
		var kept: Array = (Skills.GROUPS[main] as Array).filter(func(part: String) -> bool: return part != Player.STAMINA)
		var extra := (Skills.GROUPS[main] as Array).size() - kept.size()
		fields.append(BseSandbox.number("All of it", func() -> float: return roundf(player.rating(main)), func(value: float) -> String:
			var wanted := (value * (kept.size() + extra) - extra * player.rating(Player.STAMINA)) / kept.size()
			Skills.set_average(player.ratings, kept, wanted)
			judged.call()
			return "" if roundi(player.rating(main)) == roundi(value) else "%d is as close as it gets." % roundi(player.rating(main)), Skills.LOWEST, Skills.HIGHEST, 1.0, true))
		for part: String in parts:
			fields.append(_rating(player, part, judged))
	return fields


static func _rating(player: Player, key: String, judged: Callable) -> Dictionary:
	if key == Player.STAMINA:
		return BseSandbox.number(Skills.title(key), func() -> float: return player.rating(key), func(value: float) -> String:
			player.stamina_given = roundi(value)
			player.stamina_age = player.age
			judged.call()
			return "", Stamina.LIMITS[0], Stamina.LIMITS[1], 1.0, true)
	if key == Skills.DISCIPLINE:
		# It comes from the way he plays, see Player.rating.
		return BseSandbox.number(Skills.title(key), func() -> float: return player.rating(key), func(value: float) -> String:
			player.tendencies[key] = clampi(roundi(50.0 + (value - 72.0) / 27.0 * 50.0), 0, 100)
			judged.call()
			return "", 45.0, 99.0, 1.0, true)
	return BseSandbox.number(Player.rating_title(key), func() -> float: return player.rating(key), func(value: float) -> String:
		player.set_rating(key, roundi(value))
		judged.call()
		return "", Skills.LOWEST, Skills.HIGHEST, 1.0, true)


## What nobody is ever shown, or only as a letter or in words.
static func _hidden(league: League, player: Player) -> Array:
	var fields: Array = [BseSandbox.heading("Potential and scouting"),
		BseSandbox.number("True potential", func() -> float: return player.potential, func(value: float) -> String:
			player.potential = maxi(roundi(value), player.overall())
			return "" if player.potential == roundi(value) else "It can't be lower than his overall.", Skills.LOWEST, Skills.HIGHEST, 1.0, true),
		BseSandbox.held("Scouts see too much", player, "scout_error", -40, 40),
		BseSandbox.held("How unsure scouts are", player, "scout_range", 0, Scouting.RANGE, Callable(), 1.0, true),
		BseSandbox.number("Scouted (percent)", func() -> float: return roundf(player.scouted * 100.0 / Scouting.FULL), func(value: float) -> String: return _put(player, "scouted", roundi(value * Scouting.FULL / 100.0)), 0, 100, 1.0, true),
		BseSandbox.number("Doubt cleared (percent)", func() -> float: return roundf(player.sure * 100.0), func(value: float) -> String: return _put(player, "sure", value / 100.0), 0, 100, 1.0, true),
		BseSandbox.choice("What he is called", func() -> String: return player.verdict, func(verdict: String) -> String: return _put(player, "verdict", verdict), VERDICTS)]
	fields.append(BseSandbox.heading("Special traits"))
	var special := SubSkills.keys_for(player.position)
	if special.is_empty():
		fields.pop_back()
	for key in special:
		fields.append(BseSandbox.switch(SubSkills.TRAITS[key]["title"], func() -> bool: return SubSkills.has_trait(player, key), func(on: bool) -> String:
			player.skills[key] = SubSkills.YES if on else SubSkills.NO
			return ""))
	fields.append(BseSandbox.heading("Character"))
	var types: Array = [str(Personality.texts(league)["plain_type"])] + (Personality.texts(league)["types"] as Dictionary).keys()
	fields.append(BseSandbox.choice("Kind of person", func() -> String: return Personality.type_of(league, player.personality), func(type: String) -> String: return become(league, player, type),
		types.map(func(type: String) -> Array: return [type, type])))
	for key in Personality.TRAITS:
		fields.append(BseSandbox.number(CHARACTER[key], func() -> float: return float(player.personality.get(key, 50)), func(value: float) -> String:
			player.personality[key] = roundi(value)
			return "", 0, 100, 1.0, true))
	fields.append(BseSandbox.heading("How he plays, from one end to the other"))
	for key in Tendencies.keys_for(player.position):
		fields.append(_part(player, "tendencies", key, "%s / %s" % [Tendencies.ALL[key]["low"], str(Tendencies.ALL[key]["high"]).to_lower()]))
	fields.append(BseSandbox.heading("Hockey sense"))
	for key in Sense.keys_for(player.position):
		fields.append(_part(player, "sense", key))
	fields.append(BseSandbox.heading("Right now"))
	fields.append(BseSandbox.held("Form, cold to hot", player, "form", -15, 15, Callable(), 0.5, true))
	if player.is_goalie():
		fields.append(BseSandbox.held("Starts without a rest", player, "starts_in_row", 0, 82))
	if league.user_team and league.user_team.has_player(player) and Mentors.can_learn(player):
		var choices: Array = [[Mentors.AUTOMATIC, "Whoever fits"], [Mentors.NOBODY, "Nobody"]]
		for other in league.user_team.everyone():
			if Mentors.can_teach(other):
				choices.append([other.id, other.full_name()])
		fields.append(BseSandbox.choice("Mentor", func() -> int: return player.mentor if choices.any(func(one: Array) -> bool: return one[0] == player.mentor) else Mentors.AUTOMATIC, func(id: int) -> String: return _put(player, "mentor", id), choices))
	return fields


## Gives him the character of one of the kinds of people in personality.json.
static func become(league: League, player: Player, type: String) -> String:
	var wanted: Dictionary = Personality.texts(league)["types"].get(type, {}).get("traits", {})
	for key in Personality.TRAITS:
		player.personality[key] = clampi(roundi(50.0 + 45.0 * float(wanted.get(key, 0.0))), 0, 100)
	return ""


static func _contract(league: League, player: Player) -> Array:
	var team := league.team_of(player)
	var fields: Array = [BseSandbox.choice("Team", func() -> String: return SandboxMoves.group_of(league, player), func(id: String) -> String: return SandboxMoves.move(league, player, id),
		[[SandboxMoves.FREE, "No team (free agent)"]] + league.teams.map(func(one: Team) -> Array: return [one.id, one.full_name()]))]
	if team:
		if team == league.user_team:
			fields.append(BseSandbox.choice("Place", func() -> bool: return player in team.roster, func(active: bool) -> String: return _place_in(league, team, player, active), [[true, "Active roster"], [false, "Reserves"]]))
		if Captains.can_wear(player):
			fields.append(BseSandbox.choice("Letter on his jersey", func() -> String: return Captains.letter(player, team), func(letter: String) -> String: return give_letter(team, player, letter), [["", "None"], ["A", "Alternate"], ["C", "Captain"]]))
		fields.append(BseSandbox.number("With the team since", func() -> float: return league.year + 1 - Negotiation.seasons_with(league, player, team) if player.since.is_empty() else float(player.since["year"]), func(value: float) -> String:
			player.since = {"team": team.id, "year": roundi(value)}
			return "", league.year - 25, league.year + 1))
		fields.append(BseSandbox.heading("Contract"))
		fields.append(_money("Salary (thousands)", func() -> float: return player.salary, func(value: int) -> void: player.salary = value))
		fields.append(BseSandbox.held("Years left", player, "contract_years", 1, 15))
		fields.append(BseSandbox.heading("Next contract"))
		fields.append(BseSandbox.number("Years (0 for none)", func() -> float: return float(player.extension.get("years", 0)), func(value: float) -> String:
			player.extension = {} if value < 1.0 else {"salary": int(player.extension.get("salary", player.salary)), "years": roundi(value)}
			return "", 0, 15))
		fields.append(_money("Salary (thousands)", func() -> float: return float(player.extension.get("salary", 0)), func(value: int) -> void:
			player.extension = {} if value == 0 else {"salary": value, "years": int(player.extension.get("years", 1))}))
	fields.append(BseSandbox.heading("Behind the scenes"))
	fields.append(_money("Gave up for the team", func() -> float: return player.favour, func(value: int) -> void: player.favour = value))
	fields.append(BseSandbox.number("Asking price (percent)", func() -> float: return roundf(player.price_factor * 100.0), func(value: float) -> String: return _put(player, "price_factor", value / 100.0), 10, 200, 1.0, true))
	if team:
		fields.append(BseSandbox.switch("New here, can't be traded", func() -> bool: return Contracts.is_newly_signed(league, player), func(on: bool) -> String: return _put(player, "signed_year", Contracts._signing_year(league) if on else 0)))
	fields.append(BseSandbox.action("Take him out of the league", "Delete player", func() -> String:
		SandboxMoves.remove(league, player)
		return "%s is gone." % player.full_name(), true))
	return fields


## An amount in thousands, kept in dollars.
static func _money(name: String, now: Callable, put: Callable, most := 200_000.0, step := 25.0) -> Dictionary:
	return BseSandbox.number(name, func() -> float: return now.call() / GRAND, func(value: float) -> String:
		put.call(roundi(value * GRAND))
		return "", 0, most, step)


static func _numbers(player: Player) -> Array:
	return (GOALIE_NUMBERS if player.is_goalie() else SKATER_NUMBERS).map(func(one: Array) -> Dictionary:
		return BseSandbox.number(one[1], func() -> float: return float(player.stats.get(one[0], 0)) / one[2], func(value: float) -> String:
			player.stats[one[0]] = roundi(value) * int(one[2])
			return "", -200 if one[0] == "pm" else 0, 9999))


static func _put(thing: Object, key: String, value: Variant) -> String:
	thing.set(key, value)
	return ""


## All his ratings go up or down together until he is exactly this good.
static func set_overall(league: League, player: Player, wanted: int) -> void:
	var names := player.ratings.keys().filter(func(key: String) -> bool: return key != Skills.DURABILITY)
	BseSandbox.make_overall(player.ratings, names, wanted, func() -> int:
		for key: String in names:
			player.set_rating(key, clampi(int(player.ratings[key]), Skills.LOWEST, Skills.HIGHEST))
		return player.overall())
	_judged(league, player)


static func _judged(league: League, player: Player) -> void:
	player._overall = -1
	player.potential = maxi(player.potential, player.overall())
	_touch(league, player)


## His club outside the league picks its lineup again.
static func _touch(league: League, player: Player) -> void:
	var club := league.world.club_of(player) if league.world else null
	if club:
		club.changed = true


## His stamina comes from his name, his position and his age. It stays what it was when one of those is changed.
static func _keep_legs(player: Player) -> void:
	Positions.fill(player)
	if not player.is_goalie():
		player.stamina_given = roundi(player.rating(Player.STAMINA))
		player.stamina_age = player.age
	player._overall = -1


## Whoever wears the number already takes the player's old one.
static func _new_number(league: League, player: Player, number: int) -> String:
	var team := league.team_of(player)
	var words := ""
	for other in team.everyone() if team else [] as Array[Player]:
		if other != player and other.number == number:
			other.number = player.number
			words = "%s wears %d now." % [other.full_name(), other.number]
	player.number = number
	return words


## Another position. A skater keeps all his ratings. Between skater and goalie he gets new ones that make him just as good, and
## gets his old ones back if he returns.
static func new_place(league: League, player: Player, slot: String) -> String:
	if slot == Positions.natural(player):
		return ""
	_keep_legs(player)
	var was_goalie := player.is_goalie()
	var level := player.overall()
	player.position = "D" if slot in Team.DEFENSE_SLOTS else slot
	player.side = slot if player.position == "D" else ""
	player.others.erase(slot)
	player._overall = -1
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("sandbox/%d/%s" % [player.id, slot])
	var model := PlayerGenerator.new(league.names, dice, league.odds).create(player.position, 2)
	if was_goalie != player.is_goalie():
		var before: Dictionary = _were.get_or_add(player, {})
		var now := {"ratings": player.ratings.duplicate(), "others": player.others.duplicate()}
		for section: String in PlayerRandomizer.SECTIONS:
			now[section] = PlayerRandomizer.section_of(player, section).duplicate()
		before[was_goalie] = now
		var old: Dictionary = before.get(player.is_goalie(), {})
		player.ratings = (old.get("ratings", model.ratings) as Dictionary).duplicate()
		player.others.assign([] if player.is_goalie() else old.get("others", []))
		player.others.erase(slot)
		for section: String in ["gear", "tendencies", "sense", "skills"]:
			PlayerRandomizer.section_of(player, section).merge(old.get(section, {}), true)
		player.stamina_given = 0 if player.is_goalie() else maxi(player.stamina_given, int(Stamina.USUAL))
		player.stamina_age = player.age
		player._overall = -1
		if old.is_empty():
			set_overall(league, player, level)
		player.lessons = {}
	# What his new position needs, without what only the old one did.
	for section: String in ["gear", "tendencies", "sense", "skills"]:
		var his := PlayerRandomizer.section_of(player, section)
		var kept := PlayerRandomizer.clean(section, player.position, his)
		kept.merge(PlayerRandomizer.section_of(model, section))
		his.clear()
		his.merge(kept)
	_judged(league, player)
	var team := league.team_of(player)
	if team:
		if player.is_goalie():
			give_letter(team, player, "")
		SandboxMoves.settle(league, [team])
	return ""


static func _place_in(league: League, team: Team, player: Player, active: bool) -> String:
	if active == (player in team.roster):
		return ""
	if active:
		if team.roster.size() >= Rosters.active_limit(league):
			return "The active roster is full (%d players). Send someone down first." % team.roster.size()
		team.reserves.erase(player)
		team.roster.append(player)
		Loans.come_back(league, player)
	else:
		var wrong := Rosters.shortage(team, [player])
		if wrong != "":
			return wrong
		team.roster.erase(player)
		team.reserves.append(player)
	SandboxMoves.tell_world(league, [team])
	return ""


## "C", "A" or "" to take it away, in which case the next leader of the team gets it.
static func give_letter(team: Team, player: Player, letter: String) -> String:
	if Captains.letter(player, team) == letter:
		return ""
	if letter == "C":
		Captains.make_captain(team, player)
		return ""
	if team.captain == player.id:
		team.captain = -1
	team.alternates.erase(player.id)
	if letter == "A":
		team.alternates.append(player.id)
	var next := team.roster.filter(func(other: Player) -> bool: return other != player and Captains.can_wear(other) and other.id != team.captain)
	next.sort_custom(func(a: Player, b: Player) -> bool: return Captains.standing(a) > Captains.standing(b) if Captains.standing(a) != Captains.standing(b) else a.id < b.id)
	for other: Player in next:
		if team.captain < 0:
			team.alternates.erase(other.id)
			team.captain = other.id
		elif team.alternates.size() < Captains.ALTERNATES and not other.id in team.alternates:
			team.alternates.append(other.id)
	while team.alternates.size() > Captains.ALTERNATES:
		team.alternates.remove_at(0)
	return ""


# --- Teams ---

static func _team(league: League, team: Team) -> Array:
	var fields: Array = [
		BseSandbox.held_words("City", team, "city"), BseSandbox.held_words("Name", team, "name"),
		BseSandbox.color("First color", func() -> Color: return team.primary, func(color: Color) -> String: return _put(team, "primary", color)),
		BseSandbox.color("Second color", func() -> Color: return team.secondary, func(color: Color) -> String: return _put(team, "secondary", color)),
		BseSandbox.choice("Jersey", func() -> String: return team.jersey, func(jersey: String) -> String: return _put(team, "jersey", jersey), Team.JERSEYS.map(func(jersey: String) -> Array: return [jersey, jersey.capitalize()])),
		BseSandbox.choice("Plan", func() -> String: return team.direction, func(plan: String) -> String: return _put(team, "direction", plan), ["contending", "steady", "rebuilding"].map(func(plan: String) -> Array: return [plan, plan.capitalize()])),
		BseSandbox.heading("Money"),
		BseSandbox.action("Owed to released players: %s" % Contracts.money(_owed(team)), "Forgive it", func() -> String:
			team.dead_cap.clear()
			return "The %s owe nothing to anybody." % team.name),
		BseSandbox.heading("Record")]
	for one: Array in [["Wins", "w"], ["Losses", "l"], ["Overtime losses", "otl"], ["Ties", "t"], ["Goals for", "gf"], ["Goals against", "ga"]]:
		if one[1] != "t" or not league.rules["shootout"]:
			fields.append(BseSandbox.held(one[0], team.record, one[1], 0, 999))
	fields.append(BseSandbox.heading("Roster"))
	var place := ["C"]
	fields.append(BseSandbox.choice("Position of a new player", func() -> String: return place[0], func(slot: String) -> String:
		place[0] = slot
		return "", Positions.SLOTS.map(func(slot: String) -> Array: return [slot, Positions.NAMES[slot]])))
	fields.append(BseSandbox.action("Add him to the team", "Add player", func() -> String:
		return "%s joins the %s. Find him under Players." % [SandboxMoves.add(league, team, place[0]).full_name(), team.name]))
	fields.append(BseSandbox.action("Injured players", "Heal everybody", func() -> String:
		heal(league, team.everyone())
		return "Everybody on the %s is healthy." % team.name))
	if team != league.user_team:
		fields.append(BseSandbox.action("Run this team yourself", "Take over", func() -> String:
			take_over(league, team)
			return "You run the %s now." % team.name, true))
	return fields


static func _owed(team: Team) -> int:
	return team.dead_cap.reduce(func(sum: int, entry: Dictionary) -> int: return sum + int(entry["amount"]), 0)


static func heal(league: League, players: Array) -> void:
	for player: Player in players:
		if player.injury_days > 0:
			player.injury = ""
			player.injury_days = 0
			_touch(league, player)


## The user leaves his team to the computer and runs another one.
static func take_over(league: League, team: Team) -> void:
	Owner.hire(league, team)
	league.add_news("The %s have a new GM: you." % team.name, [team])


# --- Coaches and scouts ---

static func _learner(league: League, who: Learner) -> Array:
	var tree := SkillTree.of(who.tree())
	var kinds := tree.kinds.map(func(kind: Dictionary) -> Array: return [kind["id"], kind["name"]])
	var again := func() -> void:
		if who is Coach:
			Staff.refresh(league)
	var person: Array = [
		BseSandbox.held_words("Name", who, "name", 30), BseSandbox.held("Age", who, "age", 22, 85),
		BseSandbox.number("Level", func() -> float: return Staff.level(who), func(value: float) -> String:
			set_level(league, who, roundi(value))
			return "", 1, Staff.TOP_LEVEL, 1.0, true),
		BseSandbox.number("Points to spend", func() -> float: return SkillTree.points(who), func(value: float) -> String:
			who.book["lost"] = int(who.book["lost"]) + _left(who) - roundi(value)
			return "", 0, 300)]
	if who is Scout:
		person.append(BseSandbox.choice("Works in", func() -> String: return who.region, func(region: String) -> String: return _put(who, "region", region), _regions()))
		person.append(BseSandbox.choice("Comes from", func() -> String: return who.home, func(region: String) -> String: return _put(who, "home", region), _regions()))
		person.append(BseSandbox.choice("Best with", func() -> String: return who.knack, func(group: String) -> String: return _put(who, "knack", group), AmateurScouts.GROUPS.keys().map(func(group: String) -> Array: return [group, str(AmateurScouts.GROUPS[group]).capitalize()])))
	var hidden: Array = [
		BseSandbox.choice("Favorite style", func() -> String: return who.favorite, func(kind: String) -> String:
			who.favorite = kind
			again.call()
			return "", kinds),
		BseSandbox.choice("Second style", func() -> String: return str(who.book["second"]), func(kind: String) -> String:
			who.book["second"] = kind
			again.call()
			return "", kinds),
		BseSandbox.choice("What he is like", func() -> String: return str(who.book["nature"]), func(nature: String) -> String:
			who.book["nature"] = nature
			again.call()
			return "", tree.natures.map(func(nature: Dictionary) -> Array: return [nature["id"], nature["name"]])),
		BseSandbox.number("How fast he learns (percent)", func() -> float: return roundf(float(who.book["talent"]) * 100.0), func(value: float) -> String:
			who.book["talent"] = value / 100.0
			return "", 50, 150, 1.0, true)]
	if who is Coach:
		hidden.append(BseSandbox.heading("What he is better at than the rest"))
		for skill in Coach.SKILLS:
			hidden.append(BseSandbox.held(skill.capitalize(), who, skill, Coach.LIMITS[0], Coach.LIMITS[1], again, 1.0, true))
	var skills: Array = [BseSandbox.action("All of them", "Forget all skills", func() -> String:
		who.skills.clear()
		who.book["opened"].clear()
		again.call()
		return "%s can learn everything anew." % who.name, true)]
	for kind: Dictionary in tree.kinds:
		skills.append(BseSandbox.heading(kind["name"]))
		for skill: Dictionary in kind["skills"]:
			skills.append(BseSandbox.number(skill["name"], func() -> float: return BseCoachTree.step_of(who.book, skill["id"]), func(value: float) -> String:
				teach(who, kind["id"], skill["id"], roundi(value))
				again.call()
				return "", 0, BseCoachTree.STEPS))
	return [["Scout" if who is Scout else "Coach", person], ["Skills", skills], ["Hidden", hidden]]


static func _regions() -> Array:
	return AmateurScouts.REGIONS.keys().map(func(region: String) -> Array: return [region, AmateurScouts.REGIONS[region][0]])


## He knows so many steps of a skill, whatever it costs. Nobody ends up with fewer than no points.
static func teach(who: Learner, kind: String, skill: String, steps: int) -> void:
	if steps <= 0:
		who.skills.erase(skill)
	else:
		if not SkillTree.of(who.tree()).is_open(who.book, kind):
			(who.book["opened"] as Array).append(kind)
		who.skills[skill] = steps
	who.book["lost"] = int(who.book["lost"]) + mini(_left(who), 0)


## His points to spend, below 0 when he knows more than his level has paid for.
static func _left(who: Learner) -> int:
	return SkillTree.of(who.tree()).points(who.book)


## He keeps what he knows, even if the level has not paid for it. Those who choose their own skills spend new points at once.
static func set_level(league: League, who: Learner, level: int) -> void:
	who.xp = Staff.xp_for(level)
	var his_own := league.scouts_decide if who is Scout else who != league.user_team.coach or league.coach_decides
	if his_own:
		SkillTree.spend_own(who)
	if who is Coach:
		Staff.refresh(league)


# --- The league ---

static func _league(league: League) -> Array:
	var rule := func(name: String, key: String, least: float, most: float, step: float) -> Dictionary: return BseSandbox.held(name, league.rules, key, least, most, Callable(), step)
	var fields: Array = [BseSandbox.held_words("League name", league, "name", 40),
		BseSandbox.switch("Every trade is accepted", func() -> bool: return league.any_trade, func(on: bool) -> String: return _put(league, "any_trade", on)),
		BseSandbox.action("Injured players", "Heal the whole league", func() -> String:
			for team in league.teams:
				heal(league, team.everyone())
			heal(league, league.free_agents)
			return "Everybody is healthy."),
		BseSandbox.heading("Money"),
		_money("Salary cap (thousands)", func() -> float: return float(league.rules["salary_cap"]), func(value: int) -> void: league.rules["salary_cap"] = value, 1_000_000.0, 500.0),
		_money("Lowest salary (thousands)", func() -> float: return float(league.rules["minimum_salary"]), func(value: int) -> void: league.rules["minimum_salary"] = maxi(value, 1000), 10_000.0),
		BseSandbox.heading("How often things happen (1 is normal)"),
		rule.call("Injuries", "injuries", 0, 10, 0.1), rule.call("Fights", "fighting", 0, 10, 0.1), rule.call("Penalties", "penalties", 0, 5, 0.1), rule.call("Trades", "trade_activity", 0, 10, 0.1),
		BseSandbox.heading("Your job"),
		BseSandbox.number("The owner's trust", func() -> float: return float(league.owner.get("trust", Owner.START_TRUST)), func(value: float) -> String:
			league.owner["trust"] = roundi(value)
			return "", 0, 100, 1.0, true),
		BseSandbox.switch("The owner can fire you", func() -> bool: return bool(league.rules["owner_can_fire"]), func(on: bool) -> String:
			league.rules["owner_can_fire"] = on
			return ""),
		rule.call("Scouting points a week", "scouting_points", 0, 5000, 25)]
	return fields
