class_name CoachPage
extends RefCounted
## Gives the engine's page for coaches, BseCoachBoard, the look of this game: dark sheets, a sheet of ice under the web, and
## coaches in their suits. For the coaches and for the scouts.


static func make(which: String, people: Array, at: int, kind: String, team: Team) -> BseCoachBoard:
	var board := BseCoachBoard.new()
	board.tree = SkillTree.of(which)
	board.staff = people.map(func(one: Learner) -> Dictionary: return one.book)
	board.at = at
	board.chosen = kind
	board.shape = "ball"
	board.ink = UiKit.TEXT
	board.quiet = UiKit.MUTED
	board.mark = UiKit.go_ink()
	board.good = UiKit.GOOD
	board.small = 15
	board.low = true
	board.say = say
	board.panel = panel
	board.press = press
	board.icon = func(on: CanvasItem, name: String, place: Rect2, color: Color) -> void:
		on.draw_texture_rect(Icons.of(name if Icons.PATHS.has(name) else "coach", 48), place, false, color)
	board.face = func(parent: Node, coach: Dictionary, place: Rect2) -> void: CoachView.make(parent, coach, team, place)
	board.ground = _ice
	return board


static func press(parent: Node, place: Rect2, words: String, does: Callable, main: bool) -> BaseButton:
	var button := UiKit.main_button(parent, words, does) if main else UiKit.button(parent, words, does)
	button.add_theme_font_size_override("font_size", 15 if place.size.y < 34 else 17)
	button.clip_text = true
	button.custom_minimum_size = Vector2.ZERO
	button.position = place.position
	button.size = place.size
	return button


static func say(on: CanvasItem, place: Rect2, words: String, how: String, letters: int, color: Color, side: int) -> void:
	var font: Font = {"head": UiKit.head_font, "strong": UiKit.bold_font, "label": UiKit.label_font}.get(how, UiKit.plain_font)
	if how == "body":
		on.draw_multiline_string(font, place.position + Vector2(0, font.get_ascent(letters)), words, HORIZONTAL_ALIGNMENT_LEFT, place.size.x, letters, maxi(int(place.size.y / font.get_height(letters)), 1), color)
		return
	while letters > 10 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > place.size.x:
		letters -= 1
	on.draw_string(font, place.position + Vector2(0, (place.size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2), words, side as HorizontalAlignment, place.size.x, letters, color)


static func panel(on: CanvasItem, place: Rect2, title: String) -> Rect2:
	on.draw_style_box(UiKit.sheet(), place)
	var room := place.grow_individual(-14, -10, -14, -10)
	if title != "":
		say(on, Rect2(room.position, Vector2(room.size.x, 26)), title, "head", UiKit.TITLE, UiKit.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		room = room.grow_side(SIDE_TOP, -32)
	return room


## Center ice from above, with the web on the circle.
static func _ice(on: Control, middle: Vector2, radius: float) -> void:
	panel(on, Rect2(Vector2.ZERO, on.size), "")
	var room := Rect2(Vector2.ZERO, on.size).grow(-8)
	on.draw_rect(room, Color("9fc4e6", 0.07))
	on.draw_rect(Rect2(room.position.x, middle.y - 3, room.size.x, 6), Color(RinkDrawing.RED, 0.28))
	for side: float in [-1.0, 1.0]:
		var line := middle.y + side * (room.size.y / 2 - 26)
		on.draw_rect(Rect2(room.position.x, line - 4, room.size.x, 8), Color(RinkDrawing.BLUE, 0.28))
	on.draw_circle(middle, radius * 1.02, Color(0.02, 0.05, 0.10, 0.72), true, -1, true)
	on.draw_arc(middle, radius * 1.02, 0, TAU, 96, Color(RinkDrawing.BLUE, 0.3), 2.0, true)
	on.draw_circle(middle, 5.0, Color(RinkDrawing.BLUE, 0.7), true, -1, true)
