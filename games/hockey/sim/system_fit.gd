class_name SystemFit
extends RefCounted
## Ties a player's style of play (Tendencies.style) to the systems his team plays (Tactics). A team whose players suit a
## system about as well as a usual roster plays it as before. One that suits it better does what it asks a little
## better, and one that suits it clearly worse does it a lot worse: the wrong system sinks a good team. On the ice, the lines
## with more players who fit do better than the others, and a player who fits is found doing his part more often.
## Coaches weigh this when they choose, the better ones more, and all of them stay away from what their players
## can't play. Nothing is saved: it all follows from the players and the plan.
##
## The table is systems.json in the league pack, on top of the one in the default pack. The rule "system_fit" turns it off.

## What a system can ask for, in the order GameSim adds them up.
const FACETS: Array[String] = ["move", "create", "guard", "press"]
## What a player who fits can be found doing more often, as places in GameSim.Skater.weights.
const DOES := {
	"carry": GameSim.CARRY, "outside": GameSim.OUTSIDE, "slot": GameSim.SLOT, "crease": GameSim.CREASE, "point": GameSim.POINT,
	"check": GameSim.CHECK, "block": GameSim.BLOCK, "steal": GameSim.STEAL,
}
## The parts of a plan that ask something of the players, at even strength and on special teams.
const EVEN: Array[String] = ["forecheck", "backcheck", "defense", "breakout", "attack", "offense"]
const SPECIAL: Array[String] = ["power_play", "penalty_kill"]
const TOPICS: Array[String] = ["forecheck", "backcheck", "defense", "breakout", "attack", "offense", "power_play", "penalty_kill"]
## How one player fits one system, from -2 to 2.
const WORDS := {2: "Made for it", 1: "Suits him", 0: "Fine", -1: "Not his game", -2: "Lost in it"}
## How a roster fits a system next to a usual roster: below these it is "Bad", "Poor", "Fair", "Good" and otherwise
## "Great". A line or a unit is only a few players, so it takes three times as much.
const GROUP_WORDS := {"Bad": -0.09, "Poor": -0.035, "Fair": 0.035, "Good": 0.09}
const SMALL_GROUP := 3.0
const FILE := "systems.json"
## The numbers of the table, and what they are when a pack leaves them out. README.md explains them.
const NUMBERS := {"gain": 3.0, "loss": 108.0, "deepest": 0.25, "special": 0.5, "line": 4.0, "share": 0.05, "coach_likes": 1.5, "coach_avoids": 20.0, "coach_refuses": 2.0}
enum {AT_EVEN, ON_POWER, ON_KILL}
## What they are called in systems.json.
const KINDS: Array[String] = ["even", "power", "kill"]


## What a game needs to know about one team. See get_ready().
class Ledger:
	var on := true
	## For each kind of play (AT_EVEN, ON_POWER, ON_KILL): what everyone gets from how the roster fits the plan, in
	## rating points for move, create, guard and press.
	var team: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	## Skater -> Part.
	var parts := {}


## What one skater adds in each kind of play: rating points for fitting better or worse than his teammates, and how
## often he is picked for each thing.
class Part:
	var bonus: Array[Vector4] = []
	var weights: Array[PackedFloat32Array] = []


static var _on := true
static var _table := {}
static var _tables := {}


# --- The table ---

## Says which league is being played: whether its rules use this at all, and which pack its table comes from.
## Screens and tools call this. Games look at their own rules, see get_ready().
static func use(rules: Dictionary, pack := "") -> void:
	_on = is_on(rules)
	if pack != "":
		if not _tables.has(pack):
			_tables[pack] = read(pack)
		_table = _tables[pack]


static func is_on(rules: Dictionary) -> bool:
	return bool(rules.get("system_fit", true))


## Whether the league that screens are showing uses this.
static func shown() -> bool:
	return _on


static func table() -> Dictionary:
	if _table.is_empty():
		_table = read(LeagueLoader.DEFAULT_PACK)
	return _table


## The table of a pack: { gain, loss, special, line, share, coach_likes, coach_avoids, coach_refuses, level: three Vector4, systems: "topic/choice" ->
## { why, asks: Vector4, does: places in Skater.weights, fits: style -> -1 to 1, usual } }. Whatever a pack leaves out
## comes from the default pack.
static func read(pack: String) -> Dictionary:
	var data := _read_file(LeagueLoader.DEFAULT_PACK)
	if pack != LeagueLoader.DEFAULT_PACK:
		var own := _read_file(pack)
		var systems: Dictionary = data.get("systems", {})
		systems.merge(own.get("systems", {}) if own.get("systems") is Dictionary else {}, true)
		data.merge(own, true)
		data["systems"] = systems
	var found := {"systems": {}, "problems": [], "level": []}
	var level: Dictionary = data.get("level", {}) if data.get("level") is Dictionary else {}
	for kind: String in KINDS:
		var values: Array = level.get(kind, []) if level.get(kind) is Array else []
		var vector := Vector4.ZERO
		for i in mini(values.size(), 4):
			vector[i] = float(values[i])
		found["level"].append(vector)
	for key: String in NUMBERS:
		found[key] = float(data.get(key, NUMBERS[key]))
	var listed: Dictionary = data.get("systems", {}) if data.get("systems") is Dictionary else {}
	for key: String in listed:
		var topic := key.get_slice("/", 0)
		if not topic in TOPICS or not (Tactics.OPTIONS[topic] as Dictionary).has(key.get_slice("/", 1)) or not listed[key] is Dictionary:
			found["problems"].append("%s: \"%s\" is not a system." % [FILE, key])
			continue
		var entry: Dictionary = listed[key]
		var system := {"why": str(entry.get("why", "")), "asks": Vector4.ZERO, "does": PackedInt32Array(), "fits": {}, "usual": float(entry.get("usual", 0.0))}
		var asks: Dictionary = entry.get("asks", {}) if entry.get("asks") is Dictionary else {}
		var total := 0.0
		for facet: String in asks:
			if facet in FACETS:
				total += absf(float(asks[facet]))
			else:
				found["problems"].append("%s, %s: \"%s\" is not something a system can ask for." % [FILE, key, facet])
		for i in 4:
			system["asks"][i] = float(asks.get(FACETS[i], 0.0)) / maxf(total, 0.001)
		for job: Variant in entry.get("does", []) if entry.get("does") is Array else []:
			if DOES.has(str(job)):
				(system["does"] as PackedInt32Array).append(DOES[str(job)])
			else:
				found["problems"].append("%s, %s: \"%s\" is not something a player does." % [FILE, key, job])
		var fits: Dictionary = entry.get("fits", {}) if entry.get("fits") is Dictionary else {}
		for style: String in fits:
			if Tendencies.STYLES.has(style) and not style.ends_with("goalie"):
				system["fits"][style] = clampf(float(fits[style]), -2.0, 2.0) / 2.0
			else:
				found["problems"].append("%s, %s: \"%s\" is not a skater's style." % [FILE, key, style])
		found["systems"][key] = system
	for problem: String in found["problems"]:
		push_warning(problem)
	return found


static func _read_file(pack: String) -> Dictionary:
	var path := pack.path_join(FILE)
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		push_warning("%s is not valid JSON." % path)
		return {}
	return data


# --- One player ---

## How a style fits a system, from -1 to 1.
static func of_style(style: String, topic: String, choice: String) -> float:
	var system: Dictionary = (table()["systems"] as Dictionary).get("%s/%s" % [topic, choice], {})
	return float((system.get("fits", {}) as Dictionary).get(style, 0.0))


## How a player fits a system, from -2 to 2. See WORDS. Goalies fit everything.
static func level(player: Player, topic: String, choice: String) -> int:
	if player.is_goalie():
		return 0
	return roundi(of_style(player.style(), topic, choice) * 2.0)


## Why a system suits some styles and not others, in a sentence.
static func why(topic: String, choice: String) -> String:
	return str(((table()["systems"] as Dictionary).get("%s/%s" % [topic, choice], {}) as Dictionary).get("why", ""))


## How a player fits a whole plan at even strength, from -1 to 1.
static func in_plan(player: Player, plan: Dictionary) -> float:
	if player.is_goalie():
		return 0.0
	var style := player.style()
	var total := 0.0
	for topic in EVEN:
		total += of_style(style, topic, plan[topic])
	return total / EVEN.size()


## The word for how a team's players fit one part of its plan. Special teams are only a few players.
static func word_for(topic: String, value: float) -> String:
	return group_word(value, topic in SPECIAL)


## The word for how one player fits a whole plan, see in_plan().
static func player_word(value: float) -> String:
	if value >= 0.4:
		return "Great"
	if value >= 0.15:
		return "Good"
	if value > -0.1:
		return "Fair"
	return "Poor" if value > -0.3 else "Bad"


## The word for how a roster fits next to a usual one. With `small`, for a line or a unit.
static func group_word(value: float, small := false) -> String:
	for word: String in GROUP_WORDS:
		if value < GROUP_WORDS[word] * (SMALL_GROUP if small else 1.0):
			return word
	return "Great"


## For screens: one entry per part of the plan, { topic, choice, level, word, why }.
static func list(player: Player, plan: Dictionary) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for topic in TOPICS:
		var found := level(player, topic, plan[topic])
		entries.append({"topic": topic, "choice": plan[topic], "level": found, "word": WORDS[found], "why": why(topic, plan[topic])})
	return entries


## The systems a player is best and worst in, as { best: ["topic/choice", ...], worst: [...] }, the clearest first.
static func extremes(player: Player) -> Dictionary:
	var found := {"best": [], "worst": []}
	if player.is_goalie():
		return found
	var style := player.style()
	for wanted: int in [2, 1, -2, -1]:
		for topic in TOPICS:
			for choice: String in Tactics.OPTIONS[topic]:
				if roundi(of_style(style, topic, choice) * 2.0) == wanted:
					found["best" if wanted > 0 else "worst"].append("%s/%s" % [topic, choice])
	return found


# --- A whole team ---

## How the players who would dress fit every system, next to a usual roster: "topic/choice" -> the average of how
## they fit it (from -1 to 1 each, those who play more counting for more) less what is usual for that system. Special
## teams are judged by their units. A roster that is below the usual in everything it could choose isn't blamed for
## picking the best of it: there is always a plan that costs nothing. Empty when the league doesn't use this.
## With `raw` it is only the averages. They are also kept under "=topic/choice".
static func roster_fit(team: Team, lineup: Dictionary, on := true, raw := false) -> Dictionary:
	var found := {}
	if not on or team == null:
		return found
	var groups: Array = []
	for kind: Array in [["forwards", Tactics.LINE_SHARE["balanced"]], ["defense", Tactics.PAIR_SHARE["balanced"]]]:
		var units: Array = lineup[kind[0]]
		for i in units.size():
			groups.append([units[i], float(kind[1][mini(i, (kind[1] as Array).size() - 1)]), EVEN])
	var special := Lines.special_units(team, lineup)
	for kind: Array in [["power", "power_play"], ["kill", "penalty_kill"]]:
		for i in 2:
			groups.append([special[kind[0]][i], 0.6 if i == 0 else 0.4, [kind[1]]])
	var weights := {}
	var styles := {}
	var systems: Dictionary = table()["systems"]
	for group: Array in groups:
		for player: Player in group[0]:
			if player == null:
				continue
			if not styles.has(player):
				styles[player] = player.style()
			for topic: String in group[2]:
				weights[topic] = float(weights.get(topic, 0.0)) + float(group[1])
				for choice: String in Tactics.OPTIONS[topic]:
					var key := "%s/%s" % [topic, choice]
					found[key] = float(found.get(key, 0.0)) + float(group[1]) * of_style(styles[player], topic, choice)
	for key: String in found:
		found[key] /= maxf(float(weights[key.get_slice("/", 0)]), 0.001)
	if raw:
		return found
	for topic in TOPICS:
		var best := -INF
		for choice: String in Tactics.OPTIONS[topic]:
			var key := "%s/%s" % [topic, choice]
			found["=" + key] = found[key]
			found[key] -= float((systems.get(key, {}) as Dictionary).get("usual", 0.0))
			best = maxf(best, found[key])
		if best < 0.0:
			for choice: String in Tactics.OPTIONS[topic]:
				found["%s/%s" % [topic, choice]] -= best
	return found


## How a few players fit their parts of a plan, next to what is usual. For a line, a pair or a special teams unit.
static func unit_fit(players: Array, topics: Array, plan: Dictionary) -> float:
	var total := 0.0
	var count := 0
	var systems: Dictionary = table()["systems"]
	for topic: String in topics:
		var usual := float((systems.get("%s/%s" % [topic, plan[topic]], {}) as Dictionary).get("usual", 0.0))
		for player: Player in players:
			if player and not player.is_goalie():
				total += of_style(player.style(), topic, plan[topic]) - usual
				count += 1
	return total / maxi(count, 1)


## How a team's whole plan fits its players, next to what is usual. Special teams count half.
static func plan_fit(team: Team, plan: Dictionary) -> float:
	var found := roster_fit(team, team.lineup())
	var total := 0.0
	for topic in TOPICS:
		total += float(found.get("%s/%s" % [topic, plan[topic]], 0.0)) * (1.0 if topic in EVEN else 0.5)
	return total / (EVEN.size() + SPECIAL.size() * 0.5)


## How many of the players who would dress a system suits, and how many it doesn't: [suits, doesn't, of].
static func count(team: Team, lineup: Dictionary, topic: String, choice: String) -> Array[int]:
	var players: Array = []
	if topic in EVEN:
		for unit: Array in lineup["forwards"] + lineup["defense"]:
			players.append_array(unit)
	else:
		var special := Lines.special_units(team, lineup)
		for unit: Array in special["power" if topic == "power_play" else "kill"]:
			players.append_array(unit)
	var found: Array[int] = [0, 0, 0]
	for player: Player in players:
		if player:
			var value := level(player, topic, choice)
			found[2] += 1
			if value != 0:
				found[0 if value > 0 else 1] += 1
	return found


## The plan that suits a team's players best, or worst: for every part, the system they fit most or least.
static func extreme_plan(team: Team, best := true) -> Dictionary:
	var found := roster_fit(team, team.lineup())
	var plan := {}
	for topic in TOPICS:
		var most := -INF
		for choice: String in Tactics.OPTIONS[topic]:
			var value := float(found.get("%s/%s" % [topic, choice], 0.0)) * (1.0 if best else -1.0)
			if value > most:
				most = value
				plan[topic] = choice
	return plan


## What a team gets in what a system asks for, in rating points, when its players fit it this much better (above 0)
## or worse than a usual roster. Fitting helps a little. A fit that is still "Fair" costs nothing, and from there on
## not fitting hurts a lot, down to "deepest": past that a system can't get any more wrong.
static func effect(value: float, special := false) -> float:
	var known := table()
	value = maxf(value, -float(known["deepest"]))
	var spared: float = GROUP_WORDS["Poor"] * (SMALL_GROUP if special else 1.0)
	return (maxf(value, 0.0) * float(known["gain"]) + minf(value - spared, 0.0) * float(known["loss"])) * (float(known["special"]) if special else 1.0)


# --- Coaches (Tactics) ---

## What a system gains or loses in a coach's eyes because of how it suits his players. A sharp tactician sees what
## would suit them, and one who goes his own way hardly looks. All of them see what their players can't play.
## `book` is his Tactics.Book.
static func pull(book: Tactics.Book, topic: String, choice: String) -> float:
	if book.fit.is_empty():
		return 0.0
	var value := float(book.fit.get("%s/%s" % [topic, choice], 0.0))
	var known := table()
	var gets := maxf(value, 0.0) * float(known["coach_likes"]) * (2.0 - book.stubbornness) + minf(value, 0.0) * float(known["coach_avoids"])
	# Nobody picks what is plainly wrong for his players while there is anything else.
	return gets - (float(known["coach_refuses"]) if word_for(topic, value) in ["Poor", "Bad"] else 0.0)


# --- In a game (GameSim) ---

## Before a game's plans are made: what each coach knows about his players, by the rules of this game.
static func read_bench(side: GameSim.Bench, lineup: Dictionary) -> void:
	if side.fit.on != _on:
		side.book.fit = roster_fit(side.team, lineup, side.fit.on)


## Once both plans are made: works out what the plan a team starts the night with does for it, and for every skater.
## Changes late in a game are only for a few minutes, and nobody forgets how he plays.
static func get_ready(sides: Array[GameSim.Bench]) -> void:
	var known := table()
	var systems: Dictionary = known["systems"]
	for side in sides:
		if not side.fit.on or side.book.fit.is_empty():
			continue
		var plan: Dictionary = side.book.plan
		var parts: Array = [[], [], []]
		var usual: Array = [[], [], []]
		for kind in 3:
			# What computer coaches usually get out of it is taken off, so the league's numbers stay where they were.
			side.fit.team[kind] = -(known["level"][kind] as Vector4)
			for topic: String in EVEN if kind == AT_EVEN else [SPECIAL[kind - 1]]:
				var key := "%s/%s" % [topic, plan[topic]]
				var system: Dictionary = systems.get(key, {})
				if system.is_empty():
					continue
				var value := float(side.book.fit.get(key, 0.0))
				var gain := effect(value, kind != AT_EVEN)
				if gain < 0.0:
					# A good coach finds a use for players who don't suit his plan. See Staff.
					gain *= clampf(1.0 - Staff.effect(side.team, "misfits"), 0.3, 1.1)
				side.fit.team[kind] += (system["asks"] as Vector4) * gain
				parts[kind].append(system)
				# What his teammates come to on average.
				usual[kind].append(float(side.book.fit.get("=" + key, 0.0)))
		for skater: GameSim.Skater in side.forwards + side.defenders:
			var part := Part.new()
			var style := skater.player.style()
			for kind in 3:
				var weights := skater.weights.duplicate()
				var bonus := Vector4.ZERO
				for i: int in (parts[kind] as Array).size():
					var system: Dictionary = parts[kind][i]
					var fit := float((system["fits"] as Dictionary).get(style, 0.0))
					bonus += (system["asks"] as Vector4) * (fit - float(usual[kind][i])) * float(known["line"])
					if fit != 0.0:
						for job: int in system["does"]:
							weights[job] *= exp(float(known["share"]) * fit)
				part.bonus.append(bonus)
				part.weights.append(weights)
			side.fit.parts[skater] = part


## Adds what the skaters on the ice get, or lose: what the plan does for the whole team, and what those out there add
## by fitting it better or worse than their teammates. Each also does his own part of it.
static func add_bonus(side: GameSim.Bench) -> void:
	if not side.fit.on or side.fit.parts.is_empty() or side.ice.is_empty():
		return
	var kind := AT_EVEN
	if side.mode.ends_with("power"):
		kind = ON_POWER
	elif side.mode.ends_with("kill"):
		kind = ON_KILL
	var own := Vector4.ZERO
	for skater in side.ice:
		var part: Part = side.fit.parts[skater]
		own += part.bonus[kind]
		skater.weights = part.weights[kind]
	var total := side.fit.team[kind] + own / side.ice.size()
	side.move += total.x
	side.create += total.y
	side.guard += total.z
	side.press += total.w
