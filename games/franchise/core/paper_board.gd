class_name PaperBoard
extends RefCounted
## What the papers write about the next draft: who the best are, and a guess at the first round. Nothing in here knows or gives
## away more than everybody can see, and it never touches the luck of the league.

const MANY := 50
## How much the mood of a week counts, in points of a player's worth.
const SWING := 1.6

static var _pros := {}


## "on", or why there is no board: "over" when this year's class is gone and the next one isn't known yet.
static func state(w: World) -> String:
	return "over" if people(w).is_empty() else "on"


static func drafting(w: World) -> bool:
	return not w.college and (w.phase == "draft" or w.drafting)


static func final(w: World) -> bool:
	return w.college and w.phase in ["signing", "portal", "camp"] and w.left_year == w.year


## The year in the headline. Baseball drafts in July, so after that the papers write about next year's.
static func year(w: World) -> int:
	if w.college or not Farm.on(w):
		return w.year
	return w.year + 1 if w.drafted == w.year and not w.drafting else w.year


## Everybody the papers write about, the best known first.
static func people(w: World) -> Array[Man]:
	if not w.college:
		return w.prospects.slice(0, 90)
	if not final(w):
		return DraftClass.leavers(w).slice(0, 90)
	# They have left their schools, so only what was written down about them is there.
	var schools := {}
	for club in w.clubs:
		schools[club.city] = club
	var found: Array[Man] = []
	for row: Dictionary in w.left.slice(0, 90):
		found.append(_from_row(row, schools))
	return found


static func _from_row(row: Dictionary, schools: Dictionary) -> Man:
	var man := Man.new()
	for name: String in ["first", "last", "age", "height", "weight", "town", "state", "face", "overall", "school"]:
		man.set(name, row[name])
	man.place = row["position"]
	man.also = row.get("also", "")
	# Only leagues with batting stances have this.
	man.set("stance", row.get("stance", ""))
	man.set("glove", row.get("glove", ""))
	man.set("delivery", row.get("delivery", ""))
	man.hand = row["throws"]
	man.bats = row["bats"]
	man.ratings = (row["ratings"] as Dictionary).duplicate()
	man.year = maxi(Man.CLASSES.find((row["class"] as String).left(2)), 0)
	var sealed := Marshalls.base64_to_utf8(row["sealed"]).split("/")
	man.ceiling = sealed[0].to_float()
	man.doubt = sealed[1].to_float()
	man.club = schools.get(row["school"])
	return man


## The list of the papers, the best first: { thing: Man, place, move, now, who }.
static func board(w: World) -> Array[Dictionary]:
	return BsePress.rank(people(w), func(man: Man) -> float: return w._hype(man) - (14.0 if _small(w, man) else 0.0), func(man: Man) -> int: return hash(man.first + man.last + man.town), w.today / 7, SWING)


## Nobody spends a first pick on these.
static func _small(w: World, man: Man) -> bool:
	return w.sport == Sport.FOOTBALL and man.place in ["K", "P", "FB"] or w.sport == Sport.BASEBALL and man.place in ["RP", "DH"]


## Who picks in the first round, in order. In college these are the clubs of the pro league, which has its own season.
static func clubs(w: World) -> Array[Club]:
	if w.college:
		var far := pros(w.sport)
		far.sort_custom(func(a: Club, b: Club) -> bool: return _lot("%s/%s/%d" % [a.id, w.user.id, w.year]) < _lot("%s/%s/%d" % [b.id, w.user.id, w.year]))
		return far
	var many := w.clubs.size()
	if drafting(w):
		return w.order.duplicate()
	if Farm.on(w) and w.drafted != w.year and w.order.size() == many:
		return w.order.duplicate()
	var order: Array[Club] = w.clubs.duplicate()
	if w.clubs[0].won + w.clubs[0].lost < 3:
		order = Season.by_power(w)
		order.reverse()
	else:
		order.sort_custom(func(a: Club, b: Club) -> bool: return a.share() < b.share() if a.share() != b.share() else a.scored - a.allowed < b.scored - b.allowed)
	return order


## A number drawn from some words. Words that look alike have hashes that are alike, so the hash only seeds the draw.
static func _lot(words: String) -> int:
	return rand_from_seed(hash(words))[0]


static func pros(sport: String) -> Array[Club]:
	if not _pros.has(sport):
		var made: Array[Club] = []
		for one: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/clubs.json"))[sport + "_pro"]["clubs"]:
			var club := Club.new()
			club.id = one["id"]
			club.city = one["city"]
			club.name = one["name"]
			club.primary = Color(str(one["primary"]))
			club.secondary = Color(str(one["secondary"]))
			club.badge = made.size() % 6
			made.append(club)
		_pros[sport] = made
	return (_pros[sport] as Array[Club]).duplicate()


## The first round: { number, club, man, place, why, made }. Picks that were really made in the draft come first.
static func mock(w: World, ranked: Array[Dictionary]) -> Array[Dictionary]:
	var order := clubs(w)
	var rows: Array[Dictionary] = []
	if drafting(w):
		for one: Array in w.picked.slice(maxi(w.picked.size() - order.size(), 0)):
			var club := w.by_id(one[1])
			var man := _find(club, one[2])
			rows.push_front({"number": one[0], "club": club, "man": man, "name": one[3], "plays": one[4], "place": 0, "why": "Picked", "made": true})
		order = order.slice(rows.size())
	var done := rows.size()
	var key := "%s/%d/%d" % [w.edition(), year(w), w.today / 7]
	for pick in BsePress.mock(ranked, order, func(club: Club, man: Man) -> float: return _need(w, club, man), key):
		pick["number"] += done
		var man: Man = pick["row"]["thing"]
		# The board shrinks with every pick, so nobody slides or reaches on the night itself.
		if done > 0:
			pick["row"]["place"] += done
		rows.append({"number": pick["number"], "club": pick["team"], "man": man, "name": man.full(), "plays": man.place, "place": pick["row"]["place"] - done, "why": BsePress.why(pick, Sport.long_name(w.sport, man.place).to_lower()), "made": false})
	return rows


static func _find(club: Club, id: int) -> Man:
	for man: Man in club.men + club.pool:
		if man.id == id:
			return man
	return null


## How much a club lacks somebody like him, as anybody can see from its roster.
static func _need(w: World, club: Club, man: Man) -> float:
	if w.college:
		return rand_from_seed(hash("%s/%s/%d" % [club.id, man.place, w.year]))[0] % 1001 / 1000.0 * 3.4 - 1.6
	var own := club.at(man.place)
	match w.sport:
		Sport.FOOTBALL:
			return clampf((76.0 - own[0].overall if not own.is_empty() else 20.0) * 0.18, -2.5, 4.0)
		Sport.BASKETBALL:
			return clampf((78.0 - own[0].overall) * 0.12, -1.5, 2.0) if not own.is_empty() else 2.0
	# Baseball's picks need years, so nobody drafts for a hole in today's lineup.
	return 0.0


## The story above the list: [headline, text].
static func words(w: World, is_mock: bool, ranked: Array[Dictionary], rows: Array[Dictionary]) -> Array[String]:
	var key := "%s/%d/%d" % [w.edition(), year(w), w.today / 28]
	var sport := w.sport
	if is_mock:
		var first := rows[0]
		var head: String = BsePress.say(key, ["%s to %s at number one", "Our first pick: %s goes to %s", "%s is the pick for %s"]) % [first["name"], first["club"].city]
		if first["made"]:
			head = "%s goes first, to %s" % [first["name"], first["club"].city]
		return [head, _mine(w, ranked, rows)]
	var best: Man = ranked[0]["thing"]
	var lead: float = ranked[0]["now"] - ranked[1]["now"] if ranked.size() > 1 else 0.0
	var head: String = (BsePress.say(key, ["%s stands alone on top", "%s is the name to know"]) if lead > 2.0 else BsePress.say(key, ["%s leads a close race", "%s is first, for now"])) % best.full()
	if drafting(w) and w.pick > 0:
		head = "%s is the best one left" % best.full()
	var parts: Array[String] = []
	var up := _mover(ranked, 1)
	var down := _mover(ranked, -1)
	if not up.is_empty():
		parts.append("Up this week: %s, now %s." % [up["thing"].full(), World.ordinal(up["place"])])
	if not down.is_empty():
		parts.append("Down: %s, now %s." % [down["thing"].full(), World.ordinal(down["place"])])
	if parts.is_empty():
		parts.append("%s, %s, is the first name on everybody's list." % [best.full(), Sport.long_name(sport, best.place).to_lower()])
	if w.college:
		parts.append(_mine(w, ranked, []))
	return [head, " ".join(parts)]


## Who moved the most in one direction among the first thirty.
static func _mover(ranked: Array[Dictionary], way: int) -> Dictionary:
	var best := {}
	for row in ranked.slice(0, 30):
		if int(row["move"]) * way >= 1 and (best.is_empty() or int(row["move"]) * way > int(best["move"]) * way):
			best = row
	return best


## What the user will look for first: his pick, or his own players.
static func _mine(w: World, ranked: Array[Dictionary], rows: Array[Dictionary]) -> String:
	if w.college:
		var own := ranked.slice(0, MANY).filter(func(row: Dictionary) -> bool: return row["thing"].club == w.user)
		if own.is_empty():
			return "None of your players is on our board."
		var goes := rows.filter(func(row: Dictionary) -> bool: return row["man"].club == w.user)
		if not goes.is_empty():
			return "Yours: " + ", ".join(goes.slice(0, 3).map(func(row: Dictionary) -> String: return "%s to %s, %s" % [row["name"], row["club"].city, World.ordinal(row["number"])])) + "."
		if not rows.is_empty():
			return "None of your players goes in our first round."
		return "Yours: " + ", ".join(own.slice(0, 3).map(func(row: Dictionary) -> String: return "%s, %s" % [row["thing"].full(), World.ordinal(row["place"])])) + "."
	for row in rows:
		if row["club"] == w.user:
			return ("You took %s, %s, with pick %d." if row["made"] else "We have you taking %s, %s, with pick %d.") % [row["name"], Sport.long_name(w.sport, row["plays"]).to_lower(), row["number"]]
	return "You have no pick in the first round."
