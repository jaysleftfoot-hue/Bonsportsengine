class_name Whiteboard
extends Control
## The board behind college football: plays in thick marker, and big stickers of the school and two it plays. It is drawn
## once, small, and the shader looks/whiteboard.gdshader puts it out of focus.

const INK := Color("17181a")
var _clubs: Array[Club] = []
var _pen: Font = load("res://assets/shared/fonts/CaveatBrush-Regular.ttf")


## Puts a board into a parent and gives its picture.
static func make(parent: Node, clubs: Array[Club]) -> ViewportTexture:
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.size_2d_override = view.size
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.disable_3d = true
	parent.add_child(view)
	var board := Whiteboard.new()
	board._clubs = clubs
	board.size = Vector2(1280, 720)
	view.add_child(board)
	return view.get_texture()


## A stroke through some points, round at every corner.
func _stroke(points: Array, wide := 22.0) -> void:
	var curve := Curve2D.new()
	for i in points.size():
		var pull: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -pull, pull)
	var line := curve.tessellate()
	draw_polyline(line, INK, wide, true)
	draw_circle(line[0], wide / 2.0, INK)
	draw_circle(line[-1], wide / 2.0, INK)


func _cross(at: Vector2, size_of: float) -> void:
	_stroke([at + Vector2(-1, -1) * size_of, at + Vector2(1, 1.1) * size_of])
	_stroke([at + Vector2(1.05, -1) * size_of, at + Vector2(-0.95, 1) * size_of])


func _write(words: String, at: Vector2, size_of: int, turn: float) -> void:
	draw_set_transform(at, turn)
	draw_string(_pen, Vector2.ZERO, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of, INK)
	draw_set_transform(Vector2.ZERO)


func _sticker(club: Club, place: Rect2, turn: float) -> void:
	draw_set_transform(place.get_center(), turn)
	Emblem.draw(self, club, Rect2(-place.size / 2.0, place.size), Sport.FOOTBALL)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("c3c4c3"))
	# A play: the line, two routes and a run.
	_stroke([Vector2(-20, 372), Vector2(140, 380), Vector2(330, 374)], 15)
	_cross(Vector2(64, 150), 46)
	_stroke([Vector2(-20, 52), Vector2(60, 66), Vector2(150, 58)])
	_stroke([Vector2(300, -10), Vector2(306, 120), Vector2(296, 330), Vector2(430, 560)], 18)
	_cross(Vector2(556, 668), 40)
	draw_arc(Vector2(706, 40), 52, 0, TAU, 40, INK, 20, true)
	_stroke([Vector2(706, 96), Vector2(716, 300), Vector2(860, 470), Vector2(1010, 560)], 18)
	_stroke([Vector2(960, 484), Vector2(1014, 562), Vector2(918, 584)], 18)
	draw_arc(Vector2(1210, 352), 46, 0, TAU, 40, INK, 18, true)
	_stroke([Vector2(1150, -10), Vector2(1166, 130), Vector2(1250, 220)], 18)
	if _clubs.size() > 2:
		_sticker(_clubs[2], Rect2(1010, -40, 230, 230), 0.10)
	if _clubs.size() > 1:
		_sticker(_clubs[1], Rect2(1060, 440, 260, 260), -0.08)
		_write("BEAT", Vector2(560, 214), 120, -0.06)
		_write(_clubs[1].city.get_slice(" ", 0).to_upper(), Vector2(520, 318), 104, -0.05)
	if not _clubs.is_empty():
		_sticker(_clubs[0], Rect2(-70, 420, 330, 330), -0.12)
