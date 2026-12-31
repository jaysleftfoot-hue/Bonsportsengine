class_name ModsScreen
extends Control
## Mods and rosters: which leagues are there, players from a file, templates and logos.

signal closed
## Go and choose a school in the chosen league, with these rosters if there are any.
signal start_wanted(rosters: Dictionary)
signal rosters_replaced(text: String)

## The league being played, or null on the start screen.
var league: League
var save_path := ""
## The league the tools work with.
var pack := ""

var _body: VBoxContainer
var _title: Label
var _message: Label
var _is_preview := false


func _ready() -> void:
	if pack == "":
		pack = league.pack if league else LeagueLoader.in_use
	if not pack in LeagueLoader.packs() and league == null:
		pack = LeagueLoader.DEFAULT_PACK
	var column := UiKit.page(self)
	var header := UiKit.row(column)
	UiKit.icon_button(header, "back", "Back (Esc)", _back)
	_title = UiKit.page_title(header, "Mods and rosters")
	_message = UiKit.paragraph(column, "", UiKit.BODY, UiKit.GOOD)
	_message.visible = false
	_body = UiKit.column(column, 12)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_show_tools()


func _back() -> void:
	if _is_preview:
		_show_tools()
	else:
		closed.emit()


func say(text: String, color := UiKit.GOOD) -> void:
	_message.visible = text != ""
	_message.text = text
	_message.add_theme_color_override("font_color", color)


func _show_tools() -> void:
	_is_preview = false
	_title.text = "Mods and rosters"
	UiKit.clear(_body)
	var halves := UiKit.row(_body, 14)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UiKit.column(halves, 14)
	if league:
		var box := UiKit.panel(left, "This league")
		UiKit.short_label(box, league.name, UiKit.HEADING)
		UiKit.paragraph(box, "This is the game's own league." if not BseMods.is_mod(pack) else "It comes from the mod \"%s\". Keep the mod while you play: names of new players and logos are read from it." % pack.get_file().get_basename(), UiKit.BODY, UiKit.MUTED)
		var wrong := RosterImport.replace_problem(league)
		UiKit.paragraph(box, wrong if wrong != "" else "You can replace rosters now. Import a file and look at it first: nothing changes until you say so.")
	else:
		_build_leagues(UiKit.panel(left, "League to use"))
	(left.get_child(0) as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tools := OptionRow.list(UiKit.column(halves, 14), "What do you want to do?")
	OptionRow.action(tools, "Import a roster", _ask.bind(true, "", open_import), "Players from a spreadsheet (.csv) or a .json file. You see everything before it is used.")
	if league:
		OptionRow.action(tools, "Export rosters", _ask.bind(false, "rosters.csv", func(path: String) -> void: _report(RosterImport.export(league, path), path)), "Every school of this league as a spreadsheet. Change it and import it again.")
	OptionRow.action(tools, "Save a template", _ask.bind(false, "roster_template.csv", func(path: String) -> void: _report(RosterImport.template(path, RosterImport.teams_of(league, pack)), path)), "A spreadsheet with every column and an example for each position.")
	OptionRow.action(tools, "Team logos", func() -> void: _open(RosterImport.logo_folder(pack, RosterImport.teams_of(league, pack))), "Opens a folder with one for every school. Put a logo.png in it.")
	OptionRow.action(tools, "Look again", look_again, "Reads the logos and the mods folder again after you changed them.")
	OptionRow.action(tools, "Open mods folder", func() -> void: _open(BseMods.prepare(RosterImport.help())), "Leagues of your own go in here. The README shows how to make one.")
	OptionRow.explainer(_body, "Point at something to read what it does.")


func _build_leagues(box: VBoxContainer) -> void:
	var list := UiKit.scroll(box)
	for one in LeagueLoader.packs():
		var loader := LeagueLoader.new()
		var data := loader.read(one, "league.json")
		var wrong := loader.error if loader.error != "" else LeagueLoader.problem(data)
		var row := UiKit.row(list)
		var words := UiKit.column(row, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.short_label(words, BseMods.title(one, str(data.get("name", ""))), UiKit.TITLE)
		UiKit.paragraph(words, wrong if wrong != "" else UiKit.plural((data["teams"] as Array).size(), "school"), UiKit.SMALL, UiKit.BAD if wrong != "" else UiKit.MUTED)
		if wrong != "":
			continue
		if one == pack:
			UiKit.main_button(row, "Start", func() -> void:
				LeagueLoader.in_use = one
				start_wanted.emit({}))
		else:
			UiKit.button(row, "Choose", func() -> void:
				pack = one
				say("")
				_show_tools())


func look_again() -> void:
	UiKit.forget_logos()
	var wrong := BseMods.picture_problems(pack, RosterImport.teams_of(league, pack).map(func(team: Array) -> String: return team[0]))
	_show_tools()
	say("Everything is up to date." if wrong.is_empty() else wrong[0], UiKit.GOOD if wrong.is_empty() else UiKit.BAD)


func open_import(path: String) -> void:
	var file := BseRosterFile.read(path, RosterImport.form())
	if file.error != "":
		say("%s: %s" % [path.get_file(), file.error], UiKit.BAD)
		return
	say("")
	_is_preview = true
	_title.text = "Check " + path.get_file()
	UiKit.clear(_body)
	var preview := ImportPreview.new()
	preview.league = league
	preview.pack = pack
	preview.found = BseRosterMatch.new(file, RosterImport.teams_of(league, pack))
	preview.start_wanted.connect(func(rosters: Dictionary) -> void:
		LeagueLoader.in_use = pack
		start_wanted.emit(rosters))
	preview.replace_wanted.connect(_replace)
	_body.add_child(preview)


## Saves a backup first. Without one nothing is changed.
func _replace(rosters: Dictionary) -> void:
	var backup := save_path.get_basename() + "_before_import.json"
	DirAccess.make_dir_recursive_absolute(backup.get_base_dir())
	if league.save(backup) != OK:
		say("The backup couldn't be saved, so nothing was changed.", UiKit.BAD)
		return
	RosterImport.replace(league, rosters)
	rosters_replaced.emit("The rosters of %s are replaced. The league from before is in %s." % [UiKit.plural(rosters.size(), "school"), backup.get_file()])


func _report(error: Error, path: String) -> void:
	say("Saved to %s." % path if error == OK else "That file can't be written. Is it open in another program?", UiKit.GOOD if error == OK else UiKit.BAD)


func _open(folder: String) -> void:
	if DisplayServer.get_name() != "headless":
		OS.shell_open(folder)
	say("The folder is %s." % folder)


func _ask(opens: bool, file_name: String, does: Callable) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE if opens else FileDialog.FILE_MODE_SAVE_FILE
	dialog.use_native_dialog = true
	dialog.title = "Choose a roster file" if opens else "Save as"
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.current_file = file_name
	dialog.filters = PackedStringArray(["*.csv, *.json;Rosters"] if opens else ["*.csv;Spreadsheet"])
	dialog.file_selected.connect(func(path: String) -> void:
		dialog.queue_free()
		does.call(path))
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered_ratio(0.7)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
