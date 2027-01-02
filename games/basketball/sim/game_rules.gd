class_name GameRules
extends RefCounted
## The rules a game of basketball is played by. As it is made it has those of college. The pro game uses this same engine and
## only brings other rules, see pro(). Times are in seconds and distances in meters.

var is_pro := false
## Halves or quarters, before any overtime.
var periods := 2
var length := 1200.0
var overtime := 300.0
var foul_limit := 5
var shot_clock := 30.0
## After an offensive rebound, and at least this much after a foul near the basket.
var shot_clock_again := 20.0
## Three points from farther out than this, or nearer to the sidelines than the corner line.
var arc := 6.75
var corner := 6.6
## From the middle of the lane to its line.
var lane := 1.83
## Time to cross half court.
var cross := 10.0
## Team fouls in a period that bring free throws, and two of them in any case.
var bonus := 7
var double_bonus := 10
var timeouts := 4
var media_marks: Array[float] = [960.0, 720.0, 480.0, 240.0]
## How much the officials call, against those of college.
var whistle := 1.0
## How much more a three is worth to them than its points, and how good a shot they wait for.
var likes_threes := 1.0
var patience := 1.06
## The minutes some players should get, by id. Everybody else gets those of his place in the order.
var minutes := {}


static func pro() -> GameRules:
	var made := GameRules.new()
	made.is_pro = true
	made.periods = 4
	made.length = 720.0
	made.foul_limit = 6
	made.shot_clock = 24.0
	made.shot_clock_again = 14.0
	made.arc = 7.24
	made.corner = 6.70
	made.lane = 2.44
	made.cross = 8.0
	made.bonus = 5
	made.double_bonus = 5
	made.timeouts = 7
	made.whistle = 0.58
	made.likes_threes = 0.72
	made.patience = 0.99
	made.media_marks = [420.0, 180.0]
	return made


## How much farther out the line is than in college.
func back() -> float:
	return arc - 6.75


## All the time without overtime.
func whole() -> float:
	return periods * length


func length_of(period: int) -> float:
	return length if period <= periods else overtime


## The last period, or overtime.
func is_late(period: int) -> bool:
	return period >= periods


## Teams change ends at the half.
func first_ends(period: int) -> bool:
	return period <= periods / 2


func is_half(period: int) -> bool:
	return period == periods / 2


## Who starts a period with the ball, when `first` won the tip: in college the others, in the pros the others twice and then he.
func starts(period: int, first: int) -> int:
	return first if period == 4 else 1 - first


## How many timeouts are left at the start of a period.
func timeouts_at(period: int, left: int) -> int:
	if is_pro:
		return 2 if period > periods else (mini(left, 4) if period == periods else left)
	return left + 1 if period > periods else (mini(left, 3) if period == 2 else left)


## The clock stops after a basket.
func stops(period: int, left: float) -> bool:
	return left < (120.0 if is_pro and is_late(period) else 60.0) and (is_pro or is_late(period))


## Too many fouls to stay out there for now.
func in_trouble(period: int, fouls: int, left: float) -> bool:
	if is_pro:
		return period < periods and fouls >= period + 1 or period == periods and fouls >= 5 and left > 360.0
	return (period == 1 and fouls >= 2) or (period == 2 and fouls >= 4 and left > 420.0)


## Free throws for an ordinary foul: none, one and then maybe another, or two. `late` are the team's fouls in the last two minutes.
func free_throws(fouls: int, period: int, late: int) -> int:
	if is_pro:
		return 2 if fouls >= (4 if period > periods else bonus) or late >= 2 else 0
	return 2 if fouls >= double_bonus else (1 if fouls >= bonus else 0)


## What breath everybody gets before a period.
func breath(period: int) -> float:
	return 0.35 if is_half(period - 1) else (0.14 if period <= periods else 0.06)


func name_of(period: int) -> String:
	if period > periods:
		return "overtime"
	return ["first ", "second ", "third ", "fourth "][period - 1] + ("quarter" if is_pro else "half")


## For the score graphic.
func short_name(period: int) -> String:
	if period > periods:
		return "OT" if period == periods + 1 else "%dOT" % (period - periods)
	return ["1ST", "2ND", "3RD", "4TH"][maxi(period, 1) - 1]


## For the scoreboard.
func board_name(period: int) -> String:
	return "Overtime" if period > periods else ["1st ", "2nd ", "3rd ", "4th "][period - 1] + ("quarter" if is_pro else "half")


## What the clock says between periods.
func break_name(period: int) -> String:
	return "HALF" if is_half(period) else "END"
