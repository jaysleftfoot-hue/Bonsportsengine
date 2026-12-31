class_name Look
extends RefCounted
## How the menus of one sport and level look, and the drawing everything shares. Baseball: pale plaster, brush strokes, dark
## boxes and rows in the team's color. Football: dark glass, wide heavy letters and white chosen rows.

const RATINGS: Array = [[88, "5fd0ff"], [80, "56d68a"], [73, "b9dc55"], [66, "f2ca50"], [58, "f29a57"], [0, "ea7a72"]]
const GOOD := Color("66d98f")
const BAD := Color("ff8278")
const WARN := Color("ffb454")

static var now: Look

var sport := ""
var college := false
var head: Font
var head_tilted: Font
var label: Font
var body: Font
var strong: Font
var main := Color.RED
var second := Color.WHITE
## The team's color as writing on dark boxes.
var mark := Color.WHITE
## Of the two team colors, the one for big plates, always dark enough for white words.
var deep := Color.RED
var ink := Color("f2f4f6")
var quiet := Color("a9b0ba")
var box := Color("15171b")
var box_top := Color("050607")
var stripe := Color("1d2025")
var chosen := Color.WHITE
var chosen_ink := Color.BLACK
## Where a page may draw.
var area := Rect2(24, 72, 1232, 532)


static func make(new_sport: String, is_college: bool, club: Club) -> Look:
	var look := Look.new()
	look.sport = new_sport
	look.college = is_college
	if new_sport == Sport.BASEBALL:
		look.head = load("res://fonts/BarlowCondensed-Bold.ttf")
		look.head_tilted = load("res://fonts/BarlowCondensed-BoldItalic.ttf")
		look.label = load("res://fonts/BarlowCondensed-SemiBold.ttf")
		look.body = load("res://fonts/Barlow-Medium.ttf")
		look.strong = load("res://fonts/Barlow-Bold.ttf")
	elif new_sport == Sport.BASKETBALL:
		look.head = _wide(800, 92, 0.0, "Saira")
		look.head_tilted = _wide(850, 88, 0.0, "SairaItalic")
		look.label = _wide(550, 88, 0.0, "Saira")
		look.body = _wide(500, 94, 0.0, "Saira")
		look.strong = _wide(700, 92, 0.0, "Saira")
		look.box = Color(0.040, 0.041, 0.050, 0.93)
		look.box_top = Color(0.016, 0.016, 0.020, 1)
		look.stripe = Color(1, 1, 1, 0.05)
		look.area = Rect2(24, 96, 1232, 580)
	else:
		look.head = _wide(840, 118)
		look.head_tilted = _wide(860, 108, 0.16)
		look.label = _wide(660, 88)
		look.body = _wide(500, 92)
		look.strong = _wide(700, 100)
		look.box = Color(0.027, 0.037, 0.058, 0.86) if not is_college else Color(0.030, 0.030, 0.034, 0.93)
		look.box_top = Color(0.012, 0.016, 0.026, 0.95) if not is_college else Color(0.012, 0.012, 0.014, 1)
		look.stripe = Color(1, 1, 1, 0.045)
		look.area = Rect2(24, 96, 1232, 580)
	look.wear(club)
	now = look
	return look


static func _wide(weight: int, width: int, tilt := 0.0, family := "Archivo-Variable") -> Font:
	var font := FontVariation.new()
	font.base_font = load("res://fonts/%s.ttf" % family)
	var tags := TextServerManager.get_primary_interface()
	font.variation_opentype = {tags.name_to_tag("wght"): weight, tags.name_to_tag("wdth"): width}
	if tilt > 0.0:
		font.variation_transform = Transform2D(Vector2(1, 0), Vector2(tilt, 1), Vector2.ZERO)
	return font


func wear(club: Club) -> void:
	if club == null:
		main = Color("1b2f52")
		second = Color("f2a922")
	else:
		main = club.primary
		second = club.secondary
	deep = dark_enough(main if main.s > 0.25 and main.v > 0.16 or second.s < 0.25 else second, 5.6)
	# Whichever team color can be read on dark without being washed out.
	var bright := main
	if contrast(second, Color("15171b")) >= 4.0 or contrast(second, Color("15171b")) > contrast(main, Color("15171b")):
		bright = second
	mark = light_enough(bright, 6.0)
	if sport != Sport.FOOTBALL:
		chosen = deep
		chosen_ink = Color.WHITE
	else:
		chosen = Color("eef1f4")
		chosen_ink = Color("0a0d12")


static func shine(color: Color) -> float:
	var flat := color.srgb_to_linear()
	return flat.r * 0.2126 + flat.g * 0.7152 + flat.b * 0.0722


static func contrast(a: Color, b: Color) -> float:
	return (maxf(shine(a), shine(b)) + 0.05) / (minf(shine(a), shine(b)) + 0.05)


static func dark_enough(color: Color, wanted: float) -> Color:
	var found := color
	while contrast(Color.WHITE, found) < wanted:
		found = found.darkened(0.05)
	return found if shine(found) > 0.012 else found.lerp(Color("4a5564"), 0.45)


static func light_enough(color: Color, wanted: float) -> Color:
	var found := color
	while contrast(found, Color("15171b")) < wanted and found.get_luminance() < 0.98:
		found = found.lerp(Color.WHITE, 0.08)
	return found


static func ink_on(color: Color) -> Color:
	return Color.WHITE if contrast(Color.WHITE, color) >= contrast(Color("0a0d12"), color) else Color("0a0d12")


static func rating_color(value: float) -> Color:
	for step: Array in RATINGS:
		if value >= step[0]:
			return Color(str(step[1]))
	return Color.WHITE


# Drawing

## One line of words in a box, centered up and down. Shrinks a little, then ends in dots, rather than run out of the box.
func say(on: CanvasItem, place: Rect2, words: String, font: Font, size: int, color: Color, side := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var least := maxi(roundi(size * 0.74), 12)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	while wide > place.size.x and size > least:
		size -= 1
		wide = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if wide > place.size.x:
		while words.length() > 1 and font.get_string_size(words + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > place.size.x:
			words = words.left(-1)
		words = words.strip_edges() + "…"
		wide = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := place.position.x
	if side == HORIZONTAL_ALIGNMENT_CENTER:
		x += (place.size.x - wide) / 2.0
	elif side == HORIZONTAL_ALIGNMENT_RIGHT:
		x += place.size.x - wide
	# By the height of capitals, which is what the eye centers on.
	var capitals := size * (0.70 if sport == Sport.BASEBALL else 0.69)
	on.draw_string(font, Vector2(x, place.position.y + (place.size.y + capitals) / 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return wide


## Words over several lines. Returns how high they are.
func tell(on: CanvasItem, place: Rect2, words: String, size: int, color: Color, font: Font = null) -> float:
	var used := font if font else body
	on.draw_multiline_string(used, place.position + Vector2(0, size), words, HORIZONTAL_ALIGNMENT_LEFT, place.size.x, size, maxi(1, int(place.size.y / (size * 1.2))), color)
	return used.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, place.size.x, size).y


## A box with its title. Returns the room inside.
func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	if sport == Sport.BASKETBALL:
		fill(on, place, box)
		if title == "":
			return place.grow(-14)
		slab(on, Rect2(place.position + Vector2(10, 12), Vector2(11, 17)), mark, 0.3)
		var used := say(on, Rect2(place.position + Vector2(28, 6), Vector2(place.size.x - 40, 29)), title.to_upper(), head_tilted, 18, ink)
		if extra != "":
			say(on, Rect2(place.position + Vector2(40 + used, 6), Vector2(place.size.x - 54 - used, 29)), extra, label, 14, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		return Rect2(place.position + Vector2(14, 42), place.size - Vector2(28, 54))
	on.draw_rect(place, box)
	if sport == Sport.BASEBALL:
		if title == "":
			return place.grow(-12)
		on.draw_rect(Rect2(place.position, Vector2(place.size.x, 32)), box_top)
		on.draw_rect(Rect2(place.position, Vector2(6, 32)), deep if not college else second)
		say(on, Rect2(place.position + Vector2(18, 0), Vector2(place.size.x - 32, 32)), title.to_upper(), head, 21, ink)
		if extra != "":
			say(on, Rect2(place.position + Vector2(18, 0), Vector2(place.size.x - 32, 32)), extra, label, 17, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		return Rect2(place.position + Vector2(12, 40), place.size - Vector2(24, 50))
	on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.16))
	if title == "":
		return place.grow(-14)
	on.draw_rect(Rect2(place.position + Vector2(14, 12), Vector2(4, 16)), mark)
	say(on, Rect2(place.position + Vector2(27, 6), Vector2(place.size.x - 40, 28)), title, strong, 17, ink)
	if extra != "":
		say(on, Rect2(place.position + Vector2(27, 6), Vector2(place.size.x - 41, 28)), extra, label, 14, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(14, 42), place.size - Vector2(28, 54))


static var _fills := {}


## A box with slightly round corners.
static func fill(on: CanvasItem, place: Rect2, color: Color, corner := 6) -> void:
	var key := [color, corner]
	if not _fills.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(corner)
		_fills[key] = style
	on.draw_style_box(_fills[key], place)


## A leaning plate.
static func slab(on: CanvasItem, place: Rect2, color: Color, lean := 0.28) -> void:
	var over := place.size.y * lean
	on.draw_colored_polygon(PackedVector2Array([place.position + Vector2(over, 0), Vector2(place.end.x, place.position.y), Vector2(place.end.x - over, place.end.y), Vector2(place.position.x, place.end.y)]), color)


## The overall in its box, the only number on a colored ground.
func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	var color := rating_color(value)
	if sport == Sport.BASEBALL:
		on.draw_rect(place, color)
	elif sport == Sport.BASKETBALL:
		fill(on, place, color, 4)
	else:
		slab(on, place.grow_individual(2, 0, 2, 0), color, 0.2)
	say(on, place, str(value), head if sport == Sport.BASEBALL else strong, size, Color("0a0d12"), HORIZONTAL_ALIGNMENT_CENTER)


## A thick bar with round ends.
static func bar(on: CanvasItem, place: Rect2, share: float, color: Color, back := Color(1, 1, 1, 0.12)) -> void:
	var half := place.size.y / 2.0
	for part: Array in [[1.0, back], [clampf(share, 0.0, 1.0), color]]:
		var wide := maxf(place.size.x * float(part[0]), place.size.y)
		on.draw_circle(place.position + Vector2(half, half), half, part[1], true, -1, true)
		on.draw_circle(place.position + Vector2(wide - half, half), half, part[1], true, -1, true)
		on.draw_rect(Rect2(place.position + Vector2(half, 0), Vector2(wide - half * 2, place.size.y)), part[1])


func star_row(on: CanvasItem, at: Vector2, many: int, size: float, color := Color("ffcf4a")) -> void:
	for i in 5:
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
	"trophy": "M7 4h10v6a5 5 0 0 1-10 0zM7 6H3.500c0 3 1 5 3.800 5M17 6h3.500c0 3-1 5-3.800 5M12 15v4M8 20h8",
	"star": "M12 3.500l2.600 5.500 6 .8-4.400 4.200 1.100 6L12 17.100 6.700 20l1.100-6L3.400 9.800l6-.8z",
	"check": "M5 12.500l4.500 4.500L19 7.500",
	"hurt": "M12 5v14M5 12h14",
	"up": "M6 15l6-6 6 6",
	"down": "M6 9l6 6 6-6",
	"gem": "M7 4h10l4 6-9 11L3 10zM3 10h18M9 10l3 11 3-11",
	"bust": "M12 3v9l-3 2 4 3-1 4M5 6l3 4-4 3 3 6M19 6l-3 4 4 3-3 6",
	"team": "M12 3l8 3v6c0 4.500-3.500 7.500-8 9-4.500-1.500-8-4.500-8-9V6z",
	"money": "M4 6h16v12H4zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z",
}


## A plain dark box for a page that is one big list.
func box_strip(on: CanvasItem, place: Rect2) -> void:
	if sport == Sport.BASKETBALL:
		fill(on, place, box)
		return
	on.draw_rect(place, box)
	if sport == Sport.FOOTBALL:
		on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.16))


## The round rating wheel: a thick smooth ring with the overall in the middle and the ratings around it.
func wheel(on: CanvasItem, middle: Vector2, radius: float, man: Man, hidden := false) -> void:
	var color := rating_color(man.overall)
	var thick := radius * 0.30
	on.draw_circle(middle, radius + thick * 0.5, Color(0, 0, 0, 0.55), true, -1, true)
	on.draw_arc(middle, radius, 0, TAU, 96, Color(1, 1, 1, 0.12), thick, true)
	if hidden:
		say(on, Rect2(middle - Vector2(radius, 22), Vector2(radius * 2, 44)), man.potential, head, int(radius * 0.8), ink, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var end := -PI / 2.0 + TAU * man.overall / 99.0
		on.draw_arc(middle, radius, -PI / 2.0, end, 96, color, thick * 0.78, true)
		for tip: float in [-PI / 2.0, end]:
			on.draw_circle(middle + Vector2.from_angle(tip) * radius, thick * 0.39, color, true, -1, true)
		say(on, Rect2(middle - Vector2(radius, radius * 0.52), Vector2(radius * 2, radius * 0.9)), str(man.overall), head, int(radius * 0.92), ink, HORIZONTAL_ALIGNMENT_CENTER)
		say(on, Rect2(middle + Vector2(-radius, radius * 0.24), Vector2(radius * 2, 20)), "OVERALL", label, maxi(13, int(radius * 0.19)), quiet, HORIZONTAL_ALIGNMENT_CENTER)
	var names := man.ratings.keys()
	for i in names.size():
		var turn := -PI / 2.0 + TAU * (i + 0.5) / names.size()
		var spot := middle + Vector2(cos(turn) * (radius * 1.72 + 26), sin(turn) * radius * 1.55)
		var value: int = man.ratings[names[i]]
		say(on, Rect2(spot - Vector2(56, 24), Vector2(112, 30)), Man.grade(value) if hidden else str(value), head, 30, GOOD if value >= 85 else (BAD if value < 58 else ink), HORIZONTAL_ALIGNMENT_CENTER)
		say(on, Rect2(spot - Vector2(58, -5), Vector2(116, 18)), names[i], label, 16, quiet, HORIZONTAL_ALIGNMENT_CENTER)
