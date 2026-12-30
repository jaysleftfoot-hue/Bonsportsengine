class_name SkillBoard
extends VBoxContainer
## The SkillTree of a coach or a scout to look at, with what the chosen skill does under it and a button to learn it.

signal picked(id: String)
signal learned(text: String)

## The skill the panel at the bottom is about.
var chosen := ""
var _who: Learner
var _is_ours := false


## `is_ours` is whether the user spends his points.
static func make(parent: Node, who: Learner, skill: String, is_ours: bool) -> SkillBoard:
	var board := SkillBoard.new()
	board.add_theme_constant_override("separation", UiKit.SPACE)
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.chosen = skill
	board._who = who
	board._is_ours = is_ours
	parent.add_child(board)
	board._build()
	return board


## A button with who he is, his level and how far the next one is. `lines` are pairs of text and color.
static func card(parent: Node, who: Learner, job: String, about: String, lines: Array, is_on: bool, is_big: bool, on_press: Callable) -> Button:
	var made := Button.new()
	made.custom_minimum_size.y = 172 if is_big else 132
	made.accessibility_name = "%s, %s" % [who.name, job]
	made.pressed.connect(on_press)
	parent.add_child(made)
	var inside := UiKit.margin(made, 12, 9)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := UiKit.row(inside, 12)
	if is_on:
		var bar := ColorRect.new()
		bar.color = UiKit.TEAM_MARK
		bar.custom_minimum_size.x = 5
		row.add_child(bar)
	var box := UiKit.column(row, 1)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.caption(box, job)
	var title := UiKit.short_label(box, who.name, UiKit.HEADING if is_big else UiKit.TITLE)
	UiKit.as_name(title, UiKit.HEADING if is_big else UiKit.TITLE)
	UiKit.short_label(box, about, UiKit.SMALL, UiKit.MUTED)
	level_row(box, who)
	made.tooltip_text = level_tip(who)
	for line: Array in lines:
		var said := UiKit.short_label(box, line[0], line[2] if line.size() > 2 else UiKit.SMALL, line[1])
		if UiKit.look.id != MenuLook.DEFAULT:
			UiKit.fit_text(said, UiKit.TINY - 1)
	_let_through(inside)
	return made


static func level_row(parent: Node, who: Learner) -> HBoxContainer:
	var level := UiKit.row(parent, 10)
	var number := UiKit.label(level, "Level %d" % Staff.level(who), UiKit.TITLE)
	number.add_theme_font_override("font", UiKit.head_font)
	Meter.make(level, Staff.progress(who), 1.0, UiKit.TEAM_MARK, 8.0)
	return level


static func level_tip(who: Learner) -> String:
	var now := Staff.level(who)
	if now >= Staff.TOP_LEVEL:
		return "He is as good as it gets."
	var usual := "Most scouts start around level %d" % AmateurScouts.NEW_LEVEL if who.tree() == "scout" else "An average head coach is level %d" % Staff.AVERAGE_LEVEL
	return "%d more experience to level %d. %s, and level %d is for the Hall of Fame." % [Staff.xp_for(now + 1) - who.xp, now + 1, usual, Staff.TOP_LEVEL]


static func _let_through(control: Control) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in control.get_children():
		if child is Control:
			_let_through(child)


## All branches side by side, each from the top down.
func _build() -> void:
	var columns := UiKit.row(self, UiKit.SPACE)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if SkillTree.skill(chosen, _who.tree()).is_empty():
		chosen = _tip()
	for branch: String in SkillTree.branches(_who.tree()):
		var data: Dictionary = SkillTree.branches(_who.tree())[branch]
		var spent := SkillTree.spent(_who, branch)
		var shell := UiKit.panel(columns)
		var outside := shell.get_parent() as Control
		outside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outside.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outside.custom_minimum_size.x = 100
		shell.add_theme_constant_override("separation", 0)
		shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var top := UiKit.row(shell, 7)
		UiKit.picture(top, Icons.of(branch if Icons.PATHS.has(branch) else ("coach" if _who.tree() == "coach" else "search"), 22), 22).modulate = UiKit.TEAM_MARK if spent > 0 else UiKit.MUTED
		var title := UiKit.short_label(top, data["title"], UiKit.TITLE)
		UiKit.as_name(title, UiKit.TITLE)
		title.tooltip_text = data["text"]
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		var own := UiKit.short_label(shell, ("%s spent" % UiKit.plural(spent, "point")) if spent > 0 else "Nothing yet", UiKit.TINY, UiKit.MUTED)
		own.custom_minimum_size.y = 20
		var skills: Array = data["skills"]
		for i in skills.size():
			if i > 0:
				var link := ColorRect.new()
				link.custom_minimum_size = Vector2(4, 10)
				link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				link.size_flags_vertical = Control.SIZE_EXPAND_FILL
				link.size_flags_stretch_ratio = 0.16
				link.color = UiKit.TEAM_MARK if spent >= int(skills[i]["needs"]) else UiKit.RAISED
				shell.add_child(link)
			_build_node(shell, skills[i])
	_build_detail()


## The first skill he can learn now, or the first there is.
func _tip() -> String:
	var first := ""
	for branch: String in SkillTree.branches(_who.tree()):
		for entry: Dictionary in SkillTree.branches(_who.tree())[branch]["skills"]:
			if first == "":
				first = entry["id"]
			if SkillTree.problem(_who, entry["id"]) == "":
				return entry["id"]
	return first


func _build_node(parent: Node, entry: Dictionary) -> void:
	var id: String = entry["id"]
	var step := int(_who.skills.get(id, 0))
	var most: int = entry["costs"].size()
	var open: bool = SkillTree.spent(_who, entry["branch"]) >= int(entry["needs"])
	var can := _is_ours and SkillTree.problem(_who, id) == ""
	var node := Button.new()
	node.custom_minimum_size = Vector2(80, 60)
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.clip_contents = true
	node.accessibility_name = "%s, %d of %d" % [entry["title"], step, most]
	node.tooltip_text = SkillTree.text(id, maxi(step, 1), _who.tree())
	node.pressed.connect(func() -> void:
		picked.emit(id))
	var color := UiKit.TEAM_PLATE if step > 0 else Color(UiKit.RAISED, 0.85 if open else 0.35)
	var ink := Palette.ink_on(UiKit.TEAM_PLATE) if step > 0 else (UiKit.TEXT if open else UiKit.MUTED)
	for state: String in ["normal", "hover", "pressed"]:
		var look := UiKit.box(color.lightened(0.08) if state == "hover" else color, 6, 4, 6)
		if id == chosen or can:
			look.set_border_width_all(2)
			look.border_color = UiKit.TEXT if id == chosen else UiKit.GO
		node.add_theme_stylebox_override(state, look)
	parent.add_child(node)
	var inside := UiKit.margin(node, 7, 5)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := UiKit.column(inside, 4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.paragraph(box, entry["title"], UiKit.BODY, ink)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiKit.bold_font)
	title.add_theme_constant_override("line_spacing", -3)
	if not open and step == 0:
		var lock := UiKit.picture(box, Icons.of("lock", 16), 16)
		lock.modulate = UiKit.MUTED
		lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		var pips := UiKit.row(box, 5)
		pips.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in most:
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(20 if most < 3 else 14, 7)
			var full := UiKit.GO if i < step else Color(ink, 0.25)
			pip.add_theme_stylebox_override("panel", UiKit.box(full, 0, 0, 4))
			pips.add_child(pip)
	_let_through(inside)


## What the chosen skill does now and after the next step.
func _build_detail() -> void:
	var entry := SkillTree.skill(chosen, _who.tree())
	if entry.is_empty():
		return
	var step := int(_who.skills.get(chosen, 0))
	var most: int = entry["costs"].size()
	var row := UiKit.row(UiKit.panel(self), 18)
	row.custom_minimum_size.y = 84
	var words := UiKit.column(row, 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.short_label(words, "%s  %d/%d" % [entry["title"], step, most], UiKit.HEADING)
	title.add_theme_font_override("font", UiKit.head_font)
	if step > 0:
		_line(words, "Now", SkillTree.text(chosen, step, _who.tree()))
	if step < most:
		_line(words, "Next" if step > 0 else "First step", SkillTree.text(chosen, step + 1, _who.tree()))
	var side := UiKit.column(row, 4)
	side.custom_minimum_size.x = 250
	side.size_flags_horizontal = Control.SIZE_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	var problem := SkillTree.problem(_who, chosen)
	if not _is_ours:
		UiKit.paragraph(side, "%s decides what he learns." % _who.name, UiKit.SMALL, UiKit.MUTED)
	elif problem != "":
		UiKit.paragraph(side, problem, UiKit.SMALL, UiKit.GOOD if step >= most else UiKit.MUTED)
	else:
		var cost: int = entry["costs"][step]
		UiKit.main_button(side, "Learn it for %s" % UiKit.plural(cost, "point"), func() -> void:
			if SkillTree.learn(_who, chosen) == "":
				learned.emit("%s learned %s." % [_who.name, entry["title"]]))


func _line(parent: Node, what: String, text: String) -> void:
	var row := UiKit.row(parent, 10)
	var label := UiKit.label(row, what, UiKit.SMALL, UiKit.MUTED)
	label.custom_minimum_size.x = 64
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UiKit.paragraph(row, text, UiKit.BODY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
