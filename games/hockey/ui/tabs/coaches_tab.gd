class_name CoachesTab
extends HubTab
## The head coach and his two assistants, and what they can learn. The GM spends the head coach's skill points.
## Assistants use the same tree but make up their own minds. See Staff and SkillTree.

const JOBS: Array[String] = ["Head coach", "Assistant coach", "Assistant coach"]

var _people: VBoxContainer
var _tree: VBoxContainer
var _place := 0
## The skill the panel at the bottom is about.
var _skill := ""
var _head_bar: HBoxContainer
var _tools: HBoxContainer


func _ready() -> void:
	_head_bar = _head("Coaches")
	_tools = UiKit.row(_head_bar, 12)
	_tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var halves := UiKit.row(self, UiKit.SPACE)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_people = UiKit.scroll(halves)
	_people.add_theme_constant_override("separation", UiKit.SPACE)
	var frame := _people.get_parent() as Control
	frame.custom_minimum_size.x = 300
	frame.size_flags_horizontal = Control.SIZE_FILL
	_tree = UiKit.column(halves, UiKit.SPACE)
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func refresh() -> void:
	SkillTree.use(league.pack)
	for part: Control in [_people, _tree, _tools]:
		UiKit.clear(part)
	var team := league.user_team
	if team.coach == null or not Staff.is_on(league):
		UiKit.paragraph(_tree, "Coaches don't learn anything in this league.", UiKit.BODY, UiKit.MUTED)
		return
	var staff := Staff.of(team)
	_place = clampi(_place, 0, staff.size() - 1)
	_build_tools(team)
	for i in staff.size():
		_build_person(staff[i], i)
	_build_effects(team)
	var board := SkillBoard.make(_tree, staff[_place], _skill, _place == 0 and not league.coach_decides)
	_skill = board.chosen
	board.picked.connect(func(id: String) -> void:
		_skill = id
		refresh.call_deferred())
	board.learned.connect(func(text: String) -> void:
		Staff.refresh(league)
		changed.emit.call_deferred(text))


func _build_tools(team: Team) -> void:
	var words := UiKit.paragraph(_tools, "Every level brings a skill point. Past level %d, the average, it takes playoff wins to learn much more." % Staff.AVERAGE_LEVEL, UiKit.SMALL, UiKit.MUTED)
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


func _build_person(coach: Coach, place: int) -> void:
	var lines: Array = [["Chooses himself. Half of it reaches the team.", UiKit.MUTED, UiKit.TINY]]
	if place == 0:
		var free := SkillTree.points(coach)
		lines = [["%s, %s" % [Staff.title(coach), Coach.PRAISE[coach.best_skill()]], UiKit.MUTED], [UiKit.plural(free, "skill point") + " to spend", UiKit.go_ink() if free > 0 else UiKit.MUTED, UiKit.BODY]]
	SkillBoard.card(_people, coach, JOBS[mini(place, 2)], "%d years old, %s" % [coach.age, str(SkillTree.branches()[SkillTree.specialty(coach)]["title"]).to_lower()], lines,
		place == _place, place == 0, func() -> void:
			_place = place
			refresh.call_deferred())


const EFFECT_NAMES := {
	"attack": "Making chances", "transition": "Up the ice", "defense": "Own end", "pressure": "Winning pucks", "power": "Power play", "kill": "Penalty kill", "lift": "Every night", "road": "On the road",
	"playoffs": "Playoffs", "late": "Last period", "lead": "Protecting a lead", "learn_F": "Young forwards", "learn_D": "Young defensemen", "learn_G": "Young goalies", "veterans": "Old players",
	"fresh": "Back-to-back games", "misfits": "Players who don't fit", "film": "Pro scouting", "free_agents": "Free agents' prices", "own_players": "Own players' prices", "shifts": "Line changes",
}


## What the three of them come to next to the rest of the league: the best and the worst.
func _build_effects(team: Team) -> void:
	var box := UiKit.panel(_people, "Next to other staffs")
	(box.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	var sizes := {}
	for effect in SkillTree.effects():
		var most := 0.0001
		for other in league.teams:
			most = maxf(most, absf(Staff.effect(other, effect)))
		sizes[effect] = Staff.effect(team, effect) / most
	var keys := sizes.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return absf(sizes[a]) > absf(sizes[b]))
	for effect: String in keys.slice(0, 7 if size.y > 620.0 else 5):
		var value := Staff.effect(team, effect)
		var row := UiKit.row(box, 8)
		var title := UiKit.short_label(row, EFFECT_NAMES[effect], UiKit.SMALL)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.label(row, ("%+.1f%%" % (value * 100.0) if effect in SkillTree.SHARES else "%+.2f" % value), UiKit.SMALL, UiKit.GOOD if value > 0.0 else UiKit.WARNING)
