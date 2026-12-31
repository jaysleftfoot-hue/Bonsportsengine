class_name ImportPreview
extends VBoxContainer
## What a roster file holds, before anything changes: which team is which, the players, and what needs attention.

signal start_wanted(rosters: Dictionary)
signal replace_wanted(rosters: Dictionary)

const NOTES_SHOWN := 200

var league: League
var pack := ""
var found: BseRosterMatch

var _summary: Label
var _notes: VBoxContainer
var _start: Button
var _replace: Button


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_summary = UiKit.paragraph(self, "", UiKit.TITLE)
	var halves := UiKit.row(self, 14)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiKit.column(halves, 12)
	_build_teams(UiKit.panel(left, "Which school is which?"))
	_notes = UiKit.scroll(UiKit.panel(left, "Good to know"))
	for box: Control in left.get_children():
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_players(UiKit.panel(UiKit.column(halves), "Players"))
	var actions := UiKit.row(self, 10)
	_start = UiKit.main_button(actions, "Start a new league with these", _on_start)
	if league:
		_replace = UiKit.button(actions, "Replace rosters in my league", _on_replace)
		var wrong := RosterImport.replace_problem(league)
		if wrong != "":
			UiKit.paragraph(actions, wrong, UiKit.SMALL, UiKit.MUTED)
	_refresh()


func _build_teams(box: VBoxContainer) -> void:
	var list := UiKit.scroll(box)
	var teams := found.teams.duplicate()
	teams.sort_custom(func(a: Array, b: Array) -> bool: return str(a[1]) < str(b[1]))
	var lost := found.unknown()
	for label: String in lost + found.mapping.keys().filter(func(one: String) -> bool: return not one in lost):
		var row := UiKit.row(list)
		var squad: Dictionary = found.file.squads[label]
		var text := UiKit.label(row, "%s  (%s)" % [label, UiKit.plural(squad["players"].size() + squad["reserves"].size(), "player")])
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.clip_text = true
		var choice := UiKit.option(row, ["Leave out"] + teams.map(func(team: Array) -> String: return "%s %s" % [team[1], team[2]]), func(index: int) -> void:
			found.mapping[label] = teams[index - 1][0] if index > 0 else BseRosterMatch.SKIP
			_refresh())
		choice.custom_minimum_size.x = 270
		choice.clip_text = true
		choice.fit_to_longest_item = false
		for i in teams.size():
			if teams[i][0] == found.mapping[label]:
				choice.select(i + 1)


func _build_players(box: VBoxContainer) -> void:
	(box.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var names := {}
	for team: Array in found.teams:
		names[team[0]] = team[1]
	var table := StatTable.make(box, [StatTable.col("Player", 150, {"left": true, "grow": 2.0}), StatTable.col("School", 110, {"left": true, "grow": 1.0}), StatTable.col("Position", 74), StatTable.col("Class", 60), StatTable.col("Overall", 70, {"kind": "rating"})])
	var rows: Array[StatTable.Row] = []
	for label: String in found.file.squads:
		for one: Dictionary in found.file.squads[label]["players"] + found.file.squads[label]["reserves"]:
			rows.append(StatTable.row([{"text": ("%s %s" % [one["first_name"], one["last_name"]]).strip_edges(), "sort": one["last_name"]}, names.get(found.mapping[label], label), one["position"], Player.YEARS[one["year"]] if one.has("year") else "-", one.get("overall", "-")]))
	table.set_rows(rows)


func _refresh() -> void:
	var file := found.file
	var lost := found.unknown()
	var squads := found.by_id()
	_summary.text = "%s on %s. " % [UiKit.plural(file.count, "player"), UiKit.plural(file.squads.size(), "team")]
	_summary.text += "Every school was found." if lost.is_empty() else "%d not found: choose who they are, or their players are left out." % lost.size()
	_summary.add_theme_color_override("font_color", UiKit.TEXT if lost.is_empty() else UiKit.WARNING)
	_start.disabled = squads.is_empty()
	if _replace:
		_replace.disabled = squads.is_empty() or RosterImport.replace_problem(league) != ""
	UiKit.clear(_notes)
	var told: Array = file.problems + RosterImport.notes(squads, found.teams, int(league.rules["scholarships"]) if league else 13)
	for note: String in told.slice(0, NOTES_SHOWN):
		UiKit.paragraph(_notes, note, UiKit.SMALL, UiKit.WARNING if note in file.problems else UiKit.TEXT)
	if told.size() + file.more_problems > NOTES_SHOWN:
		UiKit.label(_notes, "And %d more." % (told.size() + file.more_problems - NOTES_SHOWN), UiKit.SMALL, UiKit.MUTED)
	if told.is_empty():
		UiKit.label(_notes, "Nothing is wrong with this file.", UiKit.SMALL, UiKit.GOOD)


func _on_start() -> void:
	if league:
		UiKit.confirm(self, "Start a new league", "This leaves the league you're playing. Anything since your last save is lost.", "Choose a school", func() -> void: start_wanted.emit(found.by_id()))
	else:
		start_wanted.emit(found.by_id())


func _on_replace() -> void:
	var rosters := found.by_id()
	UiKit.confirm(self, "Replace rosters", "This changes the rosters of %s. Players who aren't in the file leave. Results and careers stay.\n\nA backup of your league is saved first." % UiKit.plural(rosters.size(), "school"), "Replace rosters", func() -> void: replace_wanted.emit(rosters))
