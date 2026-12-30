class_name Mentors
extends RefCounted
## Veterans who look after the young players of their club. A good example makes a youngster grow faster and slowly rubs off on
## his character. A bad example does the opposite.
## The user can pair his own players. Everyone else's pairs, and those the user leaves alone, are made by the coach.
## Nobody has more than one mentor at a time, and what he learns is counted week by week, so swapping mentors gains nothing.

const TEACHES_FROM := 28
const LEARNS_UNTIL := 23
const PUPILS := 2
const DAYS := 7
## Player.mentor for a youngster the user leaves to the coach, and for one who is to have nobody.
const AUTOMATIC := 0
const NOBODY := -1
## How much faster a youngster grows in a year with the best possible mentor. Counted against the league's average.
const SPEED := 0.6
## The share of the way towards his mentor that a youngster's character goes in a full season.
const RUBS_OFF := 0.25
const TAUGHT: Array[String] = ["drive", "leadership", "cool"]
## A veteran in the main league and a youngster on the farm only see each other now and then.
const APART := 0.6


static func can_teach(player: Player) -> bool:
	return player.age >= TEACHES_FROM and player.contract_years > 0


static func can_learn(player: Player) -> bool:
	return player.age <= LEARNS_UNTIL and player.contract_years > 0


## What kind of example a veteran is, from -1 to 1. People who are listened to do more good, or more harm.
static func example(player: Player) -> float:
	return example_of(player.personality)


static func example_of(traits: Dictionary) -> float:
	var lean := func(key: String) -> float: return (float(traits.get(key, 50)) - 50.0) / 50.0
	return clampf((lean.call("drive") * 0.7 + lean.call("cool") * 0.3) * (1.0 + 0.8 * lean.call("leadership")), -1.0, 1.0)


## How much of each other two players of a team see, from 0 to 1.
static func closeness(team: Team, mentor: Player, pupil: Player) -> float:
	return 1.0 if (mentor in team.roster) == (pupil in team.roster) else APART


# --- Who teaches whom ---

## Every pair of a team, as youngster -> mentor. The most promising youngsters come first.
static func pairs(league: League, team: Team) -> Dictionary:
	var found := {}
	var places := {}
	var pupils: Array[Player] = []
	for player in team.everyone():
		if can_teach(player):
			places[player] = PUPILS
		elif can_learn(player):
			pupils.append(player)
	pupils.sort_custom(func(a: Player, b: Player) -> bool:
		return a.scouted_potential() > b.scouted_potential() if a.scouted_potential() != b.scouted_potential() else a.id < b.id)
	var waiting := pupils
	if team == league.user_team:
		waiting = []
		for pupil in pupils:
			var chosen := _chosen(places, pupil)
			if chosen and places[chosen] > 0:
				found[pupil] = chosen
				places[chosen] -= 1
			elif pupil.mentor != NOBODY:
				waiting.append(pupil)
	var trust := {}
	for mentor: Player in places:
		trust[mentor] = _impression(league, team, mentor)
	for pupil in waiting:
		var best: Player = null
		var most := 0.0
		for mentor: Player in places:
			var score: float = trust[mentor] * closeness(team, mentor, pupil)
			if places[mentor] > 0 and score > most:
				best = mentor
				most = score
		if best:
			found[pupil] = best
			places[best] -= 1
	return found


static func _chosen(mentors: Dictionary, pupil: Player) -> Player:
	if pupil.mentor > 0:
		for mentor: Player in mentors:
			if mentor.id == pupil.mentor:
				return mentor
	return null


## What the coach thinks of a veteran as an example. Coaches who are good teachers are rarely wrong.
static func _impression(league: League, team: Team, mentor: Player) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = PlayerRandomizer.seed_from("%d/%d/%d/%s/mentor" % [league.rng.seed, league.year, mentor.id, team.id])
	var teaching := team.coach.rating("teaching") if team.coach else Coach.AVERAGE
	return example(mentor) + rng.randfn(0.0, clampf(0.22 - (teaching - Coach.AVERAGE) * 0.01, 0.06, 0.4))


## The user picks a mentor for one of his players: a veteran, or null for AUTOMATIC or NOBODY in `otherwise`.
## Returns why it isn't possible, or "".
static func choose(league: League, pupil: Player, mentor: Player, otherwise := AUTOMATIC) -> String:
	var team := league.user_team
	if team == null or not team.has_player(pupil) or not can_learn(pupil):
		return "Only your own players up to %d years old can have a mentor." % LEARNS_UNTIL
	if mentor == null:
		pupil.mentor = otherwise
		return ""
	if not team.has_player(mentor) or not can_teach(mentor):
		return "A mentor has to be on your team and at least %d years old." % TEACHES_FROM
	if chosen_pupils(team, mentor, pupil) >= PUPILS:
		return "%s already looks after %d players, which is the most he can do." % [mentor.full_name(), PUPILS]
	pupil.mentor = mentor.id
	return ""


## How many other youngsters the user has given to a mentor.
static func chosen_pupils(team: Team, mentor: Player, except: Player) -> int:
	var others := 0
	for player in team.everyone():
		if player != except and can_learn(player) and player.mentor == mentor.id:
			others += 1
	return others


# --- What it does ---

## Called after every day of the regular season. Once a week everyone learns something from his mentor.
static func day(league: League) -> void:
	if league.day % DAYS != 0 or Personality.strength(league) <= 0.0:
		return
	for team in league.teams:
		var found := pairs(league, team)
		for pupil: Player in found:
			var mentor: Player = found[pupil]
			var share := closeness(team, mentor, pupil)
			if int(pupil.lessons.get("year", 0)) != league.year:
				pupil.lessons = {"year": league.year}
			_add(pupil, "weeks", share)
			_add(pupil, "help", share * example(mentor))
			for key in TAUGHT:
				_add(pupil, key, share * float(mentor.personality.get(key, 50)))


## Lessons are kept as whole thousandths, because fractions can change a tiny bit in a save.
static func _add(pupil: Player, key: String, amount: float) -> void:
	pupil.lessons[key] = int(pupil.lessons.get(key, 0)) + roundi(amount * 1000.0)


## How many times a season day() has something to do.
static func weeks(league: League) -> int:
	var last := 0
	for fixture in league.fixtures:
		if not fixture.is_playoff():
			last = maxi(last, fixture.day)
	return maxi((last + 1) / DAYS, 1)


## How much faster a player grows because of the mentors he had this season. Asked once the season is over.
static func help(league: League, player: Player) -> float:
	return SPEED * float(player.lessons["help"]) / 1000.0 / weeks(league) if _is_fresh(league, player) else 0.0


## False for a player who learned something years ago and has been abroad since.
static func _is_fresh(league: League, player: Player) -> bool:
	return player.lessons.has("help") and int(player.lessons["year"]) >= league.year - 1


## What the mentors he had this season change about his character, in points by trait.
static func pull(league: League, player: Player) -> Dictionary:
	var changes := {}
	var time := float(player.lessons.get("weeks", 0)) / 1000.0
	if time > 0.0 and _is_fresh(league, player):
		for key in TAUGHT:
			var theirs := float(player.lessons[key]) / 1000.0 / time
			changes[key] = (theirs - float(player.personality.get(key, 50))) * RUBS_OFF * minf(time / weeks(league), 1.0) * minf(Personality.strength(league), 2.0)
	return changes
