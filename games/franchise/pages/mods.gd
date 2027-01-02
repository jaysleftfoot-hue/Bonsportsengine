class_name ModPages
extends RefCounted
## Mods and rosters: leagues people made themselves, players from a file, templates and logos. The same for every game.


static func _edition_name(on: Canvas, edition: String) -> String:
	for one: Array in on.app.EDITIONS:
		if "%s_%s" % [one[0], "college" if one[1] else "pro"] == edition:
			return one[2]
	return edition


static func _teams_word(edition: String) -> String:
	return "schools" if edition.ends_with("college") else "teams"


## Room for a page: below the title on the first screen, and the usual place in a franchise.
static func _room(on: Canvas, title: String) -> Rect2:
	if on.world:
		return Shared._space(on)
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.025, 0.035, 0.78))
		on.look.say(to, Rect2(170, 18, 1000, 48), title, on.look.head, 34, Color.WHITE))
	Press.make(on, Rect2(40, 24, 110, 38), "Back", on.app.back)
	return Rect2(40, 82, 1200, 612)


# The first page

static func desk(on: Canvas, edition := "") -> void:
	var look := on.look
	var all := _room(on, "Mods and rosters")
	var editions: Array = on.app.EDITIONS.map(func(one: Array) -> String: return "%s_%s" % [one[0], "college" if one[1] else "pro"])
	if edition == "":
		edition = on.app.only
	on.tabs(Rect2(all.position, Vector2(all.size.x, 40)), editions.map(func(one: String) -> String: return _edition_name(on, one)), editions.find(edition), func(i: int) -> void:
		on.app._shown = func(next: Canvas) -> void: desk(next, editions[i])
		on.app.again())
	var left := Rect2(all.position + Vector2(0, 52), Vector2(740, all.size.y - 52))
	var leagues: Array = [{"path": "", "title": Mods.usual()[edition]["name"], "error": "", "teams": 0, "players": 0, "notes": []}]
	leagues.append_array(Mods.list(edition))
	var at := [0]
	on.paint(func(to: Canvas) -> void:
		look.panel(to, left, "Leagues", "%d mod%s found" % [leagues.size() - 1, "" if leagues.size() == 2 else "s"])
		look.tell(to, Rect2(left.position + Vector2(18, left.size.y - 142), Vector2(left.size.x - 36, 76)), _about(leagues[at[0]], edition), 16, Look.BAD if leagues[at[0]]["error"] != "" else look.ink))
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 42), left.size - Vector2(16, 194)), [
		["League", 3.2, "strong", func(one: Dictionary) -> String: return one["title"]],
		["Changes", 2.2, "text", func(one: Dictionary) -> String: return "The game's own league" if one["path"] == "" else ("Can't be used" if one["error"] != "" else "%d %s" % [one["teams"], _teams_word(edition).trim_suffix("" if one["teams"] != 1 else "s")])],
		["Players", 1, "num", func(one: Dictionary) -> String: return str(one["players"]) if one["players"] > 0 else "-"]], leagues, 40)
	var start := Press.make(on, Rect2(left.position + Vector2(18, left.size.y - 58), Vector2(330, 44)), "Start with this league", func() -> void:
		on.app.dive(func(next: Canvas) -> void: Office.choose(next, edition.get_slice("_", 0), edition.ends_with("college"), leagues[at[0]]["path"]), "New franchise"), "main")
	table.chosen.connect(func(one: Dictionary) -> void:
		at[0] = leagues.find(one)
		start.visible = one["error"] == ""
		on.queue_redraw())
	_tools(on, Rect2(left.end.x + 12, left.position.y, all.end.x - left.end.x - 12, left.size.y), edition, func() -> String: return leagues[at[0]]["path"] if leagues[at[0]]["error"] == "" else "")


static func _about(one: Dictionary, edition: String) -> String:
	if one["error"] != "":
		return one["error"]
	if one["path"] == "":
		return "Mods go into the mods folder. The README in there shows how to make one."
	if one["notes"].is_empty():
		return "Everything the mod doesn't change stays as in the game's own league."
	return "%s%s" % [one["notes"][0], "" if one["notes"].size() == 1 else " And %d more like this." % (one["notes"].size() - 1)]


# In a franchise

static func running(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var left := Rect2(all.position, Vector2(520, all.size.y))
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, left, "This league")
		look.say(to, Rect2(room.position, Vector2(room.size.x, 34)), w.title, look.strong, 22, look.ink)
		look.tell(to, Rect2(room.position + Vector2(0, 44), Vector2(room.size.x, 60)), "This is the game's own league." if w.pack == "" else "It comes from the mod \"%s\". Teams and players are kept in your franchise, so it goes on even without the mod." % w.pack.get_file().get_basename(), 16, look.quiet)
		var wrong := Mods.replace_problem(w)
		look.tell(to, Rect2(room.position + Vector2(0, 124), Vector2(room.size.x, 100)), wrong if wrong != "" else "You can replace rosters now. Import a file and look at it first: nothing changes until you say so.", 16, look.ink))
	_tools(on, Rect2(left.end.x + 12, all.position.y, all.end.x - left.end.x - 12, all.size.y), w.edition(), func() -> String: return w.pack)


# What can be done

static func _tools(on: Canvas, place: Rect2, edition: String, pack: Callable) -> void:
	var look := on.look
	var tools: Array = [
		["Import a roster", "Players from a spreadsheet (.csv) or a .json file.", func() -> void: _ask(on, true, "", func(path: String) -> void: open_file(on.app, edition, pack.call(), path)), "main"],
		["Save a template", "A spreadsheet with every column and an example.", func() -> void: _ask(on, false, edition + "_template.csv", func(path: String) -> void: _saved(on, Mods.template(edition, path), path)), "plain"],
		["Team logos", "A folder for every team. Put a logo.png in it.", func() -> void: _show(on, Mods.logo_folder(edition, pack.call())), "plain"],
		["Look again", "Reads the logos again after you changed them.", func() -> void: _again(on, edition, pack.call()), "plain"],
		["Open mods folder", "Leagues go in here. The README shows how.", func() -> void: _show(on, BseMods.prepare(Mods.help().replace("\n", "\r\n"))), "plain"]]
	if on.world:
		tools.insert(1, ["Export rosters", "Every team of this league as a spreadsheet.", func() -> void: _ask(on, false, edition + "_rosters.csv", func(path: String) -> void: _saved(on, Mods.export(on.world, path), path)), "plain"])
	on.paint(func(to: Canvas) -> void: look.panel(to, place, "What do you want to do?"))
	var step := minf((place.size.y - 48) / tools.size(), 88)
	for i in tools.size():
		var spot := Rect2(place.position + Vector2(16, 46 + i * step), Vector2(place.size.x - 32, step - 8))
		var wide := minf(200, spot.size.x * 0.48)
		Press.make(on, Rect2(spot.position + Vector2(0, (spot.size.y - 44) / 2), Vector2(wide, 44)), tools[i][0], tools[i][2], tools[i][3])
		on.paint(func(to: Canvas) -> void:
			var high := look.body.get_multiline_string_size(tools[i][1], HORIZONTAL_ALIGNMENT_LEFT, spot.size.x - wide - 16, 15).y
			look.tell(to, Rect2(spot.position + Vector2(wide + 16, (spot.size.y - high) / 2), Vector2(spot.size.x - wide - 16, high + 6)), tools[i][1], 15, look.ink))


static func _again(on: Canvas, edition: String, pack: String) -> void:
	BseMods.forget_pictures()
	Networks.forget()
	var wrong := BseMods.picture_problems(pack, Mods.teams(Mods.read(edition, pack)["data"]).map(func(team: Array) -> String: return team[0]), "logo", edition)
	on.app.again()
	on.app.say("The logos are up to date." if wrong.is_empty() else wrong[0])


static func _show(on: Canvas, folder: String) -> void:
	if DisplayServer.get_name() != "headless":
		OS.shell_open(folder)
	on.app.say("Opened " + folder.get_file())


static func _saved(on: Canvas, error: Error, path: String) -> void:
	on.app.say("Saved " + path.get_file() if error == OK else "That file can't be written. Is it open in another program?")


static func _ask(on: Canvas, opens: bool, file_name: String, does: Callable) -> void:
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
	on.app.add_child(dialog)
	dialog.popup_centered_ratio(0.7)


# Looking at a file before anything changes

static func open_file(app: Control, edition: String, pack: String, path: String) -> void:
	var file := BseRosterFile.read(path, Mods.form(edition))
	var teams: Array = app.world.clubs.map(func(club: Club) -> Array: return [club.id, club.city, club.name]) if app.world else Mods.teams(Mods.read(edition, pack)["data"])
	var found := BseRosterMatch.new(file, teams)
	app.dive(func(next: Canvas) -> void: preview(next, edition, pack, found, path.get_file()), "Check the file")


static func preview(on: Canvas, edition: String, pack: String, found: BseRosterMatch, file_name: String, tab := 0) -> void:
	var look := on.look
	var all := _room(on, "Check " + file_name)
	var file := found.file
	if file.error != "":
		on.paint(func(to: Canvas) -> void:
			var room := look.panel(to, all, "This file can't be used")
			look.tell(to, room, file.error, 19, look.ink))
		return
	var lost := found.unknown()
	var squads := found.by_id()
	var notes := Mods.roster_notes(edition, squads, found.teams)
	var told: Array = file.problems + notes
	if file.more_problems > 0:
		told.append("And %d more rows with mistakes." % file.more_problems)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, all)
		var words := "%d players on %d %s. " % [file.count, file.squads.size(), _teams_word(edition)]
		words += "Every team was found." if lost.is_empty() else "%d not found: choose who they are, or their players are left out." % lost.size()
		look.say(to, Rect2(all.position + Vector2(18, 8), Vector2(all.size.x - 36, 34)), words, look.strong, 18, look.ink if lost.is_empty() else Look.WARN))
	on.tabs(Rect2(all.position + Vector2(14, 48), Vector2(620, 38)), ["Teams", "Players", "Good to know (%d)" % told.size()], tab, func(i: int) -> void:
		on.app._shown = func(next: Canvas) -> void: preview(next, edition, pack, found, file_name, i)
		on.app.again())
	var room := Rect2(all.position + Vector2(14, 96), all.size - Vector2(28, 164))
	var high := 38.0
	if tab == 0:
		var labels: Array = lost + file.squads.keys().filter(func(label: String) -> bool: return not label in lost)
		var names := {}
		for team: Array in found.teams:
			names[team[0]] = "%s %s" % [team[1], team[2]]
		var table := DataTable.make(on, room, [
			["In the file", 2.4, "strong", func(label: String) -> String: return label],
			["In the game", 2.8, "strong", func(label: String) -> String: return names.get(found.mapping[label], "Left out")],
			["Players", 1, "num", func(label: String) -> int: return file.squads[label]["players"].size() + file.squads[label]["reserves"].size()]], labels, high)
		table.lit = func(label: String) -> bool: return label in lost
		var choose := func(label: String) -> void: on.app.dive(func(next: Canvas) -> void: _which(next, found, label), "Which team is it?")
		table.opened.connect(choose)
		Press.make(on, Rect2(all.end.x - 214, all.position.y + 48, 200, 38), "Change team", func() -> void: choose.call(table.things[table.at]))
	elif tab == 1:
		var rows: Array = []
		for label: String in file.squads:
			for list: String in ["players", "reserves"]:
				for one: Dictionary in file.squads[label][list]:
					rows.append([label, one, list])
		DataTable.make(on, room, [
			["Player", 2.6, "strong", func(row: Array) -> String: return ("%s %s" % [row[1]["first_name"], row[1]["last_name"]]).strip_edges(), func(row: Array) -> String: return row[1]["last_name"]],
			["Team", 2.2, "text", func(row: Array) -> String: return row[0] + (" (farm)" if row[2] == "reserves" else "")],
			["Position", 1, "num", func(row: Array) -> String: return row[1]["position"]],
			["Class" if edition.ends_with("college") else "Age", 0.8, "num", func(row: Array) -> String: return str(row[1].get("year" if edition.ends_with("college") else "age", "-"))],
			["Overall", 1, "num", func(row: Array) -> String: return str(row[1].get("overall", "-")), func(row: Array) -> int: return row[1].get("overall", 0)],
			["Ratings", 1, "num", func(row: Array) -> String: return "%d given" % row[1]["ratings"].size() if not row[1]["ratings"].is_empty() else "-"]], rows, high)
	elif told.is_empty():
		on.paint(func(to: Canvas) -> void: look.say(to, room, "Nothing is wrong with this file.", look.strong, 18, Look.GOOD, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		DataTable.make(on, room, [["Good to know", 1, "text", func(note: String) -> String: return note]], told, 30).at = -1
	var y := all.end.y - 56
	if squads.is_empty():
		return
	Press.make(on, Rect2(all.position.x + 14, y, 360, 44), "New franchise with these", func() -> void:
		on.app.dive(func(next: Canvas) -> void: Office.choose(next, edition.get_slice("_", 0), edition.ends_with("college"), pack, squads), "New franchise"), "main")
	if on.world == null:
		return
	var wrong := Mods.replace_problem(on.world)
	if wrong != "":
		on.paint(func(to: Canvas) -> void: look.tell(to, Rect2(all.position.x + 394, y, all.size.x - 410, 46), wrong, 15, look.quiet))
		return
	var sure := [false]
	Press.make(on, Rect2(all.position.x + 386, y, 360, 44), "Replace rosters", func() -> void:
		if not sure[0]:
			sure[0] = true
			on.app.say("%d rosters change. Press again to do it. A backup is saved first." % squads.size())
			return
		replace(on.app, squads))


## Which of the league's teams a team in the file is.
static func _which(on: Canvas, found: BseRosterMatch, label: String) -> void:
	var look := on.look
	var all := _room(on, "Which team is \"%s\"?" % label)
	on.paint(func(to: Canvas) -> void: look.panel(to, all, "Which team is \"%s\"?" % label))
	var teams: Array = [["", "Leave these players out", ""]]
	var sorted := found.teams.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return str(a[1]) < str(b[1]))
	teams.append_array(sorted)
	var table := DataTable.make(on, Rect2(all.position + Vector2(8, 42), all.size - Vector2(16, 106)), [["Team", 4, "strong", func(team: Array) -> String: return "%s %s" % [team[1], team[2]]], ["Id", 1, "num", func(team: Array) -> String: return team[0]]], teams, 38)
	var take := func(team: Array) -> void:
		found.mapping[label] = team[0]
		on.app.back()
	table.opened.connect(take)
	Press.make(on, Rect2(all.position.x + 14, all.end.y - 56, 300, 44), "This one", func() -> void: take.call(table.things[table.at]), "main")


static func replace(app: Control, squads: Dictionary) -> void:
	app.keep()
	var backup := ""
	if app.path != "":
		backup = Keeper.new_path(app.world).trim_suffix(".bon") + "_backup.bon"
		if DirAccess.copy_absolute(app.path, backup) != OK:
			app.say("The backup couldn't be saved, so nothing was changed.")
			return
	Mods.fill_running(app.world, squads)
	app.keep()
	app.show_world(app.world)
	app.visit("Roster")
	app.say("The rosters are replaced. The backup is in Saved franchises.")
