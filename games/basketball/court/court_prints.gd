class_name CourtPrints
extends RefCounted
## The logo and the words on the floor, as one picture that Court lays over the wood. They are drawn from the outlines of the
## letters, so they stay sharp. Sizes are in feet.

const SIZE := Vector2(114, 66)
const PIXELS := 36.0

static var _glyphs := {}
# Kept, because its outlines are only there as long as the font is.
static var _font: Font


static func picture(school: String, nickname: String, primary: Color, secondary: Color, sponsor := "") -> Image:
	var ink := ink_on(primary, secondary)
	var fill := "#" + primary.to_html(false)
	var line := "#" + ink.to_html(false)
	var svg := "<circle r='8.9' fill='%s'/><circle r='8.4' fill='none' stroke='%s' stroke-width='0.36'/><circle r='5.75' fill='none' stroke='%s' stroke-width='0.16'/>" % [fill, line, line]
	svg += _words(school.left(1), Vector2.ZERO, 0.0, 6.6, 9.0, line)
	svg += _ring(school, -PI / 2.0, 1.0, line) + _ring(nickname, PI / 2.0, -1.0, line)
	for end: float in [-1.0, 1.0]:
		svg += _words(school, Vector2(end * 51.4, 0), -end * PI / 2.0, 4.2, 42.0, line)
	svg += _words(nickname, Vector2(-26, 28.9), 0.0, 3.4, 34.0, line) + _words(nickname, Vector2(26, 28.9), 0.0, 3.4, 34.0, line)
	svg += _words(sponsor, Vector2(0, 28.9), 0.0, 1.9, 13.0, line)
	var made := Image.new()
	made.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='%f %f %f %f'>%s</svg>" % [SIZE.x * PIXELS, SIZE.y * PIXELS, -SIZE.x / 2.0, -SIZE.y / 2.0, SIZE.x, SIZE.y, svg])
	made.generate_mipmaps()
	return made


## The color of the words on the school's paint: its second color, or white when that can't be read.
static func ink_on(primary: Color, secondary: Color) -> Color:
	return secondary if absf(secondary.get_luminance() - primary.get_luminance()) > 0.25 else Color.WHITE


## Words in capitals around a place, this high and no longer than this.
static func _words(text: String, at: Vector2, turn: float, high: float, longest: float, color: String) -> String:
	text = text.to_upper()
	var size: float = high / _glyph("H")[2]
	var gap := 0.045
	var wide := -gap
	for letter in text:
		wide += _glyph(letter)[1] + gap
	var narrow: float = minf(1.0, longest / maxf(wide * size, 0.01))
	var x := -wide / 2.0
	var svg := ""
	for letter in text:
		svg += "<path transform='translate(%f %f)' d='%s'/>" % [x, _glyph("H")[2] / 2.0, _glyph(letter)[0]]
		x += _glyph(letter)[1] + gap
	return "<g fill='%s' fill-rule='nonzero' transform='translate(%f %f) rotate(%f) scale(%f %f)'>%s</g>" % [color, at.x, at.y, rad_to_deg(turn), size * narrow, size, svg]


## Words around the badge. `way` is 1 above the middle and -1 below, so that both read from left to right.
static func _ring(text: String, middle: float, way: float, color: String) -> String:
	text = text.to_upper()
	var size: float = 1.35 / _glyph("H")[2]
	var radius := 7.08
	var gap := 0.1
	var wide := -gap
	for letter in text:
		wide += _glyph(letter)[1] + gap
	var narrow: float = minf(1.0, radius * 2.7 / (wide * size))
	var at: float = middle - way * wide * size * narrow / radius / 2.0
	var svg := ""
	for letter in text:
		var step: float = _glyph(letter)[1] * size * narrow / radius
		at += way * step / 2.0
		var place := Vector2.from_angle(at) * radius
		svg += "<path transform='translate(%f %f) rotate(%f) scale(%f %f) translate(%f %f)' d='%s'/>" % [place.x, place.y, rad_to_deg(at + way * PI / 2.0), size * narrow, size, -_glyph(letter)[1] / 2.0, _glyph("H")[2] / 2.0, _glyph(letter)[0]]
		at += way * (step / 2.0 + gap * size * narrow / radius)
	return "<g fill='%s'>%s</g>" % [color, svg]


## The outline of a letter as [SVG path, how far to the next one, how high], for a font size of 1.
static func _glyph(letter: String) -> Array:
	if _glyphs.has(letter):
		return _glyphs[letter]
	var text := TextServerManager.get_primary_interface()
	if _font == null:
		_font = load("res://assets/shared/fonts/FjallaOne-Regular.ttf")
	var font: RID = _font.get_rids()[0]
	var index := text.font_get_glyph_index(font, 64, letter.unicode_at(0), 0)
	var step := text.font_get_glyph_advance(font, 64, index).x / 64.0
	var shape := text.font_get_glyph_contours(font, 64, index)
	var points: PackedVector3Array = shape.get("points", PackedVector3Array())
	var path := ""
	var top := 0.0
	var from := 0
	for last: int in shape.get("contours", PackedInt32Array()):
		# TrueType: points off the line bend it, and between two of them lies one on the line.
		var ring: Array[Vector3] = []
		for i in range(from, last + 1):
			var one := points[i]
			var next := points[from if i == last else i + 1]
			ring.append(Vector3(one.x, one.y, one.z) / Vector3(64, 64, 1))
			top = maxf(top, -one.y / 64.0)
			if int(one.z) != TextServer.CONTOUR_CURVE_TAG_ON and int(next.z) != TextServer.CONTOUR_CURVE_TAG_ON:
				ring.append(Vector3((one.x + next.x) / 128.0, (one.y + next.y) / 128.0, TextServer.CONTOUR_CURVE_TAG_ON))
		from = last + 1
		while int(ring[0].z) != TextServer.CONTOUR_CURVE_TAG_ON:
			ring.append(ring.pop_front())
		path += "M%f %f" % [ring[0].x, ring[0].y]
		var i := 1
		while i < ring.size():
			if int(ring[i].z) == TextServer.CONTOUR_CURVE_TAG_ON:
				path += "L%f %f" % [ring[i].x, ring[i].y]
				i += 1
			else:
				var end := ring[(i + 1) % ring.size()]
				path += "Q%f %f %f %f" % [ring[i].x, ring[i].y, end.x, end.y]
				i += 2
		path += "Z"
	_glyphs[letter] = [path, step, maxf(top, 0.1)]
	return _glyphs[letter]
