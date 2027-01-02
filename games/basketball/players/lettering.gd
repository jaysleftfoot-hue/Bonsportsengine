class_name Lettering
extends RefCounted
## Words and numbers for uniforms, drawn from the outlines of the letters. All are SVG, so they are sharp at every size.

const FONTS := {
	"college": "Graduate-Regular", "slab": "AlfaSlabOne-Regular", "sharp": "SquadaOne-Regular", "steel": "BlackOpsOne-Regular", "script": "OleoScript-Bold", "speed": "RacingSansOne-Regular",
	"poster": "Staatliches-Regular", "round": "PassionOne-Bold", "heavy": "BowlbyOneSC-Regular", "square": "Quantico-Bold",
}
const SHAPES: Array[String] = ["straight", "arch", "vertical arch", "rising", "bridge"]

static var _fonts := {}
static var _glyphs := {}


## A word in a box of this size, in the middle of it. A long one with a space is set in two lines.
static func word(text: String, font: String, shape: String, size: Vector2, fill: Color, line: Color, thick := 0.05) -> Image:
	var is_script := font == "script"
	if not is_script:
		text = text.to_upper()
	var svg := ""
	var cut := _cut(text)
	if cut > 0:
		svg = _line(text.left(cut), font, "arch" if shape == "arch" else "straight", Rect2(size.x * 0.14, size.y * 0.02, size.x * 0.72, size.y * 0.33), fill, line, thick)
		svg += _line(text.substr(cut + 1), font, "straight" if shape != "rising" else shape, Rect2(size.x * 0.02, size.y * 0.42, size.x * 0.96, size.y * 0.54), fill, line, thick)
	else:
		svg = _line(text, font, shape, Rect2(Vector2(size.x * 0.02, size.y * 0.06), size * Vector2(0.96, 0.88)), fill, line, thick)
	return drawn(svg, size)


## Where a long name is broken in two, or 0.
static func _cut(text: String) -> int:
	if text.length() <= 11 or not " " in text:
		return 0
	return text.rfind(" ")


static func drawn(svg: String, size: Vector2) -> Image:
	var image := Image.new()
	image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 %f %f'>%s</svg>" % [size.x, size.y, size.x, size.y, svg])
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return image


## One line of letters as big as fits into the area. thick is how wide the edge is, for a letter's height of 1.
static func _line(text: String, font: String, shape: String, area: Rect2, fill: Color, edge: Color, thick: float) -> String:
	var high: float = glyph(font, "H" if not text.is_valid_int() else "0")[2]
	var gap := high * (0.0 if font == "script" else 0.07 + thick * 0.8)
	var wide := -gap
	for letter in text:
		wide += float(glyph(font, letter)[1]) + gap
	# Curved words need room above and below.
	var room := {"arch": 0.36, "vertical arch": 0.30, "bridge": 0.26, "rising": 0.34}.get(shape, 0.0) as float
	if font == "script":
		room += 0.25
	var size := minf(area.size.y * (1.0 - room) / high, area.size.x / maxf(wide, 0.01))
	# Short words are not blown up into something else than the others.
	var narrow := 1.0
	var tall := size
	if area.size.y * (1.0 - room) / high > size * 1.02:
		tall = minf(area.size.y * (1.0 - room) / high, size * 1.45)
	var middle := area.get_center()
	var at := -wide / 2.0
	var svg := ""
	for letter in text:
		var one := glyph(font, letter)
		var half: float = float(one[1]) / 2.0
		var share := (at + half) / (wide / 2.0)
		var x := (at + half) * size * narrow
		var y := 0.0
		var turn := 0.0
		var stretch := 1.0
		match shape:
			"arch":
				var bend := area.size.y * room * 0.85
				y = bend * (share * share - 0.5)
				turn = rad_to_deg(atan(2.0 * bend * share / (wide * size / 2.0)))
			"vertical arch":
				y = area.size.y * room * 0.85 * (share * share - 0.5)
			"bridge":
				# Flat below and arched above: letters are taller at both ends.
				stretch = 1.0 + 0.34 * share * share
				y = -high * tall * (stretch - 1.17) / 2.0
			"rising":
				turn = -7.0
				y = -tan(deg_to_rad(7.0)) * x
		svg += "<g transform='translate(%.3f %.3f) rotate(%.3f) scale(%.4f %.4f) translate(%.4f %.4f)'><path d='%s'/></g>" % [middle.x + x, middle.y + y, turn, size, tall * stretch, -half, high / 2.0, one[0]]
		at += float(one[1]) + gap
	var ink := "#" + fill.to_html(false)
	if edge.a > 0.0 and thick > 0.0:
		return "<g fill='#%s' stroke='#%s' stroke-width='%.4f' stroke-linejoin='round'>%s</g><g fill='%s'>%s</g>" % [edge.to_html(false), edge.to_html(false), high * thick * 2.0, svg, ink, svg]
	return "<g fill='%s'>%s</g>" % [ink, svg]


static func number(value: int, font: String, size: Vector2, fill: Color, line: Color, thick := 0.045) -> Image:
	return drawn(_line(str(value), font, "straight", Rect2(size * 0.05, size * 0.90), fill, line, thick), size)


static func font_named(name: String) -> Font:
	if not _fonts.has(name):
		_fonts[name] = load("res://assets/shared/fonts/lettering/%s.ttf" % FONTS.get(name, FONTS["college"]))
	return _fonts[name]


## Some fonts put a dot into the 0, which no jersey has: where that outline ends, or -1.
static func _dot(points: PackedVector3Array, ends: PackedInt32Array) -> int:
	if ends.size() != 3:
		return -1
	var least := INF
	var found := -1
	var from := 0
	for last in ends:
		var box := Rect2(points[from].x, points[from].y, 0, 0)
		for i in range(from, last + 1):
			box = box.expand(Vector2(points[i].x, points[i].y))
		if box.get_area() < least:
			least = box.get_area()
			found = last
		from = last + 1
	return found


## The outline of a letter as [SVG path, how far to the next one, how high], for a font size of 1.
static func glyph(font_name: String, letter: String) -> Array:
	var key := font_name + letter
	if _glyphs.has(key):
		return _glyphs[key]
	var text := TextServerManager.get_primary_interface()
	var font: RID = font_named(font_name).get_rids()[0]
	var index := text.font_get_glyph_index(font, 64, letter.unicode_at(0), 0)
	var step := text.font_get_glyph_advance(font, 64, index).x / 64.0
	var shape := text.font_get_glyph_contours(font, 64, index)
	var points: PackedVector3Array = shape.get("points", PackedVector3Array())
	var path := ""
	var top := 0.0
	var from := 0
	var ends: PackedInt32Array = shape.get("contours", PackedInt32Array())
	var dot := _dot(points, ends) if letter == "0" else -1
	for last: int in ends:
		if last == dot:
			from = last + 1
			continue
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
		path += "M%.4f %.4f" % [ring[0].x, ring[0].y]
		var i := 1
		while i < ring.size():
			if int(ring[i].z) == TextServer.CONTOUR_CURVE_TAG_ON:
				path += "L%.4f %.4f" % [ring[i].x, ring[i].y]
				i += 1
			else:
				var end := ring[(i + 1) % ring.size()]
				path += "Q%.4f %.4f %.4f %.4f" % [ring[i].x, ring[i].y, end.x, end.y]
				i += 2
		path += "Z"
	_glyphs[key] = [path, step, maxf(top, 0.1)]
	return _glyphs[key]
