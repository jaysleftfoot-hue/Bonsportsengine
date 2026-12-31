class_name Recruiting
extends RefCounted
## Finding out about recruits and winning them over. Every school has the same points a week. The user decides who gets them and
## what each recruit is told about; the other coaches do the same for their own schools.
##
## What a recruit thinks of a school is worked out the same way for everyone. The user gets no hidden help: finding out what he
## cares about, and only chasing the ones a school can really get, is the whole trick.

const BOARD := 35
## What can be spent on one recruit in a week.
const STEPS: Array[int] = [0, 25, 50, 100]
const TALK_WEEKS := 4
const POSITION_GROUP := {"PG": ["PG", "SG"], "SG": ["SG", "PG", "SF"], "SF": ["SF", "SG", "PF"], "PF": ["PF", "SF", "C"], "C": ["C", "PF"]}
## Points it takes to know somebody completely.
const TO_KNOW := 300.0


static func is_unsure(player: Player) -> bool:
	return player.year == 0 and player.scouted < 0.35


# --- A new class ---

static func new_class(league: League) -> void:
	league.recruits.clear()
	league.board.clear()
	league.visits_left = int(league.rules.get("visits", 6))
	var count := league.teams.size() * int(league.rules.get("recruits_per_team", 4)) * 15 / 16
	var rng := league.rng
	var middle := league.recruit_level
	for i in count:
		var position := Player.POSITIONS[i % 5]
		# A few are far better than the rest.
		var skill := middle + rng.randfn(0.0, 5.3) + (maxf(rng.randfn(4.0, 3.0), 0.0) if rng.randf() < 0.03 else 0.0)
		var player := PlayerMaker.make(league, skill, position, 0)
		if rng.randf() < Freaks.SHARE:
			Freaks.make(rng, player)
		league.recruits.append(_recruit(league, player))
	_rank(league)


static func _recruit(league: League, player: Player, from := "") -> Recruit:
	var rng := league.rng
	var made := Recruit.new()
	made.player = player
	made.from = from
	var by := Personality.strength(league)
	var lean := {
		"playing_time": 1.0 + (0.9 if from != "" else 0.0) + Personality.lean(player, "ambition") * 0.3 * by,
		"winning": 1.0 + Personality.lean(player, "ambition") * 0.9 * by,
		"home": 0.8 + Personality.lean(player, "loyalty") * 0.8 * by,
		"coach": 0.9 + Personality.lean(player, "loyalty") * 0.4 * by,
		"campus": 0.6 - Personality.lean(player, "drive") * 0.4 * by,
		"facilities": 0.7 + Personality.lean(player, "money") * 0.6 * by,
		"spotlight": 0.7 + Personality.lean(player, "spotlight") * 0.8 * by,
		"development": 0.8 + Personality.lean(player, "drive") * 0.8 * by,
	}
	var total := 0.0
	for key: String in lean:
		# Most have two or three things that really matter to them.
		lean[key] = maxf(lean[key], 0.1) * exp(rng.randfn(0.0, 0.75))
		total += lean[key]
	for key: String in lean:
		made.cares[key] = lean[key] / total
	return made


## What people say about somebody: now, later, and how wrong they are.
static func public_value(player: Player) -> float:
	return player.exact_overall() + (player.potential - player.exact_overall()) * 0.55 + player.scout_error


static func _rank(league: League) -> void:
	league.recruits.sort_custom(func(a: Recruit, b: Recruit) -> bool: return public_value(a.player) > public_value(b.player))
	var count := league.recruits.size()
	for i in count:
		var recruit := league.recruits[i]
		recruit.place = i + 1
		if recruit.from == "":
			recruit.player.stars = 5 if i < 28 else (4 if i < 130 else (3 if i < 420 else (2 if i < 740 else 1)))
		recruit.bar = (56.0 if recruit.from == "" else 34.0) + 22.0 * (1.0 - float(i) / count) + league.rng.randfn(0.0, 5.0)


# --- What a school has to offer ---

## Scholarships a team has free for next season.
static func openings(league: League, team: Team) -> int:
	var staying := 0
	for player in team.roster:
		if player.years_left() > 0:
			staying += 1
	return int(league.rules.get("scholarships", 13)) - staying - league.commits_of(team).size()


## 0 to 100 for one of Team.TOPICS, as this recruit sees it.
static func grade(league: League, recruit: Recruit, team: Team, topic: String) -> float:
	match topic:
		"playing_time":
			var ahead := 0
			var soon := recruit.player.exact_overall() + 3.0
			for player in team.roster:
				if player.years_left() > 0 and player.position in POSITION_GROUP[recruit.player.position] and player.exact_overall() > soon:
					ahead += 1
			for other in league.commits_of(team):
				if other.player.position == recruit.player.position:
					ahead += 1
			return clampf(98.0 - ahead * 17.0, 8.0, 98.0)
		"winning":
			return clampf(team.prestige * 0.62 + team.win_share() * 32.0 + (10.0 if team.rank > 0 else 0.0), 5.0, 99.0)
		"home":
			return clampf(100.0 - PlayerMaker.miles(league, recruit.player.state, team.state) / 19.0, 5.0, 99.0)
		"coach":
			return float(team.coach.overall())
		"campus":
			return float(team.campus)
		"facilities":
			return float(team.facilities)
		"spotlight":
			return clampf(team.prestige * 0.5 + league.conference(team.conference)["strength"] * 0.4 + (12.0 if team.rank > 0 else 0.0), 5.0, 99.0)
	return float(team.coach.teaching)


## What he thinks of a school altogether, 0 to 100. The best recruits don't look at the smallest schools, whatever they are told.
static func appeal(league: League, recruit: Recruit, team: Team) -> float:
	var total := 0.0
	for topic: String in recruit.cares:
		total += recruit.cares[topic] * grade(league, recruit, team, topic)
	var wants := 92.0 - 88.0 * float(recruit.place) / maxf(league.recruits.size(), 1.0)
	return clampf(total - maxf(wants - team.prestige - 8.0, 0.0) * 0.75, 0.0, 100.0)


## A letter for a grade, for the screens.
static func letter(value: float) -> String:
	return PotentialGrade.GRADES[clampi(roundi((97.0 - value) / 6.5), 0, PotentialGrade.GRADES.size() - 1)]


## The interest a week of attention gives, before luck.
static func gain(league: League, recruit: Recruit, team: Team, points: float, pitch: String) -> float:
	var liking := appeal(league, recruit, team) / 62.0
	var telling := 0.75
	if pitch != "":
		# Telling him about something works when he cares about it and it is good.
		telling = 0.3 + minf(float(recruit.cares.get(pitch, 0.0)) / 0.2, 1.8) * grade(league, recruit, team, pitch) / 85.0
	return (0.6 + points * 0.052 * telling) * liking * liking * (0.75 + team.coach.recruiting / 260.0)


# --- Every week ---

static func week(league: League) -> void:
	for team in league.teams:
		if team == league.user_team and not league.staff_recruits:
			_user_week(league)
		else:
			_team_week(league, team)
	_decide(league)


## The user's points at work.
static func _user_week(league: League) -> void:
	var team := league.user_team
	for id in league.board:
		var recruit := league.recruit(id)
		if recruit == null or not recruit.is_open():
			continue
		scout(recruit, recruit.points * 0.6 + 8.0)
		var more := gain(league, recruit, team, recruit.points, recruit.pitch) * Difficulty.warmth(league) * league.rng.randf_range(0.8, 1.2)
		if recruit.points > 0:
			recruit.interest[team.id] = float(recruit.interest.get(team.id, 0.0)) + more


## Finding out about a recruit: his grades get closer to the truth, and what he cares about comes out.
static func scout(recruit: Recruit, points: float) -> void:
	var player := recruit.player
	player.scouted = minf(player.scouted + points / TO_KNOW, 1.0)
	recruit.known = maxi(recruit.known, int(player.scouted * 5.0 + 0.5))
	if player.scouted >= 0.75 and player.verdict == "" and player.year == 0:
		if player.scout_error <= -5.0:
			player.verdict = "gem"
		elif player.scout_error >= 5.0:
			player.verdict = "bust"


## Another coach at work: a list of recruits he can get, and points for the best of them.
static func _team_week(league: League, team: Team) -> void:
	var rng := league.rng
	var open := openings(league, team)
	var list: Array = league.targets.get(team.id, [])
	list = list.filter(func(id: int) -> bool:
		var recruit := league.recruit(id)
		return recruit != null and recruit.is_open())
	if open <= 0:
		league.targets[team.id] = []
		return
	var wanted := mini(open * 3 + 2, 14)
	var count := league.recruits.size()
	if list.size() < wanted and count > 0:
		# A school of this size gets recruits from about here on the list, and dreams a little.
		var middle := (1.0 - league.prestige_place(team)) * count
		var spread := count * (0.09 + league.recruiting_week * 0.006)
		var tries := 0
		var found: Array = []
		while tries < wanted * 3:
			tries += 1
			var recruit := league.recruits[clampi(roundi(rng.randfn(middle - count * 0.02, spread)), 0, count - 1)]
			if recruit.is_open() and recruit.from != team.id and not recruit.player.id in list and not found.any(func(entry: Array) -> bool: return entry[1] == recruit):
				found.append([public_value(recruit.player) * 0.8 + appeal(league, recruit, team) * 0.6 + _need(team, recruit.player.position), recruit])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for entry: Array in found.slice(0, wanted - list.size()):
			list.append((entry[1] as Recruit).player.id)
	league.targets[team.id] = list
	var points := float(league.rules.get("recruiting_points", 500))
	var left := points
	for i in list.size():
		var recruit := league.recruit(list[i])
		var spend := minf(100.0 if i < open else 50.0, left)
		left -= spend
		if spend <= 0.0:
			break
		if i < open * 2 and not team.id in recruit.offers:
			recruit.offers.append(team.id)
		# Good recruiters find out what a recruit wants to hear.
		var pitch: String = recruit.topics()[0 if rng.randf() < team.coach.recruiting / 130.0 else rng.randi_range(1, 4)]
		recruit.interest[team.id] = float(recruit.interest.get(team.id, 0.0)) + gain(league, recruit, team, spend, pitch) * rng.randf_range(0.8, 1.2)


static func _need(team: Team, position: String) -> float:
	var have := 0
	for player in team.roster:
		if player.years_left() > 0 and player.position == position:
			have += 1
	return 6.0 - have * 4.0


## Recruits choose when they like one school enough and clearly the most.
static func _decide(league: League) -> void:
	for recruit in league.recruits:
		if not recruit.is_open() or recruit.interest.is_empty():
			continue
		var best := ""
		var second := 0.0
		for id: String in recruit.interest:
			if not id in recruit.offers:
				continue
			if best == "" or recruit.interest[id] > recruit.interest[best]:
				second = recruit.interest[best] if best != "" else 0.0
				best = id
			elif recruit.interest[id] > second:
				second = recruit.interest[id]
		if best == "":
			continue
		var weeks := float(league.recruiting_week)
		var liked: float = recruit.interest[best]
		if liked < recruit.bar - weeks * 0.9 or liked < second * maxf(1.2 - weeks * 0.008, 1.02):
			continue
		var team := league.team_by_id(best)
		if openings(league, team) <= 0:
			recruit.interest.erase(best)
			recruit.offers.erase(best)
			continue
		commit(league, recruit, team)


static func commit(league: League, recruit: Recruit, team: Team) -> void:
	recruit.committed = team.id
	recruit.points = 0
	league.committed.get_or_add(team.id, []).append(recruit)
	var what := ("%d-star %s" % [recruit.player.stars, recruit.player.position]) if recruit.from == "" else ("%s from %s" % [recruit.player.position, league.team_by_id(recruit.from).school])
	if team == league.user_team:
		league.add_news("%s, a %s, is coming to %s!" % [recruit.player.full_name(), what, team.school], [team])
	elif recruit.player.id in league.board:
		league.add_news("%s chose %s." % [recruit.player.full_name(), team.school], [team, league.user_team])
	elif recruit.from == "" and recruit.player.stars == 5:
		league.add_news("%s, a five-star %s, chose %s." % [recruit.player.full_name(), recruit.player.position, team.school], [team])


# --- What the user can do ---

static func points_used(league: League) -> int:
	var total := 0
	for id in league.board:
		var recruit := league.recruit(id)
		if recruit and recruit.is_open():
			total += recruit.points
	return total


static func points_left(league: League) -> int:
	return int(league.rules.get("recruiting_points", 500)) - points_used(league)


## Puts a recruit on the board or takes him off. Returns what is wrong, or "".
static func toggle(league: League, recruit: Recruit) -> String:
	var id := recruit.player.id
	if id in league.board:
		league.board.erase(id)
		recruit.points = 0
		return ""
	if league.board.size() >= BOARD:
		return "Your board is full. It has room for %d." % BOARD
	league.board.append(id)
	return ""


static func offer(league: League, recruit: Recruit) -> String:
	var team := league.user_team
	if team.id in recruit.offers:
		recruit.offers.erase(team.id)
		return ""
	if not recruit.is_open():
		return "He has already chosen."
	if openings(league, team) <= 0:
		return "You have no scholarships left for next season."
	recruit.offers.append(team.id)
	recruit.interest[team.id] = float(recruit.interest.get(team.id, 0.0)) + 4.0 * appeal(league, recruit, team) / 60.0
	return ""


## Invites him to the next home game. Winning it helps, and so does a good opponent.
static func invite(league: League, recruit: Recruit) -> String:
	if recruit.visited or recruit.visit_day >= 0:
		return "He has already been invited."
	if league.visits_left <= 0:
		return "You have no visits left this year."
	if league.phase == League.PORTAL:
		recruit.visit_day = league.day
		league.visits_left -= 1
		finish_visit(league, recruit, null)
		return ""
	for fixture in league.fixtures:
		if fixture.result == null and fixture.day >= league.day and fixture.home == league.user_team and not fixture.neutral:
			recruit.visit_day = fixture.day
			league.visits_left -= 1
			return ""
	return "There are no home games left."


static func finish_visit(league: League, recruit: Recruit, fixture: Fixture) -> void:
	var team := league.user_team
	recruit.visited = true
	recruit.visit_day = -1
	if not recruit.is_open():
		return
	var worth := 9.0
	if fixture:
		worth = 13.0 if fixture.winner() == team else 6.0
		if fixture.away.rank > 0:
			worth += 3.0
	recruit.interest[team.id] = float(recruit.interest.get(team.id, 0.0)) + worth * appeal(league, recruit, team) / 60.0
	scout(recruit, 60.0)
	league.add_news("%s visited campus%s" % [recruit.player.full_name(), "." if fixture == null else (" and saw a win. He loved it." if fixture.winner() == team else " and saw a loss. He was polite about it.")], [team])


## The staff's own idea of a board, for a user who wants help: recruits this school can get, at places it needs.
static func fill_board(league: League) -> void:
	var team := league.user_team
	var count := league.recruits.size()
	var middle := (1.0 - league.prestige_place(team)) * count
	var found: Array = []
	for i in range(clampi(int(middle - count * 0.16), 0, count), clampi(int(middle + count * 0.12), 0, count)):
		var recruit := league.recruits[i]
		if recruit.is_open() and recruit.from != team.id and not recruit.player.id in league.board:
			found.append([-recruit.place * 0.05 + appeal(league, recruit, team) + _need(team, recruit.player.position) * 1.5, recruit])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in found:
		if league.board.size() >= 12:
			break
		league.board.append((entry[1] as Recruit).player.id)
	spread_points(league)


## Shares the points that are left over the board, the ones who like us most first, and tells them what we know they care about.
static func spread_points(league: League) -> void:
	var team := league.user_team
	var list: Array = league.board.map(func(id: int) -> Recruit: return league.recruit(id)).filter(func(recruit: Recruit) -> bool: return recruit != null and recruit.is_open())
	list.sort_custom(func(a: Recruit, b: Recruit) -> bool: return float(a.interest.get(team.id, 0.0)) > float(b.interest.get(team.id, 0.0)))
	for recruit: Recruit in list:
		recruit.points = 0
	for recruit: Recruit in list:
		recruit.points = mini(points_left(league), 100 if list.find(recruit) < 3 else 50)
		if recruit.points not in STEPS:
			recruit.points = 25 if recruit.points >= 25 else 0
		if recruit.known > 0:
			var known := recruit.topics().slice(0, recruit.known)
			known.sort_custom(func(a: String, b: String) -> bool: return recruit.cares[a] * grade(league, recruit, team, a) > recruit.cares[b] * grade(league, recruit, team, b))
			recruit.pitch = known[0]
		if openings(league, team) > 0 and not team.id in recruit.offers and list.find(recruit) < openings(league, team) * 2:
			offer(league, recruit)


# --- The portal ---

## Whether a player would rather play somewhere else, from 0 to 1.
static func wants_out(league: League, team: Team, player: Player, place: int) -> float:
	var chance := 0.06
	# Sitting on the bench.
	chance += clampf((place - 6) * 0.06, 0.0, 0.36)
	# Too good for a small school.
	chance += clampf((player.exact_overall() - PlayerMaker.level_at(team.prestige) - 4.0) * 0.035, 0.0, 0.4)
	chance -= Personality.lean(player, "loyalty") * 0.2 * Personality.strength(league)
	chance += Personality.lean(player, "ambition") * 0.08 * Personality.strength(league)
	if player.transferred:
		chance *= 0.7
	return clampf(chance, 0.01, 0.8)


## Everybody who left a school becomes a recruit again.
static func open_portal(league: League, leaving: Array) -> void:
	league.recruits.assign(league.recruits.filter(func(recruit: Recruit) -> bool: return recruit.is_open()))
	for entry: Array in leaving:
		var team: Team = entry[0]
		var player: Player = entry[1]
		team.roster.erase(player)
		team.order.erase(player.id)
		player.scouted = 0.5
		league.recruits.append(_recruit(league, player, team.id))
	_rank(league)
	league.board.clear()
	league.targets.clear()
	league.visits_left = 3
	league.forget_recruits()


## The last day: schools with free scholarships take the best of who is left.
static func sign_the_rest(league: League) -> void:
	var order := league.teams.duplicate()
	order.sort_custom(func(a: Team, b: Team) -> bool: return a.prestige > b.prestige)
	for turn in 13:
		for team: Team in order:
			if team == league.user_team and not league.staff_recruits:
				continue
			if openings(league, team) <= int(turn > 8):
				continue
			var from := int((1.0 - league.prestige_place(team)) * league.recruits.size() * 0.75)
			var best: Recruit = null
			var most := -999.0
			for i in range(from, mini(from + 260, league.recruits.size())):
				var recruit := league.recruits[i]
				if not recruit.is_open() or recruit.from == team.id:
					continue
				var worth := public_value(recruit.player) + _need(team, recruit.player.position)
				if worth > most:
					most = worth
					best = recruit
				if i > from + 60 and best:
					break
			if best:
				commit(league, best, team)
