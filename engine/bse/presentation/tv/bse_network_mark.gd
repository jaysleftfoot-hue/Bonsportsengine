class_name BseNetworkMark
extends RefCounted
## The logos of the TV networks, drawn for this game as vector pictures. A picture called <network id>.png in the
## "networks" folder next to the team graphics replaces one. See BseNetworks.
## They are meant to stand on the network's main color.

static var _made := {}


## The logo of a network from BseNetworks, at a height in pixels. It stays sharp when drawn larger.
static func of(network: Dictionary, height: int, sport: BseBugSport) -> Texture2D:
	for folder: String in network.get("pictures", []):
		for type: String in sport.picture_types():
			var path := folder.path_join("%s.%s" % [network["id"], type])
			if FileAccess.file_exists(path) or ResourceLoader.exists(path):
				var own := sport.load_picture(path)
				if own:
					return own
	var colors: Dictionary = network["colors"]
	return _draw(sport, str(network["mark"]), str(network["short"]), colors["ink"], colors["accent"], colors["main"], height)


## The same logo in other colors, for a graphic with its own background.
static func tinted(network: Dictionary, height: int, sport: BseBugSport, ink: Color, accent: Color, behind: Color) -> Texture2D:
	var usual := of(network, height, sport)
	if not usual is DPITexture:
		return usual
	return _draw(sport, str(network["mark"]), str(network["short"]), ink, accent, behind, height)


static func _draw(sport: BseBugSport, mark: String, short: String, ink: Color, accent: Color, behind: Color, height: int) -> Texture2D:
	var key := "%s/%s/%s/%s/%s/%d/%d" % [mark, short, ink.to_html(), accent.to_html(), behind.to_html(), height, hash(sport.trophy("")) if mark == "bsn" else 0]
	if _made.has(key):
		return _made[key]
	var font := sport.logo_font()
	var main := "#" + ink.to_html(false)
	var second := "#" + accent.to_html(false)
	var under := "#" + behind.to_html(false)
	var width := 0.0
	var inside := ""
	match mark:
		"faux":
			# Leaning letters. The last one has a tail that runs off to the right.
			width = 104.0
			inside = "<g transform='translate(9 0) skewX(-13)'>%s" % _word(font, "FAU", 2, 20, 19, 3, 26, main)
			inside += "<path d='M57 3h7.500l5 8.600 5-8.600H106l-4 5.500H80.500L73.700 16.200 81 29h-7.600l-4.800-8.900L63.700 29h-7.600l8.800-13.200z' fill='%s'/>" % main
			inside += "<path d='M83 11.500h17.500l-4 5.500H80z' fill='%s'/></g>" % second
		"xyz":
			# Building blocks from the end of the alphabet.
			width = 86.0
			for i in 3:
				var top: float = [7.0, 1.0, 5.0][i]
				var tilt: float = [-7.0, 0.0, 8.0][i]
				var x := 2.0 + i * 28.0
				var plate := second if i == 1 else main
				inside += "<g transform='rotate(%s %s %s)'><rect x='%s' y='%s' width='25' height='25' rx='4.500' fill='%s'/>%s</g>" % [tilt, x + 12.5, top + 12.5, x, top, plate, _letter(font, "XYZ"[i], x + 3, top + 4, 19, 17, under)]
		"csb":
			# A speech balloon.
			width = 64.0
			inside = "<path d='M7 1h50a6 6 0 0 1 6 6v14a6 6 0 0 1-6 6H25l-9 5v-5H7a6 6 0 0 1-6-6V7a6 6 0 0 1 6-6z' fill='%s'/>" % main
			inside += _word(font, "CSB", 7, 17, 17, 5, 18, under)
		"nbd":
			# A pigeon that has seen it all.
			width = 104.0
			inside = "<path d='M2 25.500 13 17c2.500-4.500 6.300-6.700 11-7 .3-4.200 2.700-6.800 6.200-6.800 3 0 5 1.900 5.500 4.500l3.600 1.700-3.700 1.200c.1 9-4.600 14.800-12.600 14.800-4.500 0-7.300-1.200-9.700-1.400z' fill='%s'/>" % main
			inside += "<path d='M10.500 22.200c4.500-.2 9.200-2.600 12.300-7.200 1.800 4.600-3 9.300-9 9z' fill='%s'/><path d='M24.300 9.600c3 .9 6.400.9 10-.6l.6 3c-4 1.500-8 1.500-11.800.3z' fill='%s'/>" % [under, second]
			inside += "<circle cx='31.500' cy='6.700' r='1.100' fill='%s'/><path d='M22 25.500v5M27 24.500v6' stroke='%s' stroke-width='1.600'/>" % [under, second]
			inside += _word(font, "NBD", 44, 19.5, 19, 4, 24, main)
		"yapn":
			# Letters with sound coming out.
			width = 112.0
			inside = "<g transform='translate(7 0) skewX(-12)'>%s</g>" % _word(font, "YAPN", 1, 20, 19, 4, 24, main)
			inside += "<path d='M91 11a9 9 0 0 1 0 10M97 7a15.500 15.500 0 0 1 0 18M103 3a22 22 0 0 1 0 26' fill='none' stroke='%s' stroke-width='3.200' stroke-linecap='round'/>" % second
		"boom":
			# The round letters are blast rings.
			width = 116.0
			inside = _letter(font, "B", 1, 4, 20, 24, main) + _letter(font, "M", 88, 4, 27, 24, main)
			for i in 2:
				var x := 37.5 + i * 32.0
				inside += "<circle cx='%s' cy='16' r='13' fill='none' stroke='%s' stroke-width='4.500'/><circle cx='%s' cy='16' r='5.500' fill='%s'/>" % [x, main, x, second]
		"bsn":
			# The trophy, and the letters next to it.
			width = 82.0
			inside = "<g transform='translate(-5 0)'>%s</g>" % sport.trophy(second) + _word(font, "BSN", 24, 19.5, 19, 4, 20, main) + "<path d='M25 27.500h56v2.200H25z' fill='%s'/>" % second
		_:
			width = short.length() * 19.0 + 4.0
			inside = _word(font, short, 2, 19, 18, 4, 24, main)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 %s 32'>%s</svg>" % [ceili(height * width / 32.0), height, width, inside]
	_made[key] = DPITexture.create_from_string(svg)
	return _made[key]


## The trophy of the sport's playoffs in one color, in a square.
static func trophy_picture(color: Color, height: int, sport: BseBugSport) -> Texture2D:
	var inside := sport.trophy("#" + color.to_html(false))
	var key := "trophy/%d/%d" % [hash(inside), height]
	if not _made.has(key):
		_made[key] = DPITexture.create_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 32 32'>%s</svg>" % [height, height, inside])
	return _made[key]


## Letters next to each other, `step` apart and each `wide` and `high` at most.
static func _word(font: Font, text: String, x: float, step: float, wide: float, y: float, high: float, color: String) -> String:
	var all := ""
	for i in text.length():
		all += _letter(font, text[i], x + i * step, y, wide, high, color)
	return all


## One letter of a font, stretched to fill the area.
static func _letter(font: Font, letter: String, x: float, y: float, wide: float, high: float, color: String) -> String:
	# The outline comes back in the middle of a tall area, so its real size is known from its height alone.
	var drawn := outline(font, letter, Rect2(-50, -10, 100, 20))
	if drawn == "":
		return ""
	var numbers := RegEx.create_from_string("(-?[0-9.]+) (-?[0-9.]+)")
	var half := 0.1
	for found in numbers.search_all(drawn):
		half = maxf(half, absf(found.get_string(1).to_float()))
	# Narrow letters are not pulled out of shape.
	var stretch := minf(wide / 2.0 / half, high / 20.0 * 1.5)
	return "<path transform='translate(%.2f %.2f) scale(%.4f %.4f)' d='%s' fill='%s'/>" % [x + wide / 2.0, y + high / 2.0, stretch, high / 20.0, drawn, color]


## A letter of a font as an SVG path that fits in the area.
static func outline(from: Font, letter: String, area: Rect2) -> String:
	var text := TextServerManager.get_primary_interface()
	var font: RID = from.get_rids()[0]
	var shape := text.font_get_glyph_contours(font, 64, text.font_get_glyph_index(font, 64, letter.unicode_at(0), 0))
	if shape.is_empty() or (shape["points"] as PackedVector3Array).is_empty():
		return ""
	var points: PackedVector3Array = shape["points"]
	var bounds := Rect2(points[0].x, points[0].y, 0, 0)
	for point in points:
		bounds = bounds.expand(Vector2(point.x, point.y))
	var zoom := minf(area.size.x / bounds.size.x, area.size.y / bounds.size.y)
	var write := func(point: Vector3) -> String:
		var spot := area.get_center() + (Vector2(point.x, point.y) - bounds.get_center()) * zoom
		return "%.2f %.2f" % [spot.x, spot.y]
	var path := ""
	var first := 0
	for last: int in shape["contours"]:
		var count := last - first + 1
		# Starts on the outline itself. Many round letters begin with a point that only pulls on the curve.
		var start := 0
		while start < count - 1 and points[first + start].z != TextServer.CONTOUR_CURVE_TAG_ON:
			start += 1
		path += "M" + write.call(points[first + start])
		var i := 1
		while i <= count:
			var point := points[first + (start + i) % count]
			var next := points[first + (start + i + 1) % count]
			if point.z == TextServer.CONTOUR_CURVE_TAG_ON:
				path += "L" + write.call(point)
				i += 1
			elif point.z == TextServer.CONTOUR_CURVE_TAG_OFF_CUBIC:
				path += "C%s %s %s" % [write.call(point), write.call(next), write.call(points[first + (start + i + 2) % count])]
				i += 3
			else:
				# Between two curve points in a row the line goes through the middle.
				var on := next.z == TextServer.CONTOUR_CURVE_TAG_ON
				path += "Q%s %s" % [write.call(point), write.call(next if on else (point + next) / 2.0)]
				i += 2 if on else 1
		path += "z"
		first = last + 1
	return path
