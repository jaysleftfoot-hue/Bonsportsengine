class_name AmateurScouts
extends RefCounted
## The scouts who look for prospects for the user: where each of them is sent, how good he is and what he has learned. Who
## watches a prospect decides how fast the reports about him come in and how close to the truth they are, and good scouts bring
## more points to spend, which are planned in Scouting. They gain experience like coaches do, see Staff, and the user spends
## their skill points in their own SkillTree. Before the draft a few prospects can also come for a private workout.

const COUNT := 4
## There are more regions than scouts, so something is always left to phone calls.
const REGIONS := {
	"canada": ["Canada", ["CAN"]], "states": ["United States", ["USA"]], "nordic": ["Nordic countries", ["SWE", "FIN", "NOR", "DEN", "DNK"]],
	"central": ["Central Europe", ["CZE", "SVK", "GER", "DEU", "SUI", "CHE", "AUT", "FRA", "SLO", "SVN", "HUN", "POL", "ITA", "GBR", "NED"]],
	"east": ["Eastern Europe", ["RUS", "BLR", "LAT", "LVA", "UKR", "KAZ", "EST", "LTU"]],
}
const GROUPS := {"F": "forwards", "D": "defensemen", "G": "goalies"}
## The level most scouts start at, and how far they are from it.
const NEW_LEVEL := 15
const LEVEL_SPREAD := 4.5
## How many skill points of each scout a new GM can spend again.
const HANDED_OVER := 6
## The scouting points every scout brings for each of his levels.
const POINTS_PER_LEVEL := 1
## How fast reports come in without anyone there, with a scout of NEW_LEVEL, and what his level, home and favorite players add.
const NOBODY := 0.7
const SOMEBODY := 0.9
const FASTER := 0.012
const HOME := 0.08
const KNACK := 0.1
## A second scout in a region helps a little.
const SECOND := 0.07
## How much of the doubt a scout removes for each level above NEW_LEVEL, and about the players he knows best.
const CERTAIN := 0.012
const CERTAIN_KNACK := 0.08
const SUREST := 0.8
## Experience for a week on the road, a full report, calling a gem or a bust, someone he watched being drafted by you, and every
## summer in which such a player is good enough for the league.
const A_WEEK := 20
const A_REPORT := 25
const A_CALL := 75
const A_PICK := 40
const A_REGULAR := 150
const REGULAR_UNTIL := 23
const WORKOUTS := 6
## A workout takes this much of the doubt away, and needs a report that has come this far.
const WORKOUT_SURE := 0.35
const WORKOUT_FROM := 0.5
const WORKOUT_POINTS := 60


static func fill(league: League) -> void:
	SkillTree.use(league.pack)
	for scout in league.scouts:
		complete(league, scout)
		if SkillTree.forget_unknown(scout) and league.scouts_decide:
			SkillTree.spend_own(scout)
	if league.user_team == null or league.scouts.size() >= COUNT:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("scouts %d %s" % [league.rng.seed, league.user_team.id])
	var homes := REGIONS.keys()
	for i in range(league.scouts.size(), COUNT):
		var home: String = homes[i] if i < 3 else homes[dice.randi_range(3, homes.size() - 1)]
		league.scouts.append(_new_scout(league, dice, home, home, [34, 58]))


static func _new_scout(league: League, dice: RandomNumberGenerator, home: String, region: String, ages: Array) -> Scout:
	var scout := Scout.new()
	scout.name = Coach.make_name(league, dice)
	scout.age = dice.randi_range(ages[0], ages[1])
	scout.home = home
	scout.region = region
	scout.knack = ["F", "F", "D", "D", "G"][dice.randi() % 5]
	scout.xp = Staff.xp_for(clampi(roundi(dice.randfn(NEW_LEVEL, LEVEL_SPREAD)), 5, 30))
	complete(league, scout)
	return scout


## Gives a scout a taste and skills to go with his level. The last few are for the GM to choose.
static func complete(league: League, scout: Scout) -> void:
	var branches := SkillTree.branches("scout").keys()
	if branches.is_empty():
		return
	var is_new := scout.favorite == "" and scout.skills.is_empty() and scout.old_skills.is_empty()
	if not scout.favorite in branches:
		scout.favorite = branches[absi(hash("favorite/" + scout.name)) % branches.size()]
	SkillTree.round_out(scout)
	SkillTree.convert(scout)
	if is_new:
		SkillTree.open_own(scout)
		SkillTree.spend_own(scout)
		if not league.scouts_decide:
			Staff.give_back(scout, HANDED_OVER)


## Some of them retire. What they have learned goes with them.
static func new_year(league: League) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("scouts %d %d" % [league.rng.seed, league.year])
	_regulars(league)
	for scout: Scout in league.scouts.duplicate():
		scout.age += 1
		scout.book["years"] = int(scout.book["years"]) + 1
		scout.book["restarted"] = false
		if scout.age >= 68 and dice.randf() < 0.4:
			var place := league.scouts.find(scout)
			league.scouts[place] = _new_scout(league, dice, REGIONS.keys()[dice.randi() % REGIONS.size()], scout.region, [32, 50])
			league.add_news("Scout %s retired. %s takes over his region." % [scout.name, league.scouts[place].name], [league.user_team])


# --- Experience and skills ---

## Gives a scout experience. Ordinary work teaches a good one less, see Staff.routine().
static func reward(league: League, scout: Scout, xp: int, is_routine := false, deed := "") -> void:
	if SkillTree.of("scout").reward([scout.book], maxf(xp * (1.0 + gives(scout, "learning")) * (Staff.routine(scout) if is_routine else 1.0), 1.0), {deed: 1} if deed != "" else {}).is_empty():
		return
	if league.scouts_decide:
		SkillTree.spend_own(scout)
	else:
		league.add_news("Scout %s is now level %d and has %s to spend." % [scout.name, Staff.level(scout), "a skill point" if SkillTree.points(scout) == 1 else "%d skill points" % SkillTree.points(scout)], [league.user_team])


## The one who gets the credit for a prospect, or null.
static func best_for(league: League, player: Player) -> Scout:
	var there := watching(league, player)
	return there[0] if not there.is_empty() else null


## After the user has drafted someone. It only counts when the scouts knew him.
static func drafted(league: League, player: Player) -> void:
	var scout := best_for(league, player)
	if scout and Scouting.share(player) >= WORKOUT_FROM:
		reward(league, scout, A_PICK, false, "picks")


## The young players the user drafted who are good enough by now make a name for those who found them.
static func _regulars(league: League) -> void:
	for player in league.user_team.everyone():
		if player.age > REGULAR_UNTIL or str(player.drafted.get("team", "")) != league.user_team.id or Scouting.share(player) < WORKOUT_FROM:
			continue
		if player.overall() < float(league.talent[player.group()]) - 3.0:
			continue
		var scout := best_for(league, player)
		if scout:
			reward(league, scout, A_REGULAR, false, "finds")


## What one scout's skills give of something, and what those of all of them do together.
static func gives(scout: Scout, effect: String) -> float:
	return float(SkillTree.gives(scout).get(effect, 0.0))


static func total(league: League, effect: String) -> float:
	var sum := 0.0
	for scout in league.scouts:
		sum += gives(scout, effect)
	return sum


## The points a week the scouts bring on top of the usual ones, for their levels and their skills.
static func points_for_levels(league: League) -> int:
	var sum := 0
	for scout in league.scouts:
		sum += Staff.level(scout) * POINTS_PER_LEVEL
	return sum


static func extra_points(league: League) -> int:
	return points_for_levels(league) + roundi(total(league, "points"))


# --- Who watches whom ---

static func region_of(player: Player) -> String:
	for region: String in REGIONS:
		if player.nationality in REGIONS[region][1]:
			return region
	return "central" if player.nationality != "" else ""


## Those who watch a prospect, the best first.
static func watching(league: League, player: Player) -> Array[Scout]:
	var region := region_of(player)
	var found: Array[Scout] = league.scouts.filter(func(scout: Scout) -> bool: return scout.region == region)
	if found.size() > 1:
		found.sort_custom(func(a: Scout, b: Scout) -> bool: return pace(a, player.group()) > pace(b, player.group()))
	return found


## How fast one scout works in his region, 1 being about the usual.
static func pace(scout: Scout, group := "") -> float:
	return SOMEBODY + (Staff.level(scout) - NEW_LEVEL) * FASTER + (HOME if scout.home == scout.region else 0.0) + (KNACK if scout.knack == group else 0.0) \
		+ gives(scout, "pace") + (gives(scout, "know_" + group) if group != "" else 0.0)


## How much comes of the points spent on a prospect.
static func speed(league: League, player: Player) -> float:
	# Leagues without other countries have nobody to send anywhere.
	if league.scouts.is_empty() or player.nationality == "":
		return 1.0
	var there := watching(league, player)
	return minf(NOBODY + total(league, "away"), SOMEBODY) if there.is_empty() else pace(there[0], player.group()) + SECOND * mini(there.size() - 1, 2)


## How much closer to the truth than usual the reports about a prospect are, from 0 to 1. See Player.sure.
static func certainty(league: League, player: Player) -> float:
	var scout := best_for(league, player)
	if scout == null:
		return 0.0
	return clampf((Staff.level(scout) - NEW_LEVEL) * CERTAIN + (CERTAIN_KNACK if scout.knack == player.group() else 0.0)
		+ gives(scout, "eye") + gives(scout, "know_" + player.group()), 0.0, SUREST)


# --- Private workouts ---

static func workouts(league: League) -> int:
	return WORKOUTS + roundi(total(league, "workouts"))


static func workouts_left(league: League) -> int:
	return maxi(workouts(league) - league.workouts.size(), 0)


static func workout_problem(league: League, player: Player) -> String:
	if not player in league.draft.prospects:
		return "He is not in this draft."
	if player.id in league.workouts:
		return "He has been here already."
	if workouts_left(league) == 0:
		return "You have had all %d workouts of this year." % workouts(league)
	if Scouting.share(player) < WORKOUT_FROM:
		return "Your scouts want to know more about him first. He has to be at least half scouted."
	return ""


## Brings a prospect in. Your own people see him up close, so less doubt is left about him.
static func work_out(league: League, player: Player) -> String:
	var wrong := workout_problem(league, player)
	if wrong == "":
		league.workouts.append(player.id)
		player.sure = clampf(player.sure + WORKOUT_SURE + total(league, "workout_sure"), 0.0, 0.85)
		var before := player.sure
		Scouting._study(league, player, mini(WORKOUT_POINTS, Scouting.FULL - player.scouted))
		player.sure = clampf(maxf(player.sure, before), 0.0, 0.85)
	return wrong


# --- What is in the report ---

## From which share of a full report each part is known.
const STYLE := 0.25
const SENSE := 0.5
const CHARACTER := 0.75
const PROJECTION := 1.0

## The player in the league he reminds the scouts of: the same position and style, and about as good as they think he can be.
static func reminds_of(league: League, player: Player) -> Player:
	var best: Player = null
	var least := INF
	for team in league.teams:
		for other in team.roster:
			if other.position != player.position:
				continue
			var gap := absf(other.overall() - player.seen_potential()) + (0.0 if other.style() == player.style() else 6.0) + (0.0 if other.hand() == player.hand() else 1.5)
			if gap < least:
				least = gap
				best = other
	return best


## The number of years until he is as good as an average regular, at the usual pace, or -1 when he may never be.
static func years_away(league: League, player: Player) -> int:
	var wanted := float(league.talent[player.group()]) - 3.0
	var now := float(player.overall())
	var top := float(player.seen_potential())
	if top < wanted:
		return -1
	for years in 10:
		if now >= wanted:
			return years
		var age := player.age + years + 1 - (Development.GOALIE_EXTRA_YEARS if player.is_goalie() else 0)
		now += maxf(top - now, 0.0) * clampf(0.12 + (age - 17) * 0.045, 0.12, 0.5)
	return -1


static func ready_text(league: League, player: Player) -> String:
	var years := years_away(league, player)
	return "He may never play in this league" if years < 0 else ("He could play right away" if years == 0 else ("He needs about a year" if years == 1 else "He needs about %d years" % years))


## The ratings the scouts like best and least, of those they have seen: [good titles, bad titles].
static func standing_out(player: Player) -> Array:
	var keys := (Player.GOALIE_RATINGS if player.is_goalie() else Player.SKATER_RATINGS).filter(func(key: String) -> bool: return Scouting.knows(player, key))
	var middle := player.overall()
	keys.sort_custom(func(a: String, b: String) -> bool: return player.rating(a) > player.rating(b) if player.rating(a) != player.rating(b) else a < b)
	var good: Array[String] = []
	var bad: Array[String] = []
	for key: String in keys.slice(0, 2):
		if player.rating(key) >= middle + 3:
			good.append(Player.full_title(key).to_lower().replace("iq", "IQ"))
	keys.reverse()
	for key: String in keys.slice(0, 2):
		if player.rating(key) <= middle - 3:
			bad.append(Player.full_title(key).to_lower().replace("iq", "IQ"))
	return [good, bad]
