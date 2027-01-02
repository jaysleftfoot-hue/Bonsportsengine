class_name ScoreBoard
extends Control
## Draws what is on the big screens. `data` is {"home", "away": {"name", "color", "ink", "points", "fouls", "timeouts",
## "players": [[number, name, points, fouls], ...]}, "clock", "period", "ball": 0 or 1}.

enum Kind { VIDEO, STATS, SMALL, RIBBON, PLAIN }

const NIGHT := Color(0.016, 0.022, 0.045)
const AMBER := Color(1.0, 0.78, 0.2)
const RED := Color(1.0, 0.2, 0.1)

var kind := Kind.STATS
var data := {}
## For the ribbon: [text, background, ink] one after another.
var strip: Array = []
var _bold: Font = load("res://assets/shared/fonts/BarlowCondensed-Bold.ttf")
var _digits: Font = load("res://assets/shared/fonts/FjallaOne-Regular.ttf")


func _draw() -> void:
	match kind:
		Kind.VIDEO:
			_bar(Rect2(0, size.y * 0.76, size.x, size.y * 0.24))
			_live()
		Kind.STATS:
			_stats()
		Kind.SMALL:
			draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
			_bar(Rect2(Vector2.ZERO, size))
		Kind.RIBBON:
			_ribbon()
		Kind.PLAIN:
			_plain()


## Words in a box, as large as they fit. `side` is 0 for left, 0.5 for the middle and 1 for right.
func _put(font: Font, text: String, box: Rect2, color: Color, side := 0.5) -> void:
	var letters := int(box.size.y * 1.15)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	if wide > box.size.x:
		letters = maxi(int(letters * box.size.x / wide), 4)
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	draw_string(font, Vector2(box.position.x + (box.size.x - wide) * side, box.get_center().y + letters * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, color)


## The score in one line, under the live picture.
func _bar(box: Rect2) -> void:
	draw_rect(box, NIGHT)
	var third := box.size.x * 0.39
	for side in 2:
		var team: Dictionary = data["home" if side == 0 else "away"]
		var from := box.position.x + (0.0 if side == 0 else box.size.x - third)
		draw_rect(Rect2(from, box.position.y, third, box.size.y), Color(str(team["color"])))
		var number := third * 0.36
		var h := box.size.y
		var name_at := from + 16.0 if side == 0 else from + number
		_put(_bold, str(team["name"]).to_upper(), Rect2(name_at, box.position.y + h * 0.14, third - number - 16.0, h * 0.44), Color(str(team["ink"])), 0.0 if side == 0 else 1.0)
		var plate := Rect2(from + third - number if side == 0 else from, box.position.y, number, h)
		draw_rect(plate, Color(str(team["color"])).darkened(0.45))
		_put(_digits, str(team["points"]), plate.grow_individual(-8, -h * 0.13, -8, -h * 0.13), Color.WHITE)
		for i in int(team["timeouts"]):
			draw_rect(Rect2(name_at + i * 24.0 if side == 0 else name_at + third - number - 40.0 - i * 24.0, box.position.y + h * 0.74, 17, h * 0.09), AMBER)
	var middle := Rect2(box.position.x + third, box.position.y, box.size.x - third * 2.0, box.size.y)
	_put(_digits, str(data["clock"]), Rect2(middle.position + Vector2(8, middle.size.y * 0.1), Vector2(middle.size.x - 16, middle.size.y * 0.5)), RED)
	_put(_bold, str(data["period"]).to_upper(), Rect2(middle.position + Vector2(8, middle.size.y * 0.68), Vector2(middle.size.x - 16, middle.size.y * 0.2)), Color.WHITE)


func _live() -> void:
	draw_rect(Rect2(22, 20, 96, 36), RED)
	_put(_bold, "LIVE", Rect2(30, 23, 80, 30), Color.WHITE)


## Everything: score, clock, fouls, timeouts and the five on the floor.
func _stats() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	var w := size.x
	var h := size.y
	_put(_digits, str(data["clock"]), Rect2(w * 0.33, h * 0.035, w * 0.34, h * 0.17), RED)
	_put(_bold, str(data["period"]).to_upper(), Rect2(w * 0.36, h * 0.225, w * 0.28, h * 0.055), Color.WHITE)
	for side in 2:
		var team: Dictionary = data["home" if side == 0 else "away"]
		var half := Rect2(w * 0.5 * side, 0, w * 0.5, h)
		var from := w * 0.02 if side == 0 else w * 0.68
		draw_rect(Rect2(from, h * 0.035, w * 0.30, h * 0.095), Color(str(team["color"])))
		_put(_bold, str(team["name"]).to_upper(), Rect2(from + 10, h * 0.045, w * 0.30 - 20, h * 0.075), Color(str(team["ink"])))
		_put(_digits, str(team["points"]), Rect2(from, h * 0.15, w * 0.30, h * 0.25), AMBER)
		if int(data["ball"]) == side:
			var tip := Vector2(w * (0.375 if side == 0 else 0.625), h * 0.335)
			var way := -1.0 if side == 0 else 1.0
			draw_colored_polygon(PackedVector2Array([tip + Vector2(way * 16, 0), tip + Vector2(-way * 12, -15), tip + Vector2(-way * 12, 15)]), RED)
		for i in 2:
			var x := half.position.x + w * (0.02 + i * 0.235)
			draw_rect(Rect2(x, h * 0.43, w * 0.225, h * 0.075), Color(1, 1, 1, 0.07))
			_put(_bold, ["FOULS", "TIMEOUTS"][i], Rect2(x + 10, h * 0.445, w * 0.13, h * 0.045), Color(0.72, 0.79, 0.92), 0.0)
			_put(_digits, str(team[["fouls", "timeouts"][i]]), Rect2(x + w * 0.15, h * 0.438, w * 0.06, h * 0.06), AMBER, 1.0)
		var top := h * 0.53
		draw_rect(Rect2(half.position.x + w * 0.02, top, w * 0.46, h * 0.05), Color(str(team["color"])))
		_put(_bold, "PTS", Rect2(half.position.x + w * 0.31, top + 4, w * 0.07, h * 0.038), Color(str(team["ink"])))
		_put(_bold, "FLS", Rect2(half.position.x + w * 0.395, top + 4, w * 0.07, h * 0.038), Color(str(team["ink"])))
		for i in mini((team["players"] as Array).size(), 5):
			var player: Array = team["players"][i]
			var y := top + h * (0.06 + i * 0.08)
			if i % 2 == 1:
				draw_rect(Rect2(half.position.x + w * 0.02, y, w * 0.46, h * 0.08), Color(1, 1, 1, 0.045))
			_put(_digits, str(player[0]), Rect2(half.position.x + w * 0.025, y + 8, w * 0.055, h * 0.052), Color(0.72, 0.79, 0.92))
			_put(_bold, str(player[1]).to_upper(), Rect2(half.position.x + w * 0.09, y + 7, w * 0.22, h * 0.055), Color.WHITE, 0.0)
			_put(_digits, str(player[2]), Rect2(half.position.x + w * 0.31, y + 8, w * 0.07, h * 0.052), AMBER)
			_put(_digits, str(player[3]), Rect2(half.position.x + w * 0.395, y + 8, w * 0.07, h * 0.052), RED if int(player[3]) >= int(data.get("many_fouls", 4)) else Color.WHITE)
	draw_rect(Rect2(w * 0.5 - 1.5, h * 0.42, 3, h * 0.56), Color(1, 1, 1, 0.16))



## Only the numbers every gym has: score, clock, fouls and timeouts.
func _plain() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.022))
	var w := size.x
	var h := size.y
	_put(_digits, str(data["clock"]), Rect2(w * 0.34, h * 0.06, w * 0.32, h * 0.36), RED)
	_put(_bold, str(data["period"]).to_upper(), Rect2(w * 0.36, h * 0.52, w * 0.28, h * 0.1), Color.WHITE)
	for side in 2:
		var team: Dictionary = data["home" if side == 0 else "away"]
		var from := w * (0.02 if side == 0 else 0.68)
		draw_rect(Rect2(from, h * 0.05, w * 0.3, h * 0.16), Color(str(team["color"])))
		_put(_bold, str(team["name"]).to_upper(), Rect2(from + 10, h * 0.065, w * 0.3 - 20, h * 0.13), Color(str(team["ink"])))
		_put(_digits, str(team["points"]), Rect2(from, h * 0.25, w * 0.3, h * 0.4), AMBER)
		for i in 2:
			_put(_bold, ["FOULS", "TIMEOUTS"][i], Rect2(from + i * w * 0.15, h * 0.7, w * 0.15, h * 0.07), Color(0.72, 0.79, 0.92))
			_put(_digits, str(team[["fouls", "timeouts"][i]]), Rect2(from + i * w * 0.15, h * 0.79, w * 0.15, h * 0.15), RED)


func _ribbon() -> void:
	var wide := size.x / strip.size()
	for i in strip.size():
		draw_rect(Rect2(i * wide, 0, wide + 1.0, size.y), Color(str(strip[i][1])))
		_put(_bold, str(strip[i][0]).to_upper(), Rect2(i * wide + 14, size.y * 0.14, wide - 28, size.y * 0.72), Color(str(strip[i][2])))
