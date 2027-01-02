extends Look
## College football: a coach's room. A whiteboard out of focus behind everything, big tiles in dark red, navy, leather and
## the school's color with a block letter cut off at the edge, black glossy bars, and silver for what is chosen.

const RED := Color("6d0c10")
const NAVY := Color("10305e")
const LEATHER := Color("4a3218")
const YELLOW := Color("f1da3a")
const SILVER := Color("d9dcde")
const SIDES := {"red": RED, "navy": NAVY, "leather": LEATHER}

## The pebbles of a ball and the holes of a jersey, made once.
static var _grain: ImageTexture
static var _mesh: ImageTexture
static var _art := {}


func dress() -> void:
	lift = 1.0
	steps_at = 66.0
	has_menus = true
	grown = 1.05
	head = _wide(900, 100, 0.0, "NunitoSans")
	head_tilted = _wide(900, 100, 0.16, "NunitoSans")
	label = _wide(650, 96, 0.0, "NunitoSans")
	body = label
	strong = _wide(800, 98, 0.0, "NunitoSans")
	crest = load("res://assets/shared/fonts/lettering/AlfaSlabOne-Regular.ttf")
	ink = Color("f4f4f2")
	quiet = Color("b9bcc0")
	box = Color("17181a")
	box_top = Color("0a0a0b")
	stripe = Color("232527")
	good = Color("7fd36b")
	bad = Color("ff7d72")
	warn = YELLOW


func wear(first: Color, other: Color) -> void:
	super(first, other)
	mark = YELLOW
	mine = deep.darkened(0.15)
	chosen = SILVER
	chosen_ink = Color("0b0c0d")


func backdrop() -> Array:
	return [preload("res://looks/whiteboard.gdshader"), 0, deep, second]


## The board needs a school or three to stick on it.
func behind(on: Node, world: World) -> Texture2D:
	var clubs: Array[Club] = []
	if world:
		clubs.append(world.user)
		for game in world.club_games(world.user):
			if not game["played"] and clubs.size() < 3:
				clubs.append(game["away"] if game["home"] == world.user else game["home"])
	return Whiteboard.make(on, clubs)


func frame(on: Canvas) -> void:
	CoachRoom.frame(on)


func home(on: Canvas) -> void:
	CoachRoom.home(on)


func menu(on: Canvas) -> void:
	CoachRoom.menu(on)


# Shapes

## A plate whose color changes from the top to the bottom.
static func fade(on: CanvasItem, place: Rect2, from: Color, to: Color) -> void:
	on.draw_polygon(PackedVector2Array([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)]), PackedColorArray([from, from, to, to]))


static func across(on: CanvasItem, place: Rect2, from: Color, to: Color) -> void:
	on.draw_polygon(PackedVector2Array([place.position, Vector2(place.end.x, place.position.y), place.end, Vector2(place.position.x, place.end.y)]), PackedColorArray([from, to, to, from]))


static func grain() -> ImageTexture:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.frequency = 0.16
		var image := noise.get_seamless_image(128, 128)
		image.convert(Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var high := image.get_pixel(x, y).r
				image.set_pixel(x, y, Color(1, 1, 1, high * 0.16) if high > 0.45 else Color(0, 0, 0, (0.45 - high) * 0.9))
		_grain = ImageTexture.create_from_image(image)
	return _grain


static func mesh() -> ImageTexture:
	if _mesh == null:
		var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var near := 99.0
				for hole: Vector2 in [Vector2(4, 4), Vector2(12, 12)]:
					near = minf(near, (Vector2(x + 0.5, y + 0.5) - hole).length())
				image.set_pixel(x, y, Color(0, 0, 0, 0.34 * clampf(2.6 - near, 0.0, 1.0)))
		_mesh = ImageTexture.create_from_image(image)
	return _mesh


## Black gloss, or silver when it is chosen.
static func gloss(on: CanvasItem, place: Rect2, lit := false, hot := false) -> void:
	var half := Vector2(place.size.x, place.size.y * 0.5)
	if lit:
		fade(on, Rect2(place.position, half), Color("fbfbfa"), Color("cfd2d4"))
		fade(on, Rect2(place.position + Vector2(0, half.y), half), Color("aeb2b5"), Color("e6e8e9"))
		on.draw_rect(place.grow(-0.75), Color.WHITE, false, 1.5)
	else:
		var up := 0.09 if hot else 0.0
		fade(on, Rect2(place.position, half), Color("35373a").lightened(up), Color("1b1c1e").lightened(up))
		fade(on, Rect2(place.position + Vector2(0, half.y), half), Color("090a0b").lightened(up), Color("151617").lightened(up))
		on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.22))


## A big plate in a color: lighter in the middle, dark at its sides and black at the bottom.
static func plate_of(on: CanvasItem, place: Rect2, color: Color, leather := false) -> void:
	fade(on, place, color.lightened(0.05), color.darkened(0.25))
	if leather:
		on.draw_texture_rect(grain(), place, true)
	var side := minf(place.size.x * 0.30, 120.0)
	across(on, Rect2(place.position, Vector2(side, place.size.y)), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0))
	across(on, Rect2(Vector2(place.end.x - side, place.position.y), Vector2(side, place.size.y)), Color(0, 0, 0, 0), Color(0, 0, 0, 0.45))


## The name plate of a player or a school.
func plate(on: CanvasItem, place: Rect2, color := deep) -> void:
	fade(on, Rect2(place.position, place.size * Vector2(1, 0.5)), color.lightened(0.16), color)
	fade(on, Rect2(place.position + Vector2(0, place.size.y * 0.5), place.size * Vector2(1, 0.5)), color.darkened(0.22), color.darkened(0.05))
	on.draw_rect(Rect2(place.position, Vector2(place.size.x, 1)), Color(1, 1, 1, 0.35))


func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	box_strip(on, place)
	if title == "":
		return place.grow(-14)
	var top := Rect2(place.position + Vector2(1, 1), Vector2(place.size.x - 2, 33))
	gloss(on, top)
	on.draw_rect(Rect2(top.position + Vector2(0, 33), Vector2(top.size.x, 1)), Color(1, 1, 1, 0.30))
	var used := say(on, Rect2(top.position + Vector2(13, 0), Vector2(top.size.x - 26, 33)), title.to_upper(), head, 17, ink)
	if extra != "" and top.size.x - used > 60:
		say(on, Rect2(top.position + Vector2(used + 26, 0), Vector2(top.size.x - used - 40, 33)), extra, label, 14, YELLOW, HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(14, 44), place.size - Vector2(28, 56))


func box_strip(on: CanvasItem, place: Rect2) -> void:
	fade(on, place, Color("242628"), Color("0c0d0e"))
	on.draw_rect(place.grow(-0.5), Color(1, 1, 1, 0.20), false, 1.0)


## A number on black, in the color of how good it is.
func overall(on: CanvasItem, place: Rect2, value: int, size := 18) -> void:
	on.draw_rect(place, Color("08090a"))
	on.draw_rect(place.grow(-0.5), Color(1, 1, 1, 0.25), false, 1.0)
	say(on, place, str(value), head, size, rating_raw(value), HORIZONTAL_ALIGNMENT_CENTER)


func row(on: CanvasItem, whole: Rect2, how: Dictionary) -> Color:
	var bar := whole.grow_individual(0, 0, 0, -1)
	if how["at"]:
		gloss(on, bar, true)
		return chosen_ink
	if how["lit"]:
		fade(on, bar, deep.lightened(0.08), deep.darkened(0.3))
	elif how["over"]:
		on.draw_rect(bar, Color(1, 1, 1, 0.14))
	elif not how["odd"]:
		on.draw_rect(bar, Color(1, 1, 1, 0.045))
	on.draw_rect(Rect2(whole.position + Vector2(0, whole.size.y - 1), Vector2(whole.size.x, 1)), Color(1, 1, 1, 0.13))
	return ink


func headings(on: CanvasItem, place: Rect2) -> void:
	gloss(on, place)
	on.draw_rect(Rect2(place.position + Vector2(0, place.size.y - 1), Vector2(place.size.x, 1)), Color(1, 1, 1, 0.35))


func on_box(color: Color) -> Color:
	return light_enough(color, 2.6)


## A school as a tile: its emblem, cut off, over its color, the name on a strip with cut corners, its rank in the corner.
func school(on: CanvasItem, club: Club, place: Rect2, own := false, hot := false) -> bool:
	var strip := 46.0
	var color := dark_enough(club.primary if shine(club.primary) > 0.012 else club.primary.lerp(Color("39424f"), 0.5), 4.5)
	var top := Rect2(place.position, place.size - Vector2(0, strip))
	fade(on, Rect2(top.position, top.size * Vector2(1, 0.42)), color, color.lightened(0.18))
	fade(on, Rect2(top.position + Vector2(0, top.size.y * 0.42), top.size * Vector2(1, 0.58)), color.darkened(0.12), color.darkened(0.72))
	var side := minf(top.size.y - 10, top.size.x * 0.72)
	Emblem.draw(on, club, Rect2(top.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)))
	if club.rank:
		on.draw_rect(Rect2(place.position + Vector2(4, 4), Vector2(30, 22)), Color(0.03, 0.03, 0.035, 0.92))
		say(on, Rect2(place.position + Vector2(4, 4), Vector2(30, 22)), str(club.rank), head, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var low := Rect2(place.position + Vector2(0, top.size.y), Vector2(place.size.x, strip))
	gloss(on, low, own or hot)
	for x: float in [low.position.x, low.end.x]:
		var into := 9.0 if x == low.position.x else -9.0
		on.draw_colored_polygon(PackedVector2Array([Vector2(x, low.end.y - 9), Vector2(x + into, low.end.y), Vector2(x, low.end.y)]), Color("0e0f10"))
	var dark := own or hot
	say(on, Rect2(low.position + Vector2(5, 1), Vector2(low.size.x - 10, 21)), club.city, strong, 14, chosen_ink if dark else ink, HORIZONTAL_ALIGNMENT_CENTER)
	say(on, Rect2(low.position + Vector2(5, 20), Vector2(low.size.x - 10, 20)), club.name, label, 13, Color("3a3d40") if dark else quiet, HORIZONTAL_ALIGNMENT_CENTER)
	on.draw_rect(place.grow(-0.75), Color.WHITE if hot else Color(1, 1, 1, 0.45), false, 1.5)
	star_row(on, Vector2(place.end.x - 57, place.position.y + 12), clampi(roundi((club.level - 45.0) / 10.0), 1, 5), 9)
	return true


## A big flat picture in one color.
static func art(on: CanvasItem, name: String, place: Rect2, color: Color) -> void:
	if not ART.has(name):
		Look.icon(on, name, place, color)
		return
	var key := "%s/%d" % [name, int(place.size.x)]
	if not _art.has(key):
		var image := Image.new()
		image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100'><g fill='#fff' stroke='none'>%s</g></svg>" % ART[name], place.size.x * 2.0 / 100.0)
		image.generate_mipmaps()
		_art[key] = ImageTexture.create_from_image(image)
	on.draw_texture_rect(_art[key], place, false, color)


const ART := {
	"clipboard": "<path fill-rule='evenodd' d='M22 14h16c0-3 4-4 6-5a7 7 0 0 1 12 0c2 1 6 2 6 5h16a7 7 0 0 1 7 7v68a7 7 0 0 1-7 7H22a7 7 0 0 1-7-7V21a7 7 0 0 1 7-7zM23 23v64h54V23H68v5H32v-5zM50 8a3.500 3.500 0 1 0 0 7 3.500 3.500 0 0 0 0-7z'/><path d='M29 36h42v6H29zM29 49h5v5h-5zM39 49h32v5H39zM29 60h5v5h-5zM39 60h32v5H39zM29 71h5v5h-5zM39 71h32v5H39z'/>",
	"shield": "<path fill-rule='evenodd' d='M50 3c10 7 23 10 38 9 5 38-6 68-38 86C18 80 7 50 12 12c15 1 28-2 38-9zM19 38c1 23 10 40 31 53 21-13 30-30 31-53z'/><path d='M32 44l2.700 6.500 7 .6-5.300 4.600 1.600 6.900-6-3.700-6 3.700 1.600-6.900-5.300-4.600 7-.6zM68 44l2.700 6.500 7 .6-5.300 4.600 1.600 6.900-6-3.700-6 3.700 1.600-6.900-5.300-4.600 7-.6zM50 58l3.500 8.300 9 .8-6.800 5.900 2 8.800-7.700-4.700-7.700 4.700 2-8.800-6.800-5.900 9-.8z'/>",
	"trophy": "<path fill-rule='evenodd' d='M26 8h48v7h16c1 22-6 33-21 36-3 6-7 10-12 12v13h12v7h7v9H24v-9h7v-7h12V63c-5-2-9-6-12-12C16 48 9 37 10 15h16zM18 23c1 10 4 16 10 19-1-6-2-12-2-19zM82 23h-8c0 7-1 13-2 19 6-3 9-9 10-19z'/>",
	"plays": "<path d='M10 14l6-6 12 12L40 8l6 6-12 12 12 12-6 6-12-12-12 12-6-6 12-12zM72 60l6-6 9 9 9-9 4 6-8 8 8 8-5 6-8-8-9 8-6-6 9-8z'/><path fill-rule='evenodd' d='M26 58a17 17 0 1 0 0 34 17 17 0 0 0 0-34zm0 9a8 8 0 1 1 0 16 8 8 0 0 1 0-16zM42 70c14-2 22-10 24-34H54L71 12l17 24H75c-2 30-13 41-33 43z'/>",
	"calendar": "<path fill-rule='evenodd' d='M10 16h16V7h9v9h30V7h9v9h16v78H10zM18 38v48h64V38z'/><path d='M25 45h12v10H25zM44 45h12v10H44zM63 45h12v10H63zM25 62h12v10H25zM44 62h12v10H44z'/>",
	"ahead": "<path d='M8 18l36 32L8 82zM46 18l36 32-36 32zM84 18h9v64h-9z'/>",
	"scout": "<path fill-rule='evenodd' d='M20 24c0-6 16-6 16 0l4 10h20l4-10c0-6 16-6 16 0l14 38a19 19 0 1 1-36 10H42A19 19 0 1 1 6 62zM24 56a12 12 0 1 0 0 24 12 12 0 0 0 0-24zM76 56a12 12 0 1 0 0 24 12 12 0 0 0 0-24z'/>",
	"book": "<path fill-rule='evenodd' d='M14 10h64a8 8 0 0 1 8 8v72H22a8 8 0 0 1-8-8zM22 76v6h56v-6z'/><path fill='#000' d='M30 24l4-4 6 6 6-6 4 4-6 6 6 6-4 4-6-6-6 6-4-4 6-6zM58 46a8 8 0 1 0 0 16 8 8 0 0 0 0-16z'/>",
	"people": "<path d='M50 12a12 12 0 1 1 0 24 12 12 0 0 1 0-24zM24 24a9 9 0 1 1 0 18 9 9 0 0 1 0-18zM76 24a9 9 0 1 1 0 18 9 9 0 0 1 0-18zM30 92V56c0-10 8-16 20-16s20 6 20 16v36zM6 88V60c0-9 6-14 18-14l3 1c-3 4-4 8-4 13v28zM94 88V60c0-9-6-14-18-14l-3 1c3 4 4 8 4 13v28z'/>",
	"map": "<path fill-rule='evenodd' d='M50 4c19 0 32 13 32 31 0 23-20 36-32 61C38 71 18 58 18 35 18 17 31 4 50 4zm0 18a13 13 0 1 0 0 26 13 13 0 0 0 0-26z'/>",
	"money": "<path fill-rule='evenodd' d='M4 24h92v52H4zM50 34a16 16 0 1 0 0 32 16 16 0 0 0 0-32zM12 32v8a8 8 0 0 0 8-8zM88 32h-8a8 8 0 0 0 8 8zM12 68h8a8 8 0 0 0-8-8zM88 68v-8a8 8 0 0 0-8 8z'/>",
	"bars": "<path d='M8 56h18v36H8zM32 36h18v56H32zM56 48h18v44H56zM80 14h14v78H80z'/>",
	"news": "<path fill-rule='evenodd' d='M8 14h70v60h14V28h-8v-6h14v58a10 10 0 0 1-10 10H18A10 10 0 0 1 8 80zM17 24v18h52V24z'/><path fill='#000' d='M17 50h52v5H17zM17 61h52v5H17zM17 72h34v5H17z'/>",
	"swords": "<path d='M8 8h16l58 58 6-6 6 6-9 9 9 9-10 10-9-9-9 9-6-6 6-6L8 24zM92 8H76L56 28l8 8 28-28zM36 48L18 66l-6-6-6 6 9 9-9 9 10 10 9-9 9 9 6-6-6-6 10-10z'/>",
	"medal": "<path fill-rule='evenodd' d='M20 4h20l10 24L60 4h20L62 40a28 28 0 1 1-24 0zM50 50l4.500 10.500 11.500 1-8.700 7.500 2.600 11.200-9.900-6-9.900 6L42.700 69 34 61.500l11.500-1z'/>",
	"puzzle": "<path d='M10 32h22c-6-8-2-20 9-20s15 12 9 20h22v20c8-6 20-2 20 9s-12 15-20 9v22H10V70c-8 6 0 0 0 0z'/>",
}


# Buttons

func _ribbon(on: CanvasItem, at: Vector2, words: String) -> void:
	var wide := width_of(words, head, 14) + 34
	on.draw_colored_polygon(PackedVector2Array([at, at + Vector2(wide + 14, 0), at + Vector2(wide, 23), at + Vector2(0, 23)]), YELLOW)
	say(on, Rect2(at + Vector2(14, 0), Vector2(wide - 16, 23)), words, head, 14, Color("1a1a16"))


## A tile of the big menu.
func tile(press: Press, on: Control, hot: bool) -> void:
	var all := Rect2(Vector2.ZERO, on.size)
	var color: Color = SIDES.get(press.shade, deep)
	if press.own:
		color = dark_enough(press.own.primary if shine(press.own.primary) > 0.012 else press.own.primary.lerp(Color("39424f"), 0.5), 5.0)
	var up := all.size.y
	if hot:
		color = color.lightened(0.10)
	plate_of(on, all, color, press.shade == "leather")
	var gray := Color("f3f3f1") if hot else Color(0.83, 0.83, 0.81, 0.80)
	if press.crest:
		# Its letters, as high as the tile and cut off by it.
		var words := Emblem.letters(press.crest)
		var tall := roundi(up * 1.28)
		var wide := crest.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		var bright := press.crest.secondary if contrast(press.crest.secondary, color) > 1.9 else color.lightened(0.42)
		on.draw_string(crest, Vector2(all.size.x * 0.735 - wide / 2.0, up * 0.98), words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Color(bright, 1.0 if hot else 0.80))
	elif press.icon_name != "":
		var side := minf(up * 0.92, all.size.x * 0.62)
		var short := up < 110
		art(on, press.icon_name, Rect2(all.size.x - side - (18 if short else 14), up * 0.10 if short else (up - side) * 0.38, side, side), gray)
	fade(on, Rect2(0, up * 0.45, all.size.x, up * 0.55), Color(0, 0, 0, 0), Color(0, 0, 0, 0.88))
	tile_words(on, press, all.size)


func tile_words(on: CanvasItem, press: Press, all: Vector2) -> void:
	var big := 29 if all.x > 400 else 22
	var low := all.y - (12 if all.y > 110 else 8)
	say(on, Rect2(16, low - big, all.x - 30, big + 2), press.title.to_upper(), head, big, Color.WHITE)
	if press.under != "":
		say(on, Rect2(16, low - big - 21, all.x - 30, 22), press.under, label, 17 if all.x > 400 else 14, Color(1, 1, 1, 0.92))
	if press.ribbon != "":
		_ribbon(on, Vector2.ZERO, press.ribbon.to_upper())


func button(on: Press, all: Rect2, hot: bool) -> void:
	match on.kind:
		"tile":
			if hot:
				on.draw_rect(all.grow(9), Color(0, 0, 0, 0.35))
				on.draw_rect(all.grow(7), Color.WHITE)
		"main":
			gloss(on, all, true)
			if hot:
				on.draw_rect(all.grow(2), Color.WHITE, false, 3.0)
			say(on, all.grow_individual(-10, 0, -10, 0), on.title.to_upper(), head, 17, chosen_ink, HORIZONTAL_ALIGNMENT_CENTER)
		"line":
			# A line of a section's menu.
			gloss(on, all, hot)
			say(on, all.grow_individual(-14, 0, -14, 0), on.title.to_upper(), head if hot else strong, 21, chosen_ink if hot else Color("c3c5c7"), HORIZONTAL_ALIGNMENT_CENTER)
		"side":
			# One of the next sections, beside the one that is open.
			fade(on, all, Color("0c1624") if not hot else Color("24405f"), Color("060b13") if not hot else Color("12263d"))
			on.draw_rect(Rect2(0, 0, all.size.x, 1), Color(1, 1, 1, 0.18))
			say(on, Rect2(10, 0, all.size.x - 16, all.size.y), on.title.to_upper(), head, 14, Color.WHITE if hot else Color("a9b4c2"))
		"arrow":
			var middle := all.size / 2.0
			var way := -1.0 if on.title.begins_with("Prev") else 1.0
			on.draw_polyline(PackedVector2Array([middle + Vector2(-5 * way, -10), middle + Vector2(5 * way, 0), middle + Vector2(-5 * way, 10)]), Color.WHITE if hot else SILVER, 5.0, true)
			return
		"tab":
			gloss(on, all, on.lit, hot)
			say(on, all.grow_individual(-7, 0, -7, 0), on.title, head if on.lit else strong, 15, chosen_ink if on.lit else ink, HORIZONTAL_ALIGNMENT_CENTER)
		"round":
			on.draw_circle(all.size / 2, all.size.x / 2, SILVER if hot else Color("2b2d30"), true, -1, true)
			on.draw_arc(all.size / 2, all.size.x / 2 - 1, 0, TAU, 40, Color(1, 1, 1, 0.5), 1.5, true)
			icon(on, on.icon_name, Rect2(all.size / 2 - Vector2(9, 9), Vector2(18, 18)), chosen_ink if hot else Color.WHITE)
			return
		"bare":
			if hot:
				on.draw_rect(all, Color(1, 1, 1, 0.08))
				on.draw_rect(all.grow(-1), Color.WHITE, false, 2.0)
			return
		_:
			gloss(on, all, false, hot)
			on.draw_rect(all.grow(-0.5), Color(1, 1, 1, 0.8 if hot else 0.28), false, 1.0)
			say(on, all.grow_individual(-8, 0, -8, 0), on.title, strong, 15, Color("73777c") if on.disabled else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if on.has_focus() and on.kind in ["tab", "side"]:
		on.draw_rect(all.grow(-1), Color.WHITE, false, 2.0)
