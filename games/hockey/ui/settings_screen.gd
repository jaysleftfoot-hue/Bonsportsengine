class_name SettingsScreen
extends Control
## The look of the menus, importing and exporting rosters, team pictures, and going back to a backup.
## Reached from the start screen and from the GM's office.

signal closed
## A new league with imported rosters, which still needs a team for the user.
signal league_built(league: League)
signal backup_loaded(league: League)
## The text size or the theme file changed, so the screen has to be made again.
signal look_changed

const BACKUP_PREFIX := Saves.BACKUP_PREFIX
const BACKUPS_SHOWN := 5

## The league being played, or null on the start screen.
var league: League
## The league pack that a new league would use.
var pack := LeagueLoader.DEFAULT_PACK
## The page behind "Mods and rosters" on the main menu: only what brings other leagues, players and pictures into the game.
var only_mods := false

static var _theme_changed := false

var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	var column := UiKit.page(self)
	var header := UiKit.row(column)
	UiKit.icon_button(header, "back", "Back (Esc)", func() -> void: closed.emit())
	UiKit.page_title(header, "Mods and rosters" if only_mods else "Settings")
	_body = UiKit.column(column, 10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message = UiKit.paragraph(column, "", UiKit.BODY, UiKit.GOOD)
	_show_menu()


func _show_menu() -> void:
	UiKit.clear(_body)
	if only_mods:
		_show_mods()
		return
	var halves := UiKit.row(UiKit.scroll(_body), 14)
	var left := UiKit.column(halves, 14)
	var list := UiKit.column(halves, 14)
	_build_look(OptionRow.list(left, "Look"))
	if league:
		_build_difficulty(OptionRow.list(left, "Difficulty"))
	var rosters := OptionRow.list(list, "Custom rosters")
	_entry(rosters, "Import custom roster", _on_import, "Use your own players from a spreadsheet (.csv) or a .json file. You see what was found before anything changes.", true)
	if league:
		_entry(rosters, "Export current rosters", _on_export, "Save every team's players to a file you can change in a spreadsheet and import again.")
	_entry(rosters, "Open mods folder", func() -> void: OS.shell_open(LeagueLoader.prepare_mods_folder()), "Drop a mod (a league .json file, or a folder with a league.json) in here, then pick it under New league on the start screen.")
	_entry(rosters, "Save a template", _on_template, "An example file with one made-up player for each position, to show which columns there are.")
	var watching := OptionRow.list(left, "Watching games")
	_switch(watching, "Opening shot", Opening.is_on(), Opening.set_on, "Start outside the arena, with the weather of the day. You can always skip it with a click.")
	_switch(watching, "3D draft", DraftShow.is_on(), DraftShow.set_on, "Watch the draft on a stage with Commissioner Bon. Your own picks walk out in their new jersey. Turn it off to draft on the menu only.")
	OptionRow.choice(watching, "Replays", ["Off", "Goals", "All"], Replays.CHOICES.find(Replays.choice()), func(index: int) -> void: Replays.set_choice(Replays.CHOICES[index]),
			"Goals in slow motion at every speed, and with All penalties at 1x and 2x as well. Any key skips one. The Highlights button shows any of them again.")
	OptionRow.choice(watching, "Above the players", OverHeads.WORDS, OverHeads.CHOICES.find(OverHeads.choice()), func(index: int) -> void: OverHeads.set_choice(OverHeads.CHOICES[index]),
			"Numbers, names, both or nothing above everyone on the ice. You can also change it during a game, with the Labels button or the N key.")
	OptionRow.choice(watching, "Ice sounds", RinkSound.CHOICES, RinkSound.choice(RinkSound.ICE), func(index: int) -> void: RinkSound.set_choice(RinkSound.ICE, index),
			"Skates, sticks, the puck, hits, whistles and the goal horn.")
	OptionRow.choice(watching, "Crowd", RinkSound.CHOICES, RinkSound.choice(RinkSound.CROWD), func(index: int) -> void: RinkSound.set_choice(RinkSound.CROWD, index),
			"The people in the stands. They get louder when the home team attacks.")
	_entry(watching, "Sound credits", _show_credits, "The people whose recordings are used in the game.")
	if league and league.world:
		_build_league(OptionRow.list(left, "This league"))
	if UiKit.team_art():
		_entry(OptionRow.list(list, "Team pictures"), "Team graphics", _on_team_graphics, "Opens the folder for team logos, jerseys and rink pictures. The instructions are inside.")
	PaperOptions.build(OptionRow.list(list, "Newspaper"), _show_menu)
	# Without a league being played they are under Load on the main menu.
	if league:
		_build_backups(list)
	# Every setting is explained here, while the pointer or the keyboard is on it.
	OptionRow.explainer(_body)


func _show_mods() -> void:
	var halves := UiKit.row(UiKit.scroll(_body), 14)
	var left := UiKit.column(halves, 14)
	var list := UiKit.column(halves, 14)
	LeagueLoader.prepare_mods_folder()
	var packs := LeagueLoader.find_packs()
	if not pack in packs and not packs.is_empty():
		pack = packs[0]
	var leagues := OptionRow.list(left, "Leagues")
	OptionRow.choice(leagues, "League to use", packs.map(func(path: String) -> String: return LeagueLoader.title_of(path)), packs.find(pack), func(index: int) -> void: pack = packs[index],
			"The built-in league, or a mod. Imported players and team pictures are for the league chosen here.")
	_entry(leagues, "Open mods folder", func() -> void: OS.shell_open(LeagueLoader.prepare_mods_folder()), "Drop a mod (a league .json file, or a folder with a league.json) in here. It shows up when you come back to this page, and under New league.")
	var rosters := OptionRow.list(list, "Custom rosters")
	_entry(rosters, "Import custom roster", _on_import, "Start a new league with your own players from a spreadsheet (.csv) or a .json file. You see what was found before anything changes.", true)
	_entry(rosters, "Save a template", _on_template, "An example file with one made-up player for each position, to show which columns there are.")
	if UiKit.team_art():
		_entry(OptionRow.list(left, "Team pictures"), "Team graphics", _on_team_graphics, "Opens the folder for team logos, jerseys and rink pictures. The instructions are inside.")
	OptionRow.explainer(_body, "Point at a line to read what it does.")


## Text size and the player's own colors.
func _build_look(box: VBoxContainer) -> void:
	var themes := MenuLook.ids()
	var picker := OptionRow.choice(box, "Theme", themes.map(func(id: String) -> String: return str(MenuLook.about(id)["title"])), themes.find(UiKit.look_id), func(index: int) -> void:
		_theme_changed = true
		UiKit.choose_look(themes[index])
		look_changed.emit.call_deferred(), str(MenuLook.about(UiKit.look_id)["about"]))
	# The screen was made again for the new theme: the keyboard stays where it was.
	if _theme_changed:
		_theme_changed = false
		picker.grab_focus.call_deferred()
	OptionRow.choice(box, "Text size", UiKit.TEXT_SIZES.keys(), UiKit.TEXT_SIZES.keys().find(UiKit.text_size), func(index: int) -> void:
		UiKit.text_size = UiKit.TEXT_SIZES.keys()[index]
		UiKit.save_options()
		look_changed.emit.call_deferred(), "Makes a difference in windows bigger than 1280 x 720.")
	_switch(box, "Reduce motion", not UiKit.motion, func(on: bool) -> void:
		UiKit.motion = not on
		UiKit.save_options(), "Pages, bars and pictures appear at once instead of sliding and fading.")
	_entry(box, "Open theme folder", func() -> void: OS.shell_open(Palette.prepare_folder(MenuLook.colors_path(UiKit.look_id))), "Your own colors and fonts for the menus, on top of the chosen theme. Change theme.json in a text editor. Delete it to get the usual colors back.")
	_entry(box, "Read the theme again", func() -> void: look_changed.emit.call_deferred(), "Shows what you changed without leaving the game.")
	if UiKit.palette.own_lines > 0:
		UiKit.paragraph(box, "Your own theme.json changes %s of this theme." % UiKit.plural(UiKit.palette.own_lines, "thing"), UiKit.SMALL, UiKit.MUTED)
	for problem in UiKit.palette.problems:
		UiKit.paragraph(box, problem, UiKit.SMALL, UiKit.WARNING)


## How hard the GM's job is in the league being played. It takes effect at once and is saved with the league.
func _build_difficulty(box: VBoxContainer) -> void:
	OptionRow.choice(box, "Level", Difficulty.LEVELS, Difficulty.level(league), func(index: int) -> void: Difficulty.set_level(league, index),
			func() -> String: return "%s\nGames on the ice are played the same on every level." % Difficulty.explain(league))


## Choices that belong to the league being played and are saved with it.
func _build_league(box: VBoxContainer) -> void:
	OptionRow.choice(box, LoanSetting.TITLE, LoanSetting.CHOICES, int(LoanMarket.is_on(league)), func(index: int) -> void:
		LoanMarket.set_on(league, index == 1)
		_say("Changed for this league. Save in your office to keep it."), LoanSetting.ABOUT)


## Something that is on or off.
func _switch(parent: Node, title: String, is_on: bool, on_changed: Callable, explanation: String) -> void:
	OptionRow.toggle(parent, title, is_on, on_changed, explanation)


## The folder needs a league to know the teams. On the start screen that is the chosen pack.
func _on_team_graphics() -> void:
	var example := league if league else LeagueLoader.new().load_pack(pack, 1)
	if example == null:
		_say("This league pack can't be read, so its teams aren't known.", UiKit.BAD)
		return
	var art: Variant = UiKit.team_art()
	var folder: String = art.prepare_folder(example)
	var problems: Array[String] = art.problems(example)
	_say("\n".join(problems.slice(0, 5)), UiKit.WARNING)
	OS.shell_open(folder)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


## Something that opens. The parameter at the end is from when the important ones looked different.
func _entry(parent: Node, text: String, action: Callable, explanation: String, _is_main := false) -> void:
	OptionRow.action(parent, text, action, explanation)


func _show_credits() -> void:
	UiKit.clear(_body)
	Credits.show(_body, _show_menu)


func _build_backups(list: Node) -> void:
	var files: Array[String] = []
	for file in DirAccess.get_files_at(Saves.folder) if DirAccess.dir_exists_absolute(Saves.folder) else PackedStringArray():
		if file.begins_with(BACKUP_PREFIX) and file.ends_with(".json"):
			files.append(file)
	if files.is_empty():
		return
	# The names hold the date and time, so the newest is last.
	files.sort()
	files.reverse()
	var box := OptionRow.list(list, "Backups")
	for file: String in files.slice(0, BACKUPS_SHOWN):
		var parts := file.trim_prefix(BACKUP_PREFIX).trim_suffix(".json").split("_")
		OptionRow.action(box, "%s at %s" % [parts[0], parts[1].replace("-", ":") if parts.size() > 1 else ""], _on_load_backup.bind(Saves.folder.path_join(file)),
				"Made automatically before rosters were replaced. The league goes back to how it was then, after you say yes once more.", "Go back to this")


func _on_load_backup(path: String) -> void:
	UiKit.confirm(self, "Go back to a backup", "The league goes back to how it was before the import. Anything since then that you haven't saved is lost.", "Go back", func() -> void:
		var loaded := League.load_save(path)
		if loaded:
			backup_loaded.emit(loaded)
		else:
			_say("That backup could not be read.", UiKit.BAD))


func _say(text: String, color := UiKit.GOOD) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)


func _choose_file(title: String, mode: FileDialog.FileMode, file_name: String, action: Callable) -> void:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = mode
	dialog.use_native_dialog = true
	dialog.title = title
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.current_file = file_name
	dialog.filters = ["*.csv, *.json;Rosters"] if mode == FileDialog.FILE_MODE_OPEN_FILE else ["*.csv;Spreadsheet"]
	dialog.file_selected.connect(func(path: String) -> void:
		action.call(path)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered_ratio(0.7)


func _on_import() -> void:
	_choose_file("Choose a roster file", FileDialog.FILE_MODE_OPEN_FILE, "", open_import)


func _on_export() -> void:
	_choose_file("Export rosters", FileDialog.FILE_MODE_SAVE_FILE, "rosters.csv", func(path: String) -> void:
		_report_saved(RosterFile.write_league(path, league), path))


func _on_template() -> void:
	_choose_file("Save a template", FileDialog.FILE_MODE_SAVE_FILE, "roster_template.csv", save_template)


func save_template(path: String) -> void:
	var example := league if league else LeagueLoader.new().load_pack(pack, 1)
	if example == null:
		_say("This league pack can't be read, so there is nothing to base a template on.", UiKit.BAD)
		return
	_report_saved(RosterFile.write_template(path, example), path)


func _report_saved(error: Error, path: String) -> void:
	if error == OK:
		_say("Saved to %s" % path)
	else:
		_say("The file could not be written: %s. If it is open in another program, close it there first." % error_string(error), UiKit.BAD)


## Reads the file and shows the preview, or why it can't be used.
func open_import(path: String) -> void:
	var file := RosterFile.read(path)
	if file.error != "":
		_say(file.error, UiKit.BAD)
		return
	var loader := LeagueLoader.new()
	var data := loader.read_pack(pack)
	if league == null and data.is_empty():
		_say(loader.error, UiKit.BAD)
		return
	_say("")
	UiKit.clear(_body)
	var preview := ImportPreview.new()
	preview.file_name = path.get_file()
	preview.league = league
	preview.pack = pack
	preview.pack_data = data
	preview.roster_import = RosterImport.new(file, league.teams.map(func(team: Team) -> Dictionary: return {"id": team.id, "city": team.city, "name": team.name}) if league else data["teams"])
	preview.cancelled.connect(_show_menu)
	preview.failed.connect(func(text: String) -> void: _say(text, UiKit.BAD))
	preview.league_built.connect(func(built: League) -> void: league_built.emit(built))
	preview.replace_confirmed.connect(_replace.bind(preview.roster_import))
	_body.add_child(preview)


## Saves a backup first, and changes nothing if that fails.
func _replace(roster_import: RosterImport) -> void:
	var now := Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	var error := league.save(Saves.folder.path_join(BACKUP_PREFIX + now + ".json"))
	if error != OK:
		_say("Nothing was changed, because the backup could not be saved: %s." % error_string(error), UiKit.BAD)
		return
	var lines := roster_import.replace_rosters(league)
	UiKit.clear(_body)
	var box := UiKit.panel(_body, "The new rosters are in")
	for line in lines:
		UiKit.paragraph(box, line)
	UiKit.paragraph(box, "A backup of your league from before the import is in Settings. Your saved league only changes when you press Save.", UiKit.SMALL, UiKit.MUTED)
	var row := UiKit.row(box, 6)
	UiKit.main_button(row, "Back to my office", func() -> void: closed.emit())
	UiKit.button(row, "Settings", _show_menu)
