class_name LeagueStanding
extends RefCounted
## What a league counts for, in words. It follows from the level in the league's file, compared with the main league.

const KINDS := {"farm": "farm league", "top": "pro league", "junior": "junior league", "college": "college league", "school": "school league"}
const MAIN := "Major league"
const WORDS: Array[String] = ["Strong", "Good", "Modest", "Small"]
## How far below the main league the first three words reach, for professionals and for the young.
const PRO_STEPS: Array[float] = [14.5, 19.5, 24.5]
const YOUNG_STEPS: Array[float] = [28.0, 34.5, 37.5]


## The usual overall of a regular in the main league.
static func main_level(league: League) -> float:
	var total := 0.0
	var count := 0
	for position in Player.POSITIONS:
		total += league.quota(position) * float(league.talent[position if position in ["D", "G"] else "F"])
		count += league.quota(position)
	return total / maxf(count, 1.0)


## Such as "Good pro league".
static func words(league: League, world_league: WorldLeague) -> String:
	var below := main_level(league) - world_league.level
	var step := 0
	for limit in PRO_STEPS if world_league.is_pro() else YOUNG_STEPS:
		step += 1 if below > limit else 0
	return "%s %s" % [WORDS[step], KINDS.get(world_league.kind, "league")]


## Its place among the other leagues by level, 1 being the strongest after the main league.
static func place(league: League, world_league: WorldLeague) -> int:
	var better := 0
	for other in league.world.leagues:
		better += 1 if other.level > world_league.level else 0
	return better + 1
