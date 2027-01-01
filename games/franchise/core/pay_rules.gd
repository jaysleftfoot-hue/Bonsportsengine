class_name PayRules
extends RefCounted
## What pro baseball players earn by their time in the big leagues: three years for the least there is, then
## arbitration, and free agency after six. Also longer contracts, qualifying offers and the draft picks they cost.

const LEAST := 0.8
## What arbitration pays of the price on the market: the early ones (Super Two), then the third, fourth and fifth year.
const SHARES: Array[float] = [0.25, 0.4, 0.6, 0.8]
## The share of the men between two and three years who go early, and the days they need this season.
const EARLY := 0.22
const EARLY_DAYS := 86
## The club's number against what such players get: low, fair, high.
const BIDS: Array[float] = [0.76, 0.87, 0.96]
const TEN := 10 * FarmRules.YEAR


# Where somebody stands

## "club" up to three years, "arb" up to six, then "free".
static func kind(w: World, service: int) -> String:
	if service >= FarmRules.FREE:
		return "free"
	return "arb" if service >= FarmRules.PAID or w.early > 0 and service >= w.early else "club"


static func share(service: int) -> float:
	return 1.0 if service >= FarmRules.FREE else SHARES[clampi(service / FarmRules.YEAR - 2, 0, 3)]


## His price on the free market, without the luck of the day.
static func market(w: World, overall: float, place: String) -> float:
	return pow(clampf((overall - 58) / 38.0, 0, 1), 2.4) * 38.0 * (0.45 if place == "RP" else 1.0) * w.prices * 0.95


## What players like him get in arbitration. Never less than four fifths of what he has now.
static func fair(w: World, man: Man) -> float:
	return maxf(maxf(market(w, man.overall, man.place) * share(man.service), man.pay * 0.8), LEAST)


static func playing(w: World) -> bool:
	return w.phase in ["season", "playoffs"]


## His big league time when the next season starts.
static func next_service(w: World, man: Man) -> int:
	return man.service + (maxi(FarmRules.YEAR - w.today, 0) if w.phase == "season" and man.farm == 0 else 0)


## Years he is signed for. One who never played in the big leagues belongs to his club without such a contract.
static func years_of(man: Man) -> int:
	return mini(man.years, 1) if man.service <= 0 and man.years >= 6 else man.years + man.next_years


## The last season he is signed for.
static func last_year(w: World, man: Man) -> int:
	return w.year + years_of(man) - int(playing(w))


## The season after which he can go where he wants.
static func free_year(w: World, man: Man) -> int:
	var short := maxi(FarmRules.FREE - next_service(w, man), 0)
	return maxi(last_year(w, man), w.year + ceili(short / float(FarmRules.YEAR)))


static func standing(w: World, man: Man) -> String:
	if years_of(man) > 1 or years_of(man) == 1 and not playing(w) and man.pay > 1.0:
		return "Signed to %d" % last_year(w, man)
	match kind(w, next_service(w, man)):
		"free": return "Free agent next"
		"arb": return "Arbitration next" if playing(w) or man.years <= 0 else "Arbitration done"
	return "Club control"


## Ten years in the big leagues and the last five with his club: he may say no to a trade.
static func says_no(w: World, man: Man) -> bool:
	if man.club == null or man.service < TEN or man.past.size() < 5:
		return false
	for year: Array in man.past.slice(0, 5):
		if year[1] != man.club.id:
			return false
	return hash([man.id, w.year]) % 100 < 65


# A new league

## Everybody starts with the pay that goes with his years. Those in "keep" have theirs from a roster file.
static func first(w: World, keep := {}) -> void:
	w.early = 2 * FarmRules.YEAR + 130
	var units := {}
	var fixed := 0.0
	var want := 0.0
	for club in w.clubs:
		want += club.budget * 0.88
		for man in club.men:
			if keep.has(man):
				fixed += man.pay
				continue
			var price := market(w, man.overall, man.place) / w.prices
			var luck := w.rng.randf()
			man.years = 1
			match kind(w, man.service):
				"club":
					units[man] = 0.0
					if man.overall >= 80 and luck < 0.12:
						man.years = w.rng.randi_range(3, 6)
						units[man] = price * 0.4
				"arb":
					units[man] = price * share(man.service) * w.rng.randf_range(0.85, 1.15)
					if luck < 0.2:
						man.years = w.rng.randi_range(2, 4)
						units[man] = price * minf(share(man.service) + 0.15, 1.0)
				_:
					man.years = w.rng.randi_range(1, 5 if man.age < 32 else 2)
					units[man] = price * w.rng.randf_range(0.75, 1.25)
	if units.is_empty():
		return
	for step in 12:
		var sum := fixed
		for man: Man in units:
			sum += maxf(units[man] * w.prices, LEAST)
		w.prices = clampf(w.prices * lerpf(1.0, want / maxf(sum, 1.0), 0.8), 0.8, 2.0)
	for man: Man in units:
		man.pay = maxf(snappedf(units[man] * w.prices, 0.1), LEAST if man.years == 1 else 1.2)
	for club in w.clubs:
		club.budget = clampi(club.budget, roundi(club.payroll() * 1.05), roundi(club.payroll() * 1.6))


# The winter: arbitration

## After the awards: the young ones get their new year, arbitration begins, and the other clubs settle theirs.
static func open(w: World) -> void:
	w.cases.clear()
	_early_line(w)
	for club in w.clubs:
		for man: Man in club.men + club.pool:
			if man.farm > 0 and man.service <= 0:
				continue
			if man.years > 0 and man.pay <= 1.0 and man.service < FarmRules.FREE:
				man.years = 0
			if man.years <= 0 and man.next_years > 0:
				man.years = man.next_years
				man.pay = man.next_pay
				man.next_years = 0
			if man.years > 0:
				continue
			match kind(w, man.service):
				"free":
					if man.farm > 0:
						Season._leave(w, man)
				"arb":
					if man.farm > 0 and not man.forty:
						_renew(man)
					else:
						man.asks = snappedf(fair(w, man) * w.rng.randf_range(1.05, 1.28), 0.1)
						if club != w.user:
							_settle_other(w, man)
				_:
					_renew(man)
		club.refresh()


static func _renew(man: Man) -> void:
	man.years = 1
	man.pay = LEAST + (0.1 if man.overall >= 84 else 0.0)


## Who goes a year early: the most big league time among those with two years.
static func _early_line(w: World) -> void:
	var days: Array[int] = []
	for club in w.clubs:
		for man: Man in club.men + club.pool:
			if man.service >= 2 * FarmRules.YEAR and man.service < FarmRules.PAID and man.service - man.began >= EARLY_DAYS:
				days.append(man.service)
	days.sort()
	days.reverse()
	w.early = days[clampi(roundi(days.size() * EARLY) - 1, 0, days.size() - 1)] if not days.is_empty() else FarmRules.PAID


static func open_cases(w: World) -> Array:
	return (w.user.men + w.user.pool).filter(func(man: Man) -> bool: return man.asks > 0.0 and man.years <= 0) if w.phase == "arbitration" else []


static func _settle_other(w: World, man: Man) -> void:
	var club := man.club
	var price := fair(w, man)
	var depth := club.at(man.place).find(man)
	var spare := man.farm > 0 or depth >= int(Sport.PLACES[w.sport][man.place][0])
	if price > market(w, man.overall, man.place) * 0.92 and price > 1.2 or spare and price > 1.5 and w.rng.randf() < 0.55 or club.payroll() > club.budget and w.rng.randf() < 0.3:
		let_go(w, man)
		return
	# Good young players are often kept for longer.
	if man.overall >= 80 and man.age <= 28 and w.rng.randf() < 0.15:
		var years := w.rng.randi_range(3, 6)
		_sign(w, man, years, price_for(w, man, years))
		_note(w, man, 0.0, "%d years" % years)
	elif w.rng.randf() < 0.86:
		agree(w, man)
	else:
		hearing(w, man, w.rng.randi_range(0, 2))


## Both sides meet in the middle.
static func agree(w: World, man: Man) -> String:
	if man.asks <= 0.0:
		return "He isn't in arbitration."
	var bid := snappedf(fair(w, man) * BIDS[1], 0.1)
	man.pay = maxf(snappedf((man.asks + bid) / 2.0, 0.1), LEAST)
	man.years = 1
	_note(w, man, bid, "Agreed")
	return "%s signs for one year at $%.1f M." % [man.full(), man.pay]


## Three people listen to both sides and take one of the two numbers, nothing between them.
static func hearing(w: World, man: Man, bold: int) -> String:
	if man.asks <= 0.0:
		return "He isn't in arbitration."
	var price := fair(w, man)
	var bid := maxf(snappedf(price * BIDS[bold], 0.1), LEAST)
	var won := price * w.rng.randfn(1.0, 0.08) <= (man.asks + bid) / 2.0
	man.pay = maxf(bid if won else man.asks, LEAST)
	man.years = 1
	# Nobody likes to hear in public what he can't do.
	man.mood = clampi(man.mood - (12 if won else 4), 1, 99)
	_note(w, man, bid, "Club won" if won else "Player won")
	return "You win the hearing: %s gets $%.1f M. He isn't happy about it." % [man.full(), man.pay] if won else "You lose the hearing: %s gets the $%.1f M he asked for." % [man.full(), man.pay]


## No contract for next year: he can sign anywhere at once.
static func let_go(w: World, man: Man) -> String:
	if man.asks <= 0.0:
		return "He isn't in arbitration."
	_note(w, man, 0.0, "Let go")
	Season._leave(w, man)
	return "%s gets no new contract and becomes a free agent." % man.full()


static func _note(w: World, man: Man, bid: float, how: String) -> void:
	w.cases.append([man.club.id, man.full(), man.place, man.overall, man.asks, bid, man.pay if how != "Let go" else 0.0, how])
	man.asks = 0.0


## Before the free agents: whoever still waits for an answer gets the middle.
static func finish(w: World) -> void:
	var left := open_cases(w)
	for man: Man in left:
		agree(w, man)
	if not left.is_empty():
		w.tell("Your assistant met %d player%s in the middle in arbitration." % [left.size(), "" if left.size() == 1 else "s"])


# Longer contracts

## What he wants a year for so many years. The seasons before he is free are cheaper.
static func price_for(w: World, man: Man, years: int) -> float:
	var start := next_service(w, man) + maxi(man.years - int(playing(w)), 0) * FarmRules.YEAR
	var hope := maxf(man.ceiling + man.doubt * (1.0 - man.scouted / 100.0), man.overall)
	var sum := 0.0
	for i in years:
		var then := float(man.overall)
		if man.age < 28:
			then += (hope - man.overall) * minf(0.15 * (i + 1), 0.6)
		elif man.age + i > 31:
			then -= (man.age + i - 31) * 0.8
		var service := start + i * FarmRules.YEAR
		sum += maxf(market(w, then, man.place) * (share(service) if kind(w, service) != "club" else 0.0), LEAST)
	return maxf(snappedf(sum / years * (0.94 if start < FarmRules.FREE else 1.0) * (1.0 + maxi(60 - man.mood, 0) * 0.008), 0.1), 1.2)


## Why he won't talk about more years, or "".
static func wont(w: World, man: Man) -> String:
	if man.farm > 0 and man.service <= 0:
		return "Never in the Majors"
	if man.next_years > 0 or man.years > 2:
		return "He is signed already"
	if man.mood < 45:
		return "Isn't happy here"
	if man.loan != "":
		return "Came in the Rule 5 draft"
	if next_service(w, man) >= 5 * FarmRules.YEAR and man.overall >= 84 and hash([man.id, w.year, "stay"]) % 100 < 55:
		return "Waits for the market"
	return ""


static func extend(w: World, man: Man, years: int) -> String:
	var no := wont(w, man)
	if no != "":
		return "%s: %s." % [man.full(), no.to_lower()]
	var price := price_for(w, man, years)
	if w.user.payroll() - man.pay + price > w.user.budget:
		return "He wants $%.1f M a year and your budget has no room for that." % price
	var waited := man.asks > 0.0
	_sign(w, man, years, price)
	if waited:
		_note(w, man, 0.0, "%d years" % years)
	w.tell("%s signs for %d more year%s." % [man.full(), years, "" if years == 1 else "s"])
	return "%s signs to %d at $%.1f M a year." % [man.full(), last_year(w, man), price]


static func _sign(_w: World, man: Man, years: int, price: float) -> void:
	man.mood = mini(man.mood + 6, 99)
	if man.years <= 0:
		man.years = years
		man.pay = price
	else:
		man.next_years = years
		man.next_pay = price


# Qualifying offers

## One year for the mean of the 125 best paid players.
static func offer_size(w: World) -> float:
	var all: Array[float] = []
	for club in w.clubs:
		for man in club.men:
			all.append(man.pay)
	all.sort()
	all.reverse()
	var sum := 0.0
	for pay in all.slice(0, 125):
		sum += pay
	return snappedf(sum / maxi(mini(all.size(), 125), 1), 0.1)


static func cant_offer(w: World, man: Man) -> String:
	if man.service < FarmRules.FREE or man.years > 0:
		return "Only for players who become free agents."
	if man.had_offer:
		return "He had one before, and nobody gets two."
	return "He came during the season, so you can't make him one." if man.came == w.year else ""


static func offer(w: World, man: Man) -> String:
	var no := cant_offer(w, man)
	if no != "":
		return no
	if man.tag != "":
		return "He has your offer and answers when the market opens."
	man.tag = man.club.id
	man.had_offer = true
	return "You offer %s one year at $%.1f M. If he says no and signs elsewhere, you get an extra draft pick." % [man.full(), offer_size(w)]


## True when he takes it.
static func answers(w: World, man: Man, size: float) -> bool:
	if man.tag == "":
		return false
	if man.pay < size * (1.05 if man.age >= 34 else 0.9):
		man.tag = ""
		man.years = 1
		man.pay = size
		w.tell("%s takes your qualifying offer: one year, $%.1f M." % [man.full(), size])
		return true
	return false


## Somebody who said no to such an offer has a new club.
static func moved(w: World, club: Club, man: Man) -> void:
	if man.tag != "" and man.tag != club.id:
		w.owed.append([man.tag, club.id])
		if club == w.user:
			w.tell("%s said no to a qualifying offer, so he costs you a draft pick." % man.full())
		elif man.tag == w.user.id:
			w.tell("You get an extra draft pick after the first round for %s." % man.full())
	man.tag = ""


## The whole draft as a list: extra picks after the first round, and whoever owes one loses it in the second or later.
static func slots(w: World) -> void:
	w.slots.clear()
	w.slot_rounds.clear()
	var owes := {}
	for one: Array in w.owed:
		owes[one[1]] = int(owes.get(one[1], 0)) + 1
	for turn in int(Season.DRAFT_ROUNDS[w.sport]):
		for club in w.order:
			if turn > 0 and int(owes.get(club.id, 0)) > 0:
				owes[club.id] -= 1
				continue
			w.slots.append(club)
			w.slot_rounds.append(turn + 1)
		if turn == 0:
			for club in w.order:
				for one: Array in w.owed:
					if one[0] == club.id:
						w.slots.append(club)
						w.slot_rounds.append(0)
	w.owed.clear()
	for man in w.free_agents:
		man.tag = ""
		if man.note == COSTS:
			man.note = "Just wants a chance"

const COSTS := "Costs you a draft pick"


static func round_text(w: World) -> String:
	if w.slots.is_empty():
		return "Round %d, pick %d" % [w.pick / w.order.size() + 1, w.pick % w.order.size() + 1]
	var now := int(w.slot_rounds[w.pick])
	return "Extra pick, number %d" % (w.pick + 1) if now == 0 else "Round %d, pick %d" % [now, w.pick - w.slot_rounds.find(now) + 1]
