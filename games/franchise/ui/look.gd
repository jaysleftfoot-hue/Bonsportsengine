class_name Look
extends BseSkin
## How the menus of a franchise look. The shared part is the engine's BseSkin; each game has its own file in looks/, named
## after its edition, that says what is different there: letters, colors, boxes, buttons, the frame, the backdrop and the
## home page. A new game only needs a new file.

const RATINGS: Array = [[88, "5fd0ff"], [80, "56d68a"], [73, "b9dc55"], [66, "f2ca50"], [58, "f29a57"], [0, "ea7a72"]]
## The colors of the look that is worn, short to write.
static var GOOD := Color("66d98f")
static var BAD := Color("ff8278")
static var WARN := Color("ffb454")

var sport := ""
var college := false
## Narrow capitals, with sizes to match.
var narrow := false
## How much further a first name stands from the last name under it.
var lift := 0.0
## The letters on the emblems, if they aren't the big letters of the menus.
var crest: Font
## How much room the overall takes in a list.
var overall_wide := 36.0
## Where the line with the stages of the summer is.
var steps_at := 60.0
## Whether a section opens with a menu of its pages (menu()) and not with its first page.
var has_menus := false
## Whether a section opens with a wall of pictures (SectionFront).
var fronts := false
## How high the words at the foot of a small picture there are.
var foot := 60.0
## The ground of pictures there without a player or a team. Clear means the team's color.
var idle := Color(0, 0, 0, 0)
## Where a new page slides in from.
var comes_from := Vector2(26, 0)


static func worn() -> Look:
	return now as Look


## The look of another game, for a picture of it. The page keeps its own.
static func other(edition: String, club: Club) -> Look:
	var look: Look = (load("res://looks/%s.gd" % edition) as GDScript).new()
	look.sport = edition.get_slice("_", 0)
	look.college = edition.ends_with("college")
	look.dress()
	look.wear(club.primary, club.secondary)
	return look


static func make(new_sport: String, is_college: bool, club: Club) -> Look:
	var edition := "%s_%s" % [new_sport, "college" if is_college else "pro"]
	var look: Look = (load("res://looks/%s.gd" % edition) as GDScript).new()
	look.sport = new_sport
	look.college = is_college
	look.dress()
	look.wear(club.primary if club else Color("1b2f52"), club.secondary if club else Color("f2a922"))
	GOOD = look.good
	BAD = look.bad
	WARN = look.warn
	now = look
	return look


static func _wide(weight: int, width: int, tilt := 0.0, family := "Archivo-Variable") -> Font:
	var font := FontVariation.new()
	font.base_font = load("res://assets/shared/fonts/%s.ttf" % family)
	var tags := TextServerManager.get_primary_interface()
	font.variation_opentype = {tags.name_to_tag("wght"): weight, tags.name_to_tag("wdth"): width}
	if tilt > 0.0:
		font.variation_transform = Transform2D(Vector2(1, 0), Vector2(tilt, 1), Vector2.ZERO)
	return font


func wear(first: Color, other: Color) -> void:
	super(first, other)
	deep = dark_enough(main if main.s > 0.25 and main.v > 0.16 or second.s < 0.25 else second, 5.6)
	mine = deep
	# Whichever team color can be read on dark without being washed out.
	var bright := main
	if contrast(second, Color("15171b")) >= 4.0 or contrast(second, Color("15171b")) > contrast(main, Color("15171b")):
		bright = second
	mark = light_enough(bright, 6.0)
	chosen = deep
	chosen_ink = Color.WHITE


## How long words are when `say` writes them.
func width_of(words: String, font: Font, size: int) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size * grown)).x


# What each game decides for itself

## The picture behind everything: [shader, kind, main color, second color].
func backdrop() -> Array:
	return [preload("res://ui/backdrop.gdshader"), 0, deep, second]


## What is around every page.
func frame(_on: Canvas) -> void:
	pass


func home(_on: Canvas) -> void:
	pass


func menu(on: Canvas) -> void:
	SectionFront.page(on)


## The name of a section above its wall of pictures.
func section_title(on: CanvasItem, place: Rect2, words: String) -> void:
	say(on, place, words.to_upper(), head_tilted, 34 if narrow else 27, Color.WHITE)


## The ground of one picture on the wall: the color of a team, without words.
func poster(on: CanvasItem, size: Vector2, color: Color, hot: bool) -> void:
	shade(on, Rect2(Vector2.ZERO, size), color.lightened(0.14 if hot else 0.04), color.darkened(0.55))


## The words over a picture: what the page is called and what is new there.
func poster_words(on: CanvasItem, size: Vector2, title: String, words: String, big: bool, hot: bool) -> void:
	var high := 128.0 if big else 74.0
	shade(on, Rect2(0, size.y - high - 20, size.x, high + 20), Color(0, 0, 0, 0), Color(0, 0, 0, 0.92))
	_poster_lines(on, size, title, words, big, Color.WHITE)
	if hot:
		on.draw_rect(Rect2(Vector2.ZERO, size).grow(-1.5), Color.WHITE, false, 3.0)


func _poster_lines(on: CanvasItem, size: Vector2, title: String, words: String, big: bool, color: Color) -> void:
	var tall := 1.2 if narrow else 1.0
	var left := 22.0 if big else 14.0
	if big:
		say(on, Rect2(left, size.y - 92, size.x - left * 2, 46), title.to_upper(), head_tilted, roundi(34 * tall), color)
		say(on, Rect2(left, size.y - 46, size.x - left * 2, 28), words, strong, roundi(16 * tall), Color(color, 0.92))
	else:
		say(on, Rect2(left, size.y - 55, size.x - left * 2, 28), title.to_upper(), head_tilted, roundi(19 * tall), color)
		say(on, Rect2(left, size.y - 29, size.x - left * 2, 20), words, label, roundi(13.5 * tall), Color(color, 0.88))


## A color that changes from the top to the bottom, or from left to right.
static func shade(on: CanvasItem, place: Rect2, from: Color, to: Color, sideways := false) -> void:
	on.draw_polygon(PackedVector2Array([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)]), PackedColorArray([from, to, to, from] if sideways else [from, from, to, to]))


## A slanted band across a picture.
static func band(on: CanvasItem, size: Vector2, at: float, wide: float, color: Color, slant := 0.45) -> void:
	on.draw_colored_polygon(PackedVector2Array([Vector2(at + size.y * slant, 0), Vector2(at + wide + size.y * slant, 0), Vector2(at + wide, size.y), Vector2(at, size.y)]), color)


## A picture behind the pages that has to be made for this franchise. Null means the one in art/.
func behind(_on: Node, _world: World) -> Texture2D:
	return null


## What a big tile shows, for looks that have them.
func tile(_press: Press, _on: Control, _hot: bool) -> void:
	pass


## The plate behind a name.
func plate(on: CanvasItem, place: Rect2, color := deep) -> void:
	on.draw_rect(place, color)


## A team among all teams. city: with its city over its name.
func team_tile(on: CanvasItem, place: Rect2, club: Club, city: bool, lit := false) -> void:
	on.draw_rect(place, mine if lit else (Color("12151b") if city else box))
	var side := minf(place.size.y - (46 if city else 34), 80 if city else 84)
	Emblem.draw(on, club, Rect2(place.position + Vector2((place.size.x - side) / 2, 5), Vector2(side, side)))
	if city:
		say(on, Rect2(place.position + Vector2(4, place.size.y - 44), Vector2(place.size.x - 8, 20)), club.city, strong, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		say(on, Rect2(place.position + Vector2(4, place.size.y - 25), Vector2(place.size.x - 8, 20)), club.name, label, 14, Color(1, 1, 1, 0.72), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		say(on, Rect2(place.position + Vector2(4, place.size.y - 27), Vector2(place.size.x - 8, 22)), club.name, strong, 14, ink, HORIZONTAL_ALIGNMENT_CENTER)


## The top of a page that comes before a franchise is open.
func top(on: CanvasItem, words: String) -> void:
	on.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.025, 0.035, 0.78))
	say(on, Rect2(170, 18, 900, 48), words, head, 34, Color.WHITE)


## What is behind a player on his card.
func portrait(on: CanvasItem, place: Rect2, club: Club) -> void:
	on.draw_rect(place, deep)
	on.draw_rect(place, Color(0, 0, 0, 0.25))
	if club:
		Emblem.draw(on, club, Rect2(place.position + Vector2(28, 58), Vector2(274, 274)))


## What is behind his name there.
func name_plate(on: CanvasItem, place: Rect2) -> void:
	on.draw_rect(place, box_top)


## How much another club likes an offer: 0 to 1, a half is fair.
func interest(on: CanvasItem, place: Rect2, share: float, words: String) -> void:
	say(on, Rect2(place.position, Vector2(place.size.x, 22)), "Fair for them?", label, 17 if narrow else 14, quiet)
	bar(on, Rect2(place.position + Vector2(0, 28), Vector2(place.size.x, 14)), share, GOOD if share >= 0.51 else (WARN if share > 0.42 else BAD))
	on.draw_rect(Rect2(place.get_center().x - 1, place.position.y + 23, 3, 24), ink)
	say(on, Rect2(place.position + Vector2(0, 48), Vector2(place.size.x, 24)), words, strong, 16, ink, HORIZONTAL_ALIGNMENT_CENTER)


## A school in a grid of schools. False means that the page draws it.
func school(_on: CanvasItem, _club: Club, _place: Rect2, _own := false, _hot := false) -> bool:
	return false


## The overall in its box, the only number on a colored ground.
func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	slab(on, place.grow_individual(2, 0, 2, 0), rating_color(value), 0.2)
	say(on, place, str(value), strong, size, Color("0a0d12"), HORIZONTAL_ALIGNMENT_CENTER)


## One row of a list. Returns the color of its words. how: at, focus, over, odd, lit.
func row(on: CanvasItem, whole: Rect2, how: Dictionary) -> Color:
	if how["at"]:
		on.draw_rect(whole.grow_individual(0, 0, 0, -1), chosen)
		on.draw_rect(Rect2(whole.position, Vector2(5, whole.size.y - 1)), mark)
		return chosen_ink
	if how["over"]:
		on.draw_rect(whole, veil(0.13))
	elif not how["odd"]:
		on.draw_rect(whole, stripe)
	if how["lit"]:
		on.draw_rect(whole, Color(mark, 0.16))
		on.draw_rect(Rect2(whole.position, Vector2(4, whole.size.y)), mark)
	return ink


## The line with the headings of a list.
func headings(on: CanvasItem, place: Rect2) -> void:
	on.draw_rect(place, Color(0.02, 0.026, 0.040, 1))


## A team color as a bar on a box.
func on_box(color: Color) -> Color:
	return light_enough(color, 3.0) if not light else dark_enough(color, 2.4)


## The same colors, dark enough to be seen on light paper.
static func rating_color(value: float) -> Color:
	return dark_enough(rating_raw(value), 2.7) if now and now.light else rating_raw(value)


static func rating_raw(value: float) -> Color:
	for step: Array in RATINGS:
		if value >= step[0]:
			return Color(str(step[1]))
	return Color.WHITE


## Every button of the menus. kind: plain, main, tile, tab, line, round, bare.
func button(on: Press, all: Rect2, hot: bool) -> void:
	match on.kind:
		"main":
			var color := (deep if narrow else mark)
			if hot:
				color = color.lightened(0.16)
			if narrow:
				on.draw_rect(all, color)
				on.draw_rect(Rect2(0, all.size.y - 4, all.size.x, 4), light_enough(second, 4.0))
			else:
				slab(on, all, color, 0.18)
			say(on, all.grow_individual(-14, 0, -14, 0), on.title.to_upper(), head, 21 if narrow else 17, ink_on(color), HORIZONTAL_ALIGNMENT_CENTER)
		"tile":
			on.draw_rect(all, deep if on.lit else (Color("2c3037") if hot else Color("15171b")))
			on.draw_rect(Rect2(0, 0, all.size.x, 4), (light_enough(second, 4.0) if on.lit else Color(1, 1, 1, 0.14)))
			icon(on, on.icon_name, Rect2(all.size.x / 2 - 13, 13, 26, 26), Color.WHITE if on.lit or hot else quiet)
			say(on, Rect2(4, 41, all.size.x - 8, 22), on.title.to_upper(), head, 18, Color.WHITE if on.lit or hot else Color("d5d9df"), HORIZONTAL_ALIGNMENT_CENTER)
		"tab":
			if on.lit:
				on.draw_rect(all, deep if narrow else Color("eef1f4"))
			elif hot:
				on.draw_rect(all, Color(1, 1, 1, 0.14) if not narrow else Color("33383f"))
			elif narrow:
				on.draw_rect(all, Color("15171b"))
			say(on, all.grow_individual(-8, 0, -8, 0), on.title.to_upper() if narrow else on.title, head if narrow else strong, 18 if narrow else 16, (Color.WHITE if narrow else Color("0a0d12")) if on.lit else (Color.WHITE if hot else Color("c9ced6")), HORIZONTAL_ALIGNMENT_CENTER)
		"line":
			# A line of the left-hand list in football.
			if hot or on.lit:
				slab(on, all, Color("eef1f4") if hot else Color(1, 1, 1, 0.10), 0.0)
				on.draw_rect(Rect2(0, 0, 4, all.size.y), mark)
			say(on, Rect2(16, 0, all.size.x - 24, all.size.y), on.title, strong, 17, Color("0a0d12") if hot else ink)
			if on.under != "":
				say(on, Rect2(16, 0, all.size.x - 28, all.size.y), on.under, label, 14, Color("394150") if hot else quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		"round":
			on.draw_circle(all.size / 2, all.size.x / 2, deep if hot else Color("2a2e35"), true, -1, true)
			icon(on, on.icon_name, Rect2(all.size / 2 - Vector2(10, 10), Vector2(20, 20)), Color.WHITE)
		"bare":
			if hot:
				on.draw_rect(all, veil(0.12))
		_:
			on.draw_rect(all, Color("3a4049") if hot else Color("2a2f37"))
			say(on, all.grow_individual(-10, 0, -10, 0), on.title.to_upper() if narrow else on.title, head if narrow else strong, 18 if narrow else 15, Color("7c838d") if on.disabled else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if on.has_focus() and on.kind != "line":
		on.draw_rect(all.grow(-1), Color.WHITE, false, 2)


func star_row(on: CanvasItem, at: Vector2, many: int, size: float, color := Color("ffcf4a"), of := 5) -> void:
	for i in of:
		var points := PackedVector2Array()
		for k in 10:
			points.append(at + Vector2(i * size * 1.12 + size / 2, 0) + Vector2(0, -1).rotated(k * PI / 5.0) * size * (0.52 if k % 2 == 0 else 0.23))
		on.draw_colored_polygon(points, color if i < many else Color(0.5, 0.5, 0.55, 0.32))


## Small pictures, drawn for this game.
static func icon(on: CanvasItem, name: String, place: Rect2, color: Color) -> void:
	var shape: String = ICONS.get(name, "")
	if shape == "":
		return
	var key := "%s/%d" % [name, int(place.size.x)]
	if not _icons.has(key):
		var image := Image.new()
		image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24'><path d='%s' fill='none' stroke='#fff' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'/></svg>" % shape, place.size.x * 2.0 / 24.0)
		_icons[key] = ImageTexture.create_from_image(image)
	on.draw_texture_rect(_icons[key], place, false, color)


static var _icons := {}
const ICONS := {
	"eye": "M2 12c3-5 6.500-7.500 10-7.500S19 7 22 12c-3 5-6.500 7.500-10 7.500S5 17 2 12zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z",
	"home": "M3 11 12 4l9 7M5.5 9.5V20h13V9.5M10 20v-6h4v6",
	"roster": "M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM2.5 20c0-4 2.5-6 6.5-6s6.5 2 6.5 6M16 4.5a3.3 3.3 0 0 1 0 6.2M18 14.4c2.3.7 3.5 2.6 3.5 5.6",
	"diamond": "M12 3l9 9-9 9-9-9zM12 10.500l1.500 1.500-1.500 1.500-1.500-1.500z",
	"ball": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM6 5.500c3 4 3 9 0 13M18 5.500c-3 4-3 9 0 13",
	"hoop": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM3 12h18M12 3v18M5.600 5.600c4 3.600 4 9.200 0 12.800M18.400 5.600c-4 3.600-4 9.200 0 12.800",
	"farm": "M12 21V9M12 13c-5 0-7-2.500-7-7 5 0 7 2.500 7 7zM12 11c0-4 2-6 6.500-6 0 4-2 6-6.500 6M6 21h12",
	"moves": "M4 8h15M15 4l4 4-4 4M20 16H5M9 12l-4 4 4 4",
	"league": "M4 20V13h5v7M9.500 20V5h5v15M15 20V10h5v10M3 20h18",
	"calendar": "M4 6h16v14H4zM4 10.500h16M8 3.500V7M16 3.500V7M8 14.500h3M14 14.500h2",
	"recruit": "M10 11a3.500 3.500 0 1 0 0-7 3.500 3.500 0 0 0 0 7zM3 20c0-4 3-6 7-6 1.500 0 2.800.300 4 .9M18 14v7M14.500 17.500h7",
	"portal": "M13 4H5v16h8M10 12h10M16 8l4 4-4 4",
	"settings": "M4 7h9M17 7h3M4 17h3M11 17h9M15 9.200a2.200 2.200 0 1 0 0-4.400 2.200 2.200 0 0 0 0 4.400zM9 19.200a2.200 2.200 0 1 0 0-4.400 2.200 2.200 0 0 0 0 4.400z",
	"back": "M15 5l-7 7 7 7",
	"forward": "M7 4l12 8-12 8z",
	"trophy": "M7 4h10v6a5 5 0 0 1-10 0zM7 6H3.500c0 3 1 5 3.800 5M17 6h3.500c0 3-1 5-3.800 5M12 15v4M8 20h8",
	"star": "M12 3.500l2.600 5.500 6 .8-4.400 4.200 1.100 6L12 17.100 6.700 20l1.100-6L3.400 9.800l6-.8z",
	"check": "M5 12.500l4.500 4.500L19 7.500",
	"hurt": "M12 5v14M5 12h14",
	"up": "M6 15l6-6 6 6",
	"down": "M6 9l6 6 6-6",
	"gem": "M7 4h10l4 6-9 11L3 10zM3 10h18M9 10l3 11 3-11",
	"bust": "M12 3v9l-3 2 4 3-1 4M5 6l3 4-4 3 3 6M19 6l-3 4 4 3-3 6",
	"team": "M12 3l8 3v6c0 4.500-3.500 7.500-8 9-4.500-1.500-8-4.500-8-9V6z",
	"lock": "M6 11h12v9H6zM8.500 11V8a3.500 3.500 0 0 1 7 0v3M12 14.500v2.500",
	"phone": "M6 3.500h3.500l1.800 4.500-2.300 1.800c1 2.300 2.900 4.200 5.200 5.200l1.800-2.300 4.500 1.800V18c0 1.500-1 2.500-2.500 2.500C10.500 20.500 3.500 13.500 3.500 6c0-1.500 1-2.500 2.500-2.500z",
	"plays": "M4 5l4 4M8 5L4 9M18 9a2.300 2.300 0 1 0 0-4.600 2.300 2.300 0 0 0 0 4.600zM6 20a2.300 2.300 0 1 0 0-4.600 2.300 2.300 0 0 0 0 4.600zM8.500 16.500c5 0 3-4 8.500-4M15 9.800l3 2.700-3 2.700",
	"shield": "M12 3l8 3v6c0 4.500-3.500 7.500-8 9-4.500-1.500-8-4.500-8-9V6zM8.500 12l2.500 2.500 4.500-5",
	"book": "M12 6.500C10 5 7 4.500 3.500 4.500V18c3.500 0 6.500.500 8.500 2 2-1.500 5-2 8.500-2V4.500C17 4.500 14 5 12 6.500zM12 6.500V20",
	"weight": "M3 9.500v5M6 7v10M18 7v10M21 9.500v5M6 12h12",
	"film": "M3.500 7h12v10h-12zM15.500 11l5-3v8l-5-3M7 10.200v3.600l3-1.800z",
	"flame": "M12 21c-4 0-6.500-2.600-6.500-6 0-3.500 2.800-5 3.200-8.500 2 .800 3 2.300 3.100 4.200C13.500 9 13.500 6 12.800 3c3.700 2 5.700 6.500 5.700 11.500 0 3.800-2.500 6.500-6.500 6.500z",
	"bat": "M4 20l3-3M6 15.500l8.500-10c1.200-1.400 3-2 4.300-.800 1.300 1.300.600 3.100-.800 4.300L8.500 18zM17 19.500a1.800 1.800 0 1 0 0-3.600 1.800 1.800 0 0 0 0 3.600z",
	"glove": "M7 20h9c2-2 3-4.500 3-7V9.500a1.500 1.500 0 0 0-3 0V6a1.500 1.500 0 0 0-3 0V5a1.500 1.500 0 0 0-3 0v1.500a1.500 1.500 0 0 0-3 0V13l-1.300-1.800c-1.500-1.600-3.200-.200-2.400 1.300z",
	"news": "M4 5h13v14H4zM17 9h3.500v8a2 2 0 0 1-2 2H17M7 8.500h7M7 12h7M7 15.500h4",
	"money": "M4 6h16v12H4zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z",
}


## The round rating wheel: a thick smooth ring with the overall in the middle and the ratings around it.
func wheel(on: CanvasItem, middle: Vector2, radius: float, man: Man, hidden := false) -> void:
	var color := rating_color(man.overall)
	var thick := radius * 0.30
	on.draw_circle(middle, radius + thick * 0.5, Color(0, 0, 0, 0.55) if not light else Color(ink, 0.10), true, -1, true)
	on.draw_arc(middle, radius, 0, TAU, 96, veil(0.12), thick, true)
	if hidden:
		say(on, Rect2(middle - Vector2(radius, 22), Vector2(radius * 2, 44)), man.potential, head, int(radius * 0.8), ink, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var end := -PI / 2.0 + TAU * man.overall / 99.0
		on.draw_arc(middle, radius, -PI / 2.0, end, 96, color, thick * 0.78, true)
		for tip: float in [-PI / 2.0, end]:
			on.draw_circle(middle + Vector2.from_angle(tip) * radius, thick * 0.39, color, true, -1, true)
		say(on, Rect2(middle - Vector2(radius, radius * 0.52), Vector2(radius * 2, radius * 0.9)), str(man.overall), head, int(radius * 0.92), ink, HORIZONTAL_ALIGNMENT_CENTER)
		say(on, Rect2(middle + Vector2(-radius, radius * 0.24), Vector2(radius * 2, 20)), "OVERALL", label, maxi(13, int(radius * 0.19)), quiet, HORIZONTAL_ALIGNMENT_CENTER)
	# A boy from abroad is measured against others of his age.
	var young := man.boy() if hidden else 0
	var rows := Ballplayer.wheel(man)
	for i in rows.size():
		var turn := -PI / 2.0 + TAU * (i + 0.5) / rows.size()
		var spot := middle + Vector2(cos(turn) * (radius * 1.72 + 26), sin(turn) * radius * 1.55)
		var value: int = rows[i][1]
		say(on, Rect2(spot - Vector2(56, 24), Vector2(112, 30)), Man.grade(value + young) if hidden else str(value), head, 30, GOOD if value + young >= 85 else (BAD if value + young < 58 else ink), HORIZONTAL_ALIGNMENT_CENTER)
		say(on, Rect2(spot - Vector2(58, -5), Vector2(116, 18)), rows[i][0], label, 16, quiet, HORIZONTAL_ALIGNMENT_CENTER)
