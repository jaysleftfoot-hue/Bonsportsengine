class_name ProBasketballBug
extends FranchiseBug
## Pro basketball: fouls, seven timeouts, the bonus from the fifth foul of a quarter and the shot clock.

const TIMEOUTS := 7
const BONUS := 5


func _init() -> void:
	most_timeouts = TIMEOUTS
	word = "AND ONE"


## Fouls of the players, which only the box scores of your own games have.
func read_box(state: BseBugState, game: Dictionary) -> void:
	var box: Dictionary = game["box"]
	for man: Man in box.get("men", {}):
		var club: Club = box.get("sides", {}).get(man, man.club)
		if club in [game["home"], game["away"]]:
			state.stat[0 if club == game["home"] else 1] += int(box["men"][man].get("pf", 0))
	var extra := int(box["extra"])
	if extra > 0:
		state.period = "OT" if extra == 1 else "%dOT" % extra


func alert(bug: BseScorebug, side: int, _short := false) -> String:
	var state := bug.state
	if state.finished:
		return ""
	if side < 0:
		return "SHOT  %d" % state.shot_clock if state.shot_clock >= 0 else ""
	return "BONUS" if state.stat[1 - side] >= BONUS and state.clock != "HALF" else ""


func mood(state: BseBugState) -> String:
	return "calm" if state.shot_clock > 10 else ("hurry" if state.shot_clock <= 5 else "alert")


func is_tense(state: BseBugState) -> bool:
	return state.shot_clock >= 0 and state.shot_clock <= 10


## The Bon Finals trophy: a ball dropping into a net of gold.
func trophy(color: String) -> String:
	return "<path d='M16 1.500a7 7 0 1 1 0 14 7 7 0 0 1 0-14zM15.200 3.200v4.500H9.900v1.600h5.300v4.500h1.600V9.300h5.300V7.700h-5.300V3.200zM8 14.500l3 11H9V29h14v-3.500h-2l3-11-3 1.700-1.700 9.300h-6.600L11 16.200z' fill='%s' fill-rule='evenodd'/>" % color
