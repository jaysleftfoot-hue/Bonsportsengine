extends SceneTree
## Mods, roster files and logos, in every edition the game has. Start: --script res://tests/mod_tests.gd -- <edition>

## Named by edition, so that all of them can be tested at the same time.
var pack_at := ""
var files_at := ""
var bad := 0
var edition := ""


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func write(path: String, data: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(data if data is String else JSON.stringify(data))


func make(pack := "", rosters := {}, luck := 9) -> World:
	return World.make(edition.get_slice("_", 0), edition.ends_with("college"), "", luck, pack, rosters)


func squads(w: World, path: String) -> Dictionary:
	return BseRosterMatch.new(BseRosterFile.read(path, Mods.form(edition)), w.clubs.map(func(club: Club) -> Array: return [club.id, club.city, club.name])).by_id()


func sum_up(w: World) -> Array:
	var all: Array = []
	for club in w.clubs:
		var men: Array = (club.men + club.pool).map(func(man: Man) -> String: return "%s %s %d %d %d %d" % [man.full(), man.place, man.number, man.height, man.weight, man.overall] + str(man.ratings.values()))
		men.sort()
		all.append(men)
	return all


func broken(changes: Dictionary, wanted: String) -> void:
	var block := {"edition": edition}
	block.merge(changes)
	write(pack_at + "/league.json", block)
	var said: String = Mods.read(edition, pack_at)["error"]
	check(wanted in said, "Refused: %s" % said)


func _initialize() -> void:
	edition = OS.get_cmdline_user_args()[0]
	pack_at = "user://mods/zz_" + edition
	files_at = "user://zz_" + edition
	var college := edition.ends_with("college")
	var usual: Array = Mods.usual()[edition]["clubs"]
	var id: String = usual[0]["id"]
	var plain := make()
	check(sum_up(plain) == sum_up(make()), "The same start gives the same league")
	# A league from a mod.
	write(pack_at + "/league.json", {"edition": edition, "name": "Test League", "clubs": [{"id": id, "city": "Springfield", "name": "Tigers", "primary": "#112233", "players": [
		{"first_name": "Ada", "last_name": "Stone", "position": Sport.PLACES[edition.get_slice("_", 0)].keys()[0], "overall": 88, "potential": "A+", "number": 7, "height": "6'3", "ratings": {}},
		{"name": "Nobody Here", "position": "XX"}]}]})
	var list := Mods.list(edition).filter(func(one: Dictionary) -> bool: return one["path"] == pack_at)
	check(list.size() == 1 and list[0]["error"] == "" and list[0]["title"] == "Test League" and list[0]["players"] == 1, "The mod is found")
	check(list[0]["notes"].size() == 1, "A wrong position is told: %s" % list[0]["notes"])
	var w := make(pack_at)
	var club := w.by_id(id)
	var star: Man = club.men.filter(func(man: Man) -> bool: return man.full() == "Ada Stone")[0]
	check(w.title == "Test League" and club.full() == "Springfield Tigers" and club.primary == Color("112233"), "Names and colors are taken")
	check(star.overall == 88 and star.number == 7 and star.height == 75 and star.potential == "A+", "The player is as written: %d, number %d" % [star.overall, star.number])
	check(club.men.size() == Season.limit(w) and Season.trouble(w, club) == "", "The rest of the roster is filled")
	var numbers := {}
	for man in club.men:
		numbers[man.number] = true
	check(college or numbers.size() == club.men.size(), "Nobody shares a number")
	# Mistakes.
	broken({"clubs": [{"id": "../x"}]}, "can't be an id")
	broken({"clubs": [{"id": id, "primary": "red-ish"}]}, "color")
	broken({"clubs": [{"id": id, "group": 99}]}, "number from")
	broken({"clubs": [{"id": "ZZNEW", "city": "A", "name": "B", "group": 0, "primary": "#000000", "secondary": "#ffffff"}]}, "clubs. It needs")
	broken({"groups": ["Only one"]}, "list of")
	write(pack_at + "/league.json", "{ \"edition\": \n oops")
	check("line 2" in str(Mods.read(edition, pack_at)["error"]), "Broken file: %s" % Mods.read(edition, pack_at)["error"])
	# Whole new clubs, own names.
	var own: Array = usual.map(func(one: Dictionary) -> Dictionary: return {"id": "Q" + str(one["id"]), "city": "New " + str(one["city"]), "name": one["name"], "group": one["group"], "division": one["division"], "primary": one["primary"], "secondary": one["secondary"]})
	write(pack_at + "/league.json", {edition: {"name": "Own", "clubs": own, "names": {"first": range(20).map(func(i: int) -> String: return "Zed%s" % char(65 + i))}}})
	w = make(pack_at)
	check(w.clubs.size() == usual.size() and w.clubs[0].id == "Q" + id and w.user.men.all(func(man: Man) -> bool: return man.first.begins_with("Zed")), "A league of its own, with its own names")
	while w.cursor < mini(w.games.size(), 400):
		Season.step(w)
	check(w.clubs.any(func(one: Club) -> bool: return one.won > 0), "Its games are played")
	# Saved, and loaded without the mod.
	Keeper.save(w, files_at + "_save.bon")
	DirAccess.remove_absolute(pack_at + "/league.json")
	var back := Keeper.load(files_at + "_save.bon")
	check(back != null and back.user.full() == w.user.full() and back.own_names == w.own_names, "The franchise goes on without the mod")
	# Rosters out and in again.
	w = plain
	check(Mods.export(w, files_at + ".csv") == OK, "Exported")
	check(not "ceiling" in FileAccess.get_file_as_string(files_at + ".csv").to_lower(), "Nothing secret in the file")
	var file := BseRosterFile.read(files_at + ".csv", Mods.form(edition))
	check(file.error == "" and file.problems.is_empty(), "Read back without a word: %s %s" % [file.error, file.problems.slice(0, 2)])
	var now := Time.get_ticks_msec()
	var twin := make("", squads(w, files_at + ".csv"), 77)
	check(sum_up(twin) == sum_up(w), "A new franchise has exactly the same players (%d ms)" % (Time.get_ticks_msec() - now))
	check(college or twin.clubs.all(func(one: Club) -> bool: return one.payroll() <= one.budget), "Every club can pay them")
	# In a franchise that is being played.
	check(Mods.replace_problem(w) == "", "Rosters can be replaced before the first game")
	var kept: Man = w.clubs[1].best()
	kept.past.append({"year": 2020})
	# Somebody with the same name elsewhere must not get in his way.
	w.clubs[-1].men[0].first = kept.first
	w.clubs[-1].men[0].last = kept.last
	var gone: Man = w.clubs[0].men[3]
	var all := squads(w, files_at + ".csv")
	var two := {w.clubs[0].id: {"players": all[w.clubs[0].id]["players"].filter(func(one: Dictionary) -> bool: return "%s %s" % [one["first_name"], one["last_name"]] != gone.full()), "reserves": []}, w.clubs[1].id: all[w.clubs[1].id]}
	(two[w.clubs[0].id]["players"] as Array).append((all[w.clubs[2].id]["players"] as Array)[0])
	var moved: Man = w.clubs[2].men[0]
	Mods.fill_running(w, two)
	check(kept in w.clubs[1].men and kept.past.size() > 0, "Known players keep their history")
	check(not gone in w.clubs[0].men and gone.club == null and (college or gone in w.free_agents), "Who isn't in the file has to go")
	check(moved in w.clubs[0].men and not moved in w.clubs[2].men and moved.club == w.clubs[0], "A player who moves leaves his old club")
	check(w.clubs.all(func(one: Club) -> bool: return one.men.size() <= Season.limit(w) and Season.trouble(w, one) == ""), "Every roster is complete")
	while w.cursor < mini(w.games.size(), 200):
		Season.step(w)
	check(Mods.replace_problem(w) != "", "Not in the middle of a season")
	# Template and logos.
	check(Mods.template(edition, files_at + ".csv") == OK and BseRosterFile.read(files_at + ".csv", Mods.form(edition)).problems.is_empty(), "The template can be read")
	Mods.logo_folder(edition, pack_at)
	var image := Image.create(700, 700, false, Image.FORMAT_RGBA8)
	image.fill(Color.RED)
	image.save_png("%s/graphics/%s/%s/logo.png" % [pack_at, edition, id])
	BseMods.forget_pictures()
	club = Club.new()
	club.id = id
	club.pack = pack_at
	club.home = edition
	var logo := Mods.logo(club)
	check(logo != null and logo.get_width() == 512, "A logo is found and made smaller")
	check(not FileAccess.get_file_as_string("%s/graphics/%s/TEAMS.txt" % [pack_at, edition]).contains("\nCON  ") and usual.all(func(one: Dictionary) -> bool: return DirAccess.dir_exists_absolute("%s/graphics/%s/%s" % [pack_at, edition, BseMods.folder_name(one["id"])])), "Every team has a folder")
	club.id = usual[1]["id"]
	check(Mods.logo(club) == null, "Others keep the drawn one")
	OS.move_to_trash(ProjectSettings.globalize_path(pack_at))
	for path: String in [files_at + ".csv", files_at + "_save.bon"]:
		DirAccess.remove_absolute(path)
	print("%s: %s" % [edition, "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(mini(bad, 1))
