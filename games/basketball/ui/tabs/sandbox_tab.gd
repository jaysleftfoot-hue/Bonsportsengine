class_name SandboxTab
extends HubTab
## The page of sandbox mode, only there in a league that was made with it. The board is the engine's BseSandboxBoard, this gives it
## the look of the game.

var _place: Control
var _asked := false
## The board already shows what it has just changed.
var _own := false
## Who the user coached, and what the pictures and his colors were made from.
var _team: Team
var _dressed := 0
var _worn := 0
## Where the user was on the board. It stays with the league for as long as the game runs.
var _at: Dictionary


func _ready() -> void:
	heading = BseSandbox.NAME
	if not league.has_meta("sandbox_at"):
		league.set_meta("sandbox_at", {"team": league.user_team.id})
	_at = league.get_meta("sandbox_at")
	_place = Control.new()
	_place.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_place)
	_place.resized.connect(_ask)


func refresh() -> void:
	if not _own:
		_ask()


func _ask() -> void:
	if not _asked:
		_asked = true
		_build.call_deferred()


func _build() -> void:
	_asked = false
	if _place.size.x < 700.0:
		return
	for old in _place.get_children():
		_place.remove_child(old)
		old.queue_free()
	_forget_gone()
	var above: Node = self
	while above and not (above is Control and above.theme):
		above = above.get_parent()
	var worn: Theme = above.theme if above else null
	var board := BseSandboxBoard.new()
	board.at = _at
	board.kinds = Sandbox.KINDS
	board.teams = func(kind: String) -> Array: return Sandbox.groups(league, kind)
	board.things = func(kind: String, team: Variant) -> Array: return Sandbox.things(league, kind, team)
	board.title = func(kind: String, thing: Variant) -> Array: return Sandbox.title(league, kind, thing)
	board.sheets = func(kind: String, thing: Variant) -> Array: return SandboxSheets.of(league, kind, thing)
	board.moves = func(left: Array, from: Variant, right: Array, to: Variant) -> String: return Sandbox.quick(league, left, from, right, to)
	board.undo = func() -> String: return Sandbox.take_back(league)
	board.about = func(team: Variant) -> String: return Sandbox.crowd(league, team)
	board.font = UiKit.plain_font
	board.ink = UiKit.TEXT
	board.quiet = UiKit.MUTED
	board.mark = UiKit.VALUE
	board.good = UiKit.GOOD
	board.small = 15
	board.say = CoachesTab._say
	board.panel = func(on: CanvasItem, place: Rect2) -> void: CoachesTab._panel(on, place, "")
	board.press = func(parent: Node, place: Rect2, words: String, does: Callable, main: bool) -> BaseButton:
		var button := UiKit.main_button(parent, words, does) if main else UiKit.button(parent, words, does)
		button.clip_text = true
		# The fields have a look of their own, the buttons that of the game.
		button.theme = worn
		button.position = place.position
		button.size = place.size
		return button
	board.face = _face
	board.hole = Color(UiKit.TEXT, 0.13)
	board.size = _place.size
	_place.add_child(board)
	board.changed.connect(_on_changed)
	_dressed = _dress(league.teams)
	_team = league.user_team
	_worn = _dress([_team])
	board.open()


## Nobody who has left the league in the meantime.
func _forget_gone() -> void:
	var thing: Variant = _at.get("thing")
	if thing is Player and league.team_of(thing) == null and league.recruit(thing.id) == null or thing is Dictionary and Sandbox.team_of_coach(league, thing) == null:
		_at.erase("thing")


## What the pictures of these teams and their players depend on.
static func _dress(teams: Array) -> int:
	return hash(teams.map(func(team: Team) -> Array: return [team.primary, team.secondary, team.brand, team.school, team.name]))


func _face(parent: Node, kind: String, thing: Variant, place: Rect2) -> bool:
	match kind:
		"players":
			var face := FaceView.make(parent, thing, _uniform_of(thing), place.size.x, place.size.y, StatTable.FACE)
			face.position = place.position
			face.size = place.size
		"teams":
			var logo := UiKit.picture(parent, UiKit.team_picture(thing, int(place.size.x)), int(place.size.x))
			logo.position = place.position
			logo.size = place.size
		"coaches":
			CoachView.make(parent, thing, Sandbox.team_of_coach(league, thing), place)
		_:
			return false
	return true


func _on_changed(words: String) -> void:
	var gone: Variant = _at.get("thing")
	_forget_gone()
	if gone != null and not _at.has("thing"):
		_ask()
	var dressed := _dress(league.teams)
	if dressed != _dressed:
		_dressed = dressed
		Portraits.forget()
		UiKit.forget_logos()
	_own = true
	changed.emit(words)
	_own = false
	if league.user_team != _team:
		_at["team"] = league.user_team.id
		office.team_changed.emit.call_deferred()
	elif _dress([_team]) != _worn:
		# The whole office has the colors of his team.
		_worn = _dress([_team])
		office.colors_changed.emit.call_deferred()
