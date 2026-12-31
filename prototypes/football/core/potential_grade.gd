class_name PotentialGrade
extends RefCounted
## What the scouts expect a player to become, as a grade from A+ to F. The user never sees the number behind it.

## The best first. Each covers STEP points, and the last one everything below.
const GRADES: Array[String] = ["A+", "A", "A-", "B+", "B", "B-", "C+", "C", "C-", "D+", "D", "D-", "F"]
const STEP := 3
const LOWEST_OF_BEST := 90
const MEANS := {
	"A": "one of the best in the country, if it all goes right",
	"B": "a starter on a tournament team",
	"C": "a regular at most schools",
	"D": "a starter at a small school",
	"F": "unlikely to play much",
}
const TIP := "Potential: how good your staff thinks he can become, from A+ to F. They are never certain. A question mark means they have seen little of him."


static func index(potential: int) -> int:
	return clampi(ceili((LOWEST_OF_BEST - potential) / float(STEP)), 0, GRADES.size() - 1)


static func of(potential: int) -> String:
	return GRADES[index(potential)]


## The middle of the grade.
static func level(potential: int) -> int:
	return LOWEST_OF_BEST + 1 - index(potential) * STEP


static func explain(player: Player) -> String:
	var grade := of(player.seen_potential())
	return "Potential %s: %s.%s" % [grade, MEANS[grade.left(1)], " The scouts are not sure yet." if Recruiting.is_unsure(player) else " Even the best scouts can be wrong."]
