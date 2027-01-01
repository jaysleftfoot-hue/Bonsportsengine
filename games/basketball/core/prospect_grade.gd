class_name ProspectGrade
extends RefCounted
## How good a recruit is now, as grades from A+ to F next to other recruits. The numbers stay hidden until he enrolls, so that
## every class has to be scouted.

const OVERALL := "overall"
## An A+ starts here, and each grade covers STEP points. The usual recruit gets a C.
const LOWEST_OF_BEST := 70
const STEP := 3
## How far off a grade can be when nobody has scouted him, in points.
const MISREAD := 5.5
const TIP := "How good he is now, next to other recruits: from A+ to F, and a C is usual. Scout him to find out. You get the numbers once he enrolls."
const HIDDEN := "?"
## How many of his ratings a scouting report is about: those that count most at his position.
const REPORT := 10

static var _reports := {}


static func hides(player: Player) -> bool:
	return player.year == 0


## The ratings his scouting report is about, the most important first.
static func report(position: String) -> Array:
	if _reports.has(position):
		return _reports[position]
	var weights: Dictionary = Player.WEIGHTS[position]
	var keys := weights.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return weights[a] > weights[b] or weights[a] == weights[b] and a < b)
	_reports[position] = keys.slice(0, REPORT)
	return _reports[position]


## Whether the user has found this out about somebody. Everything about a player in college is known.
static func knows(player: Player, key: String) -> bool:
	if not hides(player) or player.scouted >= 1.0:
		return true
	if player.scouted <= 0.0 or not key in report(player.position):
		return false
	return key in BseRecruiting.uncovered(player.id, player.scouted, report(player.position))


## The place of his grade in PotentialGrade.GRADES.
static func index(player: Player, key: String) -> int:
	var value := player.exact_overall() if key == OVERALL else float(player.rating(key) - Styles.usual(player.position, key))
	if key == "durability":
		value -= 14.0
	elif key == "stamina":
		value -= 8.0
	var seen := value + misread(player, key) * MISREAD
	return clampi(ceili((LOWEST_OF_BEST - seen) / STEP), 0, PotentialGrade.GRADES.size() - 1)


## How wrong the staff is about something, from about -1.5 to 1.5. It goes away as he is scouted.
static func misread(player: Player, key: String) -> float:
	var luck := (absi(hash("%d/%s/%s" % [player.id, player.last_name, key])) % 2001 - 1000) / 1000.0
	if knows(player, key):
		return 0.0
	return (luck + player.scout_error * 0.1) * (1.0 - 0.9 * player.scouted)


static func of(player: Player, key := OVERALL) -> String:
	return PotentialGrade.GRADES[index(player, key)] if knows(player, key) else HIDDEN


## A number for the grade, for colors, bars and sorting. It is the same for everyone with the grade, so it gives nothing away.
static func level(player: Player, key := OVERALL) -> int:
	if not knows(player, key):
		return 0
	return PotentialGrade.LOWEST_OF_BEST + 1 - index(player, key) * PotentialGrade.STEP
