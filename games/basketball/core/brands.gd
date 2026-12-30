class_name Brands
extends RefCounted
## The companies that make uniforms and shoes, from brands.json in the league pack. Every school has a deal with one: its mark
## is on the uniform, and the players only wear shoes from that company.

const FILE := "brands.json"
const CUTS: Array[String] = ["low", "mid"]
const DESIGNS := 6

static var _pack := ""
static var _all: Array = []
static var _marks := {}


## Reads the pack's own companies. Without a file of its own a pack has the usual ones.
static func use(pack: String) -> void:
	if pack == _pack and not _all.is_empty():
		return
	_pack = pack
	_marks.clear()
	_all = JSON.parse_string(FileAccess.get_file_as_string(LeagueLoader.file_of(pack, FILE)))["brands"]


static func all() -> Array:
	if _all.is_empty():
		use(LeagueLoader.DEFAULT_PACK)
	return _all


static func of(team: Team) -> Dictionary:
	for brand: Dictionary in all():
		if brand["id"] == team.brand:
			return brand
	return pick(team)


## A company for a school that names none: always the same one, and the big programs get the big companies.
static func pick(team: Team) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = PlayerRandomizer.seed_from(team.id + team.school + "/brand")
	var size := 2 if team.prestige >= 78 else (1 if team.prestige >= 50 else 0)
	var total := 0.0
	for brand: Dictionary in all():
		total += float(brand["share"][size])
	var at := luck.randf() * total
	for brand: Dictionary in all():
		at -= float(brand["share"][size])
		if at < 0.0:
			return brand
	return all()[0]


## The shoe model a player wears: one that his school's company makes, whatever school he goes to.
static func shoe(player: Player, team: Team) -> Dictionary:
	var models: Array = of(team)["shoes"]
	return models[int(player.gear.get("shoe", player.id)) % models.size()]


## The mark in one color, as SVG in a square of 100 by 100.
static func picture(brand: Dictionary, color: Color) -> Texture2D:
	return DPITexture.create_from_string("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100' width='100' height='100'>%s</svg>" % drawing(brand, color), 2.0)


static func drawing(brand: Dictionary, color: Color) -> String:
	var ink := "#" + color.to_html(false)
	return "<g fill='%s'>%s</g>" % [ink, str(brand["mark"]).replace("#000000", ink)]


## The mark in white, for the game to color.
static func mark(brand: Dictionary) -> Texture2D:
	var key := str(brand["id"])
	if not _marks.has(key):
		var image := Image.new()
		image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256' viewBox='-4 -4 108 108'>%s</svg>" % drawing(brand, Color.WHITE))
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_marks[key] = ImageTexture.create_from_image(image)
	return _marks[key]


## What is wrong with a brands.json, or "".
static func problem(data: Variant) -> String:
	if not data is Dictionary or not data.get("brands") is Array or data["brands"].is_empty():
		return "brands.json needs a list called \"brands\"."
	var ids := {}
	for brand: Variant in data["brands"]:
		if not brand is Dictionary:
			return "brands.json: every brand must be a set of named values."
		for key: String in ["id", "name", "slogan", "mark"]:
			if not brand.get(key) is String:
				return "brands.json: %s needs a text for \"%s\"." % [brand.get("id", "a brand"), key]
		if ids.has(brand["id"]):
			return "brands.json: two brands have the id %s." % brand["id"]
		ids[brand["id"]] = true
		if not brand.get("share") is Array or brand["share"].size() != 3 or not brand["share"].all(func(one: Variant) -> bool: return one is float and one >= 0):
			return "brands.json: %s needs a \"share\" with three numbers." % brand["id"]
		if not brand.get("shoes") is Array or brand["shoes"].is_empty():
			return "brands.json: %s needs at least one shoe." % brand["id"]
		for one: Variant in brand["shoes"]:
			if not one is Dictionary or not one.get("name") is String or not one.get("cut") in CUTS or not one.get("design") is float or one["design"] < 0 or one["design"] >= DESIGNS:
				return "brands.json: every shoe of %s needs a \"name\", a \"cut\" (low or mid) and a \"design\" from 0 to %d." % [brand["id"], DESIGNS - 1]
	return ""
