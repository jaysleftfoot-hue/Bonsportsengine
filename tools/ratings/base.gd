extends SceneTree
## Writes down every rating a game has, once, and afterwards proves that nothing about them has changed.
##
##   godot --headless --path games/<game> -s tools/ratings/<game>.gd -- <root of the workspace> lock
##   godot --headless --path games/<game> -s tools/ratings/<game>.gd -- <root of the workspace> check
##
## "lock" refuses to write over what is there: a baseline is never made again to hide a difference.
## The tool only reads. Saves are written to files of its own, which it removes again.

var place := ""
var game := ""
## "source/player" -> everything of his that is a rating or decides one.
var records := {}
var problems: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[1] in ["lock", "check"]:
		print("Needs: <workspace root> lock|check")
		quit(2)
		return
	place = args[0]
	_collect()
	var now := _manifest()
	var ok := _lock(now) if args[1] == "lock" else _compare(now)
	for line in problems.slice(0, 40):
		print("DIFFERENT  ", line)
	print("%s: %d players from %d sources, %d differences" % [game, records.size(), (now["sources"] as Dictionary).size(), problems.size()])
	print("RATINGS UNCHANGED" if ok and problems.is_empty() else "RATINGS CHECK FAILED")
	quit(0 if ok and problems.is_empty() else 1)


## For the games: fill `records` with add().
func _collect() -> void:
	pass


## The scripts whose constants are part of what a rating means, and the files that rosters come from.
func _scripts() -> Array[String]:
	return []


func _files() -> Array[String]:
	return []


func add(source: String, id: Variant, fields: Dictionary) -> void:
	var key := "%s/%s" % [source, id]
	if records.has(key):
		problems.append("%s is there twice" % key)
	records[key] = JSON.stringify(_plain(fields), "", true, true)


## A save turns 75 into 75.0 and moves the sixteenth digit of a fraction. Whole numbers are compared exactly, fractions to
## twelve decimals.
func _plain(value: Variant) -> Variant:
	if value is Dictionary:
		var made := {}
		for key: Variant in value:
			made[str(key)] = _plain(value[key])
		return made
	if value is Array:
		return (value as Array).map(_plain)
	if value is float:
		return int(value) if value == floorf(value) else snappedf(value, 1e-12)
	return value


## The same players after a save and a load, value for value.
func same(before: String, after: String) -> void:
	var count := 0
	for key: String in records.keys():
		if not key.begins_with(before + "/"):
			continue
		count += 1
		var other := after + key.substr(before.length())
		if records.get(other) != records[key]:
			problems.append("%s changed in a save: %s" % [key, _first(records[key], str(records.get(other, "{}")))])
	if count == 0:
		problems.append("no players in " + before)


func _manifest() -> Dictionary:
	var sources := {}
	var fields := {}
	for key: String in records:
		var source := key.get_slice("/", 0)
		sources[source] = int(sources.get(source, 0)) + 1
		_note(fields, "", JSON.parse_string(records[key]))
	var constants := {}
	for path in _scripts():
		var script: GDScript = load(path)
		var all := {}
		var map := script.get_script_constant_map()
		for name: String in map:
			if not map[name] is Script:
				all[name] = var_to_str(map[name])
		constants[path] = all
	var files := {}
	for path in _files():
		files[path] = _hash_file(path)
	return {"game": game, "sources": sources, "records_sha256": _lines().sha256_text(), "fields": fields, "constants": constants, "files": files}


func _note(fields: Dictionary, at: String, value: Variant) -> void:
	if value is Dictionary:
		for key: String in value:
			_note(fields, key if at == "" else at + "." + key, value[key])
		return
	if not fields.has(at):
		fields[at] = {"count": 0, "kind": type_string(typeof(value)) if not value is float else "number"}
	var entry: Dictionary = fields[at]
	entry["count"] += 1
	if value is float:
		entry["low"] = minf(entry.get("low", value), value)
		entry["high"] = maxf(entry.get("high", value), value)
		entry["whole"] = entry.get("whole", true) and value == floorf(value)


func _lines() -> String:
	var keys := records.keys()
	keys.sort()
	var text := PackedStringArray()
	for key: String in keys:
		text.append("%s\t%s" % [key, records[key]])
	return "\n".join(text) + "\n"


## Line ends don't count: git may change them.
func _hash_file(path: String) -> String:
	return FileAccess.get_file_as_string(path).replace("\r\n", "\n").sha256_text()


func _paths() -> Array[String]:
	return [place.path_join("ratings/baseline/%s.json" % game), place.path_join("ratings/baseline/%s_players.tsv" % game)]


func _lock(now: Dictionary) -> bool:
	var paths := _paths()
	if FileAccess.file_exists(paths[0]) or FileAccess.file_exists(paths[1]):
		problems.append("there is a baseline already, and it is never written over")
		return false
	if not problems.is_empty():
		return false
	FileAccess.open(paths[0], FileAccess.WRITE).store_string(JSON.stringify(now, "\t", true, true) + "\n")
	FileAccess.open(paths[1], FileAccess.WRITE).store_string(_lines())
	return true


func _compare(now: Dictionary) -> bool:
	var paths := _paths()
	if not FileAccess.file_exists(paths[0]) or not FileAccess.file_exists(paths[1]):
		problems.append("the baseline is missing")
		return false
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(paths[0]))
	var old := {}
	for line in FileAccess.get_file_as_string(paths[1]).split("\n", false):
		old[line.get_slice("\t", 0)] = line.substr(line.find("\t") + 1)
	if _join(old).sha256_text() != was["records_sha256"]:
		problems.append("the baseline itself was edited")
	for key: String in old:
		if not records.has(key):
			problems.append("%s is gone" % key)
		elif records[key] != old[key]:
			problems.append("%s: %s" % [key, _first(old[key], records[key])])
	for key: String in records:
		if not old.has(key):
			problems.append("%s is new" % key)
	for part: String in ["constants", "files"]:
		_compare_part(part, was[part], now[part])
	var before: Dictionary = was["fields"]
	for field: String in before:
		if not (now["fields"] as Dictionary).has(field):
			problems.append("the field %s is gone" % field)
	for field: String in now["fields"]:
		if not before.has(field):
			problems.append("the field %s is new" % field)
	return true


func _compare_part(part: String, was: Dictionary, now: Dictionary) -> void:
	for key: String in was:
		if not now.has(key):
			problems.append("%s: %s is gone" % [part, key])
		elif was[key] is Dictionary:
			_compare_part(key, was[key], now[key])
		elif was[key] != now[key]:
			problems.append("%s: %s is not what it was" % [part, key])
	for key: String in now:
		if not was.has(key):
			problems.append("%s: %s is new" % [part, key])


func _join(old: Dictionary) -> String:
	var keys := old.keys()
	keys.sort()
	var text := PackedStringArray()
	for key: String in keys:
		text.append("%s\t%s" % [key, old[key]])
	return "\n".join(text) + "\n"


## The first field that isn't the same, in words.
func _first(one: String, two: String) -> String:
	return _dig("", JSON.parse_string(one), JSON.parse_string(two))


func _dig(at: String, one: Variant, two: Variant) -> String:
	if one is Dictionary and two is Dictionary:
		for key: String in one:
			if not two.has(key):
				return "%s%s is gone" % [at, key]
			var found := _dig(at + key + ".", one[key], two[key])
			if found != "":
				return found
		for key: String in two:
			if not one.has(key):
				return "%s%s is new" % [at, key]
		return ""
	return "" if one == two else "%s was %s and is %s" % [at.trim_suffix("."), one, two]
