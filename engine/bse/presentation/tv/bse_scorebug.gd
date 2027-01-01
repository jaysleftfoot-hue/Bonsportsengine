class_name BseScorebug
extends Control
## The score graphic of a TV network. This is what all designs share: what to show, the colors of the teams, the fonts,
## drawing helpers, the news and the clock of the animation after a big score. Each design is a file in "bugs" that says how big
## it is, where it stands and how it is painted. It is only painted again when something in it changes.
## What differs from sport to sport comes from a BseBugSport. Side 0 is the home team and 1 the away team, which always
## comes first. A team is any object with id, name, primary, secondary, full_name() and record_text().

const FOLDER := "res://bse/presentation/tv/bugs/"
## A game keeps the fonts in one of these.
const FONT_FOLDERS: Array[String] = ["res://ui/fonts/", "res://fonts/"]
## How far graphics stay from the edge of the picture.
const EDGE := 18.0
## Alerts look the same on every network.
const ALERT := Color("ffc629")
const ALERT_INK := Color("17130a")
const HURRY := Color("ff4b3e")
## How long news stays, in seconds of the match, and how fast colors sweep over a team that has scored, in seconds.
const NEWS_TIME := 9.0
const SWEEP := 0.38
## How long a tab, a line of news or a new period takes to appear, in seconds.
const SLIDE := 0.22
## The room between the graphic, or a tab on it, and the news.
const GAP := 6.0
## How far shadows reach, and how wide the soft edge of a shape is.
const SHADOW := 7.0
const FADE := 1.25
## Two team colors closer than this look alike.
const ALIKE := 0.11
## The least contrast of writing on a team's color.
const CLEAR := 5.5

enum Place { TOP_LEFT, TOP, TOP_RIGHT, BOTTOM_LEFT, BOTTOM }

static var _faces := {}

var teams: Array = []
var sport: BseBugSport
var state: BseBugState
## The network and the design, and in the playoffs the round and the series: { network, design, round, is_final, game,
## best_of, teams, wins, show, special, region }.
var plan := {}
var network := {}
## Per side: { fill, deep (a darker shade), ink (for writing on them), trim (the second color), crest }
var looks: Array[Dictionary] = []
var main: Color
var dark: Color
var accent: Color
var ink: Color

## Set by each design.
var box := Vector2(300, 70)
var place := Place.TOP_LEFT

var _news := ""
var _news_left := 0.0
var _news_shown := 0.0
## The network's logo, kept because looking for a picture of it takes time.
var _logo: Texture2D
## The tabs for the bonus of the home team and the away team, and for the shot clock. How far each is out, and
## its text, which stays while it goes away.
var _tabs: Array[float] = [0.0, 0.0, 0.0]
var _tab_texts: Array[String] = ["", "", ""]
var _tabs_wanted: Array[bool] = [false, false, false]
## How much of a new period's name is there.
var _period_shown := 1.0
var _goal_side := -1
var _big_word := ""
var _goal_age := 0.0


## The design for a game. `shown` is what "plan" describes.
static func make_bug(kind: BseBugSport, shown: Dictionary, home: Object, away: Object) -> BseScorebug:
	var bug: BseScorebug = (load(FOLDER + str(shown["design"]) + ".gd") as GDScript).new()
	bug.set_up(kind, shown, home, away)
	return bug


func set_up(kind: BseBugSport, shown: Dictionary, home: Object, away: Object) -> void:
	sport = kind
	state = kind.new_state()
	plan = shown
	network = shown["network"]
	teams = [home, away]
	if sport.stat_name == "":
		_close_up()


## The sport has no second number beside the points: the design moves together where it would be.
func _close_up() -> void:
	pass


func _ready() -> void:
	var colors: Dictionary = network["colors"]
	main = colors["main"]
	dark = colors["dark"]
	accent = colors["accent"]
	ink = colors["ink"]
	looks = team_looks(teams[0], teams[1])
	for side in 2:
		looks[side]["crest"] = sport.crest(teams[side])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func show_state(now: BseBugState) -> void:
	if now.is_same(state):
		return
	if not now.finished:
		for side in 2:
			if now.points[side] > state.points[side]:
				var said := sport.cheer(now, state, side)
				if said != "":
					celebrate(side, said)
	if now.period != state.period or now.finished != state.finished:
		_period_shown = 0.0 if sport.motion() else 1.0
	state = now
	for which in 3:
		var text := alert(-1 if which == 2 else which) if sport.panel == Vector2.ZERO else ""
		_tabs_wanted[which] = text != ""
		if text != "":
			_tab_texts[which] = text
	queue_redraw()


## The match has gone on a long way unseen: the score as it is now, without celebrating it and without old news.
func jump(now: BseBugState) -> void:
	show_state(now)
	_goal_side = -1
	_news_left = 0.0
	_news_shown = 0.0
	queue_redraw()


## Moves the news and the goal animation along.
func advance(delta: float, rate: float) -> void:
	_news_left = maxf(_news_left - delta * rate, 0.0)
	var step := delta / SLIDE if sport.motion() else 1.0
	var before := [_news_shown, _period_shown, _tabs[0], _tabs[1], _tabs[2]]
	_news_shown = move_toward(_news_shown, 1.0 if _news_left > 0.0 else 0.0, step)
	_period_shown = move_toward(_period_shown, 1.0, step)
	for which in 3:
		_tabs[which] = move_toward(_tabs[which], 1.0 if _tabs_wanted[which] else 0.0, step)
	if before != [_news_shown, _period_shown, _tabs[0], _tabs[1], _tabs[2]]:
		queue_redraw()
	if _goal_side >= 0:
		_goal_age += delta
		if _goal_age >= sport.goal_time:
			_goal_side = -1
		queue_redraw()


func tell(text: String) -> void:
	_news = text
	_news_left = NEWS_TIME
	_news_shown = 0.0 if sport.motion() else 1.0
	queue_redraw()


func celebrate(side: int, said := "") -> void:
	_big_word = said if said != "" else sport.word
	_goal_side = side
	_goal_age = 0.0
	queue_redraw()


## Whether the graphic is at the bottom, where the buttons usually are.
func is_low() -> bool:
	return place == Place.BOTTOM


func origin() -> Vector2:
	var at := Vector2(EDGE, EDGE)
	if place in [Place.TOP, Place.BOTTOM]:
		at.x = roundf((size.x - box.x) / 2.0)
	elif place == Place.TOP_RIGHT:
		at.x = size.x - EDGE - box.x
	if place in [Place.BOTTOM, Place.BOTTOM_LEFT]:
		at.y = size.y - EDGE - box.y
	return at


func _draw() -> void:
	if looks.is_empty():
		return
	draw_set_transform(origin())
	if sport.has_panel(state):
		_paint_panel()
	_paint()
	if _news_shown > 0.0 and _news != "":
		_paint_news(_news, _ease(_news_shown))
	draw_set_transform(Vector2.ZERO)


## Draws the whole graphic, with its top left corner at (0, 0).
func _paint() -> void:
	pass


## Draws the sport's own panel, which hangs on the graphic. It is painted first. Designs change the area and the look.
func _paint_panel() -> void:
	_panel_on(Rect2(0, box.y, box.x, sport.panel.y), dark, dark.lightened(0.1), ink)


## A plain plate for the panel, with the sport's content in the middle of it.
func _panel_on(area: Rect2, back: Color, top: Color, writing: Color) -> void:
	plate(rect_points(area), top, back)
	sport.paint_panel(self, Rect2(area.get_center() - sport.panel / 2.0, sport.panel), back, writing, BseInk.readable(accent, back))


## How much room the panel takes next to the graphic, for the news.
func panel_room() -> float:
	return sport.panel.y + 3.0 if sport.has_panel(state) else 0.0


## Draws the news. Designs change the area and the look.
func _paint_news(text: String, shown: float) -> void:
	_news_strip(text, shown, Rect2(0, box.y + GAP, 0, 26), dark, ink, accent)


## A strip as wide as its text, next to or centered on the graphic.
func _news_strip(text: String, shown: float, area: Rect2, back: Color, writing: Color, edge: Color, type := "narrow", font_size := 16) -> Rect2:
	var most := minf(size.x - EDGE * 2.0, 640.0) - 26.0
	var wide := minf(width_of(text, type, font_size), most) + 26.0
	match place:
		Place.TOP, Place.BOTTOM:
			area.position.x = (box.x - wide) / 2.0
		Place.TOP_RIGHT:
			area.position.x = box.x - wide
	area.size.x = wide
	var visible_part := Rect2(area.position, Vector2(wide * shown, area.size.y))
	plate(rect_points(visible_part), back.lightened(0.07), back)
	draw_rect(Rect2(area.position, Vector2(4, area.size.y)), edge)
	label(Rect2(area.position + Vector2(13, 0), Vector2(wide - 22, area.size.y)), text, type, font_size, Color(writing, clampf(shown * 5.0 - 4.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_LEFT)
	return area


# --- What to say ---

## The alert for a side, or "". Side -1 is for both teams.
func alert(side: int, short := false) -> String:
	return sport.alert(self, side, short)


## What is celebrated, as this design writes it.
func big_word(design := "") -> String:
	return sport.shout(_big_word, design, teams[_goal_side] if _goal_side >= 0 else null)


## A team's short name with a small number in front if it is ranked, and a line below it while it has the ball.
func team_label(side: int, area: Rect2, type: String, font_size: int, color: Color) -> void:
	var number := sport.rank(self, side)
	var small := maxi(font_size * 5 / 8, 11)
	var extra := width_of(number, "narrow", small) + 4.0 if number != "" else 0.0
	var wide := width_of(teams[side].id, type, font_size) + extra
	while wide > area.size.x and font_size > 10:
		font_size -= 1
		small = maxi(font_size * 5 / 8, 10)
		extra = width_of(number, "narrow", small) + 3.0 if number != "" else 0.0
		wide = width_of(teams[side].id, type, font_size) + extra
	var x := area.position.x + (area.size.x - wide) / 2.0
	if number != "":
		label(Rect2(x, area.position.y - font_size * 0.12, extra, area.size.y), number, "narrow", small, color, HORIZONTAL_ALIGNMENT_LEFT)
	label(Rect2(x + extra, area.position.y, wide - extra + 1.0, area.size.y), teams[side].id, type, font_size, color, HORIZONTAL_ALIGNMENT_LEFT)
	if state.ball == side:
		var y := area.get_center().y + font_size * 0.35 + 3.0
		draw_rect(Rect2(x + extra, y, wide - extra, 2.0), ALERT if BseInk.contrast(ALERT, looks[side]["fill"]) >= 2.0 else color)


## A short bar for every timeout. Those that are used up are only hinted at. Nothing if the sport has none or nobody knows.
func timeouts(side: int, area: Rect2, color: Color) -> void:
	var most := sport.most_timeouts
	if most <= 0 or state.timeouts[side] < 0:
		return
	var gap := 2.0
	var wide := (area.size.x - gap * (most - 1)) / most
	for i in most:
		draw_rect(Rect2(area.position.x + i * (wide + gap), area.position.y, wide, area.size.y), Color(color, 0.95 if i < state.timeouts[side] else 0.25))


## How far the tabs are out, from 0 to 1: of both teams, or with `middle` the one for both.
func tabs_out(middle := false) -> float:
	return _ease(_tabs[2] if middle else maxf(_tabs[0], _tabs[1]))


## A color that fades in when a new period starts.
func fresh(color: Color) -> Color:
	return Color(color, color.a * _ease(_period_shown))


## Such as "PHI LEADS 2-1", counting this game once it is over.
func series_line() -> String:
	return BseNetworks.series_text(plan, teams[state.winner] if state.finished and state.winner >= 0 else null).to_upper()


func round_line() -> String:
	return BseNetworks.round_text(plan).to_upper()


func game_line() -> String:
	return "GAME %d" % plan["game"] if plan.has("game") and int(plan.get("best_of", 1)) > 1 else ""


## How many games of the series a side has won, counting this one once it is over, and how many it needs.
func series_wins(side: int) -> Array[int]:
	if not plan.has("wins"):
		return [0, 0]
	var won := int(plan["wins"][(plan["teams"] as Array).find(teams[side])])
	return [won + (1 if state.finished and state.winner == side else 0), int(plan["best_of"]) / 2 + 1]


## The round, or what the network calls the playoffs.
func heading() -> String:
	return round_line() if round_line() != "" else str(network.get("event", "")).to_upper()


## The state of the series, or without one the round and where it is played.
func story() -> String:
	var series := joined([game_line(), series_line()])
	if series != "" or sport.is_all_series:
		return series
	return joined([round_line(), region_line()]) if str(plan.get("special", "")) == "" else show_line()


static func joined(parts: Array) -> String:
	return "  •  ".join(parts.filter(func(part: String) -> bool: return part != ""))


## The part of the bracket, such as "HARBOR REGION", or "".
func region_line() -> String:
	return str(plan.get("region", "")).to_upper()


## The name of a game that has one, else of the tournament.
func show_line() -> String:
	var special := str(plan.get("special", ""))
	return (special if special != "" else str(plan.get("show", network["name"]))).to_upper()


# --- The animation after a score ---

func is_goal(side := -1) -> bool:
	return _goal_side >= 0 and (side < 0 or side == _goal_side)


## How much of the graphic is covered: 0 to 1 at the start, and back at the end.
func goal_cover() -> float:
	if not is_goal():
		return 0.0
	if not sport.motion():
		return 1.0
	return _ease(_goal_age / SWEEP) * (1.0 - _ease((_goal_age - sport.goal_time + SWEEP) / SWEEP))


## How strong the writing on it is.
func goal_words() -> float:
	if not sport.motion():
		return 1.0
	return clampf((_goal_age - SWEEP * 0.6) / 0.15, 0.0, 1.0) * clampf((sport.goal_time - SWEEP * 0.8 - _goal_age) / 0.15, 0.0, 1.0)


## Runs from 0 to 1 again and again during the animation.
func goal_beat(seconds: float) -> float:
	return fmod(_goal_age, seconds) / seconds if sport.motion() else 0.5


## Sweeps the scoring team's color over a shape: in from one side, and out the other way at the end.
func flood(shape: PackedVector2Array, lean := 14.0, from_right := false) -> void:
	var look := looks[_goal_side]
	var bounds := bounds_of(shape)
	var start := 0.0
	var end := 1.0
	if sport.motion():
		start = _ease((_goal_age - sport.goal_time + SWEEP) / SWEEP)
		end = _ease(_goal_age / SWEEP)
	var left := bounds.position.x - absf(lean) - 8.0
	var wide := bounds.size.x + absf(lean) * 2.0 + 16.0
	var layers: Array = [[0.0, look["trim"], look["trim"]], [7.0, (look["fill"] as Color).lightened(0.1), look["deep"]]]
	for layer: Array in layers:
		var inset: float = layer[0]
		var a := left + wide * start + (inset if start > 0.0 else 0.0)
		var b := left + wide * end - (inset if end < 1.0 else 0.0)
		if from_right:
			var swapped := a
			a = bounds.position.x + bounds.end.x - b
			b = bounds.position.x + bounds.end.x - swapped
		if b - a < 1.0:
			continue
		var sweep := PackedVector2Array([Vector2(a + lean, bounds.position.y - 1), Vector2(b + lean, bounds.position.y - 1), Vector2(b, bounds.end.y + 1), Vector2(a, bounds.end.y + 1)])
		for part in Geometry2D.intersect_polygons(shape, sweep):
			plate(part, layer[1], layer[2])


# --- Colors ---

## The colors of both teams, chosen so that they can be told apart and read. If the two look alike, the away team
## shows its second color, or a pale shade of the first like a road jersey.
static func team_looks(home: Object, away: Object) -> Array[Dictionary]:
	var home_fill := _solid(home.primary)
	var away_fill := _solid(away.primary)
	var away_trim: Color = away.secondary
	if distance(home_fill, away_fill) < ALIKE:
		var pale: Color = away.primary.lerp(Color.WHITE, 0.84)
		var other := _solid(away.secondary)
		away_trim = away.primary
		away_fill = other if distance(home_fill, other) >= ALIKE * 1.3 else pale
		if distance(home_fill, away_fill) < ALIKE:
			away_fill = _solid(away.primary.darkened(0.6))
	return [_look(home_fill, home.secondary), _look(away_fill, away_trim)]


static func _look(fill: Color, second: Color) -> Dictionary:
	var writing := BseInk.ink_on(fill)
	var dark_ink := BseInk.luminance(writing) < 0.2
	var deep := fill.darkened(0.28)
	while dark_ink and BseInk.contrast(writing, deep) < CLEAR * 0.85:
		deep = deep.lerp(fill, 0.4)
		if distance(deep, fill) < 0.01:
			deep = fill
			break
	return {"fill": fill, "deep": deep, "ink": writing, "trim": second if BseInk.contrast(second, fill) >= 1.5 else writing}


## A team color for a large area. Black is lifted a little, or it would be lost on a dark graphic. Others move away from
## the color of the writing, until even small letters can be read from the couch.
static func _solid(color: Color) -> Color:
	var fill := BseInk.bar_color(color)
	while BseInk.luminance(fill) < 0.02:
		fill = fill.lerp(Color("5a6472"), 0.08)
	var writing := BseInk.ink_on(fill)
	for i in 20:
		if BseInk.contrast(writing, fill) >= CLEAR:
			break
		fill = fill.lightened(0.06) if BseInk.luminance(writing) < 0.2 else fill.darkened(0.06)
	return fill


## How different two colors look, from 0 to about 1.
static func distance(a: Color, b: Color) -> float:
	return (_lab(a) - _lab(b)).length()


static func _lab(color: Color) -> Vector3:
	var c := color.srgb_to_linear()
	var l := pow(0.4122 * c.r + 0.5363 * c.g + 0.0514 * c.b, 1.0 / 3.0)
	var m := pow(0.2119 * c.r + 0.6807 * c.g + 0.1074 * c.b, 1.0 / 3.0)
	var s := pow(0.0883 * c.r + 0.2817 * c.g + 0.6300 * c.b, 1.0 / 3.0)
	return Vector3(0.2105 * l + 0.7936 * m - 0.0041 * s, 1.9780 * l - 2.4286 * m + 0.4506 * s, 0.0259 * l + 0.7828 * m - 0.8087 * s)


# --- Fonts and writing ---

## The lettering: "wide" and "wide_lean" (heavy), "bold", "plain", "narrow", "tall", "tall_lean". All come from the
## games' fonts, some of them stretched or leaning.
static func face(type: String) -> Font:
	if _faces.has(type):
		return _faces[type]
	var files := {"wide": "Barlow-Bold", "wide_lean": "Barlow-Bold", "bold": "Barlow-Bold", "plain": "Barlow-Medium", "clock": "Barlow-Bold",
		"narrow": "BarlowCondensed-SemiBold", "tall": "BarlowCondensed-Bold", "clock_tall": "BarlowCondensed-Bold", "tall_lean": "BarlowCondensed-BoldItalic"}
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	for folder in FONT_FOLDERS:
		var path: String = folder + files[type] + ".ttf"
		if ResourceLoader.exists(path):
			font.base_font = load(path)
			break
	font.fallbacks = [ThemeDB.fallback_font]
	if type.begins_with("wide"):
		font.variation_embolden = 0.55
		font.variation_transform = Transform2D(Vector2(1.08, 0), Vector2(0.2 if type == "wide_lean" else 0.0, 1), Vector2.ZERO)
	# Digits of the same width, so that nothing moves while a clock runs.
	font.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	_faces[type] = font
	return font


static func width_of(text: String, type: String, font_size: int) -> float:
	return face(type).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Writes in the middle of an area, going by the height of capitals. Text that is too wide gets smaller.
func label(area: Rect2, text: String, type: String, font_size: int, color: Color, side := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if text == "" or color.a <= 0.0:
		return
	var wide := width_of(text, type, font_size)
	while wide > area.size.x and font_size > 8:
		font_size -= 1
		wide = width_of(text, type, font_size)
	var x := area.position.x
	if side == HORIZONTAL_ALIGNMENT_CENTER:
		x += (area.size.x - wide) / 2.0
	elif side == HORIZONTAL_ALIGNMENT_RIGHT:
		x += area.size.x - wide
	draw_string(face(type), Vector2(x, area.get_center().y + font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## A team's score. Three digits get smaller before they touch the edges.
func score(side: int, area: Rect2, type: String, font_size: int, color: Color) -> void:
	label(area.grow_individual(-5, 0, -5, 0), str(state.points[side]), type, font_size, color)


## The same as a label with the letters set apart, by less if they would not fit and the sport asks for it.
func spaced(area: Rect2, text: String, type: String, font_size: int, color: Color, gap: float) -> void:
	var wide := -gap
	for letter in text:
		wide += width_of(letter, type, font_size) + gap
	if sport.keeps_words_in:
		area = area.grow_individual(-7, 0, -11, 0)
	if sport.keeps_words_in and wide > area.size.x and text.length() > 1:
		var letters := wide - gap * (text.length() - 1)
		if letters > area.size.x:
			label(area, text, type, font_size, color)
			return
		gap = (area.size.x - letters) / (text.length() - 1)
		wide = area.size.x
	var x := area.position.x + (area.size.x - wide) / 2.0
	for letter in text:
		var own := width_of(letter, type, font_size)
		label(Rect2(x, area.position.y, own + 2.0, area.size.y), letter, type, font_size, color, HORIZONTAL_ALIGNMENT_LEFT)
		x += own + gap


# --- Shapes ---

static func rect_points(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


## A shape with a slanted left and right side: how far each of the top corners is moved to the right.
static func slab(area: Rect2, left: float, right: float) -> PackedVector2Array:
	return PackedVector2Array([area.position + Vector2(left, 0), Vector2(area.end.x + right, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


## A rectangle with cut corners: top left, top right, bottom right, bottom left.
static func cut(area: Rect2, a: float, b: float, c: float, d: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var corners: Array = [[area.position, a, Vector2.DOWN, Vector2.RIGHT], [Vector2(area.end.x, area.position.y), b, Vector2.LEFT, Vector2.DOWN],
		[area.end, c, Vector2.UP, Vector2.LEFT], [Vector2(area.position.x, area.end.y), d, Vector2.RIGHT, Vector2.UP]]
	for corner: Array in corners:
		if corner[1] <= 0.0:
			points.append(corner[0])
		else:
			points.append(corner[0] + corner[2] * corner[1])
			points.append(corner[0] + corner[3] * corner[1])
	return points


static func rounded(area: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	radius = minf(radius, minf(area.size.x, area.size.y) / 2.0)
	var centers: Array[Vector2] = [area.position + Vector2(radius, radius), Vector2(area.end.x - radius, area.position.y + radius),
		area.end - Vector2(radius, radius), Vector2(area.position.x + radius, area.end.y - radius)]
	for corner in 4:
		for i in 9:
			var angle := PI + (corner + i / 8.0) * PI / 2.0
			points.append(centers[corner] + Vector2(cos(angle), sin(angle)) * radius)
	return points


static func bounds_of(points: PackedVector2Array) -> Rect2:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds


# Everything is painted with texts, rectangles, pictures and draw_primitive(). Godot's other shapes, such as
# draw_polygon(), smooth lines and style boxes, need new buffers on the graphics card each time, and that alone holds
# up the picture for several milliseconds.

## Fills a shape without dents, from one color at the top to another at the bottom, with smooth edges.
func plate(points: PackedVector2Array, top: Color, bottom: Color) -> void:
	if points.size() < 3:
		return
	var bounds := bounds_of(points)
	if bounds.size.x < 0.5 or bounds.size.y < 0.5:
		return
	var colors := PackedColorArray()
	for point in points:
		colors.append(top.lerp(bottom, (point.y - bounds.position.y) / bounds.size.y))
	_fill(points, colors)
	var slanted := false
	for i in points.size():
		var step := points[(i + 1) % points.size()] - points[i]
		slanted = slanted or (absf(step.x) > 0.01 and absf(step.y) > 0.01)
	if slanted and top.a >= 1.0:
		_soften(points, colors)


## A shape without dents, in pieces with four corners.
func _fill(points: PackedVector2Array, colors: PackedColorArray) -> void:
	for i in range(1, points.size() - 1, 2):
		var last := mini(i + 2, points.size() - 1)
		if last == i + 1:
			draw_primitive([points[0], points[i], points[last]], [colors[0], colors[i], colors[last]], [])
		else:
			draw_primitive([points[0], points[i], points[i + 1], points[last]], [colors[0], colors[i], colors[i + 1], colors[last]], [])


## A line through some points, each with its color.
func stripe(points: PackedVector2Array, colors: PackedColorArray, wide: float) -> void:
	for i in points.size() - 1:
		var way := (points[i + 1] - points[i]).normalized().orthogonal() * wide / 2.0
		draw_primitive([points[i] - way, points[i + 1] - way, points[i + 1] + way, points[i] + way], [colors[i], colors[i + 1], colors[i + 1], colors[i]], [])


## Lets the edge of a filled shape fade out, so that slanted sides look smooth.
func _soften(points: PackedVector2Array, colors: PackedColorArray) -> void:
	var line := PackedVector2Array()
	var tints := PackedColorArray()
	for i in points.size():
		if points[i].distance_squared_to(points[i - 1]) > 0.0001:
			line.append(points[i])
			tints.append(colors[i])
	var count := line.size()
	if count < 3:
		return
	# The way out at every point, longer at sharp corners so that the edge stays as wide.
	var ways := PackedVector2Array()
	for i in count:
		var before := (line[i] - line[i - 1]).normalized()
		var after := (line[(i + 1) % count] - line[i]).normalized()
		var a := Vector2(before.y, -before.x)
		var b := Vector2(after.y, -after.x)
		ways.append((a + b) / maxf(1.0 + a.dot(b), 0.3))
	for i in count:
		var next := (i + 1) % count
		_band(line[i], line[next], ways[i], ways[next], 0.0, 0.2, tints[i], tints[next], tints[i], tints[next])
		_band(line[i], line[next], ways[i], ways[next], 0.2, 0.6, tints[i], tints[next], Color(tints[i], 0.0), Color(tints[next], 0.0))


## A piece along a line from a to b, between two distances from it.
func _band(a: Vector2, b: Vector2, way_a: Vector2, way_b: Vector2, near: float, far: float, near_a: Color, near_b: Color, far_a: Color, far_b: Color) -> void:
	draw_primitive([a + way_a * near, b + way_b * near, b + way_b * far, a + way_a * far], [near_a, near_b, far_b, far_a], [])


## A smooth part of a circle, between two angles.
func arc(center: Vector2, radius: float, from: float, to: float, steps: int, color: Color, wide: float) -> void:
	var clear := Color(color, 0.0)
	var inner := radius - (wide - FADE) / 2.0
	var outer := radius + (wide - FADE) / 2.0
	for i in steps - 1:
		var a := Vector2.from_angle(lerpf(from, to, i / (steps - 1.0)))
		var b := Vector2.from_angle(lerpf(from, to, (i + 1) / (steps - 1.0)))
		_band(center, center, a, b, inner, outer, color, color, color, color)
		_band(center, center, a, b, outer, outer + FADE, color, color, clear, clear)
		_band(center, center, a, b, inner, inner - FADE, color, color, clear, clear)


## A smooth filled circle.
func disc(center: Vector2, radius: float, color: Color) -> void:
	var points := rounded(Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), radius)
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	_fill(points, colors)
	_soften(points, colors)


## A soft shadow, so that the graphic stands out from a bright floor.
func shadow(area: Rect2, corners := 0.0, strength := 0.38) -> void:
	var body := rounded(area, corners) if corners > 0.0 else rect_points(area)
	var colors := PackedColorArray()
	colors.resize(body.size())
	colors.fill(Color(0, 0, 0, strength * 0.8))
	var below := area
	below.position.y += 2.0
	var inner := rounded(below, maxf(corners, 0.01))
	var outer := rounded(below.grow(SHADOW), maxf(corners, 0.01) + SHADOW)
	var tints := PackedColorArray()
	tints.resize(inner.size())
	tints.fill(Color(0, 0, 0, strength))
	_fill(inner, tints)
	var clear := Color(0, 0, 0, 0)
	for i in inner.size():
		var next := (i + 1) % inner.size()
		draw_primitive([inner[i], inner[next], outer[next], outer[i]], [tints[0], tints[0], clear, clear], [])
	_fill(body, colors)


## The team's crest, whole and in the middle of an area.
func crest(side: int, area: Rect2) -> void:
	var wide := minf(area.size.x, area.size.y)
	draw_texture_rect(looks[side]["crest"], Rect2(area.get_center() - Vector2(wide, wide) / 2.0, Vector2(wide, wide)), false)

## The network's logo, as large as fits in the middle of an area.
## `colors` are those of the writing, the accent and what is behind it, where they aren't the network's usual ones.
func mark(area: Rect2, colors: Array[Color] = []) -> void:
	if _logo == null:
		_logo = BseNetworkMark.of(network, 64, sport) if colors.is_empty() else BseNetworkMark.tinted(network, 64, sport, colors[0], colors[1], colors[2])
	var picture := _logo
	var whole := picture.get_size()
	var zoom := minf(area.size.x / whole.x, area.size.y / whole.y)
	draw_texture_rect(picture, Rect2(area.get_center() - whole * zoom / 2.0, whole * zoom), false)


## The tab for an alert: 0 for the home team, 1 for the away team and 2 for both, whose color says how urgent it is. It slides out
## from behind the graphic, so it is painted first: downwards, or up. `tucked` is how much of it stays behind.
func alert_tab(which: int, points: PackedVector2Array, type := "tall", font_size := 15, up := false, tucked := 0.0, text := "") -> void:
	if _tabs[which] <= 0.0:
		return
	var bounds := bounds_of(points)
	var away := bounds.size.y * (1.0 - _ease(_tabs[which])) * (1.0 if up else -1.0)
	var back := ALERT
	var writing := ALERT_INK
	if which == 2 and sport.mood(state) == "calm":
		back = dark.lightened(0.16)
		writing = Color.WHITE
	elif which == 2 and sport.mood(state) == "hurry":
		back = HURRY
	plate(Transform2D(0.0, Vector2(0, away)) * points, back.lightened(sport.tab_light), back)
	bounds = bounds.grow_individual(-6, 0.0 if up else -tucked, -6, -tucked if up else 0.0)
	bounds.position.y += away
	label(bounds, text if text != "" else _tab_texts[which], type, font_size, writing)

static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)
