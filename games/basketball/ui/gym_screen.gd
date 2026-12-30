class_name GymScreen
extends Control
## The home court in 3D: walk around, look at the scoreboard and take shots. It is the same court, baskets and ball the
## games will be played with.

signal left

const EYES := 1.88
const WALK := 4.2
const RUN := 7.0
## How long a full charge takes, and where on the meter the shot is right, in seconds and from 0 to 1.
const CHARGE := 0.95
const PERFECT := 0.72
const WINDOW := 0.045

var league: League

var _gym: Gym
var _camera: Camera3D
var _ball: Ball
var _hud: Control
var _score: Label
var _word: Label
var _turn := Vector2.ZERO
var _charge := -1.0
var _holding := true
var _wait := 0.0
var _made := 0
var _tried := 0
var _streak := 0
var _counted := true
var _word_left := 0.0


func _ready() -> void:
	var team := league.user_team
	Engine.physics_ticks_per_second = 120
	_gym = Gym.make(team.school, team.name, team.primary, team.secondary, league.sponsors, _banners(team), size_of(league, team))
	add_child(_gym)
	_gym.show_data(jumbotron_data(league))
	_camera = Camera3D.new()
	_camera.fov = 72.0
	add_child(_camera)
	_camera.position = Vector3(5.6, EYES, 2.4)
	_camera.current = true
	_ball = Ball.new()
	_gym.add_child(_ball)
	_ball.freeze = true
	_gym.follow(_ball)
	var hoop := _gym.court.baskets[1].global_position
	_turn = Vector2(atan2(-(hoop.x - _camera.position.x), -(hoop.z - _camera.position.z)), 0.12)
	for basket in _gym.court.baskets:
		basket.scored.connect(_on_scored)
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.physics_ticks_per_second = 60


## 0 for a small gym, 1 for a mid-sized one and 2 for the arena of a big program.
static func size_of(of_league: League, team: Team) -> int:
	var worth := team.prestige * 0.6 + float(of_league.conference(team.conference).get("strength", 50)) * 0.4
	return 2 if worth >= 66.0 else (1 if worth >= 40.0 else 0)


func _banners(team: Team) -> Array:
	var found: Array = []
	for season in league.history:
		if season["champion_id"] == team.id:
			found.append("National champions " + league.season_text(int(season["year"])))
	return found.slice(-5)


## The last game of the user on the scoreboard, or the next opponent before the first one.
static func jumbotron_data(of_league: League) -> Dictionary:
	var team := of_league.user_team
	var last: Fixture = null
	for fixture in of_league.games_of(team):
		if fixture.result:
			last = fixture
	var next := of_league.next_game()
	var other := last.other(team) if last else (next.other(team) if next else null)
	var ink := CourtPrints.ink_on(team.primary, team.secondary)
	if other == null:
		return Jumbotron.empty_data(team.school, team.primary, ink)
	var data := Jumbotron.empty_data(team.school, team.primary, ink, other.school, other.primary, CourtPrints.ink_on(other.primary, other.secondary))
	if last == null:
		return data
	var result := last.result
	data["clock"] = "0:00"
	data["period"] = "Final" + (" " + result.overtime_text() if result.overtimes() > 0 else "")
	for part: Array in [["home", team], ["away", other]]:
		var side := 0 if last.home == part[1] else 1
		var players: Array = []
		for id: String in result.box:
			var line: Dictionary = result.box[id]
			if int(line["side"]) == side:
				var player := of_league.find_player(int(id))
				players.append([player.number if player else 0, player.last_name if player else str(line["name"]), int(line["pts"]), int(line["pf"])])
		players.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
		data[part[0]].merge({"points": result.score[side], "players": players.slice(0, 5), "fouls": result.log[-1][6 + side] if not result.log.is_empty() else 0, "timeouts": result.log[-1][8 + side] if not result.log.is_empty() else 0}, true)
	return data


func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	add_child(_hud)
	var top := UiKit.margin(self, 20)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiKit.row(top, 14)
	UiKit.button(row, "Back to the office (Esc)", _leave).focus_mode = Control.FOCUS_NONE
	UiKit.spacer(row)
	_score = UiKit.headline(row, "", UiKit.HEADING)
	_word = UiKit.short_label(self, "", 54, Color.WHITE)
	_word.add_theme_font_override("font", UiKit.title_font)
	_word.add_theme_constant_override("outline_size", 10)
	_word.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_word.offset_left = -300
	_word.offset_right = 300
	_word.offset_top = 110
	var help := UiKit.short_label(self, "WASD walk   Shift run   Mouse look   Hold left button, let go on the bright mark to shoot   R new ball", UiKit.BODY)
	help.add_theme_constant_override("outline_size", 6)
	help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help.offset_top = -38
	help.offset_bottom = -12
	_show_score()


func _show_score() -> void:
	_score.text = "%d of %d%s" % [_made, _tried, "   %d in a row" % _streak if _streak > 1 else ""]


func _draw_hud() -> void:
	var middle := _hud.size / 2.0
	_hud.draw_circle(middle, 2.5, Color(1, 1, 1, 0.8))
	if _charge < 0.0:
		return
	var area := Rect2(middle.x + 70, middle.y - 90, 16, 180)
	_hud.draw_rect(area.grow(3), Color(0, 0, 0, 0.65))
	var tall := area.size.y * clampf(_charge, 0.0, 1.0)
	_hud.draw_rect(Rect2(area.position.x, area.end.y - tall, area.size.x, tall), UiKit.TEAM_FILL)
	_hud.draw_rect(Rect2(area.position.x - 5, area.end.y - area.size.y * (PERFECT + WINDOW), area.size.x + 10, area.size.y * WINDOW * 2.0), Color(1.0, 0.85, 0.2, 0.9))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn.x -= event.relative.x * 0.0024
		_turn.y = clampf(_turn.y - event.relative.y * 0.0024, -1.3, 1.3)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.pressed and _holding:
			_charge = 0.0
		elif not event.pressed and _charge >= 0.0:
			shoot(_charge)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_take_ball()


func _leave() -> void:
	left.emit()


func _process(delta: float) -> void:
	_camera.rotation = Vector3(_turn.y, _turn.x, 0)
	if _charge >= 0.0:
		_charge += delta / CHARGE
		if _charge >= 1.15:
			shoot(1.15)
	var way := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	# Nobody runs while he shoots.
	if way != Vector2.ZERO and _charge < 0.0:
		var step := Vector3(way.x, 0, way.y).normalized().rotated(Vector3.UP, _turn.x) * (RUN if Input.is_key_pressed(KEY_SHIFT) else WALK) * delta
		walk(step)
	if _holding:
		_ball.global_transform = Transform3D(_camera.global_basis, _hand())
	else:
		_wait -= delta
		if _wait <= 0.0:
			_take_ball()
	_word_left -= delta
	_word.modulate.a = clampf(_word_left * 2.0, 0.0, 1.0)
	_hud.queue_redraw()


## Stays on the floor between the seats, and out of the stands of the baskets.
func walk(step: Vector3) -> void:
	var to := _camera.position + step
	to.x = clampf(to.x, -Court.LONG / 2.0 - 3.2, Court.LONG / 2.0 + 3.2)
	to.z = clampf(to.z, -Court.WIDE / 2.0 - 0.7, Court.WIDE / 2.0 + 1.6)
	if absf(to.x) > Court.LONG / 2.0 - 1.0 and absf(to.z) < 1.35:
		if absf(_camera.position.z) >= 1.35:
			to.z = signf(_camera.position.z) * 1.35
		else:
			to.x = signf(to.x) * (Court.LONG / 2.0 - 1.0)
	_camera.position = to


## Where the ball is held: in front of the chest, and over the head for a shot.
func _hand() -> Vector3:
	var lift := clampf(_charge * 1.6, 0.0, 1.0)
	return _camera.global_position + _camera.global_basis * Vector3(0.13, -0.33 + lift * 0.36, -0.62 + lift * 0.05)


## Lets go. The closer the meter was to the mark, the closer the ball is to perfect.
func shoot(charge: float) -> void:
	_charge = -1.0
	_holding = false
	_counted = false
	_wait = 3.6
	_tried += 1
	var from := _hand()
	var look := Vector3.FORWARD.rotated(Vector3.UP, _turn.x)
	var basket := _gym.court.baskets[0]
	for other in _gym.court.baskets:
		if look.dot((other.global_position - from) * Vector3(1, 0, 1)) > look.dot((basket.global_position - from) * Vector3(1, 0, 1)):
			basket = other
	var speed := basket.throw_from(from)
	var off := charge - PERFECT
	var far := Vector2(basket.global_position.x - from.x, basket.global_position.z - from.z).length()
	if absf(off) > WINDOW:
		speed *= 1.0 + (off - signf(off) * WINDOW) * 0.3
	# Looking somewhere else throws it there. Small errors are forgiven.
	var aim := wrapf(atan2(-speed.x, -speed.z) - _turn.x, -PI, PI)
	if absf(aim) > 0.09:
		speed = speed.rotated(Vector3.UP, -(aim - signf(aim) * 0.09))
	_ball.throw(from, speed)
	_say("PERFECT" if absf(off) <= WINDOW else ("Too soft" if off < 0.0 else "Too hard") if absf(off) > 0.12 else "Close", 0.7)
	set_meta("three", far > 6.75)
	_show_score()


func _on_scored(ball: Ball) -> void:
	if ball != _ball or _counted or _holding:
		return
	_counted = true
	_made += 1
	_streak += 1
	_wait = minf(_wait, 1.3)
	_say("THREE!" if get_meta("three", false) else "GOOD!", 1.2)
	_show_score()


func _say(text: String, time: float) -> void:
	_word.text = text
	_word_left = time


func _take_ball() -> void:
	if not _holding and not _counted:
		_streak = 0
		_show_score()
	_holding = true
	_charge = -1.0
	_ball.freeze = true
