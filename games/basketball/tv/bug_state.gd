class_name BugState
extends BseBugState
## What a score graphic shows at one moment of a basketball game, with fouls and timeouts. See BseBugState.
## The game engine of today fills it from its log. The 3D game will fill it from the live game, with the shot clock.

## The rules of the game it shows.
var rules := GameRules.new()

## Team fouls of this half.
var fouls: Array[int]:
	get:
		return stat
	set(value):
		stat = value


func _init() -> void:
	timeouts = [rules.timeouts, rules.timeouts]


## The state after line `index` of a game's log. After the last one the game is over.
static func from_log(result: GameResult, index: int) -> BugState:
	var state := BugState.new()
	if result.log.is_empty() or index < 0:
		return final(result) if result.log.is_empty() else state
	var line: Array = result.log[mini(index, result.log.size() - 1)]
	state.points.assign([line[4], line[5]])
	state.fouls.assign([line[6], line[7]])
	state.timeouts.assign([line[8], line[9]])
	state.big = str(line[10]).to_upper()
	state.ball = line[2]
	var number: int = line[0]
	state.period = period_text(number)
	state.clock = clock_text(line[1])
	state.share = snappedf(line[1] / (1200.0 if number <= 2 else 300.0), 0.002)
	if line[1] == 0:
		state.ball = -1
		state.clock = "HALF" if number == 1 else "END"
		state.period = "" if number == 1 else state.period
	if index >= result.log.size() - 1:
		return final(result, state)
	return state


static func final(result: GameResult, last: BugState = null) -> BugState:
	var state := last if last else BugState.new()
	state.points.assign(result.score)
	state.finished = true
	state.winner = result.winner()
	state.clock = "FINAL"
	state.period = result.overtime_text() if not state.rules.is_pro else _pro_overtime(result)
	state.share = 0.0
	state.ball = -1
	state.shot_clock = -1
	state.big = ""
	return state


static func _pro_overtime(result: GameResult) -> String:
	var extra := result.periods.size() - 4
	return "" if extra < 1 else ("OT" if extra == 1 else "%dOT" % extra)


## "BONUS" for a side whose opponents have fouled too often, or "".
func bonus(side: int) -> String:
	if finished or clock == "HALF":
		return ""
	var against := fouls[1 - side]
	if against < rules.bonus:
		return ""
	return "DOUBLE BONUS" if against >= rules.double_bonus and not rules.is_pro else "BONUS"


## Minutes and seconds, or tenths in the last minute when the time isn't whole.
static func clock_text(seconds: float) -> String:
	if seconds < 60.0 and seconds != floorf(seconds):
		return "%.1f" % minf(ceilf(seconds * 10.0 - 0.001) / 10.0, 59.9)
	var whole := ceili(seconds - 0.001)
	return "%d:%02d" % [whole / 60, whole % 60]


static func period_text(number: int) -> String:
	return "1ST" if number <= 1 else ("2ND" if number == 2 else ("OT" if number == 3 else "%dOT" % (number - 2)))
