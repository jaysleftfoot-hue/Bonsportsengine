class_name DraftDesk
extends RefCounted
## The newspaper's draft pages: the big board and the mock draft. They only use what everybody knows about a prospect, never
## how good he will really be, and never the league's own luck.

const MANY := 32
## How much the papers can talk a prospect up or down, in the points of Draft.scouted_score().
const SWING := 1.1
## Fewer games than this, and the order comes from how good the teams look.
const ENOUGH_GAMES := 5


static func is_on(league: League) -> bool:
	return league.draft != null and league.user_team != null and Draft.rounds(league) > 0


## Whether the picks have been made, so that there is nothing left to guess.
static func is_over(league: League) -> bool:
	return not league.draft.order.is_empty() and league.draft.is_done()


## Every prospect in the order of the papers, see BsePress.rank().
static func board(league: League) -> Array[Dictionary]:
	return BsePress.rank(league.draft.prospects, func(player: Player) -> float: return Draft.scouted_score(league, player), func(player: Player) -> int: return player.id, league.day / Newsroom.DAYS_IN_WEEK, SWING)


## The first round's picks as they stand: as drawn, or in the order the draft would have today.
static func first_round(league: League) -> Array[DraftPick]:
	var picks: Array[DraftPick] = []
	if not league.draft.order.is_empty():
		picks.assign(league.draft.order.filter(func(pick: DraftPick) -> bool: return pick.draft_round == 1))
		return picks
	var played := 0
	for team in league.teams:
		played += team.games_played()
	var finish := Draft.draft_order(league)
	if played < ENOUGH_GAMES * league.teams.size():
		finish.sort_custom(func(a: Team, b: Team) -> bool: return a.overall() < b.overall() if a.overall() != b.overall() else a.id < b.id)
	for team in finish:
		for pick in league.picks:
			if pick.year == league.draft.year and pick.draft_round == 1 and pick.original == team:
				picks.append(pick)
	return picks


## The first round: { number, team, from, player, name, position, place, why, made }. `from` is the team the pick came from, or null.
static func mock(league: League, ranked: Array[Dictionary]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var left := ranked.duplicate()
	# Who the team already took in this guess counts as waiting too.
	var taken := {}
	var picks := first_round(league)
	for i in picks.size():
		var pick := picks[i]
		var row := {"number": i + 1, "team": pick.owner, "from": pick.original if pick.original != pick.owner else null, "made": i < league.draft.chosen.size()}
		if row["made"]:
			var chosen: Dictionary = league.draft.chosen[i]
			var player := league.player_by_id(int(chosen["player_id"]))
			row.merge({"player": player, "name": chosen["name"], "position": Positions.natural(player) if player else chosen["position"], "place": 0, "why": "Chosen"})
			rows.append(row)
			continue
		if left.is_empty():
			break
		var more: Dictionary = taken.get(pick.owner, {})
		var best: Dictionary = left[0]
		var top := -INF
		for one: Dictionary in left.slice(0, 40):
			var position: String = (one["thing"] as Player).position
			var score: float = one["now"] - (waiting(pick.owner, position) + int(more.get(position, 0))) * 7.0 / league.quota(position)
			if score > top:
				top = score
				best = one
		left.erase(best)
		var player: Player = best["thing"]
		row.merge({"player": player, "name": player.full_name(), "position": Positions.natural(player), "place": best["place"], "why": _why(league, pick.owner, player, i + 1, int(best["place"]))})
		more[player.position] = int(more.get(player.position, 0)) + 1
		taken[pick.owner] = more
		rows.append(row)
	return rows


## How many youngsters at a position the team has in its system.
static func waiting(team: Team, position: String) -> int:
	return team.reserves.filter(func(player: Player) -> bool: return player.position == position).size()


static func _word(player: Player) -> String:
	return {"C": "center", "LW": "left wing", "RW": "right wing", "D": "defenseman", "G": "goalie"}[player.position]


static func _why(league: League, team: Team, player: Player, number: int, place: int) -> String:
	var key := "%s/%d/%d" % [team.id, player.id, league.draft.year]
	var word := _word(player)
	var have := waiting(team, player.position)
	var thin := have <= league.quota(player.position) / 3
	if place <= number - 4:
		return BsePress.say(key, ["Slides down to them", "Nobody expected him here", "Too good to pass on"])
	if have == 0:
		return "They have no young %s" % word
	if place >= number + 5:
		return BsePress.say(key, ["Early, but they need him", "A reach for a %s" % word])
	if thin:
		return BsePress.say(key, ["They are short of his kind", "They need a %s" % word, "Only %s young %s" % [PaperText.number(have), word if have == 1 else ("defensemen" if player.position == "D" else word + "s")]])
	return BsePress.say(key, ["The best player left", "Best on the board", "The plain choice here", "Talent comes first"])


## The words of a page: { headline, subhead, paragraphs, caption, player, risers, fallers, own }. `own` are the user's first-round picks.
static func words(league: League, is_mock: bool, ranked: Array[Dictionary], guess: Array[Dictionary]) -> Dictionary:
	var year := league.draft.year
	var team := league.user_team
	var own := guess.filter(func(row: Dictionary) -> bool: return row["team"] == team)
	var found := {"headline": "", "subhead": "", "paragraphs": [], "caption": "", "player": null, "risers": [], "fallers": [], "own": own}
	if is_over(league):
		var first: Dictionary = guess[0] if not guess.is_empty() else {}
		found["headline"] = "The %d draft is in the books" % year
		found["subhead"] = "Next year's board comes out with the new season."
		if not first.is_empty():
			found["player"] = first["player"]
			found["caption"] = "%s went first, to %s." % [first["name"], first["team"].city]
			found["paragraphs"] = ["The %s called %s with the first pick of the %d draft. %s rounds and %d picks later, every team has somebody new to dream about." % [(first["team"] as Team).full_name(), first["name"], year, PaperText.capital(PaperText.number(Draft.rounds(league))), league.draft.chosen.size()], _own_words(league, own, true)]
		return found
	if ranked.size() < 3:
		found["headline"] = "No class to speak of"
		return found
	var one: Player = ranked[0]["thing"]
	var two: Player = ranked[1]["thing"]
	var three: Player = ranked[2]["thing"]
	var week := league.day / Newsroom.DAYS_IN_WEEK
	var close: bool = ranked[0]["now"] - ranked[1]["now"] < 0.6
	var top: Array[Dictionary] = ranked.slice(0, MANY)
	var movers := top.filter(func(row: Dictionary) -> bool: return int(row["move"]) != 0)
	movers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["move"]) > int(b["move"]) if a["move"] != b["move"] else a["place"] < b["place"])
	found["risers"] = movers.filter(func(row: Dictionary) -> bool: return int(row["move"]) > 0).slice(0, 4)
	var down := movers.filter(func(row: Dictionary) -> bool: return int(row["move"]) < 0)
	down.reverse()
	found["fallers"] = down.slice(0, 4)
	found["player"] = one
	var key := "%d/%d" % [year, week]
	if is_mock:
		var first: Dictionary = guess[0]
		var drawn := not league.draft.order.is_empty()
		found["player"] = first["player"]
		found["headline"] = BsePress.say(key + "/mock", ["%s to %s, and then it gets interesting", "Our guess: %s goes first, to %s", "%s is the pick for %s"]) % [first["name"], (first["team"] as Team).city]
		found["subhead"] = "How the first round of the %d draft could go." % year if drawn else "How the first round would go if the draft were held today."
		found["caption"] = "%s, our first pick." % first["name"]
		found["paragraphs"] = [
			"The %s %s first%s, and we have them calling %s. %s" % [(first["team"] as Team).full_name(), "pick" if drawn else "would pick", "" if drawn else " if the season ended today", first["name"], "He is only number %d on our board, but he is what they need." % first["place"] if int(first["place"]) > 1 else ("It is the easy part of the night." if not close else "%s would be no mistake either." % two.full_name())],
			_own_words(league, own, false),
			_slide_words(guess),
			"Every team takes the best player it can get, and leans toward what it is short of. Trades, a lottery and a stubborn general manager can still change all of it." if not drawn else "Every team takes the best player it can get, and leans toward what it is short of. One trade can still change all of it.",
		]
	else:
		found["headline"] = BsePress.say(key + "/close", ["%s and %s fight for first", "First pick: %s or %s?", "%s ahead of %s by a hair"]) % [one.full_name(), two.full_name()] if close else BsePress.say(key + "/clear", ["%s is the name to know", "%s stands alone on top", "Everybody wants %s"]) % one.full_name()
		found["subhead"] = "Our %d best prospects for the %d draft." % [mini(MANY, ranked.size()), year]
		found["caption"] = "%s, number one on our board." % one.full_name()
		found["paragraphs"] = [
			"%s, %s%s, leads our board for the %d draft. %s" % [one.full_name(), _about(one), _home(league, one), year, "%s is right behind." % two.full_name() if close else "Nobody else is close."],
			"%s%s, %s, is third. %s" % ["" if close else "%s comes next. " % two.full_name(), three.full_name(), _about(three), _mix(top)],
			" ".join([Scouting.class_text(league), Generational.text(league)]).strip_edges(),
			_own_words(league, own, false),
		]
	found["paragraphs"] = (found["paragraphs"] as Array).filter(func(text: String) -> bool: return text.strip_edges() != "")
	return found


static func _about(player: Player) -> String:
	return ("an " if player.age in [8, 11, 18] else "a ") + "%d-year-old %s" % [player.age, _word(player)]


static func _home(league: League, player: Player) -> String:
	var club: Variant = league.world.club_of(player) if league.world else null
	return " with %s" % club.full_name() if club else ""


## What the top of the class is made of.
static func _mix(top: Array[Dictionary]) -> String:
	var groups := {"F": 0, "D": 0, "G": 0}
	for row in top:
		groups[(row["thing"] as Player).group()] += 1
	return "Of the top %d, %d are forwards, %d play defense and %s in goal." % [top.size(), groups["F"], groups["D"], "nobody stands" if groups["G"] == 0 else ("one stands" if groups["G"] == 1 else "%d stand" % groups["G"])]


static func _slide_words(guess: Array[Dictionary]) -> String:
	var best: Dictionary = {}
	for row in guess:
		if not row["made"] and int(row["number"]) - int(row["place"]) >= 4 and (best.is_empty() or int(row["number"]) - int(row["place"]) > int(best["number"]) - int(best["place"])):
			best = row
	return "The steal could be %s. He is number %d on our board, and the %s get him at %d." % [best["name"], best["place"], (best["team"] as Team).name, best["number"]] if not best.is_empty() else ""


static func _own_words(league: League, own: Array, over: bool) -> String:
	var team := league.user_team
	if own.is_empty():
		return "The %s %s no pick in the first round." % [team.full_name(), "had" if over else "have"]
	var parts: Array = own.map(func(row: Dictionary) -> String: return "%s at number %d" % [row["name"], row["number"]])
	return "The %s took %s." % [team.full_name(), PaperText.list(parts)] if over else "Our mock draft gives the %s %s." % [team.full_name(), PaperText.list(parts)]
