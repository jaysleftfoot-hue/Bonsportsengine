class_name SandboxPage
extends RefCounted
## The page of sandbox mode, and the switch for it when a franchise is made. The board is the engine's, this gives it the look of the game.


static func page(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var app := on.app
	var kept: Dictionary = app.get_meta("sandbox_at", {})
	if kept.get("world") != w:
		kept = {"world": w, "team": w.user.id}
		app.set_meta("sandbox_at", kept)
	var board := BseSandboxBoard.new()
	board.at = kept
	board.kinds = Sandbox.KINDS
	board.teams = func(kind: String) -> Array: return Sandbox.groups(w, kind)
	board.things = func(kind: String, team: Variant) -> Array: return Sandbox.things(w, kind, team)
	board.title = func(kind: String, thing: Variant) -> Array: return Sandbox.title(w, kind, thing)
	board.sheets = func(kind: String, thing: Variant) -> Array: return Sandbox.sheets(w, kind, thing)
	board.moves = func(left: Array, from: Variant, right: Array, to: Variant) -> String: return Sandbox.quick(w, left, from, right, to)
	board.undo = func() -> String: return Sandbox.take_back(w)
	board.about = func(team: Variant) -> String: return Sandbox.crowd(w, team)
	board.font = look.strong
	board.ink = look.ink
	board.quiet = look.quiet
	board.mark = look.mark if not look.light else look.dark_enough(look.mark, 3.0)
	board.good = Look.GOOD
	board.hole = look.veil(0.12)
	board.small = 17 if w.sport == Sport.BASEBALL else 15
	board.say = func(to: CanvasItem, place: Rect2, words: String, how: String, size: int, color: Color, side: int) -> void:
		look.say(to, place, words, look.head if how == "head" else look.strong, size, color, side)
	board.panel = func(to: CanvasItem, place: Rect2) -> void: look.box_strip(to, place)
	board.press = func(parent: Node, place: Rect2, words: String, does: Callable, main: bool) -> BaseButton: return Press.make(parent, place, words, does, "main" if main else "plain")
	board.face = func(parent: Node, kind: String, thing: Variant, place: Rect2) -> bool:
		if kind == "players":
			Person.face(parent, thing, place)
		elif kind == "coaches":
			Person.coach(parent, thing, w.user, place)
		elif kind == "teams":
			var spot := Control.new()
			spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			parent.add_child(spot)
			spot.draw.connect(func() -> void: Emblem.draw(spot, thing, place))
		else:
			return false
		return true
	var all := Shared._space(on)
	board.size = all.size
	on.add_child(board)
	board.position = all.position
	board.changed.connect(func(words: String) -> void:
		app.keep()
		if words != "":
			app.say.call_deferred(words)
		if w.user != on.club:
			# Another team is run from here on, with its own colors.
			kept["team"] = w.user.id
			app.redress.call_deferred())
	board.open()


## On the page where the team is chosen.
static func offer(on: Canvas, place: Rect2) -> void:
	var app := on.app
	app.set_meta("sandbox", false)
	var button: Array = [null]
	button[0] = Press.make(on, place, "Sandbox mode: off", func() -> void:
		var now: bool = not app.get_meta("sandbox")
		app.set_meta("sandbox", now)
		button[0].title = "Sandbox mode: on" if now else "Sandbox mode: off"
		button[0].kind = "main" if now else "plain"
		button[0].queue_redraw()
		app.say("%s %s" % [BseSandbox.ABOUT, BseSandbox.WARNING] if now else "A normal franchise, by the rules."))
