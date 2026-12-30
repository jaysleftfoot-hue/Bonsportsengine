class_name Saves
extends RefCounted
## The saved leagues: which there are, and a small card for each with what the main menu shows, so that a whole league
## doesn't have to be read to list it. Every league keeps a file of its own, so a new one never writes over another.
##
## A card is { path, backup, readable, saved (Unix time), league, season, date, phase, team, record, star, odds }. Team and star
## are ready to draw. Cards lie in the folder CARDS and are made again when they are missing or older than their save.

const FOLDER := "user://saves"
## Inside the folder of the saves.
const CARDS := "cards"
## The first league's file, which is what the game's only save used to be called.
const FIRST := "league.json"
const BACKUP_PREFIX := "backup_before_import_"
## Goes up when a card holds something new.
const CARD_VERSION := 1

## Where the saves are. The tests use a folder of their own.
static var folder := FOLDER


## Writes the league and its card.
static func save(league: League, path: String) -> Error:
	var error := league.save(path)
	if error == OK:
		_write_card(path, _describe(league, league.user_team))
	return error


## The file for a league that has never been saved.
static func new_path() -> String:
	var path := folder.path_join(FIRST)
	var number := 2
	while FileAccess.file_exists(path):
		path = folder.path_join("league_%d.json" % number)
		number += 1
	return path


## Where to save a league that was loaded from `path`. A backup stays as it is, so its league gets a new file.
static func path_for(path: String) -> String:
	return new_path() if is_backup(path) else path


static func is_backup(path: String) -> bool:
	return path.get_file().begins_with(BACKUP_PREFIX)


## Every save's file, the newest first.
static func files() -> Array[String]:
	var found: Array[String] = []
	for name in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
		if name.get_extension().to_lower() == "json":
			found.append(folder.path_join(name))
	found.sort_custom(func(a: String, b: String) -> bool:
		var first := FileAccess.get_modified_time(a)
		var second := FileAccess.get_modified_time(b)
		return first > second if first != second else a > b)
	return found


## The card of the league that was saved last, or {} without one. Backups don't count: nobody played them last.
static func latest() -> Dictionary:
	for path in files():
		if not is_backup(path):
			var found := card(path)
			if found["readable"]:
				return found
	return {}


static func card(path: String) -> Dictionary:
	var stamp := _stamp(path)
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(_card_path(path))) if FileAccess.file_exists(_card_path(path)) else null
	if not read is Dictionary or (read as Dictionary).get("stamp") != stamp or not (read as Dictionary).get("team") is Dictionary:
		read = _read_league(path)
		if not (read as Dictionary).is_empty():
			_write_card(path, read)
	return _unpack(path, read)


## Puts a save and its card into the computer's recycle bin.
static func remove(path: String) -> Error:
	if path.get_base_dir() != folder or not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var error := OS.move_to_trash(ProjectSettings.globalize_path(path))
	if error == OK and FileAccess.file_exists(_card_path(path)):
		DirAccess.remove_absolute(_card_path(path))
	return error


## "Saved today at 14:05", or with the date.
static func saved_text(of: Dictionary) -> String:
	var zone := int(Time.get_time_zone_from_system()["bias"]) * 60
	var at := Time.get_datetime_dict_from_unix_time(int(of["saved"]) + zone)
	var clock := "%d:%02d" % [at["hour"], at["minute"]]
	var days := floori((Time.get_unix_time_from_system() + zone) / 86400.0) - floori((int(of["saved"]) + zone) / 86400.0)
	if days <= 0:
		return "Saved today at " + clock
	if days == 1:
		return "Saved yesterday at " + clock
	return "Saved %d-%02d-%02d at %s" % [at["year"], at["month"], at["day"], clock]


# --- Making cards ---

static func _card_path(path: String) -> String:
	return folder.path_join(CARDS).path_join(path.get_file())


## Changes whenever the save does.
static func _stamp(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	return "%d/%d/%d" % [CARD_VERSION, FileAccess.get_modified_time(path), file.get_length() if file else 0]


static func _write_card(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(folder.path_join(CARDS))
	data["stamp"] = _stamp(path)
	var file := FileAccess.open(_card_path(path), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "", false, true))


static func _describe(league: League, team: Team) -> Dictionary:
	if team == null:
		return {}
	var whole := team.to_dict()
	# The card is only for the menu, so it leaves out everything about the team but how it looks.
	for key: String in ["players", "reserves", "dead_cap", "lines", "tactics", "ice", "together", "coach", "assistants"]:
		whole.erase(key)
	var star: Player = null
	for player in team.roster:
		if star == null or (not player.is_goalie() and (star.is_goalie() or player.overall() > star.overall())):
			star = player
	return {"league": league.name, "pack": league.pack, "season": league.season_text(), "date": league.date_text(league.day), "phase": league.phase,
		"team": whole, "star": star.to_dict() if star else null, "odds": league.odds}


## For a save without a card, such as from before there were any: reads the file, but builds only the user's team.
static func _read_league(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not (data as Dictionary).get("teams") is Array:
		return {}
	var version := int((data as Dictionary).get("version", 0))
	if version < 1 or version > League.SAVE_VERSION:
		return {}
	for entry: Variant in data["teams"]:
		if entry is Dictionary and str(entry.get("id")) == str(data.get("user_team")):
			var league := League.new()
			league.name = str(data.get("name", ""))
			league.pack = str(data.get("pack", league.pack))
			league.start_date = str(data.get("start_date", league.start_date))
			league.day = int(data.get("day", 0))
			league.year = int(data.get("year", league.start_date.left(4).to_int()))
			league.phase = str(data.get("phase", League.SEASON))
			league.odds = PlayerRandomizer.merged(data.get("odds", {}))
			var team := Team.from_dict(entry)
			for player: Variant in entry.get("players", []):
				if player is Dictionary:
					team.roster.append(Player.from_dict(player))
			return _describe(league, team)
	return {}


static func _unpack(path: String, data: Dictionary) -> Dictionary:
	var done := {"path": path, "backup": is_backup(path), "readable": not data.is_empty(), "saved": FileAccess.get_modified_time(path)}
	if data.is_empty():
		return done
	done.merge(data)
	var team := Team.from_dict(data["team"])
	# Its own logo and arena, which are looked up by league.
	var league := League.new()
	league.pack = str(data["pack"])
	league.teams.append(team)
	league.find_graphics()
	done["team"] = team
	done["record"] = team.record_text()
	done["star"] = Player.from_dict(data["star"]) if data.get("star") is Dictionary else null
	return done
