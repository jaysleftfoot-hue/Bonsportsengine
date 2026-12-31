class_name RecruitDesk
extends BseRecruitHost
## What the recruiting of the engine wants to know about college baseball and football.

const TOPICS := {"playing_time": "Playing time", "winning": "Winning", "money": "Sponsor money", "coach": "Coach's reputation", "stage": "Big games on TV", "home": "Close to home", "campus": "Campus life", "academics": "Academics"}
## Places that no school builds around, so they are never high on a list.
const QUIET: Array[String] = ["K", "P", "FB"]
const COMMON: Array[String] = ["winning", "coach", "stage", "campus", "academics"]
## How much an ordinary recruit cares about each.
const LEAN := {"playing_time": 0.18, "winning": 0.16, "money": 0.15, "coach": 0.12, "stage": 0.12, "home": 0.12, "campus": 0.08, "academics": 0.07}
## Why somebody leaves a school, and what he looks for then.
const REASONS := {"Wants to play more": "playing_time", "Coach left": "coach", "Wants a bigger stage": "stage", "Closer to home": "home", "More sponsor money": "money", "You broke your word": "playing_time"}
const POINTS := {"football": 1000, "baseball": 700}

var w: World
var _men := {}
var _clubs := {}
var _ids: Array = []
var _reach := {}
## By school: what its team looks like next year. Worked out again every week.
var _next := {}


## The desk of a league, with a class that is already there.
static func make(world: World) -> BseRecruiting:
	var desk := RecruitDesk.new()
	desk.w = world
	desk.meet()
	var trail := BseRecruiting.new()
	trail.host = desk
	trail.rng.seed = world.rng.randi()
	return trail


## Learns who is who: after making a class, loading a save or changing the rosters.
func meet() -> void:
	_men.clear()
	for man: Man in w.recruits + w.portal:
		_men[man.id] = man
	for row: Array in w.signed:
		_men[row[0].id] = row[0]
	_clubs.clear()
	_ids.clear()
	var order := w.clubs.duplicate()
	order.sort_custom(func(a: Club, b: Club) -> bool: return a.level < b.level)
	for i in order.size():
		_reach[order[i].id] = i / maxf(order.size() - 1, 1)
	for club in w.clubs:
		_clubs[club.id] = club
		_ids.append(club.id)
	_next.clear()


## The teams have changed, or a week has gone by.
func forget() -> void:
	_next.clear()


func who(one: BseRace) -> Man:
	return _men.get(one.id)


func school(id: String) -> Club:
	return _clubs.get(id)


func schools() -> Array:
	return _ids


func user() -> String:
	return w.user.id


func school_name(school: String) -> String:
	return _clubs[school].city


func region_of(school: String) -> String:
	return _clubs[school].state


func region_name(region: String) -> String:
	return BseStates.full(region)


func near(a: String, b: String) -> float:
	return BseStates.near(a, b)


func reach(school: String) -> float:
	return _reach[school]


func prestige(school: String) -> float:
	return _reach[school] * 99.0


func topics() -> Dictionary:
	return TOPICS


func common() -> Array:
	return COMMON


## What nobody can change about a school, from 30 to 96.
static func _nature(school: String, topic: String) -> float:
	return 30.0 + absi(hash(school + "/" + topic)) % 67


func grade(one: BseRace, school: String, topic: String) -> float:
	var here: Club = _clubs[school]
	var more := Coaches.gives(here, "name" if topic == "coach" else topic) if topic in ["coach", "stage", "campus"] else 0.0
	return _grade(one, school, topic, here) + more + (Coaches.gives(here, "portal") if one and one.from != "" else 0.0)


func _grade(one: BseRace, school: String, topic: String, here: Club) -> float:
	match topic:
		"playing_time":
			var man: Man = _men[one.id]
			var ahead := float(_team(school)["best"].get(one.position, 40.0))
			return clampf(66.0 + (man.overall + (2.0 if one.from == "" else 0.0) - ahead) * 2.6, 8.0, 99.0)
		"winning":
			var share := here.share() if here.won + here.lost > 3 else 0.5
			return clampf(18.0 + _reach[school] * 34.0 + share * 40.0 + (10.0 if here.rank else 0.0), 0.0, 99.0)
		"coach":
			return clampf(_nature(school, topic) * 0.45 + _reach[school] * 34.0 + minf(here.titles * 7.0, 21.0) + here.share() * 14.0, 0.0, 99.0)
		"stage":
			return clampf(14.0 + _reach[school] * 72.0 + (12.0 if here.rank else 0.0), 0.0, 99.0)
		"home":
			return clampf(100.0 - BseStates.miles(one.region, here.state) / 17.0, 5.0, 99.0)
	return _nature(school, topic)


## The same for the screens. How good he is only shows once he is scouted, so until then it goes by what people say.
func seen_grade(one: BseRace, school: String, topic: String) -> float:
	if topic != "playing_time" or known(one) >= 0.85 or one.from != "":
		return w.trail.grade(one, school, topic)
	var fair := clampf(66.0 + (opinion(one) - 3.0 - float(_team(school)["best"].get(one.position, 40.0))) * 2.6, 8.0, 99.0)
	return maxf(fair, 0.95 * float(w.trail.word.get(school, 70.0))) if one.sides.get(school, {}).get("promise", false) else fair


## Who is still there next year: how many, the best at each position, and how much they cost.
func _team(school: String) -> Dictionary:
	if not _next.has(school):
		var here: Club = _clubs[school]
		var mine := {}
		for one: BseRace in w.trail.class_of(school):
			mine[one.id] = true
		var many := {}
		var best := {}
		var pay := 0.0
		var stay := 0
		var last := 2 if w.phase in ["season", "playoffs", "awards"] else 3
		for man in here.men:
			if man.year <= last and not mine.has(man.id):
				stay += 1
				pay += man.pay
				many[man.place] = int(many.get(man.place, 0)) + 1
				var starts := w._starters(man.place)
				# The last man who starts is the one to beat.
				var row: Array = best.get_or_add(man.place, [])
				row.append(man.overall)
				if row.size() > starts:
					row.sort()
					row.pop_front()
		for place: String in best:
			best[place] = float((best[place] as Array).min()) if best[place].size() >= w._starters(place) else 45.0
		_next[school] = {"stay": stay, "many": many, "best": best, "pay": pay, "open": clampi(roundi((Season.limit(w) - stay) * 0.8), 3, 25 if w.sport == Sport.FOOTBALL else 12)}
	return _next[school]


func openings(school: String) -> int:
	return _team(school)["open"]


func need(school: String, position: String) -> float:
	var full: int = Sport.PLACES[w.sport][position][1]
	var there := int(_team(school)["many"].get(position, 0))
	for one: BseRace in w.trail.class_of(school):
		there += int(one.position == position)
	return clampf(float(full - there) / full, -0.5, 1.0) * 26.0


func recruiter(school: String) -> float:
	return clampf(_nature(school, "recruiter") * 0.45 + 30.0 + _reach[school] * 30.0 + Coaches.gives(_clubs[school], "sway") * 240.0, 25.0, 120.0)


func points() -> int:
	return points_of(w.user.id)


func points_of(school: String) -> int:
	return snappedi(roundi(POINTS[w.sport] * (1.0 + Coaches.gives(_clubs[school], "points"))), 5)


func looks() -> int:
	return roundi(POINTS[w.sport] * 0.06 * (1.0 + Coaches.gives(w.user, "looks"))) * 10


func eye() -> float:
	return 1.0 + Coaches.gives(w.user, "scouting")


func roads(school: String) -> float:
	return 1.0 + Coaches.gives(_clubs[school], "roads")


func before_season() -> bool:
	return w.phase == "season" and w.today == 0 and not w.games.is_empty() and not w.games[0]["played"]


func visits() -> int:
	return (24 if w.sport == Sport.FOOTBALL else 14) + roundi(Coaches.gives(w.user, "visits"))


func next_visit() -> int:
	for game in w.games:
		if not game["played"] and game["home"] == w.user:
			return game["day"]
	return -1


func fund(school: String) -> float:
	return maxf(_clubs[school].budget * (1.0 + Coaches.gives(_clubs[school], "money")) - float(_team(school)["pay"]), 0.0)


func opinion(one: BseRace) -> float:
	return w._hype(_men[one.id]) - (12.0 if one.position in QUIET else 0.0)


func truth(one: BseRace) -> float:
	var man: Man = _men[one.id]
	return man.overall * 0.55 + man.ceiling * 0.45 - (12.0 if one.position in QUIET else 0.0)


func known(one: BseRace) -> float:
	return (_men[one.id] as Man).scouted / 100.0


func learn(one: BseRace, share: float) -> void:
	var man: Man = _men[one.id]
	if man.scouted < 100:
		man.scouted = mini(100, man.scouted + ceili(share * 100.0))
		Season.badge(w, man)


func name_of(one: BseRace) -> String:
	return (_men[one.id] as Man).full()


func what_of(one: BseRace) -> String:
	return "%d-star %s" % [one.stars, Sport.long_name(w.sport, one.position).to_lower()]


func tell(text: String, one: BseRace, school: String, mine: bool) -> void:
	if mine:
		w.tell(text)
	w.wire.push_front([w.today, text, one.id, school])
	if w.wire.size() > 60:
		w.wire.pop_back()


func committed(one: BseRace, school: String, _before: String) -> void:
	(_men[one.id] as Man).promised = _clubs.get(school)


func reranked() -> void:
	for one: BseRace in w.trail.races:
		var man: Man = _men[one.id]
		man.rank = one.place
		man.stars = one.stars
	w.recruits.sort_custom(func(a: Man, b: Man) -> bool: return a.rank < b.rank)


# Making a class

## A race for everybody in a list, best first.
func races_of(men: Array[Man], trail: BseRecruiting) -> Array[BseRace]:
	var made: Array[BseRace] = []
	for i in men.size():
		var man := men[i]
		_men[man.id] = man
		var one := BseRace.new()
		one.id = man.id
		one.place = man.rank
		one.stars = man.stars
		one.position = man.place
		one.region = man.state
		one.from = man.club.id if man.club else ""
		var lean := {}
		for topic: String in LEAN:
			lean[topic] = LEAN[topic] * pow(trail.rng.randf_range(0.25, 1.75), 1.6)
		if man.stars >= 4:
			lean["stage"] *= 1.35
			lean["money"] *= 1.35
		if man.club and REASONS.has(man.note):
			lean[REASONS[man.note]] += 0.35
		trail.prepare(one, lean)
		one.asks = maxf(snappedf(w._worth(man), 5.0), 10.0)
		if man.club:
			# He has been through all this once, and has less time.
			one.stage = BseRace.TOP_8
			one.decides = clampf(one.decides, 0.5, 0.95)
		trail.first_likes(one, float(i) / men.size())
		made.append(one)
	# Some grew up together.
	for i in made.size() / 16:
		var one := made[trail.rng.randi_range(0, made.size() - 1)]
		for attempt in 12:
			var other := made[trail.rng.randi_range(0, made.size() - 1)]
			if other != one and other.region == one.region and one.friend == 0 and other.friend == 0:
				one.friend = other.id
				other.friend = one.id
				break
	return made
