class_name Difficulty
extends RefCounted
## Six levels. They only change how other people deal with you. Every game is played the same on all of them, and nobody's
## players get better or worse.

const NORMAL := 3
const TITLES: Array[String] = ["Pickup Game", "High School", "Small College", "Big-Time College", "All-American", "Bon Hall of Fame"]
## How quickly recruits warm to you.
const WARMTH: Array[float] = [1.4, 1.22, 1.1, 1.0, 0.92, 0.85]
## How much the athletic director minds a goal you miss.
const PATIENCE: Array[float] = [0.4, 0.6, 0.8, 1.0, 1.15, 1.3]


static func level(league: League) -> int:
	return clampi(int(league.rules.get("difficulty", NORMAL)), 0, TITLES.size() - 1)


static func warmth(league: League) -> float:
	return WARMTH[level(league)]


static func patience(league: League) -> float:
	return PATIENCE[level(league)]


static func explain(at: int) -> String:
	if at == NORMAL:
		return "The normal game. Recruits treat you like every other coach, and the athletic director is fair."
	var more := roundi(absf(WARMTH[at] - 1.0) * 100.0)
	return "Recruits warm to you %d%% %s, and the athletic director is %s. Games are played the same on every level." % [more, "faster" if at < NORMAL else "slower", "more patient" if at < NORMAL else "harder to please"]
