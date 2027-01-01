class_name FarmRules
extends RefCounted
## The paper side of the minor leagues: the 40-man list, options, waivers, the injured list, the Rule 5 draft and
## young players signed abroad. The games and the learning are in Farm.

const FORTY := 40
## Days in the big leagues that make a year of service, and what five, six and three years of it mean.
const YEAR := 172
const CONSENT := 5 * YEAR
const FREE := 6 * YEAR
const PAID := 3 * YEAR
## Days a claim may wait, and how long an optioned man stays down.
const WAIT := 5
const STAY := {"SP": 15, "RP": 15}
const BONUS := 6.0
const ABROAD := 120
const MOVES := 5
## Chances of the first pick for the eighteen clubs that missed the playoffs, the worst first.
const LOTTERY: Array[float] = [16.5, 16.5, 16.5, 13.2, 10.0, 7.5, 5.5, 3.9, 2.7, 1.8, 1.4, 1.1, 0.9, 0.8, 0.6, 0.5, 0.4, 0.2]


static func forty(club: Club) -> int:
	var many := 0
	for man in club.men:
		many += int(man.listed != 60)
	for man in club.pool:
		many += int(man.forty)
	return many


## Those who can play tonight: everybody but the injured list.
static func active(club: Club) -> int:
	var many := 0
	for man in club.men:
		many += int(man.listed == 0)
	return many


## Option years he has left.
static func options_left(man: Man) -> int:
	return maxi(3 - man.options, 0)


## Why he can't be sent down without waivers, or "".
static func stuck(man: Man) -> String:
	if man.loan != "":
		return "He came in the Rule 5 draft and has to stay with the big club all season."
	if man.service >= CONSENT:
		return "He has played five years in the big leagues and may say no to the minors."
	if man.options >= 3 and man.down < 20:
		return "He has no options left."
	return "He has been sent down %d times this season already." % MOVES if man.moves >= MOVES else ""


static func service_text(man: Man) -> String:
	return "%d year%s, %d days" % [man.service / YEAR, "" if man.service / YEAR == 1 else "s", man.service % YEAR]


## When he has to be protected from the Rule 5 draft: his fifth draft after signing at 18 or younger, else the fourth.
static func exposed(man: Man) -> bool:
	return man.farm > 0 and not man.forty and man.seasons >= (5 if man.signed_at <= 18 else 4)


# Moves

static func add_forty(w: World, man: Man) -> String:
	if man.forty:
		return "%s is on the 40-man list already." % man.full()
	if forty(man.club) >= FORTY:
		return "Your 40-man list is full. Take somebody off it first."
	man.forty = true
	return "%s is on your 40-man list now. No other club can take him." % man.full()


## To the farm clubs. A man out of options has to go through waivers.
static func option(w: World, man: Man) -> String:
	var why := stuck(man)
	if why != "":
		return why + " Put him on waivers, or trade him."
	var club := man.club
	_off(club, man)
	man.forty = true
	man.farm = 1
	man.listed = 0
	man.since = w.today
	man.moves += 1
	club.pool.append(man)
	club.refresh()
	return "%s goes down to %s. %d option year%s left after this one." % [man.full(), Farm.team(w, club, 1).full(), maxi(2 - man.options + int(man.down >= 20), 0), "" if maxi(2 - man.options + int(man.down >= 20), 0) == 1 else "s"]


static func call_up(w: World, man: Man) -> String:
	var club := man.club
	var playing := w.phase in ["season", "playoffs"]
	if playing and active(club) >= Season.limit(w):
		return "You have %d players already. Send somebody down first." % Season.limit(w)
	if not man.forty and forty(club) >= FORTY:
		return "He isn't on your 40-man list, and it is full. Take somebody off it first."
	var stay: int = STAY.get(man.place, 10)
	if playing and man.forty and w.today - man.since < stay and not club.men.any(func(one: Man) -> bool: return one.listed > 0):
		return "He was sent down %d days ago and has to stay there for %d." % [w.today - man.since, stay]
	if playing and man.weeks_out > 0:
		return "%s is hurt." % man.full()
	raise(w, man)
	return "%s joins the big club." % man.full()


static func raise(w: World, man: Man) -> void:
	var club := man.club
	club.pool.erase(man)
	man.farm = 0
	man.forty = true
	man.kept = false
	man.listed = 0
	if man.service == 0:
		man.years = 6
	man.years = maxi(man.years, 1)
	man.pay = maxf(man.pay, 0.8)
	club.men.append(man)
	man.number = w.free_number(club, man)
	club.refresh()


static func _off(club: Club, man: Man) -> void:
	club.men.erase(man)
	club.pool.erase(man)
	man.farm = 0


## Off the 40-man list: for five days every other club may take him.
static func designate(w: World, man: Man) -> String:
	var club := man.club
	_off(club, man)
	man.forty = false
	man.listed = 0
	man.kept = false
	w.waivers.append([man, club, w.today, false])
	club.refresh()
	if not w.phase in ["season", "playoffs"]:
		wire(w, true)
		return "%s goes through waivers: %s" % [man.full(), "he is now with %s." % man.club.full() if man.club and man.club != club else ("nobody takes him, so he stays in your farm clubs." if man.club else "nobody takes him, and he leaves as a free agent.")]
	return "%s is on waivers. The other clubs have %d days to take him." % [man.full(), WAIT]


static func to_list(w: World, man: Man) -> String:
	if man.weeks_out <= 0:
		return "%s isn't hurt." % man.full()
	man.listed = 60 if man.weeks_out >= 9 else 10
	return "%s is on the %d-day injured list.%s" % [man.full(), man.listed, " He doesn't count on your 40-man list while he is there." if man.listed == 60 else " His place on the team is free."]


static func activate(w: World, man: Man) -> String:
	if man.weeks_out > 0:
		return "%s is out for %d more week%s." % [man.full(), man.weeks_out, "" if man.weeks_out == 1 else "s"]
	if active(man.club) >= Season.limit(w):
		return "You have %d players already. Send somebody down first." % Season.limit(w)
	if man.listed == 60 and forty(man.club) >= FORTY:
		return "Your 40-man list is full. Take somebody off it first."
	man.listed = 0
	return "%s is back from the injured list." % man.full()


# Waivers

## Waivers that have run out, and clubs at work abroad.
static func wire(w: World, all := false) -> void:
	for row: Array in w.waivers.duplicate():
		if all or w.today - int(row[2]) >= WAIT:
			w.waivers.erase(row)
			_cleared(w, row)
	if all or w.phase != "season" or w.abroad.is_empty():
		return
	for i in w.clubs.size():
		if i % 7 == w.today % 7 and w.clubs[i] != w.user and w.rng.randf() < 0.24:
			var best: Man = null
			var top := -1e9
			for man: Man in w.abroad.slice(0, 40):
				if man.pay > w.clubs[i].bonus:
					continue
				var much := w._hype(man) - man.doubt * 0.5 * clampf(Coaches.gives(w.clubs[i], "scouting"), 0.0, 0.8) + w.rng.randfn(0, 2.5)
				if much > top:
					top = much
					best = man
			if best:
				_sign_abroad(w, w.clubs[i], best)


static func _cleared(w: World, row: Array) -> void:
	var man: Man = row[0]
	var from: Club = row[1]
	var turn := w.clubs.filter(func(club: Club) -> bool: return club != from)
	# The worst record first, his own league before the other.
	turn.sort_custom(func(a: Club, b: Club) -> bool: return a.share() + (10.0 if a.group != from.group else 0.0) < b.share() + (10.0 if b.group != from.group else 0.0))
	for club: Club in turn:
		if forty(club) >= FORTY or club.payroll() + man.pay > club.budget:
			if club == w.user and row[3]:
				w.tell("You couldn't take %s: no room on your 40-man list or in your budget." % man.full())
			continue
		var wants: bool = row[3]
		if club != w.user:
			var own := club.at(man.place)
			var many: int = Sport.PLACES[w.sport][man.place][0]
			wants = (own.size() < many or man.overall >= own[mini(many, own.size()) - 1].overall + 2 or man.age <= 25 and Farm.value(man) >= 72) and w.rng.randf() < 0.75
		if not wants:
			continue
		_give(w, man, club)
		if club == w.user or from == w.user:
			w.tell("%s takes %s on waivers." % ["Your club" if club == w.user else club.full(), man.full()])
		return
	if man.loan != "":
		give_back(w, man)
	elif man.service >= PAID or man.passed:
		# He has earned the right to say no.
		from.dead += man.pay / 2.0 if man.pay > 1.0 and man.years > 0 else 0.0
		_free(w, man)
		if from == w.user:
			w.tell("Nobody took %s, and he leaves as a free agent." % man.full())
	else:
		man.passed = true
		man.farm = 1
		man.club = from
		from.pool.append(man)
		if from == w.user:
			w.tell("Nobody took %s. He stays in your farm clubs." % man.full())


## To another club's 40-man list: to the farm clubs when he may go there, else to the big team.
static func _give(w: World, man: Man, club: Club) -> void:
	man.club = club
	man.forty = true
	man.years = maxi(man.years, 1)
	man.pay = maxf(man.pay, 0.8)
	man.number = 0
	var playing := w.phase in ["season", "playoffs"]
	if stuck(man) == "" and (playing and active(club) >= Season.limit(w) or man.overall < 70):
		man.farm = 1
		club.pool.append(man)
	else:
		man.farm = 0
		club.men.append(man)
		man.number = w.free_number(club, man)
		club.refresh()
		if playing and club != w.user:
			doctor(w, club)


static func _free(w: World, man: Man) -> void:
	man.club = null
	man.farm = 0
	man.forty = false
	man.listed = 0
	man.loan = ""
	man.number = 0
	man.years = 0
	if man.overall >= 58:
		man.pay = w._worth(man)
		man.note = "Just wants a chance"
		w.free_agents.append(man)


## A Rule 5 man who isn't kept goes back to where he came from.
static func give_back(w: World, man: Man) -> void:
	var old := w.by_id(man.loan)
	var from := man.club
	if from:
		_off(from, man)
		from.refresh()
	man.loan = ""
	man.forty = false
	man.listed = 0
	man.farm = 1
	man.number = 0
	man.club = old
	old.pool.append(man)
	if w.user in [old, from]:
		w.tell("%s goes back to %s." % [man.full(), "your farm clubs" if old == w.user else old.full()])


# What an assistant does for a club

static func _need(club: Club, place: String) -> int:
	var many := 0
	for man in club.men:
		many += int(man.place == place and man.listed == 0)
	return many


## Keeps a big team whole during the season: the injured list, and men from the farm for those who are missing.
static func doctor(w: World, club: Club) -> void:
	if not w.phase in ["season", "playoffs"]:
		return
	var mine := club == w.user
	for man: Man in club.men.duplicate():
		if man.weeks_out >= 2 and man.listed == 0:
			man.listed = 60 if man.weeks_out >= 9 else 10
			if mine:
				w.tell("%s goes on the %d-day injured list." % [man.full(), man.listed])
		elif man.weeks_out <= 0 and man.listed > 0:
			if man.listed == 60 and forty(club) >= FORTY and not _clear(w, club):
				continue
			if active(club) >= Season.limit(w) and not _make_room(w, club, man):
				if mine:
					w.tell("%s is healthy. Make room for him on your roster." % man.full())
				continue
			man.listed = 0
	while active(club) > Season.limit(w):
		if not _make_room(w, club, null):
			break
	for place: String in Sport.PLACES[w.sport]:
		var least := int(Sport.PLACES[w.sport][place][0])
		while _need(club, place) < least and active(club) < Season.limit(w):
			if not _fetch(w, club, [place]):
				break
	while active(club) < Season.limit(w):
		if not _fetch(w, club, Farm.NEED.keys()):
			break
	club.refresh()


## The best man of the farm for one of these positions comes up.
static func _fetch(w: World, club: Club, places: Array) -> bool:
	var room := forty(club) < FORTY
	var best: Man = null
	var top := -1e9
	for man in club.pool:
		if man.farm > 2 or man.weeks_out > 0 or not man.place in places or man.forty and w.today - man.since < 10 and active(club) > Season.limit(w) - 1:
			continue
		if not man.forty and not room and club == w.user:
			continue
		var much := man.overall + (2.0 if man.forty else 0.0)
		if much > top:
			top = much
			best = man
	if best == null or not best.forty and not room and not _clear(w, club):
		return false
	raise(w, best)
	if club == w.user:
		w.tell("%s comes up from the farm." % best.full())
	return true


## Sends the least useful man down. back is the one who needs the place.
static func _make_room(w: World, club: Club, back: Man) -> bool:
	var worst: Man = null
	var low := 1e9
	for man in club.men:
		if man == back or man.listed > 0 or man.loan != "":
			continue
		var spare := _need(club, man.place) - int(Sport.PLACES[w.sport][man.place][0]) + int(back != null and back.place == man.place)
		var much := man.overall - minf(spare, 2) * 6.0 + (0.0 if stuck(man) == "" else 7.0)
		if much < low and (stuck(man) == "" or club != w.user):
			low = much
			worst = man
	if worst == null:
		return false
	if stuck(worst) == "":
		option(w, worst)
		if club == w.user:
			w.tell("%s goes down to Triple-A." % worst.full())
	else:
		designate(w, worst)
	return true


## Takes the least useful man of the farm clubs off a full 40-man list.
static func _clear(w: World, club: Club) -> bool:
	if club == w.user:
		return false
	var worst: Man = null
	for man in club.pool:
		if man.forty and (worst == null or Farm.value(man) < Farm.value(worst)):
			worst = man
	if worst == null:
		return false
	designate(w, worst)
	return true


## Once a month a club looks whether somebody on the farm is better than the man who has the job.
static func improve(w: World, club: Club) -> void:
	for place: String in Sport.PLACES[w.sport]:
		var worst: Man = null
		for man in club.men:
			if man.place == place and man.listed == 0 and man.loan == "" and (worst == null or man.overall < worst.overall):
				worst = man
		var best: Man = null
		for man in club.pool:
			if man.place == place and man.farm <= 2 and man.weeks_out <= 0 and (best == null or man.overall > best.overall):
				best = man
		if worst == null or best == null or best.overall < worst.overall + 3 or best.forty and w.today - best.since < 15:
			continue
		if not best.forty and forty(club) >= FORTY and not _clear(w, club):
			continue
		if stuck(worst) == "":
			option(w, worst)
		else:
			designate(w, worst)
		raise(w, best)
		if best.ceiling >= 86 and best.service == 0:
			w.tell("%s calls up %s." % [club.full(), best.full()])
		return


# Abroad

static func new_abroad(w: World) -> void:
	w.abroad.clear()
	w.abroad_year = w.year
	var places: Array = Farm.NEED.keys()
	for i in ABROAD:
		var man := w._man(places[w.rng.randi_range(0, 9)] if i % 3 else w._pick(["SP", "SP", "SS", "CF", "C", "SS"]), clampf(w.rng.randfn(42 - i * 0.03, 3), 32, 52), null)
		man.age = 16 if w.rng.randf() < 0.75 else 17
		man.signed_at = man.age
		man.year = 0
		man.ceiling = clampf(w.rng.randfn(75 - i * 0.18, 7.5), man.overall + 4, 99)
		man.doubt = w.rng.randfn(0, 11)
		man.scouted = w.rng.randi_range(5, 30) + clampi(roundi(Coaches.gives(w.user, "looks")), 0, 40)
		man.service = 0
		abroad_name(w, man)
		w.word_on(man)
		w.abroad.append(man)
	w.abroad.sort_custom(func(a: Man, b: Man) -> bool: return w._hype(a) > w._hype(b))
	for i in w.abroad.size():
		w.abroad[i].rank = i + 1
		w.abroad[i].stars = 5 if i < 6 else (4 if i < 24 else (3 if i < 60 else 2))
		w.abroad[i].pay = maxf(snappedf(5.2 * exp(-i / 24.0), 0.05), 0.05)
	for club in w.clubs:
		club.bonus = BONUS


static func abroad_name(w: World, man: Man) -> void:
	var from: Dictionary = Farm.data(w)["abroad"]
	var spot := w.rng.randf()
	var land: Dictionary = from["lands"][-1]
	for one: Dictionary in from["lands"]:
		spot -= float(one["share"])
		if spot <= 0.0:
			land = one
			break
	var names: Dictionary = from[land["names"]]
	man.first = w._pick(names["first"])
	man.last = w._pick(names["last"])
	man.town = w._pick(land["towns"])
	man.state = land["name"]
	man.school = ""


## The user signs somebody from abroad.
static func sign_abroad(w: World, man: Man) -> String:
	if not man in w.abroad:
		return "Somebody else has signed him."
	if man.pay > w.user.bonus + 0.001:
		return "He wants a bonus of $%.2f M and you have $%.2f M left this year." % [man.pay, w.user.bonus]
	var cost := man.pay
	_sign_abroad(w, w.user, man)
	return "%s signs for a bonus of $%.2f M and starts in the Dominican league." % [man.full(), cost]


static func _sign_abroad(w: World, club: Club, man: Man) -> void:
	club.bonus = maxf(club.bonus - man.pay, 0.0)
	w.abroad.erase(man)
	var rank := man.rank
	Farm._sign(w, man, 6)
	man.signed_at = man.age
	man.club = club
	man.wanted = false
	man.badge = ""
	club.pool.append(man)
	if rank <= 5 and club != w.user:
		w.tell("%s signs %s, %d, from %s." % [club.full(), man.full(), man.age, man.state])


# The Rule 5 draft

## A club puts its best young men on the 40-man list before others can take them.
static func protect(w: World, club: Club) -> void:
	var hold: Array = club.pool.filter(func(man: Man) -> bool: return man.forty or exposed(man))
	hold.sort_custom(func(a: Man, b: Man) -> bool: return Farm.value(a) > Farm.value(b))
	var room := maxi(FORTY - 1 - club.men.size(), 0)
	for i in hold.size():
		(hold[i] as Man).forty = i < room and Farm.value(hold[i]) >= 62.0


static func open_five(w: World) -> void:
	w.phase = "rule5"
	w.five = {"on": false, "pick": 0, "passes": 0, "taken": []}
	wire(w, true)
	for club in w.clubs:
		if club != w.user:
			protect(w, club)
		elif w.helper[1]:
			trim(w, club)


## Everybody another club may take, the best first.
static func open_men(w: World) -> Array[Man]:
	var found: Array[Man] = []
	for club in w.clubs:
		if club != w.user or not w.five.get("on", false):
			for man in club.pool:
				if exposed(man):
					found.append(man)
	found.sort_custom(func(a: Man, b: Man) -> bool: return a.overall * 2 + a.ceiling + a.doubt > b.overall * 2 + b.ceiling + b.doubt)
	return found


static func five_turn(w: World) -> Club:
	return w.order[int(w.five["pick"]) % w.order.size()] if w.five.get("on", false) else null


## Goes on until the user is on the clock. Returns false when it is over.
static func go_five(w: World) -> bool:
	if not w.five["on"]:
		w.five["on"] = true
	elif five_turn(w) == w.user:
		_pass(w)
	var men: Array[Man] = []
	for club in w.clubs:
		for man in club.pool:
			if exposed(man):
				men.append(man)
	while int(w.five["passes"]) < w.order.size() and int(w.five["pick"]) < w.order.size() * 3:
		var club := five_turn(w)
		if club == w.user:
			if forty(club) < FORTY:
				return true
			_pass(w)
			continue
		var best: Man = null
		var top := 0.0
		if forty(club) < FORTY and w.rng.randf() < 0.28:
			for man in men:
				if man.club == club or not exposed(man):
					continue
				var own := club.at(man.place)
				var many: int = Sport.PLACES[w.sport][man.place][0]
				var behind := 62.0 if own.size() < many else float(own[many - 1].overall)
				var much := man.overall - behind + 5.0 + maxf(Farm.value(man) - 68.0, 0.0) * 0.5 + w.rng.randfn(0, 1.5)
				if much > top:
					top = much
					best = man
		if best:
			take_five(w, best)
		else:
			_pass(w)
	w.five["on"] = false
	return false


static func _pass(w: World) -> void:
	w.five["pick"] = int(w.five["pick"]) + 1
	w.five["passes"] = int(w.five["passes"]) + 1


static func take_five(w: World, man: Man) -> String:
	var club := five_turn(w)
	if club == null:
		return "The Rule 5 draft isn't on."
	if forty(club) >= FORTY:
		return "Your 40-man list is full."
	var from := man.club
	from.pool.erase(man)
	man.loan = from.id
	man.club = club
	man.farm = 0
	man.forty = true
	man.years = 6
	man.pay = 0.8
	man.kept = false
	club.men.append(man)
	man.number = w.free_number(club, man)
	club.refresh()
	(w.five["taken"] as Array).append([int(w.five["pick"]) + 1, club.id, from.id, man.id, man.full(), man.place, man.age])
	w.five["pick"] = int(w.five["pick"]) + 1
	w.five["passes"] = 0
	if from == w.user:
		w.tell("%s takes %s from you in the Rule 5 draft." % [club.full(), man.full()])
	elif club == w.user:
		w.tell("You take %s from %s in the Rule 5 draft." % [man.full(), from.full()])
	return "%s is yours. He has to stay with the big club all season." % man.full()


# The year

## No more than forty: the least useful of the farm clubs come off.
static func trim(w: World, club: Club) -> void:
	while forty(club) > FORTY:
		var worst: Man = null
		for man in club.pool:
			if man.forty and (worst == null or Farm.value(man) < Farm.value(worst)):
				worst = man
		if worst == null:
			return
		worst.forty = false


## After the last game: everybody is a season older, and those who were never called up in seven years are free.
static func close_year(w: World) -> void:
	wire(w, true)
	w.abroad.clear()
	var money := 0.0
	var paid := 0.0
	for club in w.clubs:
		money += club.budget
		paid += club.payroll()
	w.prices = clampf(w.prices * lerpf(1.0, money * 0.95 / maxf(paid, 1.0), 0.5), 0.8, 2.5)
	var gone: Array = []
	for club in w.clubs:
		for man in club.men:
			man.seasons += 1
			man.loan = ""
			man.listed = 0
			# Those without six years in the big leagues can't leave. From three years on they are paid by what they do.
			if man.years <= 0 and man.service < FREE:
				man.years = 1
				man.pay = 0.8 if man.service < PAID else maxf(snappedf(w._worth(man) * (0.45 + 0.15 * (man.service / YEAR - 3)), 0.1), 0.8)
		for man: Man in club.pool.duplicate():
			man.seasons += 1
			man.kept = false
			if man.seasons >= 7 and not man.forty:
				club.pool.erase(man)
				_free(w, man)
				if club == w.user:
					gone.append(man.full())
	if not gone.is_empty():
		w.later.append("%d of your farm players left after seven years: %s%s." % [gone.size(), ", ".join(gone.slice(0, 3)), "" if gone.size() <= 3 else " and others"])


## The order of the draft: a lottery for the first six among those who missed the playoffs, then the worst record first.
static func draft_order(w: World) -> void:
	var out := w.order.filter(func(club: Club) -> bool: return not club in w.seeding)
	var rest := w.order.filter(func(club: Club) -> bool: return club in w.seeding)
	var chances := {}
	for i in out.size():
		chances[out[i]] = LOTTERY[mini(i, LOTTERY.size() - 1)]
	var first: Array = []
	for i in mini(6, out.size()):
		var sum := 0.0
		for club: Club in chances:
			sum += chances[club]
		var spot := w.rng.randf() * sum
		var lucky: Club = chances.keys()[-1]
		for club: Club in chances:
			spot -= chances[club]
			if spot <= 0.0:
				lucky = club
				break
		chances.erase(lucky)
		first.append(lucky)
	w.order.assign(first + out.filter(func(club: Club) -> bool: return not club in first) + rest)
	w.tell("%s wins the draft lottery and picks first.%s" % [w.order[0].full(), "" if w.order[0] == w.user else " You pick %s." % World.ordinal(w.order.find(w.user) + 1)])
