class_name BseMods
extends RefCounted
## Leagues, players and pictures that people add to a game themselves. A mod is a folder with a league.json in it, or a single
## .json file, in user://mods. It is only ever read as text and as pictures: nothing in a mod is run or loaded as a resource.

const FOLDER := "user://mods"
const README := "README.txt"
const MAIN := "league.json"
const PICTURES: Array[String] = ["png", "webp", "jpg", "jpeg"]
const MOST_BYTES := 20_000_000
const MOST_PIXELS := 4096
## Logos are kept at this size at most: sharp enough for every screen, and light.
const KEPT_PIXELS := 512

static var _pictures := {}


## Every mod in a folder, by path.
static func find(folder := FOLDER) -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return found
	for name in DirAccess.get_directories_at(folder):
		if FileAccess.file_exists(folder.path_join(name).path_join(MAIN)):
			found.append(folder.path_join(name))
	for name in DirAccess.get_files_at(folder):
		if is_file(name):
			found.append(folder.path_join(name))
	return found


static func is_file(pack: String) -> bool:
	return pack.get_extension().to_lower() == "json"


static func is_mod(pack: String) -> bool:
	return pack.begins_with(FOLDER + "/")


## Where a pack's league is written: in the file itself, or in the folder.
static func main_file(pack: String) -> String:
	return pack if is_file(pack) else pack.path_join(MAIN)


## The name of a pack for lists.
static func title(pack: String, name := "") -> String:
	var words := name if name != "" else pack.get_file().get_basename()
	return "Mod: " + words if is_mod(pack) else words


## Makes the mods folder with a short README for players. Returns it as a path on this computer.
static func prepare(help: String) -> String:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	write_text(FOLDER.path_join(README), help, false)
	return ProjectSettings.globalize_path(FOLDER)


## Writes a text file. An existing one is only replaced when told to.
static func write_text(path: String, text: String, over := true) -> Error:
	if not over and FileAccess.file_exists(path):
		return OK
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	return file.get_error()


## { data, error }: a file of named values, or what is wrong with it and in which line.
static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"data": {}, "error": "%s is missing." % path.trim_prefix("user://")}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path).trim_prefix("\uFEFF")) != OK:
		return {"data": {}, "error": "%s, line %d: %s" % [path.trim_prefix("user://"), json.get_error_line() + 1, json.get_error_message()]}
	if not json.data is Dictionary or (json.data as Dictionary).is_empty():
		return {"data": {}, "error": "%s should be a set of named values." % path.trim_prefix("user://")}
	return {"data": json.data, "error": ""}


## Why a value isn't a number within its limits, or "".
static func number_problem(values: Dictionary, key: String, limits: Array) -> String:
	if not values.has(key):
		return ""
	var value: Variant = values[key]
	if not (value is float or value is int) or value < limits[0] or value > limits[1]:
		return "%s must be a number from %s to %s." % [key.replace("_", " "), limits[0], limits[1]]
	return ""


# Pictures

## Where people put pictures for a pack. home keeps the leagues of one game apart, where a mod can hold several. A single file has no room for them, and the game's own folder can't be written to.
static func picture_folder(pack: String, home := "default") -> String:
	if not is_mod(pack):
		return "user://graphics".path_join(home)
	var root := "user://graphics".path_join(pack.get_file().get_basename()) if is_file(pack) else pack.path_join("graphics")
	return root if home == "default" else root.path_join(home)


## A folder for every team, with instructions beside them. teams: [[id, name], ...]. Returns it as a path on this computer.
static func prepare_pictures(pack: String, teams: Array, help: String, home := "default") -> String:
	var folder := picture_folder(pack, home)
	DirAccess.make_dir_recursive_absolute(folder)
	write_text(folder.path_join(README), help)
	var list := "The folder for each team:\r\n\r\n"
	for team: Array in teams:
		if is_safe(team[0]):
			DirAccess.make_dir_recursive_absolute(folder.path_join(folder_name(team[0])))
			list += "%s  %s\r\n" % [folder_name(team[0]).rpad(8), team[1]]
	write_text(folder.path_join("TEAMS.txt"), list)
	return ProjectSettings.globalize_path(folder)


## An id used as the name of a folder must not lead anywhere else.
static func is_safe(id: String) -> bool:
	return id.is_valid_filename() and not id.begins_with(".")


## Windows keeps some names for itself, such as CON, so the folder of a team with that id gets a line behind it.
static func folder_name(id: String) -> String:
	return id + "_" if id.to_upper() in ["CON", "PRN", "AUX", "NUL"] or id.length() == 4 and id.left(3).to_upper() in ["COM", "LPT"] and id[3].is_valid_int() else id


## A team's own picture, or null when there is none and the game draws its own.
static func picture(pack: String, id: String, name := "logo", home := "default") -> Texture2D:
	var key := "%s|%s|%s|%s" % [pack, id, name, home]
	if not _pictures.has(key):
		_pictures[key] = null
		if is_safe(id):
			for ending in PICTURES:
				var path := picture_folder(pack, home).path_join(folder_name(id)).path_join("%s.%s" % [name, ending])
				if FileAccess.file_exists(path):
					_pictures[key] = _load(path)
					break
	return _pictures[key]


## Looks at the folders again the next time a picture is wanted.
static func forget_pictures() -> void:
	_pictures.clear()


## What is wrong with the pictures that are there, one line each.
static func picture_problems(pack: String, ids: Array, name := "logo", home := "default") -> Array[String]:
	var wrong: Array[String] = []
	for id: String in ids:
		if not is_safe(id):
			continue
		for ending in PICTURES:
			var path := picture_folder(pack, home).path_join(folder_name(id)).path_join("%s.%s" % [name, ending])
			if FileAccess.file_exists(path) and _load(path) == null:
				wrong.append("%s/%s can't be used. Pictures can be PNG, WebP or JPG, up to %d pixels wide." % [id, path.get_file(), MOST_PIXELS])
	return wrong


static func _load(path: String) -> Texture2D:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 12 or bytes.size() > MOST_BYTES:
		return null
	# By what is in the file: the ending of a name is often wrong.
	var image := Image.new()
	var error := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		error = image.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		error = image.load_jpg_from_buffer(bytes)
	elif bytes.slice(0, 4).get_string_from_ascii() == "RIFF":
		error = image.load_webp_from_buffer(bytes)
	if error != OK or image.is_empty() or maxi(image.get_width(), image.get_height()) > MOST_PIXELS:
		return null
	var most := maxi(image.get_width(), image.get_height())
	if most > KEPT_PIXELS:
		var share := KEPT_PIXELS / float(most)
		image.resize(maxi(1, roundi(image.get_width() * share)), maxi(1, roundi(image.get_height() * share)), Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
