class_name HockeyBug
extends BseBugSport
## What hockey brings to the TV graphics that all sports share: shots, power plays, empty nets, goals and the BonsterCup.


func _init() -> void:
	stat_name = "SHOTS"
	stat_tile = "SOG %d"
	stat_long = "SHOTS ON GOAL"
	word = "GOAL"
	goal_time = Scorebug.GOAL_TIME
	is_marching = true
	is_all_series = true
	has_long_tabs = true
	tab_light = 0.18
	is_middle_alone = true
	shorter = {"POWER PLAY": "PP", "EMPTY NET": "EN"}


func new_state() -> BseBugState:
	return BugState.new()


func cheer(_now: BseBugState, _before: BseBugState, _side: int) -> String:
	return word


## Such as "POWER PLAY 1:43", "5 ON 3 0:20" or "EMPTY NET", or "". Side -1 is for both teams: "4 ON 4".
func alert(bug: BseScorebug, side: int, short := false) -> String:
	var state: BugState = bug.state
	var parts: Array[String] = []
	if side < 0:
		return "%s  %s" % [state.strength, state.time_left] if state.power < 0 and state.strength != "" else ""
	if state.power == side:
		var usual := state.strength == "5 ON 4"
		parts.append("%s  %s" % [("PP" if short else "POWER PLAY") if usual else state.strength, state.time_left])
	if state.empty[side] and not state.finished:
		parts.append("EN" if short or not parts.is_empty() else "EMPTY NET")
	return "  ".join(parts)


func is_tense(state: BseBugState) -> bool:
	return state.time_left != "" or state.empty[0] or state.empty[1]


func shout(said: String, design: String, team: Object) -> String:
	match design:
		"ribbon":
			return "%s  %s" % [said, team.id]
		"stack":
			return said + "!"
	return super(said, design, team)


func has_records(teams: Array) -> bool:
	return teams[0].games_played() + teams[1].games_played() > 0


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


func trophy(color: String) -> String:
	return "<path d='%s' fill='%s'/>" % [BonCup.mark(16.0, 1.0, 30.0), color]


func load_picture(path: String) -> Texture2D:
	return TeamArt._load(path)


func picture_types() -> Array[String]:
	return TeamArt.TYPES
