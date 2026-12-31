class_name BseRosterFile
extends RefCounted
## Reads players by team from a .csv or .json file and writes them to .csv. Only ever reads text. Mistakes in single rows are
## listed and skipped, so that one bad row does not spoil the rest.

const MAX_BYTES := 12_000_000
const MAX_PLAYERS := 40_000
const MAX_NAME := 30
## This many mistakes are told one by one.
const MAX_TOLD := 200

var form: BseRosterForm
## Team as written in the file -> { "players": [...], "reserves": [...] }. A player is { first_name, last_name, position,
## ratings } and whatever else the file says.
var squads := {}
## What went wrong, one line each, with the row number.
var problems: Array[String] = []
var more_problems := 0
## Set when nothing could be read at all.
var error := ""
var count := 0
var _seen := {}
var _numbers := {}


static func read(path: String, new_form: BseRosterForm) -> BseRosterFile:
	var made := BseRosterFile.new()
	made.form = new_form
	var ending := path.get_extension().to_lower()
	if not ending in ["csv", "json"]:
		made.error = "Choose a .csv or .json file. From a spreadsheet, use Save As and pick CSV."
		return made
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		made.error = "The file could not be opened: %s." % error_string(FileAccess.get_open_error())
		return made
	if file.get_length() > MAX_BYTES:
		made.error = "The file is too big (%.1f MB). Rosters can be up to %d MB." % [file.get_length() / 1_000_000.0, MAX_BYTES / 1_000_000]
		return made
	var text := decode(file.get_buffer(file.get_length()))
	if text.strip_edges() == "":
		made.error = "The file is empty."
	elif ending == "csv":
		made._read_csv(text)
	else:
		made._read_json(text)
	if made.error == "" and made.count == 0:
		made.error = "No players could be read from the file."
		if not made.problems.is_empty():
			made.error += " " + made.problems[0]
	return made


## Players that are written in a league's own file, in the same words: what is wrong with them comes out in `problems`.
static func from_lists(teams: Array, new_form: BseRosterForm) -> BseRosterFile:
	var made := BseRosterFile.new()
	made.form = new_form
	made._read_teams(teams)
	return made


func _wrong(words: String) -> void:
	if problems.size() < MAX_TOLD:
		problems.append(words)
	else:
		more_problems += 1


# Reading

## Spreadsheets save as UTF-8, UTF-16 or the computer's old code page.
static func decode(bytes: PackedByteArray) -> String:
	if bytes.size() >= 2 and ((bytes[0] == 0xFF and bytes[1] == 0xFE) or (bytes[0] == 0xFE and bytes[1] == 0xFF)):
		return bytes.get_string_from_utf16().trim_prefix("\uFEFF")
	if _is_utf8(bytes):
		return bytes.get_string_from_utf8().trim_prefix("\uFEFF")
	return bytes.get_string_from_multibyte_char()


static func _is_utf8(bytes: PackedByteArray) -> bool:
	var following := 0
	for byte in bytes:
		if following > 0:
			if byte & 0xC0 != 0x80:
				return false
			following -= 1
		elif byte >= 0x80:
			if byte & 0xE0 == 0xC0:
				following = 1
			elif byte & 0xF0 == 0xE0:
				following = 2
			elif byte & 0xF8 == 0xF0:
				following = 3
			else:
				return false
	return following == 0


func _read_csv(text: String) -> void:
	var rows := split(text)
	var top := 0
	while top < rows.size() and "".join(rows[top]).strip_edges() == "":
		top += 1
	if top >= rows.size():
		error = "The file is empty."
		return
	var keys: Array[String] = []
	var unknown: Array[String] = []
	for heading: String in rows[top]:
		var key := form.column(heading)
		if key == "" and heading.strip_edges() != "":
			unknown.append(heading.strip_edges().left(MAX_NAME))
		keys.append("" if key in keys else key)
	for needed: String in ["team", "position"]:
		if not needed in keys:
			error = "There is no \"%s\" column. The first row has to hold the column names." % needed
			return
	if not "name" in keys and not "last_name" in keys:
		error = "There is no \"name\" column. Use \"name\", or \"first_name\" and \"last_name\"."
		return
	if not unknown.is_empty():
		_wrong("These columns are not used: %s." % ", ".join(unknown))
	for i in range(top + 1, rows.size()):
		var row: Array = rows[i]
		if "".join(row).strip_edges() == "":
			continue
		var values := {}
		for k in mini(row.size(), keys.size()):
			if keys[k] != "":
				values[keys[k]] = row[k]
		if not _add(values, "Row %d" % (i + 1)):
			return


## A file as rows of cells. Cells in quotes can hold separators, line breaks and "" for a quote.
static func split(text: String) -> Array:
	var lines := text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
	var separator := ""
	if lines[0].strip_edges().to_lower().begins_with("sep=") and lines[0].length() > 4:
		separator = lines[0][4]
		lines[0] = ""
	else:
		var headings := lines[0]
		for line in lines:
			if line.strip_edges() != "":
				headings = line
				break
		var most := -1
		for option: String in [",", ";", "\t"]:
			if headings.count(option) > most:
				most = headings.count(option)
				separator = option
	var rows: Array = []
	var i := 0
	while i < lines.size():
		var line := lines[i]
		i += 1
		if not "\"" in line:
			rows.append(Array(line.split(separator)))
			continue
		# An odd number of quotes means the cell goes on in the next line.
		while line.count("\"") % 2 == 1 and i < lines.size():
			line += "\n" + lines[i]
			i += 1
		rows.append(_cells(line, separator))
	return rows


static func _cells(line: String, separator: String) -> Array:
	var cells: Array = []
	var cell := ""
	var quoted := false
	var i := 0
	while i < line.length():
		var character := line[i]
		if quoted:
			if character != "\"":
				cell += character
			elif i + 1 < line.length() and line[i + 1] == "\"":
				cell += "\""
				i += 1
			else:
				quoted = false
		elif character == "\"":
			quoted = true
		elif character == separator:
			cells.append(cell)
			cell = ""
		else:
			cell += character
		i += 1
	cells.append(cell)
	return cells


## Accepts a whole league file, a set of teams, or a list of players that each name their team.
func _read_json(text: String) -> void:
	var json := JSON.new()
	if json.parse(text) != OK:
		error = "The file is not valid JSON. Line %d: %s." % [json.get_error_line() + 1, json.get_error_message()]
		return
	var data: Variant = json.data
	if data is Array:
		_read_list("", "", data)
	elif not data is Dictionary:
		error = "The file should list players by team, like league.json does."
	elif data.get("teams") is Array or data.get("clubs") is Array:
		_read_teams(data["teams"] if data.get("teams") is Array else data["clubs"])
	elif data.get("players") is Array:
		_read_list("", "", data["players"])
	else:
		for name: String in data:
			var team: Variant = data[name]
			if team is Array:
				team = {"players": team}
			if not team is Dictionary:
				_wrong("%s should be a list of players." % name.left(MAX_NAME))
			elif not _read_team(name, team):
				return


func _read_teams(teams: Array) -> void:
	for team: Variant in teams:
		if team is Dictionary and not _read_team(str(team.get("id", team.get("name", ""))), team):
			return


func _read_team(name: String, team: Dictionary) -> bool:
	for list: String in ["players", "reserves"]:
		if not team.get(list, []) is Array:
			_wrong("%s: \"%s\" should be a list." % [name, list])
		elif not _read_list(name, "reserves" if list == "reserves" else "", team.get(list, [])):
			return false
	return true


func _read_list(name: String, squad: String, players: Array) -> bool:
	for i in players.size():
		var where := "%splayer %d" % [name + ", " if name != "" else "", i + 1]
		if not players[i] is Dictionary:
			_wrong("%s: should be a set of named values." % where)
			continue
		var values := {}
		var entry: Dictionary = players[i]
		for source: Dictionary in [entry, entry["ratings"] if entry.get("ratings") is Dictionary else {}]:
			for heading: String in source:
				var key := form.column(heading)
				if key != "" and not source[heading] is Dictionary and not source[heading] is Array and source[heading] != null:
					values[key] = str(source[heading])
		if name != "":
			values["team"] = name
		if squad != "":
			values["squad"] = squad
		var had := count
		if not _add(values, where.left(1).to_upper() + where.substr(1)):
			return false
		# Things only one game knows, such as looks, go along as they are for the game to check.
		if count > had:
			var made: Dictionary = (squads[str(values["team"]).strip_edges().left(MAX_NAME * 2)]["reserves" if _is_spare(values) else "players"] as Array)[-1]
			for heading: String in entry:
				if entry[heading] is Dictionary and heading != "ratings":
					made[heading] = entry[heading]
	return true


func _is_spare(values: Dictionary) -> bool:
	return BseRosterForm.simplify(str(values.get("squad", ""))) in BseRosterForm.SPARE


## One row of text becomes a player. False when the file has too many.
func _add(values: Dictionary, where: String) -> bool:
	var player := _name(values)
	var full := (str(player["first_name"]) + " " + str(player["last_name"])).strip_edges()
	if full == "":
		_wrong("%s: skipped, because there is no name." % where)
		return true
	var team := str(values.get("team", "")).strip_edges().left(MAX_NAME * 2)
	if team == "":
		_wrong("%s: %s was skipped, because there is no team." % [where, full])
		return true
	where = "%s (%s)" % [where, full]
	var written := str(values.get("position", ""))
	player["position"] = _position(written, team)
	if player["position"] == "":
		_wrong("%s: skipped, because the position \"%s\" isn't one of %s." % [where, written.strip_edges().left(20), ", ".join(form.positions.keys())])
		return true
	for key: String in form.numbers:
		_number(values, key, form.numbers[key], player, where)
	for key: String in form.choices:
		var text := str(values.get(key, "")).strip_edges()
		if text == "":
			continue
		var plain := BseRosterForm.simplify(text)
		for kept: Variant in form.choices[key]:
			if plain == BseRosterForm.simplify(str(kept)) or plain in form.choices[key][kept]:
				player[key] = kept
		if not player.has(key):
			_wrong("%s: \"%s\" isn't a %s. One is chosen for him instead." % [where, text.left(20), key.replace("_", " ")])
	for key in form.words:
		var text := clean(str(values.get(key, "")))
		if text != "":
			player[key] = text
	var ratings := {}
	for key: String in form.rating_keys(player["position"]):
		_number(values, key, form.rating_limits, ratings, where)
	player["ratings"] = ratings
	var without := player.duplicate()
	without.erase("number")
	var same := JSON.stringify([team, without])
	if _seen.has(same):
		_wrong("%s: skipped, because he is already in %s." % [where, str(_seen[same]).left(1).to_lower() + str(_seen[same]).substr(1)])
		return true
	_seen[same] = where.get_slice(" (", 0)
	if player.has("number"):
		var spot := "%s/%d" % [BseRosterForm.simplify(team), player["number"]]
		if _numbers.has(spot) and not _is_spare(values):
			_wrong("%s: number %d is already used by %s, so he gets another one." % [where, player["number"], _numbers[spot]])
			player.erase("number")
		else:
			_numbers[spot] = full
	if count >= MAX_PLAYERS:
		error = "The file has more than %d players." % MAX_PLAYERS
		return false
	if not squads.has(team):
		squads[team] = {"players": [], "reserves": []}
	(squads[team]["reserves" if _is_spare(values) else "players"] as Array).append(player)
	count += 1
	return true


## "" when nobody plays there. "LT/LG" is somebody whose place is LT.
func _position(written: String, team: String) -> String:
	var plain := BseRosterForm.simplify(written.replace("/", ",").get_slice(",", 0))
	var fitting: Array[String] = []
	for key: String in form.positions:
		if plain == BseRosterForm.simplify(key):
			return key
		if plain in form.positions[key]:
			fitting.append(key)
	if fitting.size() < 2:
		return "" if fitting.is_empty() else fitting[0]
	var best := fitting[0]
	var fewest := MAX_PLAYERS
	for key in fitting:
		var many := 0
		for one: Dictionary in squads.get(team, {}).get("players", []):
			many += int(one["position"] == key)
		if many < fewest:
			fewest = many
			best = key
	return best


static func _name(values: Dictionary) -> Dictionary:
	var first := clean(str(values.get("first_name", "")))
	var last := clean(str(values.get("last_name", "")))
	if values.has("name") and last == "":
		var whole := str(values["name"])
		if "," in whole:
			last = clean(whole.get_slice(",", 0))
			first = clean(whole.get_slice(",", 1))
		else:
			whole = clean(whole, MAX_NAME * 2)
			var space := whole.find(" ")
			first = whole.left(space).left(MAX_NAME) if space > 0 else ""
			last = whole.substr(space + 1).left(MAX_NAME)
	return {"first_name": first, "last_name": last}


## One short line. The symbols that start a formula in a spreadsheet are dropped from the front.
static func clean(text: String, most := MAX_NAME) -> String:
	return text.strip_escapes().strip_edges().lstrip("=+-@").strip_edges().left(most)


func _number(values: Dictionary, key: String, limits: Array, target: Dictionary, where: String) -> void:
	var text := str(values.get(key, "")).strip_edges()
	if text == "":
		return
	var number := length(text) if key in form.lengths else NAN
	if form.grades.get(key, {}).has(text.to_upper()):
		number = form.grades[key][text.to_upper()]
	if is_nan(number):
		number = to_number(text)
	var called: String = str(form.ratings.get(key, key)).replace("_", " ")
	if is_nan(number):
		_wrong("%s: %s \"%s\" isn't a number, so it is chosen for him." % [where, called, text.left(20)])
	elif number < limits[0] or number > limits[1]:
		_wrong("%s: %s must be a number from %s to %s, so it is chosen for him." % [where, called, limits[0], limits[1]])
	else:
		target[key] = number if key in form.fractions else roundi(number)


## Inches from 6'4", 6-4, 6 ft 4 in or 6'4. NAN if it isn't written that way.
static func length(text: String) -> float:
	var parts := text.to_lower().replace("feet", "'").replace("ft", "'").replace("’", "'").replace("-", "'").replace("inches", "").replace("in", "").replace("\"", "").replace("”", "").replace(" ", "").split("'", false)
	if parts.size() == 0 or parts.size() > 2 or not parts[0].is_valid_int() or parts.size() == 2 and not parts[1].is_valid_float():
		return NAN
	if parts.size() == 1 and not "'" in text and not "ft" in text.to_lower():
		return NAN
	return parts[0].to_int() * 12.0 + (parts[1].to_float() if parts.size() == 2 else 0.0)


## Understands "1250000", "$1,250,000", "1.250.000", "1.25M", "950k" and "24,0". NAN if it is not a number.
static func to_number(text: String) -> float:
	var plain := text.to_lower().replace("$", "").replace("€", "").replace("£", "").replace(" ", "").replace("\u00A0", "").replace("'", "")
	var scale := 1.0
	if plain.ends_with("m"):
		scale = 1_000_000.0
	elif plain.ends_with("k"):
		scale = 1000.0
	if scale > 1.0:
		plain = plain.left(-1)
	var comma := plain.rfind(",")
	var dot := plain.rfind(".")
	if comma >= 0 and dot >= 0:
		# Whichever comes last is the decimal point.
		plain = plain.replace("." if comma > dot else ",", "").replace(",", ".")
	elif comma >= 0:
		plain = plain.replace(",", "") if _in_groups(plain, ",") else plain.replace(",", ".")
	elif plain.count(".") > 1 and _in_groups(plain, "."):
		plain = plain.replace(".", "")
	return plain.to_float() * scale if plain.is_valid_float() else NAN


static func _in_groups(text: String, separator: String) -> bool:
	var groups := text.split(separator)
	for i in range(1, groups.size()):
		if groups[i].length() != 3:
			return false
	return true


# Writing

## players: { team, squad, first_name, ..., ratings }. Reading the file back gives the same players.
static func write(path: String, use: BseRosterForm, players: Array) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var headings: Array = use.columns + use.ratings.keys()
	# The mark at the start tells spreadsheets that accents are UTF-8.
	file.store_string("\uFEFF" + _line(headings))
	for player: Dictionary in players:
		var row: Array = []
		for key: String in use.columns:
			var value: Variant = player.get(key, "")
			row.append("%d'%d" % [int(value) / 12, int(value) % 12] if key in use.lengths and not value is String else value)
		for key: String in use.ratings:
			row.append(player["ratings"].get(key, ""))
		file.store_string(_line(row))
	return file.get_error()


static func _line(row: Array) -> String:
	var cells := PackedStringArray()
	for cell: Variant in row:
		var value := str(cell)
		if "," in value or "\"" in value or ";" in value or "\n" in value:
			value = "\"%s\"" % value.replace("\"", "\"\"")
		cells.append(value)
	return ",".join(cells) + "\r\n"
