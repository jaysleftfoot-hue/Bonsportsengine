class_name BugState
extends BseBugState
## What a score graphic shows at one moment of a hockey game: goals, shots, power plays and empty nets. See BseBugState.

var goals: Array[int]:
	get:
		return points
	set(value):
		points = value
var shots: Array[int]:
	get:
		return stat
	set(value):
		stat = value
## The side with more skaters, or -1.
var power := -1
## Such as "5 ON 4", when anyone is short.
var strength := ""
## Until that changes.
var time_left := ""
var empty: Array[bool] = [false, false]


static func read(sim: MatchDirector) -> BugState:
	var state := BugState.new()
	state.goals.assign(sim.goals)
	state.shots.assign(sim.shots)
	if sim.is_finished():
		state.finished = true
		state.winner = sim.result.winner()
		state.clock = "FINAL"
		state.period = "" if sim.result.decided_in == "REG" else sim.result.decided_in
		state.share = 0.0
		return state
	state.period = _ordinal(sim.period) if not sim.is_overtime() else sim.period_text()
	state.clock = clock_text(sim.clock)
	state.share = snappedf(sim.clock_share(), 0.002)
	if sim.is_period_over():
		var shootout := sim.goals[0] == sim.goals[1] and sim.result.decided_in == "SO" and sim.is_overtime()
		state.clock = "SHOOTOUT" if shootout else "END"
		state.period = "" if shootout else state.period
	var strength := sim.strength()
	var skaters: Array = strength["skaters"]
	state.empty.assign(strength["empty"])
	if strength["left"] > 0.0:
		state.power = -1 if skaters[0] == skaters[1] else (0 if skaters[0] > skaters[1] else 1)
		state.strength = "%d ON %d" % [skaters.max(), skaters.min()]
		state.time_left = clock_text(strength["left"], false)
	return state


func is_same(other: BseBugState) -> bool:
	return super(other) and time_left == other.time_left and strength == other.strength and power == other.power and empty == other.empty


## Minutes and seconds, or tenths in the last minute of a period.
static func clock_text(seconds: float, tenths := true) -> String:
	if tenths and seconds < 60.0:
		return "%.1f" % maxf(ceilf(seconds * 10.0 - 0.001) / 10.0, 0.0) if seconds < 59.9 else "1:00"
	var whole := ceili(seconds - 0.001)
	return "%d:%02d" % [whole / 60, whole % 60]


static func _ordinal(number: int) -> String:
	return "%d%s" % [number, {1: "ST", 2: "ND", 3: "RD"}.get(number, "TH")]
