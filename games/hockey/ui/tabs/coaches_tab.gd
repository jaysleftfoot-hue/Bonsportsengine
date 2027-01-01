class_name CoachesTab
extends HubTab
## The head coach and his two assistants, and what they can learn. The GM spends the head coach's points. Assistants use the
## same tree but make up their own minds, and between seasons the GM can hire others. See Staff and SkillTree.

const EFFECT_NAMES := {
	"attack": "making chances", "transition": "getting up the ice", "defense": "our own end", "pressure": "winning pucks", "power": "the power play", "kill": "the penalty kill", "lift": "every night", "road": "road games",
	"playoffs": "the playoffs", "late": "the last period", "lead": "protecting a lead", "learn_F": "young forwards", "learn_D": "young defensemen", "learn_G": "young goalies", "veterans": "old players",
	"fresh": "back-to-back games", "misfits": "players who don't fit", "film": "pro scouting", "free_agents": "free agents' prices", "own_players": "own players' prices", "shifts": "line changes",
}

var _tools: HBoxContainer
var _room: Control
var _foot: Label
var _place := 0
var _kind := ""
var _market := false
var _asked := false


func _ready() -> void:
	_tools = UiKit.row(_head("Coaches"), 12)
	_tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room = Control.new()
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_room)
	_room.resized.connect(_ask)
	_foot = UiKit.short_label(self, "", UiKit.SMALL, UiKit.MUTED)


func refresh() -> void:
	_ask()


## Once a frame is enough, however often the page changes.
func _ask() -> void:
	if not _asked:
		_asked = true
		_build.call_deferred()


func _build() -> void:
	_asked = false
	if league == null or _room.size.x < 700.0:
		return
	SkillTree.use(league.pack)
	UiKit.clear(_room)
	UiKit.clear(_tools)
	_foot.text = ""
	var team := league.user_team
	if team.coach == null or not Staff.is_on(league):
		UiKit.label(_room, "Coaches don't learn anything in this league.", UiKit.BODY, UiKit.MUTED)
		return
	var staff := Staff.of(team)
	_place = clampi(_place, 0, staff.size() - 1)
	_build_tools(team)
	var closed := Staff.closed(league)
	var board := CoachPage.make("coach", staff, _place, _kind, team)
	board.may = _place == 0 and not league.coach_decides
	if _place == 0:
		board.goals = _goals(team)
	else:
		var others := Staff.for_hire(league, _place)
		var find := func(book: Dictionary) -> Coach:
			for one in others + staff:
				if is_same(one.book, book):
					return one
			return null
		board.others = others.map(func(one: Coach) -> Dictionary: return one.book)
		board.looking = _market and closed == ""
		board.cost = func(book: Dictionary) -> String: return Staff.wage(board.tree.pay(book))
		if closed == "":
			board.refuses = func(book: Dictionary) -> String: return Staff.refuses(league, _place, find.call(book))
		board.purse = "%s a year is free for this job" % Staff.wage(Staff.room_for(league, _place))
		board.hired.connect(func(book: Dictionary) -> void:
			var why := Staff.hire(league, _place, find.call(book))
			_market = false
			_kind = ""
			changed.emit.call_deferred(why if why != "" else "%s joins your staff." % book["name"]))
		board.market.connect(func(open_: bool) -> void:
			_market = open_
			_ask())
	board.size = _room.size
	_room.add_child(board)
	_kind = board.chosen
	board.changed.connect(func(words: String) -> void:
		_kind = board.chosen
		Staff.refresh(league)
		changed.emit.call_deferred(words))
	board.coach_chosen.connect(func(which: int) -> void:
		_place = which
		_kind = ""
		_market = false
		_ask())
	_foot.text = _next_to_others(team) if _place == 0 else ("Assistants pick their own skills. " + closed).strip_edges()


func _build_tools(team: Team) -> void:
	var words := UiKit.paragraph(_tools, "Past level %d, the average, it takes playoff wins to learn much more." % Staff.AVERAGE_LEVEL, UiKit.SMALL, UiKit.MUTED)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.label(_tools, "Head coach's points", UiKit.SMALL, UiKit.MUTED).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var choice := UiKit.segments(_tools, ["I spend them", "He decides"], 1 if league.coach_decides else 0, func(index: int) -> void:
		league.coach_decides = index == 1
		if league.coach_decides:
			SkillTree.spend_own(team.coach)
			Staff.refresh(league)
		changed.emit.call_deferred("%s picks his own skills from now on." % team.coach.name if league.coach_decides else "You spend %s's skill points from now on." % team.coach.name))
	choice.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## What brings the head coach the most experience, and how far he is: [words, how many, of how many].
func _goals(team: Team) -> Array:
	var rounds := 0
	var won := 0
	if league.playoffs and league.phase != League.PRESEASON:
		rounds = league.playoffs.rounds_reached(team)
		won = 1 if league.playoffs.champion() == team else 0
	return [["Win a playoff series (+%d XP)" % Staff.SERIES, mini(rounds, 1), 1], ["Win three series (+%d XP)" % (Staff.SERIES * 3), mini(rounds, 3), 3], ["Win the title (+%d XP)" % Staff.TITLE, won, 1]]


## Where the three of them stand out from the other staffs.
func _next_to_others(team: Team) -> String:
	var sizes := {}
	for effect in SkillTree.effects():
		var most := 0.0001
		for other in league.teams:
			most = maxf(most, absf(Staff.effect(other, effect)))
		sizes[effect] = Staff.effect(team, effect) / most
	var keys := sizes.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sizes[a] > sizes[b])
	var best := keys.slice(0, 3).filter(func(effect: String) -> bool: return sizes[effect] > 0.05).map(func(effect: String) -> String: return EFFECT_NAMES[effect])
	var worst := keys.slice(-2).filter(func(effect: String) -> bool: return sizes[effect] < -0.05).map(func(effect: String) -> String: return EFFECT_NAMES[effect])
	var words := ""
	if not best.is_empty():
		words = "Next to other staffs yours helps most with %s." % ", ".join(best)
	if not worst.is_empty():
		words += " It helps least with %s." % " and ".join(worst)
	return words.strip_edges()
