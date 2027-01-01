class_name ProspectGrade
extends RefCounted
## How good a prospect is now, as grades from A+ to F for his age. The numbers stay hidden until a team has drafted him, so that
## every class has to be scouted. A grade says how he compares with other prospects, not with the players in the league.

const OVERALL := "overall"
## An A+ starts here for a usual rating of a prospect, and each grade covers STEP points. The usual prospect gets a C.
const LOWEST_OF_BEST := 61
const STEP := 3
## What prospects are usually better or worse at than that.
const USUAL := {"agility": 6, "faceoffs": -9, "durability": 29, "discipline": 31}
const GOALIE_USUAL := -1
## How far off a grade can be when nobody has scouted him, in points.
const MISREAD := 5.0
const TIP := "How good he is now, next to other prospects: from A+ to F, and a C is usual. The more your scouts see of him, the better it fits. You get the numbers once he is drafted."


## Whether he is somebody nobody has the numbers of: too young for the draft or in it, without a team.
static func hides(player: Player) -> bool:
	return player.age <= PlayerGenerator.PROSPECT_AGE and player.drafted.is_empty() and player.contract_years == 0


## The place of his grade in PotentialGrade.GRADES. `value` is his rating, or left out to look it up.
static func index(player: Player, key: String, value := -1.0) -> int:
	var usual := GOALIE_USUAL if player.is_goalie() and key != Skills.DURABILITY else int(USUAL.get(Skills.main_of(key) if not USUAL.has(key) else key, 0))
	if value < 0.0:
		value = float(player.overall()) if key == OVERALL else player.rating(key)
	var seen := value - usual + Scouting.misread(player, key) * MISREAD
	return clampi(ceili((LOWEST_OF_BEST - seen) / STEP), 0, PotentialGrade.GRADES.size() - 1)


static func of(player: Player, key := OVERALL, value := -1.0) -> String:
	return PotentialGrade.GRADES[index(player, key, value)]


## A number for the grade, for colors, bars and sorting. It is the same for everyone with the grade, so it gives nothing away.
static func level(player: Player, key := OVERALL) -> int:
	return PotentialGrade.LOWEST_OF_BEST + 1 - index(player, key) * PotentialGrade.STEP
