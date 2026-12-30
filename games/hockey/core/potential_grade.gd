class_name PotentialGrade
extends RefCounted
## What the scouts expect a player to become, as a grade from A+ to F. The user never sees the number behind it.

## The best first. Each covers STEP points, and the last one everything below.
const GRADES: Array[String] = ["A+", "A", "A-", "B+", "B", "B-", "C+", "C", "C-", "D+", "D", "D-", "F"]
const STEP := 3
const LOWEST_OF_BEST := 94
const MEANS := {
	"A": "a star, if it all goes right",
	"B": "a good player on a good team",
	"C": "a regular in the league",
	"D": "a spare player, or a good one in the minors",
	"F": "unlikely to play in the league",
}
const TIP := "Potential: how good the scouts think he can become, from A+ to F. They are never certain. A question mark means they have seen little of him."


static func index(potential: int) -> int:
	return clampi(ceili((LOWEST_OF_BEST - potential) / float(STEP)), 0, GRADES.size() - 1)


static func of(potential: int) -> String:
	return GRADES[index(potential)]


## The middle of the grade.
static func level(potential: int) -> int:
	return LOWEST_OF_BEST + 1 - index(potential) * STEP


static func explain(player: Player) -> String:
	var grade := of(player.seen_potential())
	return "Potential %s: %s.%s" % [grade, MEANS[grade.left(1)], " The scouts are not sure yet." if Scouting.is_unsure(player) else " Even the best scouts can be wrong."]
