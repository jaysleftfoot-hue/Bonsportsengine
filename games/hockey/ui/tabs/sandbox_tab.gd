class_name SandboxTab
extends HubTab
## Sandbox mode: everything about players, teams, coaches and the league can be changed here. Only leagues made with it have
## this screen. What can be changed is in Sandbox and the page is the engine's BseSandboxBoard. Here it gets its look.

## Where the user was on the page, for one league at a time.
static var _at := {}
static var _at_league := 0

var _room: Control
var _board: BseSandboxBoard
var _asked := false
var _portrait: Face
## Set while this page tells the office about its own change, which must not build it anew.
var _telling := false


func _ready() -> void:
	var words := UiKit.short_label(_head(BseSandbox.NAME), "%s Every change counts right away." % BseSandbox.ABOUT, UiKit.SMALL, UiKit.MUTED)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_room = Control.new()
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_room)
	_room.resized.connect(_ask)


func refresh() -> void:
	if not _telling:
		_ask()


## Opens a part of the page: a kind of Sandbox.KINDS, and who or what there.
static func show_first(league: League, kind: String, team := "", thing: Variant = null, tab := 0) -> void:
	_at_league = league.get_instance_id()
	_at = {"kind": kind, "tab": tab, "search": ""}
	if team != "":
		_at["team"] = team
	if thing != null:
		_at["thing"] = thing


func _ask() -> void:
	if not _asked:
		_asked = true
		_build.call_deferred()


func _build() -> void:
	_asked = false
	if league == null or not league.sandbox or _room.size.x < 700.0:
		return
	if _at_league != league.get_instance_id():
		show_first(league, "players")
	SkillTree.use(league.pack)
	UiKit.clear(_room)
	_board = BseSandboxBoard.new()
	_board.at = _at
	_board.kinds = Sandbox.KINDS.filter(func(kind: Array) -> bool: return kind[0] != "staff" or Staff.is_on(league) and league.user_team.coach != null)
	_board.teams = func(kind: String) -> Array: return Sandbox.groups(league, kind)
	_board.things = func(kind: String, team: Variant) -> Array: return Sandbox.things(league, kind, team)
	_board.title = func(kind: String, thing: Variant) -> Array: return Sandbox.title(league, kind, thing)
	_board.sheets = func(kind: String, thing: Variant) -> Array: return Sandbox.sheets(league, kind, thing)
	_board.about = func(team: Variant) -> String: return SandboxMoves.about(league, str(team))
	_board.moves = func(left: Array, from: Variant, right: Array, to: Variant) -> String: return SandboxMoves.quick(league, left, str(from), right, str(to))
	_board.undo = func() -> String: return SandboxMoves.take_back(league)
	_board.say = CoachPage.say
	_board.panel = func(on: CanvasItem, place: Rect2) -> void: CoachPage.panel(on, place, "")
	_board.press = _press
	_board.face = _face
	_board.font = UiKit.plain_font
	_board.ink = UiKit.TEXT
	_board.quiet = UiKit.MUTED
	_board.mark = UiKit.go_ink()
	_board.good = UiKit.GOOD
	if UiKit.is_light:
		_board.hole = Color(UiKit.TEXT, 0.1)
	_board.changed.connect(_on_changed.bind(_look_of(league.user_team)))
	_board.size = _room.size
	_room.add_child(_board)
	_board.open()


func _on_changed(words: String, before: Array) -> void:
	# How someone looks may be what was changed, and his pictures are kept by name, age and number.
	if _at.get("thing") is Player and int(_at.get("tab", 0)) <= 1 or _at.get("kind") == "teams":
		Portraits.forget()
		if is_instance_valid(_portrait):
			_portrait.take()
	if _look_of(league.user_team) != before:
		HubScreen.next_tab = "Sandbox"
		office.team_changed.emit.call_deferred()
		return
	var thing: Variant = _at.get("thing")
	if thing is Player and not Sandbox.is_here(league, thing):
		_at.erase("thing")
		_ask()
	_telling = true
	changed.emit(words)
	_telling = false


## The board has a look of its own for buttons. These keep the one of the office, so that it is plain which page is open.
func _press(parent: Node, place: Rect2, words: String, does: Callable, main: bool) -> BaseButton:
	var button := CoachPage.press(parent, place, words, does, main)
	var kind := "MainButton" if main else "Button"
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, get_theme_stylebox(state, kind))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, get_theme_color(state, kind))
	button.add_theme_font_override("font", UiKit.label_font)
	return button


## What the whole office is painted and named after.
static func _look_of(team: Team) -> Array:
	return [team.id, team.full_name(), team.primary, team.secondary, team.jersey]


func _face(parent: Control, kind: String, thing: Variant, place: Rect2) -> bool:
	if thing is Player:
		_portrait = Face.make(parent, thing, league.team_of(thing), place)
	elif thing is Learner:
		var book: Dictionary = thing.book
		CoachView.make(parent, book, league.user_team if thing is Scout else Sandbox.team_of_coach(league, thing), place)
	elif thing is Team:
		var picture := TextureRect.new()
		picture.texture = UiKit.team_picture(thing, 64)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(picture)
		picture.position = place.position
		picture.size = place.size
	else:
		return false
	return kind != ""


## A player's head, as soon as his picture has been taken.
class Face extends TextureRect:
	var _player: Player
	var _team: Team


	static func make(parent: Node, player: Player, team: Team, place: Rect2) -> Face:
		var face := Face.new()
		face._player = player
		face._team = team
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(face)
		face.position = place.position
		face.size = place.size
		face.take()
		return face


	func take() -> void:
		var ready := Portraits.ask(_player, _team, Portraits.Kind.BUST, _arrive)
		if ready:
			_arrive(ready)


	func _arrive(picture: Texture2D) -> void:
		texture = picture
