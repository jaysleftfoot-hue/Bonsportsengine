class_name Staff
extends RefCounted
## The coaches of a team: a head coach, an assistant for the offense and one for the defense, who all learn from the same
## SkillTree. They gain experience from games, titles and young players who get better, and points with every level. The user
## decides what his head coach learns. Assistants, and the coaches of all other teams, make up their own minds. The user can
## hire other assistants between seasons.
##
## What a staff gives is always compared with the league's average staff, so that the league's numbers stay where they are
## when coaches everywhere get better. The rule "coach_impact" turns all of it up or down, and 0 turns it off.

const ASSISTANTS := 2
const TOP_LEVEL := 50
## The level of an average head coach. A great career ends around 40, and 50 is for the Hall of Fame.
const AVERAGE_LEVEL := 25
## What the next level takes: little for beginners, more and more from EASY_UNTIL on, and a lot from the average level on.
const FIRST_LEVEL := 70
const LEVEL_STEP := 10
const EASY_UNTIL := 15
const HARD_LEVEL := 1200.0
const HARDER := 1.01
## An average coach has seen it all: this much of what ordinary games and pupils teach still counts for him. Winning in
## the playoffs and beating expectations always count in full.
const ROUTINE := 0.25
## Assistants learn this much of what their boss does.
const WATCHING := 0.5
## Experience for what a team does.
const WIN := 14
const LATE_LOSS := 7
const LOSS := 4
const SERIES := 90
const TITLE := 400
## For each rating point a young player of his gains over the summer.
const PUPIL := 9
## For reaching or missing the owner's goal, and for a computer team doing better than its strength says.
const GOAL := 200
## A new user can change the last few things his coach has learned.
const HANDED_OVER := 8
## How many can be hired for each job, and what the user may pay his assistants next to what other teams pay theirs.
const FOR_HIRE := 6
const PURSE := 1.1
const CLOSED := "Coaches change jobs between seasons. You can hire again when the season is over."
## A good assistant takes over from his boss this often.
const PROMOTED := 0.6
## Few start higher than this.
const HIGH_START := 40.0
## An assistant can become a head coach from this level on, and one from elsewhere has to be this much better.
const READY := 14
const CLEARLY_BETTER := 5
## From which level a coach is called what.
const TITLES := {1: "Rookie", 10: "Up and coming", 20: "Established", 30: "Proven winner", 40: "Elite", 50: "Hall of Famer"}
## Shares that aren't compared with other teams, because only the user has pro scouts.
const OWN_ONLY: Array[String] = ["film"]


## The experience each level takes, by level.
static var _needs := _make_needs()


# --- Experience ---

static func _make_needs() -> PackedInt32Array:
	var needs := PackedInt32Array([0, 0])
	var easy := FIRST_LEVEL + LEVEL_STEP * (EASY_UNTIL - 1)
	for at in range(1, TOP_LEVEL):
		var cost := float(FIRST_LEVEL + LEVEL_STEP * (at - 1))
		if at >= AVERAGE_LEVEL:
			cost = HARD_LEVEL * pow(HARDER, at - AVERAGE_LEVEL)
		elif at >= EASY_UNTIL:
			cost = easy * pow(HARD_LEVEL / easy, float(at - EASY_UNTIL) / (AVERAGE_LEVEL - EASY_UNTIL))
		needs.append(needs[-1] + roundi(cost / 10.0) * 10)
	return needs


## The same for the engine's tree, which counts from level 0.
static func curve() -> PackedInt32Array:
	return _needs


static func level(coach: Learner) -> int:
	return level_at(coach.xp)


static func level_at(xp: int) -> int:
	var at := 1
	while at < TOP_LEVEL and xp >= _needs[at + 1]:
		at += 1
	return at


## The experience it takes to get to a level.
static func xp_for(wanted: int) -> int:
	return _needs[clampi(wanted, 1, TOP_LEVEL)]


static func title(coach: Learner) -> String:
	var found := ""
	for from: int in TITLES:
		if level(coach) >= from:
			found = TITLES[from]
	return found


## How much ordinary work still teaches him, from 1 down to ROUTINE.
static func routine(coach: Learner) -> float:
	return lerpf(1.0, ROUTINE, clampf(float(level(coach) - EASY_UNTIL) / (AVERAGE_LEVEL - EASY_UNTIL), 0.0, 1.0))


## How far he is on the way to the next level, from 0 to 1.
static func progress(coach: Learner) -> float:
	var now := level(coach)
	if now >= TOP_LEVEL:
		return 1.0
	return clampf(float(coach.xp - xp_for(now)) / (xp_for(now + 1) - xp_for(now)), 0.0, 1.0)


## The head coach and his assistants.
static func of(team: Team) -> Array[Coach]:
	var everyone: Array[Coach] = []
	if team.coach:
		everyone.append(team.coach)
	everyone.append_array(team.assistants)
	return everyone


static func books(team: Team) -> Array:
	return of(team).map(func(coach: Coach) -> Dictionary: return coach.book)


## Gives a staff experience, and remembers what they have done: { deed: how many }. Ordinary work teaches a good coach less,
## see routine().
static func reward(league: League, team: Team, xp: int, is_routine := false, done := {}) -> void:
	if (xp <= 0 and done.is_empty()) or not is_on(league) or team.coach == null:
		return
	var staff := of(team)
	var worth := func(book: Dictionary) -> float: return lerpf(1.0, ROUTINE, clampf(float(level_at(int(book["xp"])) - EASY_UNTIL) / (AVERAGE_LEVEL - EASY_UNTIL), 0.0, 1.0))
	var learned := false
	for news: Array in SkillTree.of().reward(books(team), xp, done, worth if is_routine else Callable()):
		var coach := staff[news[0]]
		if team == league.user_team and coach == team.coach and not league.coach_decides:
			league.add_news("%s is now a level %d coach and has %s to spend." % [coach.name, news[1], "a skill point" if SkillTree.points(coach) == 1 else "%d skill points" % SkillTree.points(coach)], [team])
			continue
		SkillTree.spend_own(coach)
		learned = true
	if learned:
		refresh(league)


static func game_over(league: League, fixture: Fixture, result: GameResult) -> void:
	var sides: Array[Team] = [fixture.home, fixture.away]
	for i in 2:
		if sides[i].coach and result.winner() >= 0:
			var counts := "won" if result.winner() == i else "beaten"
			sides[i].coach.book[counts] = int(sides[i].coach.book[counts]) + 1
		var xp := LOSS
		if result.winner() == i:
			xp = WIN
		elif result.winner() == -1 or result.decided_in != "REG":
			xp = LATE_LOSS
		# Seasons can have any number of games.
		reward(league, sides[i], roundi(xp * 82.0 / maxf(float(league.rules["games_per_team"]), 1.0)) if not fixture.is_playoff() else xp, not fixture.is_playoff(), {"wins": 1} if result.winner() == i else {})


## Once the champion is known.
static func season_over(league: League) -> void:
	if not is_on(league):
		return
	var table := league.standings()
	for team in league.teams:
		var xp := 0
		var done := {"seasons": 1}
		if league.playoffs:
			done["series"] = league.playoffs.rounds_reached(team)
			xp += SERIES * int(done["series"])
			if league.playoffs.champion() == team:
				xp += TITLE
				done["titles"] = 1
		# Doing better than expected counts as reaching the goal.
		if table.find(team) < team.rank - 2:
			xp += GOAL / 2
		reward(league, team, xp, false, done)


## Over the summer, for the young players who got better. Player.change is set by then.
static func summer(league: League) -> void:
	if not is_on(league):
		return
	for team in league.teams:
		var gained := 0
		for player in team.everyone():
			if player.age <= 24:
				gained += clampi(player.change, 0, 6)
		reward(league, team, gained * PUPIL, true)


# --- What a staff gives ---

static func is_on(league: League) -> bool:
	return float(league.rules.get("coach_impact", 1.0)) > 0.0


## Works out what every staff gives, next to the league's average. Has to be called after anything changes about a coach.
static func refresh(league: League) -> void:
	var impact := float(league.rules.get("coach_impact", 1.0))
	var staffs := {}
	for team in league.teams:
		team.staff = {}
		if team.coach:
			staffs[team] = books(team)
	if impact <= 0.0 or staffs.is_empty():
		return
	var all := SkillTree.of().compare(staffs)
	for team: Team in all:
		team.staff = all[team]
		for effect: String in team.staff:
			team.staff[effect] = float(team.staff[effect]) * impact


static func effect(team: Team, what: String) -> float:
	return float(team.staff.get(what, 0.0)) if team else 0.0


## How fast a young player of theirs grows, 1 being the usual, or how fast an old one declines.
static func learning(team: Team, player: Player) -> float:
	return maxf(1.0 + effect(team, "learn_" + player.group()), 0.5)


static func decline(team: Team) -> float:
	return clampf(1.0 - effect(team, "veterans"), 0.4, 1.4)


## How much more or less than usual a player asks this team for.
static func price(team: Team, player: Player) -> float:
	return clampf(1.0 - effect(team, "own_players" if team.has_player(player) else "free_agents"), 0.85, 1.1)


# --- In a game ---

## What the staff adds in each kind of play, in rating points for move, create, guard and press. See SystemFit.Ledger.
class Edge:
	var kinds: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var late := 0.0
	var lead := 0.0


## What every player gets all night long.
static func lift(team: Team, is_away: bool, is_playoff: bool) -> float:
	return effect(team, "lift") + (effect(team, "road") if is_away else 0.0) + (effect(team, "playoffs") if is_playoff else 0.0)


static func edge(team: Team) -> Edge:
	var found := Edge.new()
	found.kinds[SystemFit.AT_EVEN] = Vector4(effect(team, "transition"), effect(team, "attack"), effect(team, "defense"), effect(team, "pressure"))
	var power := effect(team, "power")
	found.kinds[SystemFit.ON_POWER] = Vector4(power, power, 0.0, power)
	var kill := effect(team, "kill")
	found.kinds[SystemFit.ON_KILL] = Vector4(0.0, 0.0, kill, kill)
	found.late = effect(team, "late")
	found.lead = effect(team, "lead")
	return found


static func add_bonus(side: GameSim.Bench, is_late: bool, lead: int) -> void:
	var kind := SystemFit.AT_EVEN
	if side.mode.ends_with("power"):
		kind = SystemFit.ON_POWER
	elif side.mode.ends_with("kill"):
		kind = SystemFit.ON_KILL
	var total := side.staff.kinds[kind]
	if is_late:
		total += Vector4.ONE * side.staff.late
		if lead > 0:
			total += Vector4(0.0, 0.0, side.staff.lead, side.staff.lead)
	side.move += total.x
	side.create += total.y
	side.guard += total.z
	side.press += total.w


# --- Who works where ---

## Gives everyone a level, a taste and skills to go with them, and every head coach two assistants.
static func fill(league: League) -> void:
	SkillTree.use(league.pack)
	for team in league.teams:
		if team.coach == null:
			continue
		_fill_jobs(league, team)
		for coach in of(team):
			complete(coach)
			# The pack may not have everything any more that he learned in an older save.
			if SkillTree.forget_unknown(coach) and (team != league.user_team or coach != team.coach or league.coach_decides):
				SkillTree.spend_own(coach)
	if league.user_team and league.coach_market.is_empty() and is_on(league):
		_open_market(league)
	refresh(league)


## The head coach has the first seat, and both assistants' jobs are taken.
static func _fill_jobs(league: League, team: Team) -> void:
	team.coach.book["seat"] = 0
	for seat in range(1, ASSISTANTS + 1):
		if team.assistants.any(func(coach: Coach) -> bool: return int(coach.book["seat"]) == seat):
			continue
		# In older saves they had no jobs of their own.
		var free := team.assistants.filter(func(coach: Coach) -> bool: return int(coach.book["seat"]) == 0)
		var coach: Coach = free[0] if not free.is_empty() else _new_assistant(league, team, seat - 1)
		coach.book["seat"] = seat
		if free.is_empty():
			team.assistants.append(coach)
	team.assistants.sort_custom(func(a: Coach, b: Coach) -> bool: return int(a.book["seat"]) < int(b.book["seat"]))


static func complete(coach: Coach) -> void:
	var is_new := (coach.xp < 0 or coach.favorite == "") and coach.skills.is_empty() and coach.old_skills.is_empty()
	if not SkillTree.branches().has(coach.favorite):
		var all := SkillTree.branches().keys()
		# What he is best at shows in what he believes in.
		var liked := {"tactics": ["tactician", "defense", "offense", "special"], "teaching": ["teacher", "builder"], "motivation": ["motivator", "offense", "defense", "spring"]}
		var seat := int(coach.book["seat"])
		var taste: Array = SkillTree.of().tastes[seat] if seat > 0 and seat < SkillTree.of().tastes.size() else []
		var pick := absi(hash("favorite/" + coach.name))
		var best: Array = (taste if not taste.is_empty() else liked[coach.best_skill()]).filter(func(branch: String) -> bool: return branch in all)
		coach.favorite = best[pick % best.size()] if not best.is_empty() and pick % 7 < 5 else all[pick % all.size()]
	if coach.xp < 0:
		var start := coach.level_of_ratings()
		if start > HIGH_START:
			start = HIGH_START + (start - HIGH_START) * 0.5
		var at := clampi(roundi(start), 1, TOP_LEVEL - 3)
		coach.xp = xp_for(at) + absi(hash("xp/" + coach.name)) % (xp_for(at + 1) - xp_for(at))
	SkillTree.round_out(coach)
	if is_new:
		SkillTree.open_own(coach)
		SkillTree.spend_own(coach)
	SkillTree.convert(coach)


static func _new_assistant(league: League, team: Team, place: int) -> Coach:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("assistant %d %d %s %d %s" % [league.rng.seed, league.year, team.id, place, team.coach.name if team.coach else ""])
	return _assistant(league, dice)


static func _assistant(league: League, dice: RandomNumberGenerator) -> Coach:
	var coach := Coach.new()
	coach.name = Coach.make_name(league, dice)
	coach.age = dice.randi_range(33, 52)
	# Older assistants have learned more already.
	var start := 9.0 + (coach.age - 33) * 0.5 + dice.randfn(0.0, 3.0)
	var usual := Coach.AVERAGE + (start - AVERAGE_LEVEL) * Coach.PER_LEVEL
	for skill in Coach.SKILLS:
		coach.set(skill, clampi(roundi(usual + dice.randfn(0.0, Coach.SKILL_SPREAD)), Coach.LIMITS[0], Coach.LIMITS[1]))
	return coach


## Fills the job of a head coach who left. Often one of his assistants takes over, or one from another team is lured away.
## Returns the new man, or null when nobody is good enough.
static func next_head_coach(league: League, team: Team, dice: RandomNumberGenerator) -> Coach:
	if not is_on(league) or dice.randf() >= PROMOTED:
		return null
	var own: Array[Coach] = team.assistants.duplicate()
	own.sort_custom(func(a: Coach, b: Coach) -> bool: return a.xp > b.xp)
	var best: Coach = own[0] if not own.is_empty() else null
	var from := team
	for other in league.teams:
		for coach in other.assistants:
			# Some never leave for another job.
			if other != team and float(SkillTree.of().nature(coach.book).get("stays", 1.0)) <= 0.0:
				continue
			# Someone from elsewhere has to be clearly better.
			if other != team and coach.age < Coach.RETIRES_AT - 6 and (best == null or level(coach) > level(best) + (CLEARLY_BETTER if from == team else 0)):
				best = coach
				from = other
	if best == null or level(best) < READY:
		return null
	from.assistants.erase(best)
	best.book.merge({"seat": 0, "years": 0, "won": 0, "beaten": 0}, true)
	if from != team and from == league.user_team:
		league.add_news("%s left your staff to become the head coach of the %s." % [best.name, team.name], [from])
	return best


## Assistants get older too, and some of them stop.
static func new_year(league: League) -> void:
	for team in league.teams:
		for coach in of(team):
			coach.book["years"] = int(coach.book["years"]) + 1
			coach.book["restarted"] = false
		for coach: Coach in team.assistants.duplicate():
			coach.age += 1
			if coach.age >= Coach.RETIRES_AT:
				team.assistants.erase(coach)
				if team == league.user_team:
					league.add_news("Assistant coach %s retired." % coach.name, [team])
		var before := team.assistants.duplicate()
		if team.coach:
			_fill_jobs(league, team)
		if team == league.user_team:
			for coach in team.assistants:
				if coach in before:
					continue
				complete(coach)
				league.add_news("%s joins your staff as an assistant coach. His specialty: %s." % [coach.name, str(SkillTree.branches()[SkillTree.specialty(coach)]["name"]).to_lower()], [team])
	league.coach_market.clear()
	fill(league)


## A new boss may change his mind about the last few things his head coach has learned.
static func hand_over(league: League, team: Team) -> void:
	if team == null or team.coach == null or not is_on(league):
		return
	give_back(team.coach, HANDED_OVER)
	_open_market(league)
	refresh(league)


## He forgets the last things he learned, so that so many points can be spent again: the last steps in the kind he cares least for.
static func give_back(who: Learner, points: int) -> void:
	var tree := SkillTree.of(who.tree())
	var back := 0
	while back < points:
		var found := ""
		var least := INF
		for id: String in who.skills:
			var step := BseCoachTree.step_of(who.book, id)
			if tree.skill(id).is_empty() or step == 0:
				continue
			var score := SkillTree.spent(who, tree._skills[id][1]["id"]) * 10.0 - step
			if score < least:
				found = id
				least = score
		if found == "":
			return
		var last := int(who.skills[found])
		back += BseCoachTree.PRICES[last - 1]
		if last == 1:
			who.skills.erase(found)
		else:
			who.skills[found] = last - 1


# --- Hiring assistants ---

## Why nobody can be hired now, or "".
static func closed(league: League) -> String:
	return CLOSED if league.phase in [League.SEASON, League.PLAYOFFS] else ""


## Who looks for a job as an assistant, for each of the two jobs. They are about as good as those who have one.
static func _open_market(league: League) -> void:
	league.coach_market.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("market %d %d %s" % [league.rng.seed, league.year, league.user_team.id])
	var usual := 0.0
	var many := 0
	for team in league.teams:
		for coach in team.assistants:
			usual += level(coach)
			many += 1
	usual /= maxi(many, 1)
	for seat in range(1, ASSISTANTS + 1):
		for i in FOR_HIRE:
			var coach := _assistant(league, dice)
			coach.book["seat"] = seat
			var at := clampi(roundi(dice.randfn(usual, 4.0)), 3, TOP_LEVEL - 5)
			coach.xp = xp_for(at) + dice.randi_range(0, xp_for(at + 1) - xp_for(at) - 1)
			complete(coach)
			league.coach_market.append(coach)


static func for_hire(league: League, seat: int) -> Array[Coach]:
	return league.coach_market.filter(func(coach: Coach) -> bool: return int(coach.book["seat"]) == seat)


## What the user may pay his assistants together, in thousands a year.
static func purse(league: League) -> int:
	var sum := 0.0
	for team in league.teams:
		for coach in team.assistants:
			sum += SkillTree.of().pay(coach.book)
	return roundi(sum / league.teams.size() * PURSE / 10.0) * 10


## What is left of it for one job.
static func room_for(league: League, seat: int) -> int:
	var left := purse(league)
	for coach in league.user_team.assistants:
		if int(coach.book["seat"]) != seat:
			left -= SkillTree.of().pay(coach.book)
	return left


static func refuses(league: League, seat: int, coach: Coach) -> String:
	if closed(league) != "":
		return closed(league)
	var left := room_for(league, seat)
	return "He wants %s, and there is %s." % [wage(SkillTree.of().pay(coach.book)), wage(left)] if SkillTree.of().pay(coach.book) > left else ""


static func wage(thousands: int) -> String:
	return "$%dK" % maxi(thousands, 0) if thousands < 1000 else "$%.2fM" % (thousands / 1000.0)


## The one who had the job looks for another one. Returns what is in the way, or "".
static func hire(league: League, seat: int, coach: Coach) -> String:
	if not coach in league.coach_market:
		return "He isn't looking for a job."
	var wrong := refuses(league, seat, coach)
	if wrong != "":
		return wrong
	var team := league.user_team
	for old: Coach in team.assistants.duplicate():
		if int(old.book["seat"]) == seat:
			team.assistants.erase(old)
			league.coach_market.append(old)
	league.coach_market.erase(coach)
	coach.book.merge({"seat": seat, "years": 0}, true)
	team.assistants.append(coach)
	team.assistants.sort_custom(func(a: Coach, b: Coach) -> bool: return int(a.book["seat"]) < int(b.book["seat"]))
	refresh(league)
	return ""
