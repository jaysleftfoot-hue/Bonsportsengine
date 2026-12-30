class_name Coach
extends Learner
## The head coach of a team, or an assistant. He makes a small difference every night, picks the tactics the GM leaves to him,
## and decides how much young players learn. How good he is at all of that is his level, from 1 to 50, see Staff. An average
## head coach is level 25. Good teams usually have good coaches, but not always.
## A team can bring its own in league.json: "coach": { "name": "Dale Moreau", "age": 54, "level": 31 }. Only the name is needed.
## Next to that, "tactics", "teaching" and "motivation" say what he is better or worse at than his level.

const SKILLS: Array[String] = ["tactics", "teaching", "motivation"]
## What to expect at each level, and how far a coach can be from it.
const USUAL := {"contender": 78.5, "middle": 74.5, "needs_help": 71.0, "dumpster_fire": 67.0}
## An average coach, and what every level above or below adds. The user never sees these numbers.
const AVERAGE := 74.0
const PER_LEVEL := 0.8
## A new man from outside the league.
const NEWCOMER := 67.0
const SPREAD := 5.0
const SKILL_SPREAD := 6.0
const LIMITS := [40, 99]
const RETIRES_AT := 66
## Rating points every player gains in a game for each point of motivation above the average.
const LIFT := 0.014
## How much more young players learn for each point of teaching above the average.
const LEARNING := 0.01

const PRAISE := {"tactics": "a sharp tactician", "teaching": "great with young players", "motivation": "gets the most out of his players"}

var tactics := 0
var teaching := 0
var motivation := 0


## How good he is at one of the SKILLS: what his level is worth, and what he is better or worse at than the rest.
func rating(skill: String) -> float:
	if xp < 0:
		return float(get(skill))
	return clampf(AVERAGE + (Staff.level(self) - Staff.AVERAGE_LEVEL) * PER_LEVEL + float(get(skill)) - _middle(), LIMITS[0], LIMITS[1])


func _middle() -> float:
	return (tactics + teaching + motivation) / 3.0


## The level that goes with his three skills, before he has any experience.
func level_of_ratings() -> float:
	return Staff.AVERAGE_LEVEL + (_middle() - AVERAGE) / PER_LEVEL


## Such as "Dale Moreau, level 31, a sharp tactician".
func about() -> String:
	return "%s, level %d, %s" % [name, Staff.level(self), PRAISE[best_skill()]]


func best_skill() -> String:
	var best := SKILLS[0]
	for skill in SKILLS:
		if get(skill) > get(best):
			best = skill
	return best


func lift() -> float:
	return (rating("motivation") - AVERAGE) * LIFT


func learning() -> float:
	return clampf(1.0 + (rating("teaching") - AVERAGE) * LEARNING, 0.7, 1.25)


## How much he follows his own taste instead of what suits his players, 1 being the usual.
func stubbornness() -> float:
	return clampf(1.0 - (rating("tactics") - AVERAGE) * 0.025, 0.4, 1.7)


## What is wrong with a team's coach in league.json, or "".
static func problem(entry: Dictionary) -> String:
	if entry.get("coach") == null:
		return ""
	if not entry["coach"] is Dictionary or str((entry["coach"] as Dictionary).get("name", "")).is_empty():
		return "Team %s: \"coach\" needs a \"name\"." % entry["id"]
	var limits := {"age": [25, 90], "level": [1, Staff.TOP_LEVEL]}
	for skill in SKILLS + ["age", "level"]:
		var wrong := LeagueLoader.number_problem(entry["coach"], skill, limits.get(skill, LIMITS))
		if wrong != "":
			return "Team %s, coach: %s" % [entry["id"], wrong]
	return ""


## Gives every team without a coach one, and fills in what is missing about the others.
static func fill(league: League) -> void:
	var is_ranked := league.teams.any(func(team: Team) -> bool: return team.rank > 0)
	for team in league.teams:
		var expected := AVERAGE
		if team.level != "":
			expected = USUAL[team.level]
		elif is_ranked:
			expected = lerpf(USUAL["contender"], USUAL["dumpster_fire"], float(team.rank) / maxi(league.teams.size() - 1, 1))
		_complete(league, team, expected)
	Staff.fill(league)


## Everyone gets a year older. The oldest stop, and a new man can be better or worse.
static func new_year(league: League) -> void:
	for team in league.teams:
		if team.coach == null:
			continue
		team.coach.age += 1
		var rng := _luck(league, team)
		if team.coach.age >= RETIRES_AT and rng.randf() < 0.2 + (team.coach.age - RETIRES_AT) * 0.1:
			var old := team.coach.name
			var helped := team.assistants.duplicate()
			team.coach = Staff.next_head_coach(league, team, rng)
			_complete(league, team, NEWCOMER)
			league.add_news("%s (%s) retired as head coach. %s%s takes over." % [old, team.name, "His assistant " if team.coach in helped else "", team.coach.name], [team])
	Staff.new_year(league)


static func _complete(league: League, team: Team, expected: float) -> void:
	var rng := _luck(league, team)
	var level := expected + rng.randfn(0.0, SPREAD)
	if team.coach == null:
		team.coach = Coach.new()
	var coach := team.coach
	if coach.name == "":
		coach.name = make_name(league, rng)
	if coach.age <= 0:
		coach.age = rng.randi_range(41, 63)
	for skill in SKILLS:
		var value := clampi(roundi(level + rng.randfn(0.0, SKILL_SPREAD)), LIMITS[0], LIMITS[1])
		if int(coach.get(skill)) <= 0:
			coach.set(skill, value)


static func make_name(league: League, rng: RandomNumberGenerator) -> String:
	var first: Array = league.names["first"]
	var last: Array = league.names["last"]
	return "%s %s" % [first[rng.randi() % first.size()], last[rng.randi() % last.size()]]


## His own luck, so that coaches change nothing about which players a league gets.
static func _luck(league: League, team: Team) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("coach %d %d %s" % [league.rng.seed, league.year, team.id])
	return rng


func to_dict() -> Dictionary:
	return {"name": name, "age": age, "tactics": tactics, "teaching": teaching, "motivation": motivation, "xp": xp, "favorite": favorite, "skills": skills}


static func from_dict(data: Variant) -> Coach:
	if not data is Dictionary:
		return null
	var coach := Coach.new()
	coach.name = str(data.get("name", ""))
	coach.age = int(data.get("age", 0))
	for skill in SKILLS:
		coach.set(skill, int(data.get(skill, 0)))
	coach.xp = int(data.get("xp", Staff.xp_for(int(data["level"])) if data.get("level") != null else -1))
	coach.favorite = str(data.get("favorite", ""))
	if data.get("skills") is Dictionary:
		for id: String in data["skills"]:
			coach.skills[id] = int(data["skills"][id])
	return coach
