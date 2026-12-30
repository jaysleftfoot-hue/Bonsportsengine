class_name PlayerView
extends SubViewportContainer
## A player in 3D on a menu page. He turns slowly. Drag to turn him yourself, and use the wheel to come closer.

const MOVES: Array[String] = ["photo_hips", "stand", "hold", "photo_folded", "ready", "dribble", "photo_carry"]

var figure: PlayerFigure
var _stage: PlayerStage
var _turn := -0.35
var _held := false
var _rest := 0.0
var _close := 0.0
var _tall := 2.0


static func make(parent: Node, tall: float) -> PlayerView:
	var view := PlayerView.new()
	view.custom_minimum_size.y = tall
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(view)
	return view


func _init() -> void:
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	tooltip_text = "Drag to turn him, use the wheel to come closer"
	_stage = PlayerStage.new()
	add_child(_stage)
	figure = PlayerFigure.new()
	_stage.add_child(figure)


func show_player(player: Player, team: Team, which: String, move := "") -> void:
	figure.wear(player, team, which)
	_tall = player.height * 0.0254 + 0.08
	figure.play(move if move != "" else MOVES[player.id % 4])


## Turns him to one side at once, for pictures.
func face(angle: float, close := 0.0) -> void:
	_turn = angle
	_close = close
	_rest = 1000.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_rest = maxf(_rest - delta, 0.0)
	if not _held and _rest <= 0.0 and UiKit.motion:
		_turn += delta * 0.35
	figure.rotation.y = _turn
	# From all of him down to his chest and face.
	var middle := lerpf(_tall * 0.5, _tall * 0.80, _close)
	var seen := lerpf(maxf(_tall * 1.10, 2.1), _tall * 0.42, _close)
	_stage.aim(Vector3(0, middle + 0.15, 7.0), Vector3(0, middle, 0), rad_to_deg(2.0 * atan(seen / 14.0)))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var press := event as InputEventMouseButton
		if press.button_index == MOUSE_BUTTON_LEFT:
			_held = press.pressed
			_rest = 4.0
			accept_event()
		elif press.pressed and press.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_close = clampf(_close + (0.15 if press.button_index == MOUSE_BUTTON_WHEEL_UP else -0.15), 0.0, 1.0)
			accept_event()
	elif event is InputEventMouseMotion and _held:
		_turn += (event as InputEventMouseMotion).relative.x * 0.012
