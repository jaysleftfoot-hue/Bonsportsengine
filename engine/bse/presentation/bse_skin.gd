class_name BseSkin
extends RefCounted
## How the menus of one game look: letters, colors, and how a box, a button, a list and the frame around a page are drawn.
## Pages never choose a color or a shape of their own; they ask the skin that is worn. A game has one file for each look, so
## two games can share every page and still look nothing alike. The defaults here are plain; a look overrides what it wants.
##
## A look can be dark or light. Pages stay readable on both if they use these: `ink` and `quiet` for words on a box, white for
## words on `deep`, `mine` behind a row that is the user's own, `veil()` for thin lines and empty tracks.

static var now: BseSkin

var light := false
## Big words, the same leaning, small headings, running text, names in a list.
var head: Font
var head_tilted: Font
var label: Font
var body: Font
var strong: Font
## How high capitals are, as a share of the size, and what sizes are multiplied by for letters that are drawn small.
var capitals := 0.69
var grown := 1.0
var main := Color.RED
var second := Color.WHITE
## The team's color as writing on a box.
var mark := Color.WHITE
## The team's color for big plates, always dark enough for white words.
var deep := Color.RED
var ink := Color("f2f4f6")
var quiet := Color("a9b0ba")
var box := Color("15171b")
var box_top := Color("050607")
var stripe := Color("1d2025")
var mine := Color.RED
var chosen := Color.WHITE
var chosen_ink := Color.BLACK
var good := Color("66d98f")
var bad := Color("ff8278")
var warn := Color("ffb454")
## How far a page is moved down, for frames with more on top.
var down := 0.0


# What a look can change

## Letters and colors that don't depend on a team.
func dress() -> void:
	pass


## The two colors of a team. Called again when the team changes.
func wear(first: Color, other: Color) -> void:
	main = first
	second = other


## A box with a title. Returns the room inside.
func panel(on: CanvasItem, place: Rect2, title := "", extra := "") -> Rect2:
	on.draw_rect(place, box)
	if title == "":
		return place.grow(-14)
	say(on, Rect2(place.position + Vector2(14, 6), Vector2(place.size.x - 28, 28)), title, strong, 17, ink)
	if extra != "":
		say(on, Rect2(place.position + Vector2(14, 6), Vector2(place.size.x - 28, 28)), extra, label, 14, quiet, HORIZONTAL_ALIGNMENT_RIGHT)
	return Rect2(place.position + Vector2(14, 42), place.size - Vector2(28, 54))


## A plain box for a page that is one big list.
func box_strip(on: CanvasItem, place: Rect2) -> void:
	on.draw_rect(place, box)


## A thin line, an empty track or a hover: white on dark looks, ink on light ones.
func veil(much: float) -> Color:
	return Color(ink, minf(much * 1.3, 1.0)) if light else Color(1, 1, 1, much)


# Colors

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


# Drawing

## One line of words in a box, centered up and down. Shrinks a little, then ends in dots, rather than run out of the box.
func say(on: CanvasItem, place: Rect2, words: String, font: Font, size: int, color: Color, side := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	size = roundi(size * grown)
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
	on.draw_string(font, Vector2(x, place.position.y + (place.size.y + size * capitals) / 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return wide


## Words over several lines. Returns how high they are.
func tell(on: CanvasItem, place: Rect2, words: String, size: int, color: Color, font: Font = null) -> float:
	var used := font if font else body
	size = roundi(size * grown)
	on.draw_multiline_string(used, place.position + Vector2(0, size), words, HORIZONTAL_ALIGNMENT_LEFT, place.size.x, size, maxi(1, int(place.size.y / (size * 1.2))), color)
	return used.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, place.size.x, size).y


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


## A thick bar with round ends.
static func bar(on: CanvasItem, place: Rect2, share: float, color: Color, back := Color(0, 0, 0, 0)) -> void:
	var half := place.size.y / 2.0
	for part: Array in [[1.0, back if back.a > 0.0 else now.veil(0.12)], [clampf(share, 0.0, 1.0), color]]:
		var wide := maxf(place.size.x * float(part[0]), place.size.y)
		on.draw_circle(place.position + Vector2(half, half), half, part[1], true, -1, true)
		on.draw_circle(place.position + Vector2(wide - half, half), half, part[1], true, -1, true)
		on.draw_rect(Rect2(place.position + Vector2(half, 0), Vector2(wide - half * 2, place.size.y)), part[1])
