class_name Sandbox
extends RefCounted
## What sandbox mode can do to a league here: players, contracts, teams, coaches and the league itself. The page is the engine's
## BseSandboxBoard; what a field is, is in BseSandbox.

const KINDS: Array = [["players", "Players", true], ["teams", "Teams", false], ["coaches", "Coaches", true], ["league", "League", false], ["move", "Quick move", false]]
## Counted numbers of the season that can be changed: [key, name], by kind of player.
const NUMBERS := {
	"pitcher": [["g", "Games"], ["gs", "Starts"], ["outs", "Outs"], ["w", "Wins"], ["l", "Losses"], ["sv", "Saves"], ["k", "Strikeouts"], ["bb", "Walks"], ["h", "Hits allowed"], ["er", "Earned runs"], ["hr", "Homers allowed"]],
	"hitter": [["g", "Games"], ["pa", "Times at bat"], ["ab", "At bats"], ["h", "Hits"], ["d", "Doubles"], ["t", "Triples"], ["hr", "Homers"], ["rbi", "RBI"], ["r", "Runs"], ["bb", "Walks"], ["so", "Strikeouts"], ["sb", "Steals"]],
	"hoops": [["g", "Games"], ["min", "Minutes"], ["pts", "Points"], ["orb", "Offensive rebounds"], ["drb", "Defensive rebounds"], ["ast", "Assists"], ["stl", "Steals"], ["blk", "Blocks"], ["to", "Turnovers"]],
	"passer": [["g", "Games"], ["att", "Passes"], ["cmp", "Completions"], ["yds", "Yards"], ["td", "Touchdowns"], ["int", "Intercepted"], ["car", "Runs"], ["ryds", "Rushing yards"], ["rtd", "Rushing touchdowns"]],
	"runner": [["g", "Games"], ["car", "Runs"], ["ryds", "Rushing yards"], ["rtd", "Rushing touchdowns"], ["rec", "Catches"], ["cyds", "Receiving yards"], ["ctd", "Receiving touchdowns"]],
	"catcher": [["g", "Games"], ["rec", "Catches"], ["cyds", "Receiving yards"], ["ctd", "Receiving touchdowns"], ["drop", "Drops"]],
	"kicker": [["g", "Games"], ["fga", "Field goals tried"], ["fgm", "Field goals made"], ["long", "Longest"], ["xpm", "Extra points"]],
	"blocker": [["g", "Games"]],
	"defender": [["g", "Games"], ["tkl", "Tackles"], ["sack", "Sacks"], ["tfl", "Tackles for loss"], ["dint", "Interceptions"], ["pd", "Passes defended"]],
}


static func teams(w: World) -> Array:
	var all: Array = w.clubs.map(func(club: Club) -> Array: return [club.id, club.full()])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return [[w.user.id, "%s (you)" % w.user.full()]] + all.filter(func(one: Array) -> bool: return one[0] != w.user.id)


static func groups(w: World, kind: String) -> Array:
	var all := teams(w)
	if kind == "move":
		if not w.college:
			all.insert(1, ["free", "Free agents"])
		return all
	if kind == "players":
		if not w.college:
			all.insert(1, ["free", "Free agents"])
			all.insert(2, ["class", "Draft class"])
		else:
			all.insert(1, ["class", "Recruits"])
			if not w.portal.is_empty():
				all.insert(2, ["portal", "Transfer portal"])
	return all


static func club_of(w: World, id: String) -> Club:
	for club in w.clubs:
		if club.id == id:
			return club
	return null


static func things(w: World, kind: String, team: Variant) -> Array:
	match kind:
		"teams":
			return teams(w).map(func(one: Array) -> Array: return [club_of(w, one[0]), one[1], ""])
		"coaches":
			var club := club_of(w, team)
			return [] if club == null else range(club.staff.size()).map(func(job: int) -> Array: return [club.staff[job], "%s, %s" % [club.staff[job]["name"], Coaches.title(w, job).to_lower()], BseCoachTree.level(club.staff[job])])
		"league":
			return [[w, w.title, ""]]
	var men: Array = []
	match team:
		"free":
			men = w.free_agents
		"class":
			men = w.recruits if w.college else w.prospects
		"portal":
			men = w.portal
		_:
			var club := club_of(w, team)
			men = club.men + club.pool
	var sorted := men.duplicate()
	sorted.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	return sorted.map(func(man: Man) -> Array: return [man, "%s, %s" % [man.full(), man.place], man.overall])


static func title(w: World, kind: String, thing: Variant) -> Array:
	match kind:
		"teams":
			return [thing.full(), "%s  ·  overall %d" % [thing.record(), thing.overall]]
		"coaches":
			return [thing["name"], "Level %d" % BseCoachTree.level(thing)]
		"league":
			return [w.title, "%d teams, season %d" % [w.clubs.size(), w.year]]
	var man: Man = thing
	return [man.full(), "%s  ·  overall %d  ·  %s" % [Sport.long_name(w.sport, man.place), man.overall, man.club.full() if man.club else "no team"]]


static func sheets(w: World, kind: String, thing: Variant) -> Array:
	match kind:
		"teams":
			return _team(w, thing)
		"coaches":
			return _coach(w, thing)
		"league":
			return _league(w)
	return _player(w, thing)


# Players

static func _player(w: World, man: Man) -> Array:
	var places: Array = (Sport.PLACES[w.sport] as Dictionary).keys().map(func(place: String) -> Array: return [place, Sport.long_name(w.sport, place)])
	var judged := func() -> void:
		w.judge(man)
		man.ceiling = maxf(man.ceiling, man.overall)
		_again(w, man)
	var who: Array = [
		BseSandbox.held_words("First name", man, "first"), BseSandbox.held_words("Last name", man, "last"),
		BseSandbox.choice("Position", func() -> String: return man.place, func(place: String) -> String: return new_place(w, man, place), places),
		BseSandbox.held("Number", man, "number", 0, 99), BseSandbox.held("Age", man, "age", 16, 50),
		BseSandbox.held("Height (inches)", man, "height", 60, 90), BseSandbox.held("Weight (pounds)", man, "weight", 130, 420),
		BseSandbox.held_words("Home town", man, "town"), BseSandbox.held_words("State", man, "state", 2)]
	if w.sport == Sport.BASEBALL:
		who.append(BseSandbox.choice("Throws", func() -> String: return man.hand, func(side: String) -> String: return _put(man, "hand", side), [["R", "Right"], ["L", "Left"]]))
		who.append(BseSandbox.choice("Bats", func() -> String: return man.bats, func(side: String) -> String: return _put(man, "bats", side), [["R", "Right"], ["L", "Left"], ["S", "Switch"]]))
	if w.college:
		who.append(BseSandbox.choice("Class", func() -> int: return man.year, func(year: int) -> String: return _put(man, "year", year), [[0, "Freshman"], [1, "Sophomore"], [2, "Junior"], [3, "Senior"]]))
		who.append(BseSandbox.switch("Redshirt", func() -> bool: return man.redshirt, func(on: bool) -> String: return _put(man, "redshirt", on)))
	who.append(BseSandbox.held("Mood", man, "mood", 0, 99, Callable(), 1.0, true))
	who.append(BseSandbox.held("Weeks hurt", man, "weeks_out", 0, 52, func() -> void:
		man.hurt = "" if man.weeks_out == 0 else ("an injury" if man.hurt == "" else man.hurt)
		if man.weeks_out == 0:
			man.listed = 0
		_again(w, man)))
	var rates: Array = [
		BseSandbox.number("Overall", func() -> float: return man.overall, func(value: float) -> String:
			set_overall(w, man, roundi(value))
			return "" if man.overall == roundi(value) else "%d is as close as his ratings get." % man.overall, 38, 99, 1.0, true)]
	rates.append(BseSandbox.heading("Ratings"))
	for name: String in man.ratings:
		rates.append(BseSandbox.held(name, man.ratings, name, 0, 99, judged, 1.0, true))
	# What the game never shows anybody else.
	var secret: Array = [
		BseSandbox.held("True potential", man, "ceiling", 38, 99, func() -> void: man.ceiling = maxf(man.ceiling, man.overall), 1.0, true),
		BseSandbox.held("Scouts see too much in him", man, "doubt", -40, 40),
		BseSandbox.held("Scouted (percent)", man, "scouted", 0, 100, Callable(), 1.0, true)]
	if w.college:
		secret.insert(1, BseSandbox.choice("How fast he develops", func() -> int: return maxi(man.tier, 0), func(tier: int) -> String: return _put(man, "tier", tier), range(4).map(func(i: int) -> Array: return [i, Man.TIERS[i]])))
	var made: Array = [["Player", who], ["Ratings", rates], ["Hidden", secret]]
	var deal: Array = []
	if not man in w.recruits and not man in w.prospects and not man in w.portal and not man in w.abroad:
		if not w.college:
			deal.append(BseSandbox.held("A year (millions)", man, "pay", 0.0, 200.0, Callable(), 0.1))
			deal.append(BseSandbox.held("Years left", man, "years", 0, 15))
			if Farm.on(w):
				deal.append(BseSandbox.held("Pay next contract", man, "next_pay", 0.0, 200.0, Callable(), 0.1))
				deal.append(BseSandbox.held("Years next contract", man, "next_years", 0, 15))
				deal.append(BseSandbox.held("Option years used", man, "options", 0, 3))
		else:
			deal.append(BseSandbox.held("Sponsor money (thousands)", man, "pay", 0.0, 20000.0, Callable(), 5.0))
		var to := teams(w)
		if not w.college:
			to.insert(0, ["", "No team (free agent)"])
		deal.append(BseSandbox.choice("Team", func() -> String: return man.club.id if man.club else "", func(id: String) -> String: return move(w, man, club_of(w, id)), to))
		deal.append(BseSandbox.action("Take him out of the league", "Delete player", func() -> String:
			var name := man.full()
			return "%s is gone." % name if remove(w, man) else "A team needs at least one more player there.", true))
		made.append(["Contract and team", deal])
	if man.club:
		var kind := "hoops" if w.sport == Sport.BASKETBALL else Sport.kind(w.sport, man.place)
		if w.sport == Sport.BASEBALL:
			kind = "pitcher" if kind == "pitcher" else "hitter"
		elif kind in ["tight", "lead"]:
			kind = "catcher" if kind == "tight" else "runner"
		elif not NUMBERS.has(kind):
			kind = "defender"
		made.append(["This season", NUMBERS[kind].map(func(one: Array) -> Dictionary: return BseSandbox.held(one[1], man.raw, one[0], 0, 9999))])
	return made


static func _put(thing: Object, key: String, value: Variant) -> String:
	thing.set(key, value)
	return ""


static func set_overall(w: World, man: Man, wanted: int) -> void:
	var names := man.ratings.keys().filter(func(name: String) -> bool: return w.sport != Sport.FOOTBALL or not name in Gridder.BODY)
	BseSandbox.make_overall(man.ratings, names, wanted, func() -> int:
		w.judge(man)
		return man.overall)
	man.ceiling = maxf(man.ceiling, man.overall)
	_again(w, man)


## Another position, with the ratings it needs.
static func new_place(w: World, man: Man, place: String) -> String:
	if place == man.place:
		return ""
	var was := man.ratings.duplicate()
	var level := man.overall
	man.place = place
	if w.sport == Sport.BASEBALL:
		Ballplayer.complete(w, man)
	else:
		w._ratings(man, level)
		for name: String in was:
			if man.ratings.has(name):
				man.ratings[name] = was[name]
	w.judge(man)
	man.ceiling = maxf(man.ceiling, man.overall)
	_again(w, man)
	return ""


## Puts him on any team, or on none. Nobody is asked.
static func move(w: World, man: Man, to: Club) -> String:
	var from := man.club
	if from == to:
		return ""
	if to == null and w.college:
		return "A college player needs a school."
	_shift(w, man, to)
	_settle(w, [from, to])
	w.tell("%s %s." % [man.full(), "goes to %s" % to.full() if to else "is a free agent"])
	return ""


static func _shift(w: World, man: Man, to: Club) -> void:
	var from := man.club
	if from:
		from.men.erase(man)
		from.pool.erase(man)
	w.free_agents.erase(man)
	w.waivers = w.waivers.filter(func(row: Array) -> bool: return row[0] != man)
	man.loan = ""
	man.listed = 0
	if to:
		man.years = maxi(man.years, 1)
		Season._join(w, to, man)
	else:
		man.club = null
		man.farm = 0
		man.forty = false
		man.next_years = 0
		man.years = 0
		man.note = "Just wants a chance"
		w.free_agents.append(man)


static func _settle(w: World, clubs: Array) -> void:
	w.sort_market()
	for club: Club in clubs:
		if club:
			_fill_holes(w, club)
	w.changed()
	w.measure(false)


## What a move changes about a player, and a quick move taken back gives back.
const MOVED: Array[String] = ["number", "years", "pay", "next_years", "next_pay", "farm", "forty", "kept", "options", "loan", "listed", "note", "came", "mood"]
## The quick moves that can be taken back, the last one at the end: {"world": its id, "men": [[man, club or null, {field: value}], ...], "new": [...]}.
static var _past: Array = []


## Sends players both ways at once. A team only gets somebody new when it could not play afterwards.
static func quick(w: World, left: Array, from: Variant, right: Array, to: Variant) -> String:
	var clubs := [club_of(w, from), club_of(w, to)]
	var all := left + right
	var was := {"world": w.get_instance_id(), "men": all.map(func(man: Man) -> Array:
		var held := {}
		for key in MOVED:
			held[key] = man.get(key)
		return [man, man.club, held]), "new": [], "clubs": clubs}
	var before := _everyone(clubs)
	for man: Man in left:
		_shift(w, man, clubs[1])
	for man: Man in right:
		_shift(w, man, clubs[0])
	_settle(w, clubs)
	var news := 0
	for man: Man in _everyone(clubs):
		if not before.has(man) and not man in all:
			was["new"].append(man)
			news += 1
	_past = _past.filter(func(one: Dictionary) -> bool: return one["world"] == w.get_instance_id()).slice(-19) + [was]
	var words: Array[String] = []
	for one: Array in [[left, clubs[1]], [right, clubs[0]]]:
		if not one[0].is_empty():
			words.append("%s %s" % [one[0][0].full() if one[0].size() == 1 else "%d players" % one[0].size(), "to %s" % one[1].full() if one[1] else "to free agency"])
	var said := ", ".join(words) + "."
	w.tell(said)
	return said + (" %d new to fill a hole." % news if news > 0 else "")


static func _everyone(clubs: Array) -> Dictionary:
	var all := {}
	for club: Club in clubs:
		if club:
			for man: Man in club.men + club.pool:
				all[man] = true
	return all


static func take_back(w: World) -> String:
	_past = _past.filter(func(one: Dictionary) -> bool: return one["world"] == w.get_instance_id())
	if _past.is_empty():
		return "There is nothing to take back."
	var last: Dictionary = _past.pop_back()
	for man: Man in last["new"]:
		if man.club:
			man.club.men.erase(man)
			man.club.pool.erase(man)
			man.club = null
	for one: Array in last["men"]:
		var man: Man = one[0]
		if man.club != one[1]:
			_shift(w, man, one[1])
		var held: Dictionary = one[2]
		if man.club and int(man.farm) != int(held["farm"]):
			man.club.men.erase(man)
			man.club.pool.erase(man)
			(man.club.pool if held["farm"] > 0 else man.club.men).append(man)
		for key: String in held:
			man.set(key, held[key])
	_settle(w, last["clubs"])
	return "Taken back."


## The line under the list of a team.
static func crowd(w: World, id: Variant) -> String:
	var club := club_of(w, id)
	if club == null:
		return "%d players" % w.free_agents.size()
	var words := "%d players, at most %d" % [club.men.size(), Season.limit(w)]
	if not w.college:
		words += "  ·  $%d of %d M" % [roundi(club.payroll()), club.budget]
	return words


## Takes him out of the league for good.
static func remove(w: World, man: Man) -> bool:
	var club := man.club
	if club:
		club.men.erase(man)
		club.pool.erase(man)
		man.club = null
		_fill_holes(w, club)
	w.free_agents.erase(man)
	w.waivers = w.waivers.filter(func(row: Array) -> bool: return row[0] != man)
	w.changed()
	w.measure(false)
	return true


## Somebody new at this position.
static func add(w: World, club: Club, place: String) -> Man:
	var man := w._man(place, 70.0, club)
	man.club = null
	if w.college:
		man.tier = 0
	Season._join(w, club, man)
	w.changed()
	w.measure(false)
	return man


## A team that could not play any more gets somebody at once.
static func _fill_holes(w: World, club: Club) -> void:
	var least := Season.fewest(w)
	for place: String in least:
		while club.at(place).size() < least[place]:
			var new := Season._filler(w, club, place)
			new.club = null
			Season._join(w, club, new)
	if w.sport == Sport.BASEBALL:
		while club.men.filter(func(man: Man) -> bool: return not man.place in ["SP", "RP"] and man.listed == 0).size() < 10:
			var new := Season._filler(w, club, "CF")
			new.club = null
			Season._join(w, club, new)
	if club != w.user and Farm.on(w):
		FarmRules.trim(w, club)
	club.refresh()


static func _again(w: World, man: Man) -> void:
	if man.club:
		man.club.refresh()
	w.changed()
	w.measure(false)


# Teams, coaches and the league

static func _team(w: World, club: Club) -> Array:
	var list: Array = [
		BseSandbox.held_words("City" if not w.college else "School", club, "city"), BseSandbox.held_words("Name", club, "name"),
		BseSandbox.color("First color", func() -> Color: return club.primary, func(color: Color) -> String: return _put(club, "primary", color)),
		BseSandbox.color("Second color", func() -> Color: return club.secondary, func(color: Color) -> String: return _put(club, "secondary", color)),
		BseSandbox.held("Fame" if w.college else "Market", club, "level", 0, 100, Callable(), 1.0, true)]
	if not w.college:
		list.append(BseSandbox.held("Budget (millions)" if w.sport == Sport.BASEBALL else "Salary cap (millions)", club, "budget", 0, 2000, Callable(), 5.0))
		list.append(BseSandbox.held("Owed to released players", club, "dead", 0.0, 500.0, Callable(), 0.1))
	if w.sport == Sport.FOOTBALL:
		list.append(BseSandbox.held("Players know the playbook", club, "known", 0, 100, Callable(), 1.0, true))
	list.append(BseSandbox.held("Titles", club, "titles", 0, 99))
	list.append_array([BseSandbox.heading("Record"), BseSandbox.held("Won", club, "won", 0, 162), BseSandbox.held("Lost", club, "lost", 0, 162),
		BseSandbox.held("Won in its group", club, "group_won", 0, 162), BseSandbox.held("Lost in its group", club, "group_lost", 0, 162)])
	list.append(BseSandbox.heading("Roster"))
	var place := [(Sport.PLACES[w.sport] as Dictionary).keys()[0]]
	list.append(BseSandbox.choice("Position of a new player", func() -> String: return place[0], func(new: String) -> String:
		place[0] = new
		return "", (Sport.PLACES[w.sport] as Dictionary).keys().map(func(one: String) -> Array: return [one, Sport.long_name(w.sport, one)])))
	list.append(BseSandbox.action("Add him to the team", "Add player", func() -> String:
		var man := add(w, club, place[0])
		return "%s joins %s. Find him under Players." % [man.full(), club.full()]))
	list.append(BseSandbox.action("Injured players", "Heal everybody", func() -> String:
		heal(w, [club])
		return "Everybody at %s is healthy." % club.full()))
	if club != w.user:
		list.append(BseSandbox.action("Run this team yourself", "Take over", func() -> String:
			take_over(w, club)
			return "You run %s now." % club.full(), true))
	return [["Team", list]]


static func heal(w: World, clubs: Array) -> void:
	for club: Club in clubs:
		for man: Man in club.men + club.pool:
			man.hurt = ""
			man.weeks_out = 0
			man.listed = 0
		club.refresh()
	w.changed()


## The user leaves his team to the computer and runs another one.
static func take_over(w: World, club: Club) -> void:
	w.user = club
	w.stars.clear()
	w.old_book.clear()
	w.changed()
	w.measure(false)
	w.tell("You run %s now." % club.full())


static func _coach(w: World, coach: Dictionary) -> Array:
	var tree := Coaches.tree(w)
	return [["Coach", [
		BseSandbox.held_words("Name", coach, "name"), BseSandbox.held("Age", coach, "age", 25, 85),
		BseSandbox.number("Level", func() -> float: return BseCoachTree.level(coach), func(value: float) -> String:
			set_level(w, coach, roundi(value))
			return "", 1, BseCoachTree.TOP, 1.0, true),
		BseSandbox.number("Points to spend", func() -> float: return tree.points(coach), func(value: float) -> String:
			coach["lost"] = int(coach.get("lost", 0)) + tree.points(coach) - roundi(value)
			return "", 0, 200),
		BseSandbox.action("His skills", "Forget all skills", func() -> String:
			coach["owned"].clear()
			coach["opened"].clear()
			Coaches.measure(w)
			return "%s can learn everything anew." % coach["name"], true)]]]


static func set_level(w: World, coach: Dictionary, level: int) -> void:
	var tree := Coaches.tree(w)
	coach["xp"] = BseCoachTree.xp_for(clampi(level, 1, BseCoachTree.TOP))
	var his := is_same(coach, w.user.staff[0]) and not w.coach_decides
	if tree.points(coach) < 0:
		coach["lost"] = 0
		coach["owned"].clear()
		coach["opened"].clear()
	if not his:
		Coaches.picks(w, coach)
	Coaches.measure(w)


static func _league(w: World) -> Array:
	var list: Array = [BseSandbox.held_words("League name", w, "title", 40)]
	if not w.college:
		list.append(BseSandbox.switch("Every trade is accepted", func() -> bool: return w.any_trade, func(on: bool) -> String: return _put(w, "any_trade", on)))
	list.append(BseSandbox.action("Injured players", "Heal the whole league", func() -> String:
		heal(w, w.clubs)
		return "Everybody is healthy."))
	if not w.college:
		var cap := [float(w.user.budget)]
		list.append(BseSandbox.number("Money for every team", func() -> float: return cap[0], func(value: float) -> String:
			cap[0] = value
			for club in w.clubs:
				club.budget = roundi(value)
			return "Every team has $%d M now." % roundi(value), 0, 2000, 5.0))
	return [["League", list]]
