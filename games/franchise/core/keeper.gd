class_name Keeper
extends RefCounted
## Saves a franchise and brings it back. Every franchise has its own file, and the save before the last is kept as .bak.

const FOLDER := "user://franchises"
const SKIP: Array[String] = ["rng", "stats", "potential", "_units", "_schools", "_names", "opened", "trail"]


static func _fields(thing: Object) -> Array[String]:
	var names: Array[String] = []
	for one: Dictionary in thing.get_property_list():
		if one["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not one["name"] in SKIP:
			names.append(one["name"])
	return names


static func save(w: World, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var men := {}
	var list: Array[Man] = w.everybody()
	for man in w.portal:
		list.append(man)
	for row: Array in w.signed:
		list.append(row[0])
	var fields := _fields(Man.new())
	var packed: Array = []
	for man in list:
		if men.has(man):
			continue
		men[man] = packed.size()
		var row: Array = []
		for name in fields:
			var value: Variant = man.get(name)
			row.append(_pack(value, {}) if value is Object or name == "interest" else value)
		packed.append(row)
	var clubs: Array = []
	for club in w.clubs:
		var row := {}
		for name in _fields(club):
			row[name] = _pack(club.get(name), men)
		clubs.append(row)
	var world := {}
	for name in _fields(w):
		if name != "clubs":
			world[name] = _pack(w.get(name), men)
	world["trail_kept"] = w.trail.to_dict() if w.trail else {}
	var file := FileAccess.open_compressed(path + ".new", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return false
	file.store_var(about(w))
	file.store_var({"fields": fields, "men": packed, "clubs": clubs, "world": world})
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".new", path) == OK


static func about(w: World) -> Dictionary:
	return {"sport": w.sport, "college": w.college, "club": w.user.id, "team": w.user.full(), "record": w.user.record(), "year": w.year, "phase": w.phase, "titles": w.user.titles, "time": Time.get_unix_time_from_system()}


## Every franchise on this computer, the newest first: what about() says, and its path.
static func list() -> Array:
	var found: Array = []
	for name in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		if name.ends_with(".bon"):
			var file := FileAccess.open_compressed(FOLDER + "/" + name, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
			if file:
				var one: Variant = file.get_var()
				if one is Dictionary:
					one["path"] = FOLDER + "/" + name
					found.append(one)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] > b["time"])
	return found


static func new_path(w: World) -> String:
	return "%s/%s_%s_%d.bon" % [FOLDER, w.edition(), w.user.id, int(Time.get_unix_time_from_system())]


static func load(path: String) -> World:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return null
	var first: Variant = file.get_var()
	var all: Variant = file.get_var()
	if not first is Dictionary or not all is Dictionary:
		return null
	var w := World.new()
	World.names()
	var clubs := {}
	for row: Dictionary in all["clubs"]:
		var club := Club.new()
		club.id = row["id"]
		clubs[club.id] = club
		w.clubs.append(club)
	var men: Array[Man] = []
	for row: Array in all["men"]:
		men.append(Man.new())
	for i in men.size():
		var row: Array = all["men"][i]
		for k in row.size():
			_put(men[i], all["fields"][k], _unpack(row[k], men, clubs) if row[k] is Dictionary or row[k] is Array else row[k])
	for i in w.clubs.size():
		for name: String in all["clubs"][i]:
			_put(w.clubs[i], name, _unpack(all["clubs"][i][name], men, clubs))
	for name: String in all["world"]:
		_put(w, name, _unpack(all["world"][name], men, clubs))
	for club in w.clubs:
		club.home = w.edition()
	var kept: Dictionary = all["world"].get("trail_kept", {})
	if not kept.is_empty():
		var desk := RecruitDesk.new()
		desk.w = w
		w.trail = BseRecruiting.from_dict(kept, desk)
		desk.meet()
	w.mend()
	# The same day never plays out the same way twice.
	w.rng.randomize()
	return w


static func _put(thing: Object, name: String, value: Variant) -> void:
	if value is Array and thing.get(name) is Array:
		(thing.get(name) as Array).assign(value)
	else:
		thing.set(name, value)


static func _pack(value: Variant, men: Dictionary) -> Variant:
	if value is Man:
		return {"@man": men.get(value, -1)}
	if value is Club:
		return {"@club": (value as Club).id}
	if value is Array:
		var made: Array = []
		for one: Variant in value:
			made.append(_pack(one, men) if one is Object or one is Array or one is Dictionary else one)
		return made
	if value is Dictionary:
		var pairs: Array = []
		for key: Variant in value:
			pairs.append(_pack(key, men) if key is Object else key)
			pairs.append(_pack(value[key], men))
		return {"@": pairs}
	return value


static func _unpack(value: Variant, men: Array[Man], clubs: Dictionary) -> Variant:
	if value is Dictionary:
		if value.has("@man"):
			return men[value["@man"]] if value["@man"] >= 0 else null
		if value.has("@club"):
			return clubs.get(value["@club"])
		if value.has("@"):
			var made := {}
			var pairs: Array = value["@"]
			for i in range(0, pairs.size(), 2):
				var key: Variant = _unpack(pairs[i], men, clubs)
				if key != null:
					made[key] = _unpack(pairs[i + 1], men, clubs)
			return made
		return value
	if value is Array:
		var made: Array = []
		for one: Variant in value:
			made.append(_unpack(one, men, clubs) if one is Dictionary or one is Array else one)
		return made
	return value
