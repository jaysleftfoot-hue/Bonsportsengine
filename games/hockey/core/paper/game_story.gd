class_name GameStory
extends RefCounted
## A game as a story instead of a list of goals: the two or three phases the scoring fell into, and the causes the
## records really support ("outshot 41-22 and won because the goalie stopped 39"). Nothing here writes a word; the
## writer does that. Every rule that lets the paper say "because" is in links(), with its numbers.

## Goals a player may be short of a round number for the paper to look ahead to it.
const WITHIN := 2
const MARKS: Array[int] = [20, 30, 40, 50, 60]
## How strong a trait (0 to 100) has to be before it shows in the way a player talks.
const TALKS_FROM := 62.0


## Keeps each team's power plays and penalty kills of the season as the games come in:
## team id -> [power plays, goals on them, times short-handed, goals against then, games].
static func count(desk: Newsroom, fixture: Fixture, result: GameResult) -> void:
	if fixture.is_playoff() or result.team_stats.size() != 2:
		return
	var teams: Array[Team] = [fixture.home, fixture.away]
	for i in 2:
		var line: Array = desk.special.get(teams[i].id, [0, 0, 0, 0, 0])
		desk.special[teams[i].id] = [
			int(line[0]) + int(result.team_stats[i].get("pp", 0)), int(line[1]) + int(result.team_stats[i].get("ppg", 0)),
			int(line[2]) + int(result.team_stats[1 - i].get("pp", 0)), int(line[3]) + int(result.team_stats[1 - i].get("ppg", 0)), int(line[4]) + 1]


## What the links need that only the league knows on the day: rest, the road trip, where the two special teams rank,
## a leading scorer who is out hurt, and a round number one of the paper's players is close to.
static func add(league: League, fixture: Fixture, facts: Dictionary, desk: Newsroom) -> void:
	var context: Dictionary = facts.get("context", {})
	if context.is_empty():
		facts["story"] = story(facts)
		return
	var sides: Array[Team] = [fixture.home, fixture.away]
	# Days since each team last played, and how many games in a row the visitors have now played away. The schedule
	# is in day order, so this walks back from tonight's game and stops as soon as both are known.
	var rest: Array[int] = [0, 0]
	var trip: Array[int] = [0, 1]
	var home_seen := false
	var index := league.fixtures.find(fixture) - 1
	while index >= 0 and (rest[0] == 0 or rest[1] == 0 or not home_seen):
		var game := league.fixtures[index]
		index -= 1
		if game.result == null or game.day >= fixture.day:
			continue
		for i in 2:
			if game.home == sides[i] or game.away == sides[i]:
				if rest[i] == 0:
					rest[i] = fixture.day - game.day
				if i == 1 and not home_seen:
					if game.home == sides[1]:
						home_seen = true
					else:
						trip[1] += 1
	# How a player talks, from the kind of man he is, where the game keeps that: 1 a cool head who says little, 2 a
	# leader who talks about the team, 3 one who likes the attention. The numbers themselves never reach the page.
	for key: String in context.get("people", {}):
		var player := GameFacts.find(league, int(key))
		var traits: Variant = player.get("personality") if player else null
		if traits is Dictionary and not (traits as Dictionary).is_empty():
			var best := ""
			for trait_name: String in ["cool", "leadership", "spotlight"]:
				if float(traits.get(trait_name, 50)) >= TALKS_FROM and (best == "" or float(traits[trait_name]) > float(traits[best])):
					best = trait_name
			if best != "":
				context["people"][key]["manner"] = {"cool": 1, "leadership": 2, "spotlight": 3}[best]
	context["rest"] = rest
	context["trip"] = trip
	if not fixture.is_playoff():
		var rank := _special_ranks(desk)
		# Only when the desk has counted every game of both teams: one loaded from an older save in mid-season has not.
		if rank.has(sides[0].id) and rank.has(sides[1].id) and absi(int(desk.special[sides[0].id][4]) - sides[0].games_played()) <= 1 and absi(int(desk.special[sides[1].id][4]) - sides[1].games_played()) <= 1:
			context["special"] = [rank[sides[0].id], rank[sides[1].id]]
	var missing: Array = [{}, {}]
	for i in 2:
		var best: Player = null
		for player in sides[i].everyone():
			if not player.is_goalie() and player.stat("gp") >= 10 and (best == null or player.points() > best.points()):
				best = player
		if best and desk.out.has(best.id) and not fixture.result.box.has(best.id) and fixture.day - int(desk.out[best.id]) <= 21 and fixture.day > int(desk.out[best.id]):
			missing[i] = {"name": best.full_name(), "points": best.points(), "date": PaperText.short_date(league.date_text(int(desk.out[best.id])))}
	context["missing"] = missing
	if not fixture.is_playoff():
		var own := int(facts["side"])
		var reach := {}
		for key: String in facts["players"]:
			var player: Dictionary = facts["players"][key]
			if int(player["side"]) != own or player.has("sv"):
				continue
			for mark in MARKS:
				var need := mark - int(player["season_g"])
				if need >= 1 and need <= WITHIN and (reach.is_empty() or mark > int(reach["mark"])):
					reach = {"player": key, "mark": mark, "need": need}
		if not reach.is_empty():
			context["reach"] = reach
	facts["story"] = story(facts)


## Each team's place in the league on the power play and on the penalty kill, once it has played 15 games:
## team id -> { pp, pk } with 1 the best.
static func _special_ranks(desk: Newsroom) -> Dictionary:
	var power: Array = []
	var kill: Array = []
	for id: String in desk.special:
		var line: Array = desk.special[id]
		if int(line[4]) < 15 or int(line[0]) == 0 or int(line[2]) == 0:
			continue
		power.append([-float(line[1]) / int(line[0]), id])
		kill.append([float(line[3]) / int(line[2]), id])
	power.sort()
	kill.sort()
	var rank := {}
	for index in power.size():
		rank[str(power[index][1])] = {"pp": index + 1, "of": power.size()}
	for index in kill.size():
		rank[str(kill[index][1])]["pk"] = index + 1
	return rank


## The scoring cut into at most three phases, plus the empty-net goals that only sealed it. Each phase is
## { kind, from, to (places in the scoring list), side (who scored most of it), goals [home, away] in it,
##   before [home, away], after [home, away], effect } with kind "run" (two or more in a row by one side),
## "single", "trade" (alternating goals) or "stretch" (several of those taken together), and effect, as the side
## sees it: "open", "turn" (from behind to ahead), "level", "cut", "ahead" (broke a tie) or "extend".
static func phases(facts: Dictionary) -> Dictionary:
	var goals: Array = facts["scoring"]
	var last := goals.size() - 1
	# Empty-net goals at the very end only seal it.
	var seal: Array = []
	while last >= 1 and bool(goals[last]["empty"]):
		seal.push_front(last)
		last -= 1
	var found: Array = []
	var at := 0
	while at <= last:
		var end := at
		while end < last and int(goals[end + 1]["side"]) == int(goals[at]["side"]):
			end += 1
		if end > at:
			found.append(_phase(goals, "run", at, end))
		else:
			# Goals that answer each other, up to where somebody scores twice running.
			while end < last and int(goals[end + 1]["side"]) != int(goals[end]["side"]) and not (end + 2 <= last and int(goals[end + 2]["side"]) == int(goals[end + 1]["side"])):
				end += 1
			found.append(_phase(goals, "single" if end == at else "trade", at, end))
		at = end + 1
	# Three at most: the two smallest neighbours are taken together until it fits, the first and the last phase last.
	while found.size() > 3:
		var best := -1
		var least := 0
		for inner in [true, false]:
			for index in found.size() - 1:
				if inner and (index == 0 or index + 1 == found.size() - 1):
					continue
				var size := int(found[index]["n"]) + int(found[index + 1]["n"])
				if best < 0 or size < least:
					best = index
					least = size
			if best >= 0:
				break
		found[best] = _phase(goals, "stretch", int(found[best]["from"]), int(found[best + 1]["to"]))
		found.remove_at(best + 1)
	return {"phases": found, "seal": seal}


static func _phase(goals: Array, kind: String, from: int, to: int) -> Dictionary:
	var first: Dictionary = goals[from]
	var before: Array[int] = [int(first["home"]) - int(int(first["side"]) == 0), int(first["away"]) - int(int(first["side"]) == 1)]
	var after: Array[int] = [int(goals[to]["home"]), int(goals[to]["away"])]
	var scored: Array[int] = [after[0] - before[0], after[1] - before[1]]
	var side := int(first["side"]) if kind in ["run", "single"] else (0 if scored[0] > scored[1] else (1 if scored[1] > scored[0] else int(goals[to]["side"])))
	var was := before[side] - before[1 - side]
	var now := after[side] - after[1 - side]
	var effect := "extend"
	if before[0] + before[1] == 0:
		effect = "open"
	elif was < 0:
		effect = "turn" if now > 0 else ("level" if now == 0 else "cut")
	elif was == 0:
		effect = "ahead" if now > 0 else "level"
	# Somebody with two or more of the goals, and how many of them came on the power play.
	var by := {}
	var star := ""
	var power := 0
	for index in range(from, to + 1):
		var key := str(goals[index]["scorer"])
		if int(goals[index]["side"]) == side:
			by[key] = int(by.get(key, 0)) + 1
			power += int(str(goals[index]["strength"]) == "PP")
			if int(by[key]) >= 2 and (star == "" or int(by[key]) > int(by[star])):
				star = key
	var n := to - from + 1
	return {"kind": kind, "from": from, "to": to, "n": n, "less": n - 1, "side": side, "goals": scored, "before": before, "after": after, "effect": effect,
		"star": star, "star_goals": int(by.get(star, 0)), "power": power}


## The whole of it for one game: the phases, the goals that only sealed it, and the causes.
static func story(facts: Dictionary) -> Dictionary:
	var told := phases(facts)
	told["links"] = links(facts)
	return told


## What caused what, as far as the records can carry it. Each is { rule, side, ... } and may be printed as a cause
## only because the rule's condition holds:
##  stolen      the winner was outshot by 8 or more and its one goalie made 30 or more saves
##  power       the winner's power-play goals, less the loser's, are at least the margin (empty-net goals aside),
##              and it scored two or more of them or the winning goal was one
##  discipline  the loser took 6 or more penalty minutes more than the winner, who scored on the power play
##  mismatch    a top-8 power play met a bottom-8 penalty kill (15 games each) and scored on it twice or more
##  tired       a team on the second night of a back-to-back met a rested one, lost, and gave up 2 or more in the third
##  trip        the visitors lost their fourth or later road game in a row of games away
##  pulled      a goalie who let in 3 or more was replaced
##  blocks      the winner led after two periods, won by one or two, and blocked 18 or more shots
##  missing     a team without its leading scorer, hurt in the last three weeks, scored one goal or none
##  flattered   empty-net goals turned a one-goal game into a wider score
static func links(facts: Dictionary) -> Array:
	var found: Array = []
	var goals: Array = facts["goals"]
	if int(goals[0]) == int(goals[1]):
		return found
	var winner := 0 if int(goals[0]) > int(goals[1]) else 1
	var loser := 1 - winner
	var shots: Array = facts["shots"]
	var stats: Array = facts.get("stats", [])
	var keepers: Array = facts.get("goalies", [[], []])
	var players: Dictionary = facts["players"]
	var context: Dictionary = facts.get("context", {})
	var margin := int(goals[winner]) - int(goals[loser])
	var empty := 0
	for goal: Dictionary in facts["scoring"]:
		empty += int(bool(goal["empty"]) and int(goal["side"]) == winner)
	if int(shots[loser]) - int(shots[winner]) >= 8 and (keepers[winner] as Array).size() == 1:
		var keeper: Dictionary = players.get(str(keepers[winner][0]), {})
		if int(keeper.get("sv", 0)) >= 30:
			found.append({"rule": "stolen", "side": winner, "goalie": str(keepers[winner][0]), "saves": int(keeper["sv"])})
	if stats.size() == 2:
		var edge := int(stats[winner]["ppg"]) - int(stats[loser]["ppg"])
		var decider: Dictionary = GameFacts._winning_goal(facts)
		if int(stats[winner]["ppg"]) >= 1 and edge >= margin - empty and str(facts["decided"]) != "SO" and (int(stats[winner]["ppg"]) >= 2 or str(decider.get("strength", "")) == "PP"):
			found.append({"rule": "power", "side": winner, "ppg": int(stats[winner]["ppg"]), "pp": int(stats[winner]["pp"])})
		if int(stats[loser]["pim"]) - int(stats[winner]["pim"]) >= 6 and int(stats[winner]["ppg"]) >= 1:
			found.append({"rule": "discipline", "side": loser, "pim": int(stats[loser]["pim"]), "ppg": int(stats[winner]["ppg"])})
		var special: Array = context.get("special", [])
		if special.size() == 2:
			for i in 2:
				var of := int(special[i]["of"])
				if int(special[i]["pp"]) <= 8 and int(special[1 - i].get("pk", 0)) > of - 8 and int(stats[i]["ppg"]) >= 2 and of >= 16:
					found.append({"rule": "mismatch", "side": i, "pp_rank": int(special[i]["pp"]), "pk_rank": int(special[1 - i]["pk"]), "ppg": int(stats[i]["ppg"])})
		var by_period: Array = facts.get("by_period", [[], []])
		var periods := int(facts.get("periods", 3))
		if (by_period[0] as Array).size() >= periods and periods >= 2:
			var led := 0
			for period in periods - 1:
				led += int(by_period[winner][period]) - int(by_period[loser][period])
			if led >= 1 and margin - empty <= 2 and int(stats[winner]["blocks"]) >= 18 and str(facts["decided"]) == "REG":
				found.append({"rule": "blocks", "side": winner, "blocks": int(stats[winner]["blocks"])})
			var rest: Array = context.get("rest", [0, 0])
			if int(rest[loser]) == 1 and int(rest[winner]) >= 2 and int(by_period[winner][periods - 1]) >= 2 and str(facts["decided"]) == "REG":
				found.append({"rule": "tired", "side": loser, "late": int(by_period[winner][periods - 1])})
	var trip: Array = context.get("trip", [0, 0])
	if loser == 1 and int(trip[1]) >= 4:
		found.append({"rule": "trip", "side": 1, "games": int(trip[1])})
	for i in 2:
		var line: Array = keepers[i]
		if line.size() >= 2:
			# The one who started is the one who did not finish with the win or the loss on his own.
			for key: String in line:
				var keeper: Dictionary = players.get(key, {})
				if int(keeper.get("ga", 0)) >= 3 and int(keeper.get("minutes", 99)) < 50 and i == loser:
					found.append({"rule": "pulled", "side": i, "goalie": key, "allowed": int(keeper["ga"]), "faced": int(keeper["ga"]) + int(keeper.get("sv", 0))})
					break
	var missing: Array = context.get("missing", [{}, {}])
	for i in 2:
		if not (missing[i] as Dictionary).is_empty() and int(goals[i]) <= 1 and i == loser:
			found.append({"rule": "missing", "side": i, "name": str(missing[i]["name"]), "date": str(missing[i]["date"]), "points": int(missing[i]["points"])})
	if empty >= 1 and margin - empty == 1 and margin >= 2:
		found.append({"rule": "flattered", "side": winner, "empty": empty})
	return found
