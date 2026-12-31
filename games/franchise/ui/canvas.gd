class_name Canvas
extends Control
## A sheet to draw on: paint() adds something drawn, buttons and lists go on top. wipe() empties it again.

var app: Control
var world: World
var club: Club
var look: Look
var paints: Array[Callable] = []


func paint(what: Callable) -> void:
	paints.append(what)
	queue_redraw()


func wipe() -> void:
	paints.clear()
	for child in get_children():
		child.queue_free()
		remove_child(child)
	queue_redraw()


## A smaller sheet inside this one.
func sheet(place: Rect2) -> Canvas:
	var part := Canvas.new()
	part.app = app
	part.world = world
	part.club = club
	part.look = look
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(part)
	part.position = place.position
	part.size = place.size
	return part


## Buttons side by side. Returns them; does gets the number of the one clicked.
func tabs(place: Rect2, names: Array, at: int, does: Callable) -> Array[Press]:
	var made: Array[Press] = []
	# All as wide as each other, or by their words where that would cut one off.
	var room := place.size.x - 4.0 * (names.size() - 1)
	var need := names.map(func(word: String) -> float: return look.width_of(word, look.strong, 17) + 16)
	var whole: float = need.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)
	var even: bool = need.max() <= room / names.size()
	var x := 0.0
	for i in names.size():
		var wide: float = room / names.size() if even else room * need[i] / whole
		var one := Press.make(self, Rect2(place.position + Vector2(x, 0), Vector2(wide, place.size.y)), names[i], Callable(), "tab")
		x += wide + 4
		one.lit = i == at
		one.pressed.connect(func() -> void:
			for other in made:
				other.lit = other == one
				other.queue_redraw()
			does.call(i))
		made.append(one)
	return made


func _draw() -> void:
	for what in paints:
		what.call(self)
