class_name BseRecruiting
extends RefCounted
## Recruiting for every college game: finding out who somebody is, winning him over, and holding on to him.
##
## Every school has the same points a week, and what a recruit thinks of a school is worked out the same way for all of them.
## The user gets no hidden help. The luck is its own, so that looking at something never changes anything.

## What can be done for one recruit every week: words, points, how much he likes it, how much he trusts it.
const LEVELS: Array = [["Nothing", 0, 0.0, -1.5], ["Keep in touch", 10, 1.9, 1.5], ["Call every week", 25, 3.9, 3.0], ["All in", 50, 6.0, 4.5]]
## Scouting somebody during the season: words, points a week, how much a week finds out. More points find it out sooner.
const SCOUTING: Array = [["Off", 0, 0.0], ["Glance", 10, 0.08], ["Watch", 25, 0.21], ["All in", 50, 0.45]]
## One look before the season: what it costs from the points for it, and how much it finds out, at once.
const LOOK := 10
const LOOK_SHARE := 0.25
const HOME_VISIT := 40
const CAMPUS_VISIT := 30
## Working a region for the years to come, every week.
const REGION_WORK := 15
const MOST_REGIONS := 3
const BOARD := 40
const VISITORS := 4
## How he decides: words, how long he takes, how hard he is to turn, and how much is luck.
const MANNERS := {
	"steady": ["Thinks it through", 0.0, 1.0, 7.0],
	"loyal": ["His word counts", -0.05, 1.6, 6.0],
	"early": ["Wants it done early", -0.25, 0.9, 7.0],
	"showman": ["Loves the attention", 0.2, 0.7, 10.0],
	"drifter": ["Changes his mind a lot", 0.05, 0.4, 13.0],
}
## What a school is known for on the trail, and how it spends its time: money, home regions, stars, a good eye, stealing.
const HABITS := {
	"balanced": ["A bit of everything", 1.0, 1.0, 1.0, 0.45, 0.35],
	"local": ["Owns its own backyard", 0.7, 2.4, 0.8, 0.5, 0.2],
	"spender": ["Pays whoever it wants", 1.7, 0.6, 1.2, 0.3, 0.5],
	"stars": ["Only chases big names", 1.1, 0.6, 1.8, 0.2, 0.4],
	"finder": ["Finds what others miss", 0.7, 1.0, 0.6, 0.85, 0.2],
	"closer": ["Never stops calling", 1.0, 0.9, 1.0, 0.4, 1.0],
}
const ROADS: Array = [[70, "Pipeline"], [45, "Good name"], [20, "Some contacts"], [0, "Unknown there"]]
const STAR_POINTS: Array[float] = [0.0, 6.0, 16.0, 38.0, 68.0, 100.0]

var host: BseRecruitHost
var rng := RandomNumberGenerator.new()
var races: Array[BseRace] = []
## Weeks so far, and how much of the time is over, 0 to 1.
var week := 0
var time := 0.0
## By school: who said yes, who is chased, sponsor money promised to those who said yes.
var classes := {}
var targets := {}
## These two stay for years. By school: { region: 0 to 100 }, and how much its word is worth, 0 to 100.
var roads := {}
var word := {}
## Regions the user's staff works on, points used up this week, and campus visits left.
var regions: Array = []
var spent := 0
var visits_left := 0
## Points used for looks before the season.
var looked := 0
## The user's staff recruits by itself, the way every other school does.
var staffed := false
## The user has done something himself this year. Until then his staff does the work.
var hands := false
## Playing time that was promised: [player, school].
var promises: Array = []
## The user's classes: { year, place, signed, score }.
var record: Array = []
## How many changed their mind this year.
var flips := 0
## Those who signed before the transfers of this year.
var done: Array[BseRace] = []
var _by_id := {}
var _common := {}
## What the user hears when he wants to recruit before the season.
const CLOSED := "Before the season there is only scouting. This opens in week one."
var _reranked := false
## Time is passing. Outside of that nothing is remembered, so that looking at a page changes nothing.
var _busy := false


# --- A year ---

func open(new_races: Array[BseRace]) -> void:
	races = new_races
	done.clear()
	flips = 0
	hands = false
	week = 0
	time = 0.0
	spent = 0
	looked = 0
	classes.clear()
	targets.clear()
	_reranked = false
	visits_left = host.visits()
	_index()
	for school: String in host.schools():
		_road_start(school)
		if not word.has(school):
			word[school] = 70.0


## More of them in the middle of a year, such as players who want to leave. Who has said yes stays.
func reopen(new_races: Array[BseRace], visits: int) -> void:
	done.append_array(races.filter(func(one: BseRace) -> bool: return one.stage == BseRace.SIGNED))
	races = new_races
	targets.clear()
	week = 0
	time = 0.0
	spent = 0
	visits_left = visits
	_reranked = true
	_index()


func _index() -> void:
	_by_id.clear()
	for one in done + races:
		_by_id[one.id] = one


func race(id: int) -> BseRace:
	return _by_id.get(id)


## Fills in a new race: what he cares about, how he decides, and who he already likes. lean: { topic: weight }.
func prepare(one: BseRace, lean: Dictionary) -> void:
	var total := 0.0
	for key: String in lean:
		total += lean[key]
	for key: String in lean:
		one.cares[key] = lean[key] / total
	one.manner = _draw({"steady": 40, "loyal": 18, "early": 16, "showman": 13, "drifter": 13})
	one.decides = clampf(rng.randfn(0.68, 0.16) + MANNERS[one.manner][1], 0.25, 0.97)
	var order := one.order()
	if rng.randf() < 0.55:
		one.breaker = order[rng.randi_range(0, 2)]
		one.breaker_least = rng.randf_range(38.0, 62.0)


## Schools he already likes: those near him, those with a name where he lives, and big ones if he is good.
func first_likes(one: BseRace, share: float) -> void:
	var all := host.schools()
	for attempt in 26:
		var school: String = all[rng.randi_range(0, all.size() - 1)]
		if school == one.from or one.sides.has(school):
			continue
		var fits := 1.0 - absf(host.reach(school) - (1.0 - share)) * 2.2
		if rng.randf() < fits * 0.4 + road(school, one.region) * 0.005:
			one.side(school)["like"] = rng.randf_range(3.0, 14.0) + road(school, one.region) * 0.09
		if one.sides.size() >= 7:
			break


func _draw(odds: Dictionary) -> String:
	var sum := 0.0
	for key: String in odds:
		sum += odds[key]
	var spot := rng.randf() * sum
	for key: String in odds:
		spot -= odds[key]
		if spot <= 0.0:
			return key
	return odds.keys()[0]


# --- Regions ---

func _road_start(school: String) -> void:
	if roads.has(school):
		return
	roads[school] = {host.region_of(school): 60.0 + host.reach(school) * 25.0}


## How well a school is known in a region, 0 to 100. Its neighbors know it a little.
func road(school: String, region: String) -> float:
	var own: Dictionary = roads.get(school, {})
	return maxf(float(own.get(region, 0.0)), host.near(host.region_of(school), region) * 42.0)


static func road_name(value: float) -> String:
	for step: Array in ROADS:
		if value >= step[0]:
			return step[1]
	return ""


## Whether the user's staff does the work by itself.
func by_staff() -> bool:
	return staffed or not hands


func set_staff(on: bool) -> void:
	staffed = on
	hands = not on


func toggle_region(region: String) -> String:
	hands = true
	if before_season():
		return CLOSED
	if region in regions:
		regions.erase(region)
	elif regions.size() >= MOST_REGIONS:
		return "Your staff can work on %d regions at a time. Drop one first." % MOST_REGIONS
	elif points_left() < REGION_WORK:
		return "That takes %d points a week and you have %d left." % [REGION_WORK, points_left()]
	else:
		regions.append(region)
	return ""


# --- What he thinks of a school ---

func forget() -> void:
	_common.clear()


## 0 to 100 for a topic, with what the school has offered him.
func grade(one: BseRace, school: String, topic: String) -> float:
	var side: Dictionary = one.sides.get(school, {})
	if topic == "money":
		var usual: float = 25.0 + host.reach(school) * 45.0
		var deal: float = side.get("money", 0.0)
		return clampf(maxf(usual, 30.0 + deal / maxf(one.asks, 1.0) * 45.0), 0.0, 100.0) if deal > 0.0 else usual
	if topic == "playing_time":
		var fair := host.grade(one, school, topic)
		# A promise is worth as much as the word of the one who gives it.
		return maxf(fair, 0.95 * float(word.get(school, 70.0))) if side.get("promise", false) else fair
	if topic in host.common():
		var kept: Dictionary = _common.get_or_add(school, {})
		if not kept.has(topic):
			kept[topic] = host.grade(one, school, topic)
		return kept[topic]
	return host.grade(one, school, topic)


## What he thinks of a school altogether, 0 to 100. The best don't look at the smallest schools, whatever they are told.
func appeal(one: BseRace, school: String) -> float:
	# Everything but the deal and the promise changes slowly. The user always sees it as it is today.
	var kept: Array = one.fits.get(school, [])
	if kept.is_empty() or week - kept[0] >= (1 if school == host.user() else 3):
		var total := 0.0
		for topic: String in one.cares:
			if topic != "money":
				total += one.cares[topic] * (host.grade(one, school, topic) if topic == "playing_time" else grade(one, school, topic))
		var wants := 88.0 - 84.0 * float(one.place) / maxf(races.size(), 1.0)
		kept = [week, total, maxf(wants - host.prestige(school) - 10.0, 0.0) * 0.6]
		if _busy:
			one.fits[school] = kept
	var sum: float = kept[1] + float(one.cares.get("money", 0.0)) * grade(one, school, "money")
	if one.sides.has(school) and one.sides[school]["promise"]:
		sum += float(one.cares.get("playing_time", 0.0)) * (grade(one, school, "playing_time") - host.grade(one, school, "playing_time"))
	return clampf(sum - kept[2], 0.0, 100.0)


func breaks(one: BseRace, school: String) -> bool:
	return one.breaker != "" and grade(one, school, one.breaker) < one.breaker_least


## How much draws him to a school when he has to choose.
func pull(one: BseRace, school: String) -> float:
	var side: Dictionary = one.sides[school]
	var total: float = side["like"] + (appeal(one, school) - 50.0) * 0.55 + side["trust"] * 0.18
	total += clampf(side["money"] / maxf(one.asks, 1.0) - 1.0, 0.0, 1.0) * 8.0
	return total - (28.0 if breaks(one, school) else 0.0)


## Who can get him and how likely each is: { school: 0 to 1 }.
func odds(one: BseRace) -> Dictionary:
	var pulls := {}
	var best := -INF
	for school: String in one.sides:
		var side: Dictionary = one.sides[school]
		if side["offer"] and not side["out"] and (one.school == school or room(school) > 0):
			pulls[school] = pull(one, school)
			best = maxf(best, pulls[school])
	var sum := 0.0
	for school: String in pulls:
		pulls[school] = exp((pulls[school] - best) / float(MANNERS[one.manner][3]))
		sum += pulls[school]
	for school: String in pulls:
		pulls[school] /= sum
	return pulls


## The schools he likes, best first.
func leaders(one: BseRace, count := 5) -> Array:
	var all := one.sides.keys().filter(func(school: String) -> bool: return not one.sides[school]["out"] and one.sides[school]["like"] > 1.0 or school == one.school)
	all.sort_custom(func(a: String, b: String) -> bool: return a == one.school or b != one.school and one.sides[a]["like"] > one.sides[b]["like"])
	return all.slice(0, count)


func class_of(school: String) -> Array:
	return classes.get(school, [])


func room(school: String) -> int:
	return host.openings(school) - class_of(school).size()


## Sponsor money that is promised: to those who said yes, and to those who may.
func money_used(school: String) -> float:
	var sum := 0.0
	for one: BseRace in class_of(school):
		sum += one.sides[school]["money"]
	# Other schools only have deals out to those they are after.
	var list: Array = races if school == host.user() else targets.get(school, []).map(race)
	for one: BseRace in list:
		if one and one.is_open() and one.is_in(school):
			sum += one.sides[school]["money"]
	return sum


func money_left(school: String) -> float:
	return host.fund(school) - money_used(school)


## What a week of work gives before luck.
func gain(one: BseRace, school: String, level: int, pitch: String) -> float:
	var fits := clampf(appeal(one, school) / 60.0, 0.25, 1.35)
	var told := 0.7
	if pitch != "":
		# Telling him about something works when he cares about it and it is good.
		told = 0.35 + minf(float(one.cares.get(pitch, 0.0)) / 0.2, 1.7) * grade(one, school, pitch) / 88.0
	return LEVELS[level][2] * told * fits * fits * (0.72 + host.recruiter(school) / 240.0) * (1.0 + road(school, one.region) / 380.0)


func _work(one: BseRace, school: String, level: int, pitch: String, more := 1.0) -> void:
	var side := one.side(school)
	side["like"] = minf(side["like"] + gain(one, school, level, pitch) * more * rng.randf_range(0.72, 1.28), 120.0)
	side["trust"] = clampf(side["trust"] + LEVELS[level][3] * (0.6 + host.recruiter(school) / 150.0), 0.0, 100.0)
	if pitch != "" and one.cares.has(pitch) and level > 1:
		# Told often enough by somebody he trusts, he starts to care about it.
		one.cares[pitch] += 0.0035 * side["trust"] / 50.0
		one.told = true


func _even(one: BseRace) -> void:
	var sum := 0.0
	for key: String in one.cares:
		sum += one.cares[key]
	for key: String in one.cares:
		one.cares[key] /= sum


# --- Every week ---

## now: how much of the time until signing day is over, 0 to 1.
func step(now: float) -> void:
	# A staff that works by itself has used the time before the season too.
	if week == 0 and host.user() != "" and by_staff():
		_staff_looks()
	week += 1
	_open_board()
	time = now
	_busy = true
	forget()
	for one in races:
		if one.stage < BseRace.SIGNED:
			if one.told:
				one.told = false
				_even(one)
			for side: Dictionary in one.sides.values():
				side["like"] *= 0.94
			if rng.randf() < 0.012:
				_new_mind(one)
	for school: String in host.schools():
		if school == host.user() and not by_staff():
			_user_week(school)
		else:
			_school_week(school)
	if not _reranked and time >= 0.5:
		_reranked = true
		rerank()
	for one in races:
		if one.is_open():
			_move(one)
		elif one.stage == BseRace.COMMITTED:
			_second_thoughts(one, 1.0)
	spent = 0
	_busy = false


## The season is on: the staff keeps in touch with everybody on the board until the user has other plans.
func _open_board() -> void:
	for one in races:
		if one.listed:
			one.listed = false
			if one.effort == 0 and not by_staff():
				var had := hands
				set_effort(one, 1)
				hands = had


## Something happens and he starts to care about something else.
func _new_mind(one: BseRace) -> void:
	var topic: String = one.cares.keys()[rng.randi_range(0, one.cares.size() - 1)]
	one.cares[topic] = one.cares[topic] * 1.6 + 0.05
	_even(one)
	if mine(one) and host.known(one) >= 0.5:
		_say(one, "%s talks a lot about something new: %s." % [host.name_of(one), str(host.topics()[topic]).to_lower()], host.user())


## The user's plan at work.
func _user_week(school: String) -> void:
	for one in races:
		if one.stage == BseRace.SIGNED or not one.sides.has(school) and one.effort == 0 and one.scouting == 0:
			continue
		if one.scouting > 0:
			host.learn(one, scouting_gain(one, one.scouting))
		if one.effort > 0 and (one.is_in(school) or one.is_open() and not one.sides.has(school)):
			host.learn(one, 0.018 * one.effort)
			_work(one, school, one.effort, one.pitch, host.warmth())
		elif one.sides.has(school):
			one.sides[school]["trust"] = maxf(one.sides[school]["trust"] - 1.5, 0.0)
	for region: String in regions:
		roads[school][region] = minf(road(school, region) + 0.9 * host.roads(school), 100.0)


static func habit(school: String) -> String:
	return HABITS.keys()[absi(hash(school + "/habit")) % HABITS.size()]


## Another coach at work. He sees what everybody sees, a good eye sees a little more, and he can't be everywhere.
func _school_week(school: String) -> void:
	var how: Array = HABITS[habit(school)]
	var free := room(school)
	var points := host.points_of(school)
	var list: Array = []
	for id: int in targets.get(school, []):
		var one := race(id)
		if one and one.is_open() and one.is_in(school) and one.stage != BseRace.SIGNED:
			list.append(one)
	if school == host.user():
		for one in races:
			if one.effort > 0 and one.is_open() and one.is_in(school) and not one in list:
				list.append(one)
	# Those who said yes hear from him too.
	for one: BseRace in class_of(school):
		if one.stage == BseRace.COMMITTED:
			var level := 2 if one.wavers else 1
			points -= LEVELS[level][1]
			_work(one, school, level, one.order()[0])
	if free <= 0:
		for one: BseRace in list:
			one.sides[school]["money"] = 0.0
		targets[school] = []
		return
	var wanted := mini(free * 3 + 3, 34)
	if list.size() < wanted:
		_look(school, how, list, wanted)
	# The user may have put men on the list himself.
	for one: BseRace in list:
		if not one.sides[school].has("worth"):
			one.sides[school]["worth"] = host.opinion(one)
	var rows := list.map(func(one: BseRace) -> Array: return [one.sides[school]["worth"] + one.sides[school]["like"] * 0.35, one])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	list = rows.map(func(row: Array) -> BseRace: return row[1])
	targets[school] = list.map(func(one: BseRace) -> int: return one.id)
	var own := school == host.user()
	if own:
		for one in races:
			one.effort = 0
			one.scouting = 0
	var money := INF
	for i in list.size():
		var one: BseRace = list[i]
		var side: Dictionary = one.sides[school]
		if i < free * 2 + 1 or one.stage >= BseRace.TOP_5:
			side["offer"] = true
		var level := 3 if i < free and one.stage > BseRace.OPEN or one.stage == BseRace.TOP_3 else (2 if i < free * 2 else 1)
		while level > 0 and LEVELS[level][1] > points:
			level -= 1
		if level == 0:
			break
		points -= LEVELS[level][1]
		if own:
			one.effort = level
			host.learn(one, 0.03 * level)
		# Good recruiters find out what somebody wants to hear.
		var order := one.order()
		_work(one, school, level, order[0 if rng.randf() < host.recruiter(school) / 120.0 else rng.randi_range(1, mini(4, order.size() - 1))])
		if one.stage >= BseRace.TOP_8 and not side["visited"] and points >= CAMPUS_VISIT and rng.randf() < 0.16:
			points -= CAMPUS_VISIT
			_visited(one, school, rng.randf() < 0.35 + host.reach(school) * 0.35, false, 0.0)
		if one.stage >= BseRace.TOP_5 and not side["home"] and points >= HOME_VISIT and rng.randf() < 0.3:
			points -= HOME_VISIT
			side["home"] = true
			_at_home(one, school)
		if one.stage >= BseRace.TOP_5 and not side["promise"] and one.cares.get("playing_time", 0.0) > 0.18 and rng.randf() < 0.12:
			side["promise"] = true
			promises.append([one.id, school])
		if one.stage >= BseRace.TOP_8 and one.cares.get("money", 0.0) * how[1] > 0.05 and rng.randf() < 0.4:
			if money == INF:
				money = money_left(school)
			var bid: float = snappedf(one.asks * rng.randf_range(0.55, 1.05) * how[1], 5.0)
			# In the end somebody who is behind raises.
			if side["money"] > 0.0:
				bid = snappedf(side["money"] * rng.randf_range(1.05, 1.3), 5.0) if one.stage == BseRace.TOP_3 and leaders(one, 1) != [school] else side["money"]
			if bid > side["money"] and bid - side["money"] <= money:
				money -= bid - side["money"]
				if side["money"] > 0.0 and mine(one):
					_say(one, "%s raised its sponsor deal for %s." % [host.school_name(school), host.name_of(one)], school)
				side["money"] = bid


## New names for a coach's list, from about where his school can recruit.
func _look(school: String, how: Array, list: Array, wanted: int) -> void:
	var count := races.size()
	if count == 0:
		return
	var middle := (1.0 - host.reach(school)) * count * (0.96 if how[3] < 1.5 else 0.8)
	var spread := count * (0.10 + time * 0.12)
	var found: Array = []
	var seen := {}
	var chased := {}
	for one: BseRace in list:
		chased[one.position] = int(chased.get(one.position, 0)) + 1
	for attempt in (wanted - list.size()) * 4:
		var one := races[clampi(roundi(rng.randfn(middle, spread)), 0, count - 1)]
		if seen.has(one.id) or one.from == school or one in list:
			continue
		seen[one.id] = true
		if one.stage == BseRace.COMMITTED:
			# Stealing somebody who isn't sure.
			if one.school == school or rng.randf() > how[5] * (0.6 if one.wavers else 0.2) * host.restless():
				continue
		elif one.stage > BseRace.TOP_8 or one.sides.has(school) and one.sides[school]["out"]:
			continue
		var worth: float = lerpf(host.opinion(one), host.truth(one), how[4] * host.recruiter(school) / 99.0) * (0.75 + how[3] * 0.25)
		worth += host.need(school, one.position) + appeal(one, school) * 0.35 + road(school, one.region) * 0.06 * how[2]
		worth -= 5.0 * int(chased.get(one.position, 0))
		chased[one.position] = int(chased.get(one.position, 0)) + 1
		found.append([worth, one])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in found.slice(0, wanted - list.size()):
		var one: BseRace = entry[1]
		var side := one.side(school)
		side["worth"] = entry[0]
		if one.stage == BseRace.COMMITTED:
			side["offer"] = true
			side["out"] = false
			side["like"] = maxf(side["like"], 0.0) + LEVELS[3][2] * 2.0
			if one.school == host.user():
				_say(one, "%s is still calling %s." % [host.school_name(school), host.name_of(one)], school)
			continue
		list.append(one)


# --- From many schools to one ---

func _move(one: BseRace) -> void:
	var near_end := time / one.decides
	if one.next_week:
		decide(one)
		return
	var goal := BseRace.TOP_3 if near_end >= 0.82 else (BseRace.TOP_5 if near_end >= 0.6 else (BseRace.TOP_8 if near_end >= 0.35 else BseRace.OPEN))
	if one.stage < goal:
		_cut(one)
	if one.stage < BseRace.TOP_8:
		return
	var chances := odds(one)
	if chances.is_empty():
		return
	var top: float = chances.values().max()
	if near_end >= 1.0 and one.stage == BseRace.TOP_3 or top > 0.9 and one.stage >= BseRace.TOP_5 and rng.randf() < 0.3:
		one.next_week = true
		if mine(one) or one.place <= 10:
			var close := chances.values().filter(func(chance: float) -> bool: return chance > 0.2).size()
			_say(one, "%s decides next week. %s" % [host.name_of(one), "It's too close to call." if close > 1 and top < 0.6 else "Most people think they know where he goes."], "")


## Only the best of them stay on his list.
func _cut(one: BseRace) -> void:
	var stays: int = [8, 5, 3][one.stage]
	var all: Array = []
	for school: String in one.sides:
		if not one.sides[school]["out"]:
			all.append([pull(one, school) + (18.0 if one.sides[school]["offer"] else 0.0) + rng.randfn(0.0, 3.0), school])
	if all.is_empty() and one.stage > BseRace.OPEN:
		return
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	one.stage += 1
	for i in range(stays, all.size()):
		var side: Dictionary = one.sides[all[i][1]]
		side["out"] = true
		side["money"] = 0.0
	if mine(one) and one.sides.has(host.user()):
		var place := -1
		for i in all.size():
			if all[i][1] == host.user():
				place = i
		if place >= stays:
			one.effort = 0
			one.scouting = 0
			_say(one, "%s cut his list to %d. You aren't on it." % [host.name_of(one), stays], host.user(), true)
		elif place >= 0:
			_say(one, "%s cut his list to %d and you are on it." % [host.name_of(one), stays], host.user())


## He chooses. The one ahead wins most of the time, not always.
func decide(one: BseRace) -> void:
	one.next_week = false
	var chances := odds(one)
	if chances.is_empty():
		return
	var spot := rng.randf()
	var picked: String = chances.keys()[0]
	for school: String in chances:
		picked = school
		spot -= chances[school]
		if spot <= 0.0:
			break
	commit(one, picked, chances[picked])


func commit(one: BseRace, school: String, chance := 1.0) -> void:
	var before := one.school
	var ours := mine(one)
	if before != "":
		flips += 1
		class_of(before).erase(one)
	var side := one.side(school)
	one.school = school
	one.stage = BseRace.COMMITTED
	one.wavers = false
	one.next_week = false
	one.firm = clampf(28.0 + side["trust"] * 0.45 + 14.0 * chance + rng.randfn(0.0, 7.0), 10.0, 95.0)
	classes.get_or_add(school, []).append(one)
	for other: String in one.sides:
		if other != school:
			one.sides[other]["money"] = 0.0
	host.committed(one, school, before)
	var me := host.user()
	var there := host.school_name(school)
	var words := ""
	if before != "":
		words = "%s changes his mind: not %s, but %s!" % [host.name_of(one), host.school_name(before), there]
	elif school == me:
		words = "%s, a %s, says yes to %s!%s" % [host.name_of(one), host.what_of(one), there, " Nobody saw that coming." if chance < 0.25 else ""]
	else:
		words = "%s, a %s, chooses %s%s." % [host.name_of(one), host.what_of(one), there, ". It was that close" if one.sides.has(me) and float(one.sides[me]["like"]) > float(side["like"]) else ""]
	if ours or school == me or before == me or one.stars >= 5:
		_say(one, words, school, ours or school == me or before == me)
	if school != me and one.school != me:
		one.effort = 0
		one.scouting = 0
	elif one.effort > 1:
		one.effort = 1
	# Friends like to play together.
	var friend := race(one.friend)
	if friend and friend.is_open() and friend.from != school and not (friend.sides.has(school) and friend.sides[school]["out"]):
		friend.side(school)["like"] += 15.0
		if mine(friend) or school == me:
			_say(friend, "%s would love to play with %s at %s." % [host.name_of(friend), host.name_of(one), there], school)


## Somebody who said yes still hears from others. He is seen to waver before he goes.
func _second_thoughts(one: BseRace, more: float) -> void:
	var own := pull(one, one.school)
	var best := ""
	var most := -INF
	for school: String in one.sides:
		var side: Dictionary = one.sides[school]
		if school != one.school and side["offer"] and not side["out"] and room(school) > 0:
			var there := pull(one, school)
			if there > most:
				most = there
				best = school
	if best == "":
		one.wavers = false
		return
	var stays := one.firm * 0.22 * float(MANNERS[one.manner][2]) / host.restless()
	var risk := clampf((most - own - stays + 12.0) / 70.0, 0.0, 0.3) * more
	if risk < 0.03:
		one.wavers = false
	elif not one.wavers:
		one.wavers = true
		if one.school == host.user():
			_say(one, "%s isn't so sure any more. He talks to %s." % [host.name_of(one), host.school_name(best)], best)
	elif rng.randf() < risk:
		commit(one, best, 0.5)


# --- What the user does ---

func mine(one: BseRace) -> bool:
	var me := host.user()
	return me != "" and (one.effort > 0 or one.scouting > 0 or one.listed or one.school == me or one.is_open() and one.is_in(me) and (one.sides[me]["offer"] or one.sides[me]["visit"] >= 0))


func board() -> Array:
	return races.filter(func(one: BseRace) -> bool: return mine(one) and one.stage < BseRace.SIGNED)


func points_used() -> int:
	var sum := spent + regions.size() * REGION_WORK
	for one in races:
		if one.stage < BseRace.SIGNED:
			sum += LEVELS[one.effort][1] + SCOUTING[one.scouting][1]
	return sum


func points_left() -> int:
	return host.points() - points_used()


## All of these return what is wrong, or "".
func set_effort(one: BseRace, level: int) -> String:
	hands = true
	if level > 0 and before_season():
		return CLOSED
	var me := host.user()
	if level > 0 and (one.sides.has(me) and one.sides[me]["out"]):
		return "He has cut you from his list."
	if level > 0 and one.stage == BseRace.SIGNED:
		return "He has signed."
	if level > 0 and one.from == me:
		return "He wants to leave your school."
	if level > 0 and one.effort == 0 and not mine(one) and board().size() >= BOARD:
		return "Your board is full. It has room for %d." % BOARD
	if LEVELS[level][1] - LEVELS[one.effort][1] > points_left():
		return "That takes %d more points a week and you have %d left." % [LEVELS[level][1] - LEVELS[one.effort][1], points_left()]
	one.effort = level
	if level > 0:
		one.side(me)
	return ""


## On the board or off it. Before the season that's only a name on a list, later the staff keeps in touch with him.
func put(one: BseRace, on: bool) -> String:
	if not before_season():
		if not on:
			one.scouting = 0
		return set_effort(one, 1 if on else 0)
	hands = true
	if on and not one.listed and board().size() >= BOARD:
		return "Your board is full. It has room for %d." % BOARD
	if on and one.from == host.user():
		return "He wants to leave your school."
	one.listed = on
	return ""


## Whether the season hasn't begun, so that a look shows something at once.
func before_season() -> bool:
	return week == 0 and host.before_season()


func looks_left() -> int:
	return maxi(host.looks() - looked, 0) if before_season() else 0


## One look before the season. Some of what there is to know about him comes out right away.
func look(one: BseRace) -> String:
	if not before_season():
		return "The season is on. Now scouting takes points every week."
	if host.known(one) >= 1.0:
		return "You know all there is to know about him."
	if looks_left() < LOOK:
		return "Your scouting points are used up. Once the season starts, you can scout week by week."
	hands = true
	looked += LOOK
	host.learn(one, LOOK_SHARE)
	return ""


## How much a week of scouting finds out about him. A good name where he lives helps.
func scouting_gain(one: BseRace, level: int) -> float:
	return SCOUTING[level][2] * host.eye() * (1.0 + road(host.user(), one.region) / 200.0)


## Weeks until everything about him is known, or 0 when nobody watches him.
func scouting_weeks(one: BseRace, level: int) -> int:
	return ceili((1.0 - host.known(one)) / scouting_gain(one, level) - 0.001) if level > 0 else 0


func set_scouting(one: BseRace, level: int) -> String:
	hands = true
	if level > 0 and before_season():
		return "Before the season a look shows it at once. Weekly scouting starts with the first week."
	var more: int = SCOUTING[level][1] - SCOUTING[one.scouting][1]
	if more > points_left():
		return "That takes %d more points a week and you have %d left." % [more, points_left()]
	if level > 0 and host.known(one) >= 1.0:
		return "You know all there is to know about him."
	one.scouting = level
	return ""


## What is known of a list of things about somebody. It comes out one by one, in an order of his own.
static func uncovered(id: int, known: float, things: Array) -> Array:
	var order := things.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool: return hash("%d/%s" % [id, a]) < hash("%d/%s" % [id, b]))
	return order.slice(0, floori(clampf(known, 0.0, 1.0) * things.size() + 0.001))


## The staff looks at those it wants most, twice each, as far as the points go.
func _staff_looks() -> void:
	var me := host.user()
	if room(me) <= 0:
		return
	var list := board()
	if list.is_empty():
		var middle := int((1.0 - host.reach(me)) * races.size())
		list = races.slice(clampi(middle - 40, 0, races.size()), clampi(middle + 40, 0, races.size()))
	list.sort_custom(func(a: BseRace, b: BseRace) -> bool: return a.place < b.place)
	for one: BseRace in list:
		for turn in 2:
			if host.looks() - looked >= LOOK and host.known(one) < 1.0:
				looked += LOOK
				host.learn(one, LOOK_SHARE)


func offer(one: BseRace) -> String:
	hands = true
	if before_season():
		return CLOSED
	var me := host.user()
	if one.stage == BseRace.SIGNED:
		return "He has signed."
	if one.from == me:
		return "He wants to leave your school."
	if one.is_in(me) and one.sides[me]["offer"]:
		if one.school == me:
			return "He has said yes to you."
		one.sides[me]["offer"] = false
		one.sides[me]["money"] = 0.0
		one.sides[me]["trust"] = maxf(one.sides[me]["trust"] - 30.0, 0.0)
		return ""
	if one.sides.has(me) and one.sides[me]["out"]:
		return "He has cut you from his list."
	if room(me) <= 0:
		return "You have no free places for next year."
	var side := one.side(me)
	side["offer"] = true
	if not side.get("asked", false):
		side["asked"] = true
		# The first schools that offer are remembered.
		var others := one.sides.values().filter(func(other: Dictionary) -> bool: return other["offer"]).size() - 1
		side["like"] += maxf(6.0 - others, 2.0)
	return ""


## Thousands a year. It counts against the fund until he goes somewhere else.
func set_money(one: BseRace, thousands: float) -> String:
	hands = true
	if before_season():
		return CLOSED
	var me := host.user()
	if not one.is_in(me) or not one.sides[me]["offer"]:
		return "Offer him a scholarship first."
	if one.stage >= BseRace.COMMITTED and thousands < one.sides[me]["money"]:
		return "He said yes to that deal."
	if thousands - one.sides[me]["money"] > money_left(me):
		return "You have $%d K of sponsor money left." % maxi(roundi(money_left(me)), 0)
	one.sides[me]["money"] = maxf(thousands, 0.0)
	return ""


func promise(one: BseRace) -> String:
	hands = true
	if before_season():
		return CLOSED
	var me := host.user()
	if not one.is_in(me) or not one.sides[me]["offer"]:
		return "Offer him a scholarship first."
	if one.sides[me]["promise"]:
		return "You have promised it already."
	one.sides[me]["promise"] = true
	promises.append([one.id, me])
	return ""


func home_visit(one: BseRace) -> String:
	hands = true
	if before_season():
		return CLOSED
	var me := host.user()
	if one.stage == BseRace.SIGNED or one.sides.has(me) and one.sides[me]["out"]:
		return "It's too late for that."
	if one.from == me:
		return "He wants to leave your school."
	if one.side(me)["home"]:
		return "You have been to his home."
	if points_left() < HOME_VISIT:
		return "That takes %d points and you have %d left this week." % [HOME_VISIT, points_left()]
	spent += HOME_VISIT
	one.side(me)["home"] = true
	_at_home(one, me)
	host.learn(one, 0.12)
	_say(one, "You sat at the kitchen table of %s's family." % host.name_of(one), me)
	return ""


func _at_home(one: BseRace, school: String) -> void:
	var side := one.side(school)
	side["trust"] = minf(side["trust"] + 9.0 + host.recruiter(school) * 0.09, 100.0)
	side["like"] += 5.0 * clampf(appeal(one, school) / 60.0, 0.3, 1.3)


## A visit to campus on the day of a home game.
func invite(one: BseRace, day: int) -> String:
	hands = true
	if before_season():
		return CLOSED
	var me := host.user()
	if one.stage == BseRace.SIGNED or one.sides.has(me) and one.sides[me]["out"]:
		return "It's too late for that."
	if one.from == me:
		return "He wants to leave your school."
	var side := one.side(me)
	if side["visited"] or side["visit"] >= 0:
		return "He has been invited already."
	if visits_left <= 0:
		return "You have no campus visits left this year."
	if guests(day).size() >= VISITORS:
		return "You have %d guests that day. That's all your staff can look after." % VISITORS
	if points_left() < CAMPUS_VISIT:
		return "That takes %d points and you have %d left this week." % [CAMPUS_VISIT, points_left()]
	spent += CAMPUS_VISIT
	visits_left -= 1
	side["visit"] = day
	return ""


func guests(day: int) -> Array:
	return races.filter(func(one: BseRace) -> bool: return one.sides.has(host.user()) and one.sides[host.user()]["visit"] == day)


## The user's home game of a day is over.
func game_over(day: int, won: bool, big: bool) -> void:
	var here := guests(day)
	for one: BseRace in here:
		one.sides[host.user()]["visit"] = -1
		var company := 0.0
		for other: BseRace in here:
			if other != one:
				# Two for the same place look at each other. Others make friends.
				company += -4.0 if other.position == one.position else 2.0
		_visited(one, host.user(), won, big, company)
		host.learn(one, 0.18)
		_say(one, "%s was on campus and saw a %s%s." % [host.name_of(one), "win" if won else "loss", " in a big game" if big else ""], host.user())


func _visited(one: BseRace, school: String, won: bool, big: bool, company: float) -> void:
	var side := one.side(school)
	side["visited"] = true
	var worth := (15.0 if won else 7.0) + (4.0 if big else 0.0) + company
	side["like"] += maxf(worth, 0.0) * clampf(appeal(one, school) / 60.0, 0.3, 1.3)
	side["trust"] = minf(side["trust"] + 9.0, 100.0)


func _say(one: BseRace, text: String, school: String, ours := false) -> void:
	one.story.append([week, text])
	if one.story.size() > 12:
		one.story.pop_front()
	host.tell(text, one, school, ours or mine(one))


# --- The staff's help ---

## Puts men on the board this school can get and needs. 0 for as many as a staff would chase.
func fill_board(many := 0) -> void:
	var me := host.user()
	if me == "" or room(me) <= 0:
		return
	if many == 0:
		many = mini(room(me) * 3 + 3, 34) + class_of(me).size()
	var count := races.size()
	var middle := int((1.0 - host.reach(me)) * count)
	var found: Array = []
	for i in range(clampi(middle - count / 6, 0, count), clampi(middle + count / 7, 0, count)):
		var one := races[i]
		if one.stage <= BseRace.TOP_8 and one.from != me and not mine(one) and not (one.sides.has(me) and one.sides[me]["out"]):
			found.append([host.opinion(one) + appeal(one, me) * 0.6 + host.need(me, one.position) * 1.5 + float(one.sides.get(me, {}).get("like", 0.0)) * 0.5, one])
	var chased := {}
	for one: BseRace in board():
		chased[one.position] = int(chased.get(one.position, 0)) + 1
	var full := board().size()
	while full < many and not found.is_empty():
		# Not everybody for the same place.
		var top := 0
		var most := -INF
		for i in found.size():
			var worth: float = found[i][0] - 7.0 * int(chased.get(found[i][1].position, 0))
			if worth > most:
				most = worth
				top = i
		var one: BseRace = found.pop_at(top)[1]
		if put(one, true) != "":
			break
		chased[one.position] = int(chased.get(one.position, 0)) + 1
		full += 1
	share_out(false)


## Spends the week the way the staff would: offers, a pitch he wants to hear, and most of the time for those who can be won.
## with_looks: whether the staff may use the points for scouting before the season, too.
func share_out(with_looks := true) -> void:
	if before_season():
		if with_looks:
			_staff_looks()
		return
	var me := host.user()
	var list := board()
	for one: BseRace in list:
		one.effort = mini(one.effort, 1) if one.is_in(me) else 0
		one.scouting = 0
	list = list.filter(func(one: BseRace) -> bool: return one.is_in(me) or one.is_open() and not one.sides.has(me))
	list.sort_custom(func(a: BseRace, b: BseRace) -> bool: return _hope(a) > _hope(b))
	var free := room(me)
	for i in list.size():
		var one: BseRace = list[i]
		var best := seen_cares(one)
		best.sort_custom(func(a: String, b: String) -> bool: return one.cares[a] * grade(one, me, a) > one.cares[b] * grade(one, me, b))
		one.pitch = best[0] if not best.is_empty() else ""
		if one.is_open() and i < free * 2 and not one.side(me)["offer"]:
			offer(one)
		if one.effort == 0:
			set_effort(one, 1)
	# From the top of the list, as far as the points go.
	for i in list.size():
		var one: BseRace = list[i]
		var level := 1
		if one.wavers or one.is_open() and i < free * 2:
			level = 3 if one.stage == BseRace.TOP_3 or i < free and one.stage > BseRace.OPEN else 2
		while level > one.effort and set_effort(one, level) != "":
			level -= 1
	for one: BseRace in list.slice(0, 6):
		if host.known(one) < 0.5:
			set_scouting(one, 2)
	# The visits, for those who are close to choosing. Deals and promises are for the user to make.
	for one: BseRace in list:
		if one.is_open() and one.stage >= BseRace.TOP_5 and one.sides[me]["offer"]:
			if not one.sides[me]["home"]:
				home_visit(one)
			if host.next_visit() >= 0:
				invite(one, host.next_visit())


func _hope(one: BseRace) -> float:
	var side := one.side(host.user())
	return side["like"] + host.opinion(one) * 0.7 + appeal(one, host.user()) * 0.3 + host.need(host.user(), one.position) * 0.4 + (12.0 if one.stage >= BseRace.TOP_5 else 0.0)


# --- What the user knows ---

## The topics he has found out about, the most important first.
func seen_cares(one: BseRace) -> Array:
	var known := host.known(one)
	return one.order().slice(0, 0 if known < 0.2 else (1 if known < 0.35 else (2 if known < 0.5 else (3 if known < 0.65 else (5 if known < 0.85 else 99)))))


func knows_breaker(one: BseRace) -> bool:
	return host.known(one) >= 0.5


func knows_manner(one: BseRace) -> bool:
	return host.known(one) >= 0.35


func knows_price(one: BseRace) -> bool:
	return host.known(one) >= 0.3


## What insiders expect, once the user knows him well enough to ask them. In steps of five percent.
func forecast(one: BseRace, school: String) -> int:
	return roundi(float(odds(one).get(school, 0.0)) * 20.0) * 5 if host.known(one) >= 0.5 and one.stage > BseRace.OPEN else -1


## One line on where the user stands.
func outlook(one: BseRace) -> String:
	var me := host.user()
	if one.school == me:
		return "Signed" if one.stage == BseRace.SIGNED else ("He wavers" if one.wavers else "He said yes")
	if one.school != "":
		return "Lost to %s" % host.school_name(one.school)
	if not one.sides.has(me):
		return "On your board" if one.listed and before_season() else "Not talking yet"
	if one.sides[me]["out"]:
		return "He cut you"
	if not one.sides[me]["offer"]:
		return ("On your board" if one.listed else "Not on your board") if before_season() else "No offer yet"
	if breaks(one, me) and knows_breaker(one):
		return "Something is in the way"
	var first := leaders(one, 2)
	if first.is_empty():
		return "Wide open"
	var own: float = one.sides[me]["like"]
	if first[0] == me:
		return "You lead" if first.size() < 2 or own > one.sides[first[1]]["like"] + 8.0 else "Barely ahead"
	return "Right behind" if own > one.sides[first[0]]["like"] - 8.0 else "Far behind"


# --- The end of a year ---

## Signing day: whoever hasn't chosen does it now, some change their mind at the last minute, and then it's final.
func signing_day() -> void:
	time = 1.0
	forget()
	for one in races:
		if one.is_open():
			for school: String in one.sides:
				if one.is_in(school) and school in host.schools() and school != host.user() and one.id in targets.get(school, []):
					one.sides[school]["offer"] = true
			decide(one)
	for one in races:
		if one.stage == BseRace.COMMITTED:
			_second_thoughts(one, 1.6)
	for one in races:
		if one.stage == BseRace.COMMITTED:
			one.stage = BseRace.SIGNED


## The staffs take who is left where they still have places. least: places they leave free.
func sign_the_rest(least := 0) -> void:
	var order := host.schools().filter(func(school: String) -> bool: return school != host.user() or by_staff())
	order.sort_custom(func(a: String, b: String) -> bool: return host.reach(a) > host.reach(b))
	var left := races.filter(func(one: BseRace) -> bool: return one.is_open())
	for turn in 30:
		var some := false
		for school: String in order:
			if room(school) <= least or left.is_empty():
				continue
			var from := int((1.0 - host.reach(school)) * left.size() * 0.75)
			var best: BseRace = null
			var most := -INF
			for i in range(from, mini(from + 45, left.size())):
				var one: BseRace = left[i]
				if one.from != school:
					var worth := host.opinion(one) + host.need(school, one.position)
					if worth > most:
						most = worth
						best = one
			if best:
				some = true
				left.erase(best)
				commit(best, school)
				best.stage = BseRace.SIGNED
		if not some:
			break


## The best class first: [school, points, how many].
func class_ranking() -> Array:
	var all: Array = []
	for school: String in classes:
		var values: Array = class_of(school).map(func(one: BseRace) -> float: return STAR_POINTS[clampi(one.stars, 0, 5)] + maxf(20.0 - one.place * 0.2, 0.0))
		values.sort()
		values.reverse()
		var sum := 0.0
		for i in values.size():
			sum += values[i] * pow(0.93, i)
		all.append([school, sum, values.size()])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return all


func class_place(school: String) -> int:
	var all := class_ranking()
	for i in all.size():
		if all[i][0] == school:
			return i + 1
	return 0


## What stays for the next years: names in the regions, and the user's class.
func close_year(year: int) -> void:
	for school: String in host.schools():
		var own: Dictionary = roads.get_or_add(school, {})
		for region: String in own.keys():
			own[region] *= 0.88
			if own[region] < 4.0:
				own.erase(region)
		for one: BseRace in class_of(school):
			own[one.region] = minf(float(own.get(one.region, 0.0)) + (5.0 + one.stars * 2.0) * host.roads(school), 100.0)
		var home := host.region_of(school)
		own[home] = maxf(float(own.get(home, 0.0)), 50.0 + host.reach(school) * 20.0)
		word[school] = lerpf(float(word.get(school, 70.0)), 70.0, 0.15)
	var me := host.user()
	if me != "":
		record.push_front({"year": year, "place": class_place(me), "signed": class_of(me).size(), "stars": class_of(me).map(func(one: BseRace) -> int: return one.stars)})
	promises = promises.filter(func(entry: Array) -> bool: return class_of(entry[1]).any(func(one: BseRace) -> bool: return one.id == entry[0]))


## A year later: did he play? played: Callable(player id, school) that returns true, false, or null when he is gone.
## Returns the players who were lied to.
func check_promises(played: Callable) -> Array:
	var angry: Array = []
	# What was said to this year's recruits is for next year.
	var later := promises.filter(func(entry: Array) -> bool: return _by_id.has(entry[0]))
	for entry: Array in promises:
		if entry in later:
			continue
		var did: Variant = played.call(entry[0], entry[1])
		if did == null:
			continue
		if did:
			word[entry[1]] = minf(float(word[entry[1]]) + 4.0, 100.0)
		else:
			word[entry[1]] = maxf(float(word[entry[1]]) - 14.0, 10.0)
			angry.append(entry[0])
	promises = later
	return angry


## The services look again in the middle of the year. The sport gives new places and stars; here it's only told.
func rerank() -> void:
	var before := {}
	for one in races:
		before[one.id] = [one.place, one.stars]
	host_rerank()
	host.reranked()
	for one in races:
		var moved: int = before[one.id][0] - one.place
		if one.stars != before[one.id][1] and mine(one):
			_say(one, "%s is a %d-star now, %s from %d." % [host.name_of(one), one.stars, "up" if one.stars > before[one.id][1] else "down", before[one.id][1]], "")
		elif one.place <= 25 and moved > 40:
			_say(one, "%s is the riser of the year: from number %d to number %d." % [host.name_of(one), before[one.id][0], one.place], "")


## Places by opinion, best first. The stars go with the places: as many of each as before.
func host_rerank() -> void:
	var stars: Array = races.filter(func(one: BseRace) -> bool: return one.from == "").map(func(one: BseRace) -> int: return one.stars)
	stars.sort()
	stars.reverse()
	var worth := {}
	for one in races:
		worth[one] = lerpf(host.opinion(one), host.truth(one), 0.4)
	races.sort_custom(func(a: BseRace, b: BseRace) -> bool: return worth[a] > worth[b])
	var at := 0
	for i in races.size():
		races[i].place = i + 1
		if races[i].from == "":
			races[i].stars = stars[at]
			at += 1


# --- Saving ---

func to_dict() -> Dictionary:
	return {"dice": [str(rng.seed), str(rng.state)], "week": week, "time": time, "roads": roads, "word": word, "regions": regions, "spent": spent, "looked": looked, "visits_left": visits_left, "promises": promises, "record": record, "reranked": _reranked, "staffed": staffed, "hands": hands, "flips": flips, "targets": targets, "classes": _class_ids(), "races": races.map(func(one: BseRace) -> Dictionary: return one.to_dict()), "done": done.map(func(one: BseRace) -> Dictionary: return one.to_dict())}


func _class_ids() -> Dictionary:
	var ids := {}
	for school: String in classes:
		ids[school] = class_of(school).map(func(one: BseRace) -> int: return one.id)
	return ids


static func from_dict(data: Dictionary, new_host: BseRecruitHost) -> BseRecruiting:
	var made := BseRecruiting.new()
	made.host = new_host
	made.rng.seed = int(data["dice"][0])
	made.rng.state = int(data["dice"][1])
	for key: String in ["week", "spent", "visits_left", "flips"]:
		made.set(key, int(data[key]))
	made.looked = int(data.get("looked", 0))
	for key: String in ["time", "roads", "word", "regions", "record"]:
		made.set(key, data[key])
	for one: Dictionary in made.record:
		for key: String in ["year", "place", "signed"]:
			one[key] = int(one[key])
		one["stars"] = (one["stars"] as Array).map(func(many: Variant) -> int: return int(many))
	made._reranked = data["reranked"]
	made.staffed = data["staffed"]
	made.hands = data["hands"]
	made.promises = (data["promises"] as Array).map(func(entry: Array) -> Array: return [int(entry[0]), entry[1]])
	for school: String in data["targets"]:
		made.targets[school] = (data["targets"][school] as Array).map(func(id: Variant) -> int: return int(id))
	for list: String in ["done", "races"]:
		for entry: Dictionary in data[list]:
			var one := BseRace.from_dict(entry)
			(made.done if list == "done" else made.races).append(one)
	made._index()
	for school: String in data.get("classes", {}):
		made.classes[school] = (data["classes"][school] as Array).map(func(id: Variant) -> BseRace: return made.race(int(id)))
	return made
