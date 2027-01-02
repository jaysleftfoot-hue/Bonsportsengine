class_name BasketballBug
extends BseBugSport
## What basketball brings to the TV graphics that all sports share: fouls, the bonus, the shot clock, timeouts, ranks and
## seeds, big baskets and the Golden Ladder.


var rules: GameRules


func _init(from: GameRules = null) -> void:
	rules = from if from else GameRules.new()
	goal_time = Scorebug.GOAL_TIME
	most_timeouts = rules.timeouts
	shorter = {"DOUBLE BONUS": "BONUS+"}


func new_state() -> BseBugState:
	return BugState.new()


## "BONUS" or "DOUBLE BONUS", or "". Side -1 is the shot clock, such as "SHOT 14".
func alert(bug: BseScorebug, side: int, _short := false) -> String:
	var state: BugState = bug.state
	if side < 0:
		return "SHOT  %d" % state.shot_clock if state.shot_clock >= 0 and not state.finished else ""
	return state.bonus(side)


func mood(state: BseBugState) -> String:
	return "calm" if state.shot_clock > 10 else ("hurry" if state.shot_clock <= 5 else "alert")


func is_tense(state: BseBugState) -> bool:
	return state.shot_clock >= 0 and state.shot_clock <= 10


## The seed in the national playoffs, else the place in the poll.
func rank(bug: BseScorebug, side: int) -> String:
	var team: Team = bug.teams[side]
	var number := team.seed_number if bug.plan.has("region") else team.rank
	return str(number) if number > 0 else ""


func has_records(teams: Array) -> bool:
	return teams[0].games() + teams[1].games() > 0


func motion() -> bool:
	return UiKit.motion


func crest(team: Object) -> Texture2D:
	# It can have a letter in it.
	logo_font()
	return UiKit.team_picture(team, 128)


func logo_font() -> Font:
	if UiKit.head_font == null:
		# Only without the menus, such as in tests.
		UiKit._make_fonts()
	return UiKit.head_font


## The Golden Ladder: a stepladder with the net of the last game hanging from its top.
func trophy(color: String) -> String:
	return "<g fill='none' stroke='%s' stroke-linecap='round' stroke-linejoin='round'><path d='M10.500 5 5 30M17 5l2.500 25M17.500 6 26 30' stroke-width='2.600'/><path d='M9.300 11h8.200M8.200 16.500h10M7 22h11.500' stroke-width='2.200'/><path d='M8 3.200h12' stroke-width='3.200'/><path d='M22 5.500h8M22.500 5.500l1.500 9h4l1.500-9M23.200 10h5.600M26 5.500v9' stroke-width='1.300'/></g>" % color
