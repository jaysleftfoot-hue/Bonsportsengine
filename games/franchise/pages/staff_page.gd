class_name StaffPage
extends RefCounted
## The coaches and what they can learn. The page itself is the engine's BseCoachBoard, this gives it the look of the game.

const ICONS := {"football": "hexagon", "baseball": "plate"}


static func page(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var app := on.app
	var at := clampi(int(app.get_meta("coach", 0)), 0, club.staff.size() - 1)
	var ball := world.sport == Sport.BASEBALL
	var board := BseCoachBoard.new()
	board.tree = Coaches.tree(world)
	board.staff = club.staff
	board.at = at
	board.chosen = str(app.get_meta("coach_kind", ""))
	board.may = at == 0 and not world.coach_decides
	board.goals = world.coach_goals.map(func(goal: Array) -> Array: return [goal[0], goal[3], goal[2]])
	if at > 0:
		board.others = world.coach_market[at] if at < world.coach_market.size() else []
		board.looking = app.get_meta("coach_market", false) and Coaches.closed(world) == ""
		board.cost = func(coach: Dictionary) -> String: return Coaches.money(board.tree.pay(coach))
		if Coaches.closed(world) == "":
			board.refuses = func(coach: Dictionary) -> String: return Coaches.refuses(world, at, coach)
		board.purse = "%s a year is free for this job" % Coaches.money(maxi(Coaches.room_for(world, at), 0))
	if world.sport == Sport.FOOTBALL and at > 0:
		board.also = func(coach: Dictionary) -> Array:
			var one := Coaches.book_of(coach, at)
			return [["Playbook", one["name"]], ["Style", one["style"]]]
	board.shape = ICONS.get(world.sport, "ball")
	board.ink = look.ink
	board.quiet = look.quiet
	board.mark = look.mark if not look.light else look.dark_enough(look.mark, 3.0)
	board.good = Look.GOOD
	board.faint = look.veil(0.16)
	board.small = 16 if ball else 14
	board.say = func(to: CanvasItem, place: Rect2, words: String, how: String, size: int, color: Color, side: int) -> void:
		if how == "body":
			look.tell(to, place, words, size, color)
		else:
			look.say(to, place, words, {"head": look.head, "strong": look.strong}.get(how, look.label), size, color, side)
	board.panel = func(to: CanvasItem, place: Rect2, title: String) -> Rect2: return look.panel(to, place, title)
	board.press = func(parent: Node, place: Rect2, words: String, does: Callable, main: bool) -> BaseButton: return Press.make(parent, place, words, does, "main" if main else "plain")
	board.icon = func(to: CanvasItem, name: String, place: Rect2, color: Color) -> void: Look.icon(to, name, place, color)
	board.face = func(parent: Node, coach: Dictionary, place: Rect2) -> void: Person.coach(parent, coach, club, place)
	board.ground = (_court if world.sport == Sport.BASKETBALL else (_field if ball else _turf)).bind(look)
	var all := Shared._space(on)
	board.size = all.size - Vector2(0, 42)
	on.add_child(board)
	board.position = all.position
	board.changed.connect(func(words: String) -> void:
		app.set_meta("coach_kind", board.chosen)
		Coaches.measure(world)
		app.again.call_deferred()
		app.say.call_deferred(words))
	board.coach_chosen.connect(func(which: int) -> void:
		app.set_meta("coach", which)
		app.set_meta("coach_kind", "")
		app.set_meta("coach_market", false)
		app.again.call_deferred())
	board.market.connect(func(open: bool) -> void:
		app.set_meta("coach_market", open)
		app.again.call_deferred())
	board.hired.connect(func(coach: Dictionary) -> void:
		var why := Coaches.hire(world, at, coach)
		app.set_meta("coach_market", false)
		app.set_meta("coach_kind", "")
		app.again.call_deferred()
		app.say.call_deferred(why if why != "" else "%s joins your staff." % coach["name"]))
	var low := all.end.y - 34
	if at > 0:
		on.paint(func(to: Canvas) -> void:
			var words := "Your coordinators call the plays from their own playbooks, which can't be changed." if world.sport == Sport.FOOTBALL else "Your assistants spend their own points. What they know counts most in their own job."
			look.box_strip(to, Rect2(all.position.x, low, all.size.x, 34))
			look.say(to, Rect2(all.position.x + 14, low, all.size.x - 28, 34), (Coaches.closed(world) + " " + words) if Coaches.closed(world) != "" else words, look.label, 17 if ball else 14, look.quiet))
		return
	Press.make(on, Rect2(all.position.x, low, 292, 34), "He picks his own skills: %s" % ("on" if world.coach_decides else "off"), func() -> void:
		world.coach_decides = not world.coach_decides
		if world.coach_decides:
			Coaches.picks(world, club.staff[0])
		app.again.call_deferred(), "main" if world.coach_decides else "plain")
	on.paint(func(to: Canvas) -> void:
		look.box_strip(to, Rect2(all.position.x + 304, low, all.size.x - 304, 34))
		look.say(to, Rect2(all.position.x + 318, low, all.size.x - 332, 34), ("Wins, ranked wins, titles, star signings and season goals bring experience." if world.college else "Wins, playoff wins, titles and season goals bring experience.") + " 25 is an average coach, 50 a hall of famer.", look.label, 17 if ball else 14, look.quiet))


## Yard lines and hashes behind the web.
static func _turf(to: Control, middle: Vector2, radius: float, look: Look) -> void:
	look.box_strip(to, Rect2(Vector2.ZERO, to.size))
	for i in 11:
		var y := to.size.y * i / 10.0
		to.draw_line(Vector2(0, y), Vector2(to.size.x, y), look.veil(0.05), 2.0)
		for k in 4:
			var x: float = to.size.x * [0.02, 0.36, 0.62, 0.96][k]
			for dash in range(1, 5):
				to.draw_line(Vector2(x, y + dash * to.size.y / 50.0), Vector2(x + 10, y + dash * to.size.y / 50.0), look.veil(0.05), 2.0)
	to.draw_circle(middle, radius * 1.02, Color(0, 0, 0, 0.25), true, -1, true)


## Half a court behind the web.
static func _court(to: Control, middle: Vector2, radius: float, look: Look) -> void:
	look.box_strip(to, Rect2(Vector2.ZERO, to.size))
	var line := look.veil(0.10)
	var basket := Vector2(middle.x, to.size.y - 34)
	var key := to.size.x * 0.13
	to.draw_rect(Rect2(basket.x - key, to.size.y - radius * 1.02, key * 2, radius * 1.02), look.veil(0.04))
	to.draw_rect(Rect2(basket.x - key, to.size.y - radius * 1.02, key * 2, radius * 1.02), line, false, 2.0)
	to.draw_arc(Vector2(basket.x, to.size.y - radius * 1.02), key, PI, TAU, 48, line, 2.0, true)
	to.draw_arc(basket, to.size.x * 0.44, PI, TAU, 80, line, 2.0, true)
	to.draw_arc(basket, 12, 0, TAU, 32, line, 2.0, true)
	to.draw_circle(middle, radius * 1.02, Color(0, 0, 0, 0.25), true, -1, true)


## A ballpark from above behind the web.
static func _field(to: Control, middle: Vector2, radius: float, look: Look) -> void:
	look.box_strip(to, Rect2(Vector2.ZERO, to.size))
	to.draw_circle(middle, radius, Color("3f7a45", 0.42), true, -1, true)
	for i in 5:
		to.draw_arc(middle, radius * (0.92 - i * 0.16), 0, TAU, 80, Color("5c9a5a", 0.20), radius * 0.08, true)
	var size := radius * 0.42
	var diamond := PackedVector2Array([middle + Vector2(0, size), middle + Vector2(size, 0), middle + Vector2(0, -size), middle + Vector2(-size, 0)])
	to.draw_colored_polygon(diamond, Color("a8713f", 0.55))
	var grass := PackedVector2Array()
	for corner in diamond:
		grass.append(middle + (corner - middle) * 0.72)
	to.draw_colored_polygon(grass, Color("3f7a45", 0.75))
	for corner in diamond:
		to.draw_rect(Rect2(corner - Vector2(4, 4), Vector2(8, 8)), Color(1, 1, 1, 0.8))
	to.draw_circle(middle, radius * 0.06, Color("a8713f", 0.9), true, -1, true)
