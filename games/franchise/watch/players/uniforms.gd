class_name Uniforms
extends RefCounted
## What every school wears. Each one gets its own home, away and alternate uniform out of its two colors, always the same ones.
## A pack can change any part of them with "uniform" next to the team in league.json, for example
##   "uniform": {"home": {"design": "pinstripes", "font": "script", "word": "Foghorns"}, "away": {"base": "#112233"}}
##
## A kit has: design, base, trim, accent, ink (words and numbers), edge (round the ink, or ""), shorts (their color), neck
## (round or vee), lines (0 to 3 lines of trim), font, shape (of the word), word, socks and shoes.

const KITS: Array[String] = ["home", "away", "alternate"]
const TITLES := {"home": "Home", "away": "Away", "alternate": "Alternate"}
## The order is the number the shader knows them by.
const DESIGNS: Array[String] = ["classic", "side panels", "pinstripes", "chevron", "sash", "chest band", "fade", "yoke", "wedges", "hoops", "diamonds", "throwback", "lightning", "waves"]
const NECKS: Array[String] = ["round", "vee"]
const COLORS: Array[String] = ["base", "trim", "accent", "ink", "edge", "shorts", "socks", "shoes"]
const WHITE := Color("f4f4f2")
const CREAM := Color("f1e7cf")
const BLACK := Color("17181c")
const WORD_SIZE := Vector2(1024, 384)
const NUMBER_SIZE := Vector2(512, 448)
const BLOCK_SIZE := Vector2(576, 384)
const NAME_SIZE := Vector2(1024, 144)

static var _kits := {}
static var _pictures := {}


static func kit(team: Team, which := "home") -> Dictionary:
	var key := "%s/%s/%s%s/%s" % [team.id, which, team.primary.to_html(), team.secondary.to_html(), hash(team.uniform)]
	if not _kits.has(key):
		_kits[key] = _made(team, which)
	return _kits[key]


static func _made(team: Team, which: String) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(team.id + team.school) * 31 + 7
	var main := team.primary
	var second := team.secondary
	# The same for all three, so that they look like one school's.
	var design := DESIGNS[luck.randi() % DESIGNS.size()]
	var other := DESIGNS[luck.randi() % DESIGNS.size()]
	var font: String = ["college", "college", "slab", "slab", "sharp", "steel", "speed", "poster", "round", "heavy", "square", "script"][luck.randi() % 12]
	var shape: String = ["straight", "arch", "arch", "vertical arch", "vertical arch", "rising", "bridge"][luck.randi() % 7]
	var neck := NECKS[luck.randi() % 2]
	var lines := luck.randi_range(0, 3)
	var school_first := luck.randf() < 0.65
	var cream := luck.randf() < 0.14
	var bright_shorts := luck.randf() < 0.10
	if font == "script":
		shape = "rising"
	var kit := {"design": design, "neck": neck, "lines": lines, "font": font, "shape": shape, "word": team.school if school_first else team.name}
	match which:
		"away":
			kit.merge({"base": main, "trim": second, "accent": WHITE if contrast(WHITE, main) > 3.0 else BLACK, "word": team.name if school_first else team.school}, true)
			if contrast(kit["trim"], main) < 1.6:
				kit["trim"] = kit["accent"]
			kit["ink"] = kit["accent"] if luck.randf() < 0.6 else second
		"alternate":
			# The second color if it is a real color, or else black or a darker shade.
			var base := second
			if second.s < 0.35 or contrast(second, WHITE) < 1.25 or luck.randf() < 0.3:
				base = BLACK if contrast(main, BLACK) > 1.7 else main.lightened(0.12)
			kit.merge({"design": other if other != design else "classic", "base": base, "trim": main if contrast(main, base) > 1.7 else second, "accent": WHITE if base != second else main, "neck": NECKS[1 - NECKS.find(neck)], "word": team.name}, true)
			kit["ink"] = main if contrast(main, base) > 3.5 else (second if contrast(second, base) > 3.5 else WHITE)
		_:
			kit.merge({"base": CREAM if cream else WHITE, "trim": main, "accent": second, "ink": main}, true)
	_readable(kit)
	kit["shorts"] = kit["base"] if not (bright_shorts and which == "home") else main
	kit["socks"] = kit["base"] if luck.randf() < 0.6 else (WHITE if luck.randf() < 0.5 else BLACK)
	kit["shoes"] = [WHITE, BLACK, kit["trim"], WHITE][luck.randi() % 4]
	var own: Dictionary = team.uniform.get(which, {}) if team.uniform.get(which) is Dictionary else {}
	for part: String in own:
		kit[part] = Color(str(own[part])) if part in COLORS and str(own[part]) != "" else own[part]
	if own.has("base") and not own.has("shorts"):
		kit["shorts"] = kit["base"]
	if own.has("base") and not own.has("ink"):
		_readable(kit)
	kit["key"] = "%s/%s/%d" % [team.id, which, hash(kit)]
	return kit


## Words and numbers must be readable from the last row.
static func _readable(kit: Dictionary) -> void:
	if contrast(kit["ink"], kit["base"]) < 3.0:
		kit["ink"] = WHITE if contrast(WHITE, kit["base"]) >= contrast(BLACK, kit["base"]) else BLACK
	kit["edge"] = ""
	for option: Color in [kit["accent"], kit["trim"]]:
		if contrast(option, kit["ink"]) > 1.7 and contrast(option, kit["base"]) > 1.35:
			kit["edge"] = option
			break


## How well two colors can be told apart: 1 for the same and 21 for black on white.
static func contrast(a: Color, b: Color) -> float:
	var light := a.srgb_to_linear().get_luminance() + 0.05
	var dark := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(light, dark) / minf(light, dark)


## Says what is wrong with a pack's uniform, or nothing.
static func problem(uniform: Variant) -> String:
	if not uniform is Dictionary:
		return "\"uniform\" must be a set of home, away and alternate."
	for which: Variant in uniform:
		if not which in KITS or not uniform[which] is Dictionary:
			return "\"uniform\" can have home, away and alternate, not \"%s\"." % which
		for part: Variant in uniform[which]:
			var value: Variant = uniform[which][part]
			if part in COLORS:
				if not value is String or (not Color.html_is_valid(value) and not (part == "edge" and value == "")):
					return "Uniform: \"%s\" must be a color like \"#0b3d6e\"." % part
			elif part == "design" and not value in DESIGNS:
				return "Uniform: \"design\" must be one of %s." % ", ".join(DESIGNS)
			elif part == "neck" and not value in NECKS:
				return "Uniform: \"neck\" must be round or vee."
			elif part == "font" and not Lettering.FONTS.has(value):
				return "Uniform: \"font\" must be one of %s." % ", ".join(Lettering.FONTS.keys())
			elif part == "shape" and not value in Lettering.SHAPES:
				return "Uniform: \"shape\" must be one of %s." % ", ".join(Lettering.SHAPES)
			elif part == "lines" and not (value is float and value >= 0 and value <= 3):
				return "Uniform: \"lines\" must be 0 to 3."
			elif part == "word" and not value is String:
				return "Uniform: \"word\" must be a text."
			elif not part in COLORS + (["design", "neck", "font", "shape", "lines", "word"] as Array[String]):
				return "Uniform: there is no \"%s\"." % part
	return ""


static func _edge(kit: Dictionary) -> Color:
	return kit["edge"] if kit["edge"] is Color else Color.TRANSPARENT


static func word_picture(kit: Dictionary) -> Texture2D:
	return _kept(kit["key"] + "/word", func() -> Image: return Lettering.word(str(kit["word"]), kit["font"], kit["shape"], WORD_SIZE, kit["ink"], _edge(kit)))


static func number_picture(kit: Dictionary, number: int) -> Texture2D:
	var font: String = kit["font"] if kit["font"] != "script" else "slab"
	return _kept("%s/%d" % [kit["key"], number], func() -> Image: return Lettering.number(number, font, NUMBER_SIZE, kit["ink"], _edge(kit)))


## A football number: wide block digits that can be told apart from the stands.
static func block_picture(kit: Dictionary, number: int) -> Texture2D:
	return _kept("%s/block%d" % [kit["key"], number], func() -> Image: return Lettering.number(number, "block", BLOCK_SIZE, kit["ink"], _edge(kit), 0.055))


static func name_picture(kit: Dictionary, last_name: String) -> Texture2D:
	return _kept("%s/%s" % [kit["key"], last_name], func() -> Image: return Lettering.word(last_name.replace(" ", " "), "poster", "straight", NAME_SIZE, kit["ink"], Color.TRANSPARENT))


## The school's first letter for the shorts.
static func mark_picture(kit: Dictionary, team: Team) -> Texture2D:
	return _kept(kit["key"] + "/mark", func() -> Image: return Lettering.word(team.school.left(1), kit["font"], "straight", Vector2(256, 256), kit["ink"], _edge(kit), 0.07))


static func _kept(key: String, make: Callable) -> Texture2D:
	if not _pictures.has(key):
		if _pictures.size() > 500:
			_pictures.erase(_pictures.keys()[0])
		_pictures[key] = ImageTexture.create_from_image(make.call())
	return _pictures[key]
