class_name DraftClass
extends RefCounted
## Draft classes as files: a college franchise writes its best leavers down, a pro franchise drafts them.
## The files are plain text (JSON), so anybody can change one or write his own. README.md says how.

const FOLDER := "user://draft_classes"
## How many go into a file.
const MANY := {"baseball": 180, "football": 260, "basketball": 90}
## A college 90 isn't a 90 among grown men: [overall in college, what it is worth in the pros, pro points for each college point].
const WORTH := {"baseball": [91.0, 58.0, 1.05], "football": [90.5, 66.0, 1.9], "basketball": [88.0, 74.0, 1.0]}
const CEILING_WORTH := {"baseball": [92.5, 81.5, 1.35], "football": [91.0, 82.0, 2.0], "basketball": [92.0, 84.0, 1.3]}


# In college: who leaves

## The players who would be in the draft if the season ended today, the best first.
static func leavers(w: World) -> Array[Man]:
	var found: Array[Man] = []
	for club in w.clubs:
		for man in club.men:
			if man.year >= 3 or man.year == 2 and man.overall >= 88:
				found.append(man)
	found.sort_custom(func(a: Man, b: Man) -> bool: return w._hype(a) > w._hype(b))
	return found.slice(0, MANY[w.sport])


static func describe(w: World, man: Man) -> Dictionary:
	var row := {"first": man.first, "last": man.last, "position": man.place, "age": man.age, "class": man.class_text(), "school": man.club.city if man.club else man.school, "height": man.height, "weight": man.weight, "town": man.town, "state": man.state, "throws": man.hand, "bats": man.bats, "face": man.face, "overall": man.overall, "ratings": man.ratings.duplicate(), "potential": man.potential}
	if w.sport == Sport.BASEBALL:
		row["stance"] = man.stance
		row["glove"] = man.glove
		if man.delivery != "":
			row["delivery"] = man.delivery
	# Nobody should learn the truth by looking into the file. A plain "ceiling" from 40 to 99 works too.
	if man.also != "":
		row["also"] = man.also
	row["sealed"] = Marshalls.utf8_to_base64("%.1f/%.1f/%s%s" % [man.ceiling, man.doubt, man.last, man.town])
	var years: Array = []
	var line := Season.line_of(w, man)
	if line != "" and (man.past.is_empty() or man.past[0][0] != w.year):
		years.append({"year": w.year, "line": line})
	for one: Array in man.past:
		years.append({"year": one[0], "line": one[3]})
	row["seasons"] = years.slice(0, 4)
	return row


## Writes the class down. men are rows from describe(). Gives back the file, or "" when it didn't work.
static func write(w: World, men: Array, final: bool) -> String:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var path := "%s/%s_%d_%s%s.json" % [FOLDER, w.sport, w.year, w.user.id, "" if final else "_early"]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(JSON.stringify({"game": "BON SPORTS draft class", "sport": w.sport, "year": w.year, "from": "%s, %s" % [w.title, w.user.full()], "level": "college", "final": final, "players": men}, "\t", false))
	file.close()
	return path


# In the pros: who comes

## Every class for this sport, the newest first.
static func list(sport: String) -> Array:
	var found: Array = []
	for name in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		if name.to_lower().ends_with(".json"):
			var one := read(FOLDER + "/" + name)
			if one.get("sport", "") == sport:
				one["path"] = FOLDER + "/" + name
				one["file"] = name
				one["time"] = FileAccess.get_modified_time(FOLDER + "/" + name)
				found.append(one)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] > b["time"])
	return found


## Empty when the file isn't a draft class.
static func read(path: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	var found: Dictionary = parser.data
	if not found.get("players") is Array:
		return {}
	found["players"] = (found["players"] as Array).filter(func(one: Variant) -> bool: return one is Dictionary)
	return found


## This class takes the place of the one the league had. Returns what to tell the user.
static func bring(w: World, from: Dictionary) -> String:
	if w.college:
		return "Only a pro league has a draft."
	if from.get("sport", "") != w.sport:
		return "That class is for another sport."
	if (w.phase == "draft" or w.drafting) and w.pick > 0:
		return "The draft has started. Import the class before the first pick, or next year."
	if w.phase == "camp" and not Farm.on(w):
		return "This year's draft is over. Import it once the new season starts."
	var men: Array[Man] = []
	for row: Dictionary in from["players"]:
		var man := _make(w, row, from.get("level", "college") != "pro")
		if man:
			men.append(man)
	if men.is_empty():
		return "There are no players in that file."
	# A short class is filled up with the last ones of the old class.
	var many := w.prospects.size()
	if men.size() < many:
		men.append_array(w.prospects.slice(men.size()))
	w.prospects.assign(men)
	w.rank_class()
	return "%d players from %s are in your draft now." % [from["players"].size(), from.get("from", "the file")]


static func _make(w: World, row: Dictionary, college: bool) -> Man:
	var place := str(row.get("position", ""))
	if not (Sport.PLACES[w.sport] as Dictionary).has(place):
		return null
	var given: Dictionary = row["ratings"] if row.get("ratings") is Dictionary else {}
	if w.sport == Sport.BASEBALL and Ballplayer.is_old(given):
		given = Ballplayer.modern(given, place)
	elif w.sport == Sport.FOOTBALL and Gridder.is_old(given):
		given = Gridder.modern(given, place)
	var man := w._man(place, clampf(_number(row, "overall", 62), 35, 99), null)
	for name: String in man.ratings:
		if given.has(name):
			man.ratings[name] = clampi(int(_number(given, name, 60)), 25, 99)
	w.judge(man)
	if college:
		# All his ratings go down by the same, so he stays the player he was.
		var less := man.overall - clampf(_pro(man.overall, WORTH[w.sport]), 40, 90)
		for name: String in man.ratings:
			if not name in Gridder.APART:
				man.ratings[name] = clampi(roundi(man.ratings[name] - less * Gridder.REACH), 25, 99)
		w.judge(man)
	man.first = str(row.get("first", man.first)).left(20)
	man.last = str(row.get("last", man.last)).left(24)
	man.town = str(row.get("town", man.town)).left(24)
	man.state = str(row.get("state", man.state)).left(14)
	man.school = str(row.get("school", "")).left(28)
	man.age = clampi(int(_number(row, "age", 22)), 17, 40)
	man.height = clampi(int(_number(row, "height", man.height)), 60, 96)
	man.weight = clampi(int(_number(row, "weight", man.weight)), 130, 420)
	man.hand = "L" if row.get("throws") == "L" else "R"
	man.bats = row["bats"] if row.get("bats") in ["L", "R", "S"] else man.hand
	if w.sport == Sport.BASEBALL:
		if row.has("also"):
			man.also = Ballplayer.read_places(str(row["also"]), man.place)
		else:
			Ballplayer.learn_places(w.rng, man)
	man.face = clampi(int(_number(row, "face", man.face)), 0, World.FACES - 1)
	if w.sport == Sport.BASEBALL:
		# He stands at the plate as he did in college. A class from before that gives him one for good.
		man.stance = str(row.get("stance", ""))
		BatStance.settle(man)
		man.glove = str(row.get("glove", ""))
		GloveStyle.settle(man)
		man.delivery = str(row.get("delivery", ""))
		PitchStyle.settle(man)
	man.year = maxi(Man.CLASSES.find(str(row.get("class", "SR")).left(2)), 0)
	var top := minf(man.overall + maxf(w.rng.randfn(12, 7), 1), 97)
	var doubt := w.rng.randfn(0, 9)
	var sealed := Marshalls.base64_to_utf8(str(row["sealed"])).split("/") if row.has("sealed") else PackedStringArray()
	if row.has("ceiling"):
		top = _number(row, "ceiling", top)
	elif sealed.size() >= 2:
		top = sealed[0].to_float()
	if college and (row.has("ceiling") or sealed.size() >= 2):
		top = _pro(top, CEILING_WORTH[w.sport])
	man.ceiling = clampf(maxf(top, man.overall + 1), 40, 99)
	# The pro scouts start over: they have their own opinion of him.
	man.doubt = doubt
	man.scouted = clampi(roundi(w.rng.randfn(26, 12)), 5, 55)
	man.past.clear()
	for one: Variant in row.get("seasons", []) if row.get("seasons") is Array else []:
		if one is Dictionary and man.past.size() < 4:
			man.past.append([int(_number(one, "year", 0)), "", 0, ("%s: %s" % [man.school, one.get("line", "")]).left(60)])
	w.word_on(man)
	return man


static func _number(row: Dictionary, name: String, other: float) -> float:
	var value: Variant = row.get(name, other)
	return float(value) if value is float or value is int else other


static func _pro(value: float, how: Array) -> float:
	return how[1] + (value - how[0]) * how[2]
