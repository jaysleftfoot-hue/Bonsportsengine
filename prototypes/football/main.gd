extends Node3D
## Shows the stadium. Without input the cameras cut round it like on television. Keys 1 to 8 pick a camera, 0 goes back to the
## tour, and holding the right mouse button with W A S D flies about freely.

## Seconds, from, to, looking at (start and end), and how wide the lens is (start and end).
const TOUR := [
	[6.0, Vector3(-120, 72, 78), Vector3(-92, 58, 88), Vector3(0, 0, 0), Vector3(0, 2, 0), 50.0, 48.0],
	[5.0, Vector3(-16, 27, 62), Vector3(-10, 26, 61), Vector3(-6, 0, 2), Vector3(-5, 0, 2), 36.0, 26.0],
	[5.0, Vector3(-24, 6.4, 2.8), Vector3(-19, 4.6, 2.8), Vector3(4, 0.8, 2.8), Vector3(4, 0.6, 2.8), 50.0, 50.0],
	[5.0, Vector3(-6.3, 1.0, 12.5), Vector3(-6.4, 1.05, 10.6), Vector3(-6.4, 0.75, 2.8), Vector3(-6.4, 0.75, 2.8), 34.0, 32.0],
	[4.0, Vector3(-7.4, 1.6, 5.2), Vector3(-8.0, 1.65, 5.6), Vector3(-11.1, 1.15, 2.4), Vector3(-11.1, 1.15, 2.4), 36.0, 34.0],
	[4.0, Vector3(-9.8, 0.9, 5.0), Vector3(-9.2, 1.0, 5.6), Vector3(-5.4, 0.75, 2.6), Vector3(-5.2, 0.75, 2.6), 44.0, 42.0],
	[4.0, Vector3(-9.0, 1.4, -12.0), Vector3(-9.6, 1.5, -12.6), Vector3(-3.0, 0.95, -15.4), Vector3(-3.0, 0.95, -15.4), 36.0, 32.0],
	[5.0, Vector3(20, 2.0, 15), Vector3(28, 2.6, 13), Vector3(56, 7.0, -2), Vector3(57, 9.0, -2), 54.0, 52.0],
]

var _camera := Camera3D.new()
var _time := 0.0
var _shot := 0
var _stays := false
var _free := false


func _ready() -> void:
	add_child(Stadium.new())
	var words := OS.get_cmdline_user_args()
	if "play" in words:
		add_child(PlayShow.new(words))
		set_process(false)
		return
	add_child(Lineup.new())
	_camera.near = 0.1
	_camera.far = 1800.0
	add_child(_camera)
	_camera.current = true
	var label := Label.new()
	label.text = "FOOTBALL PROTOTYPE   -   %s" % Bse.POWERED
	label.add_theme_font_override("font", load("res://ui/fonts/BarlowCondensed-Bold.ttf"))
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	label.position = Vector2(24, 16)
	add_child(label)


func _process(delta: float) -> void:
	if _free:
		var way := Vector3(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), 0, int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
		_camera.position += _camera.basis * way * delta * (40.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 9.0)
		_camera.position.y = maxf(_camera.position.y, 0.3)
		return
	_time += delta
	var shot: Array = TOUR[_shot]
	if _time >= shot[0]:
		_time = 0.0
		if not _stays:
			_shot = (_shot + 1) % TOUR.size()
			shot = TOUR[_shot]
	var share := smoothstep(0.0, 1.0, _time / float(shot[0])) * 0.5 + _time / float(shot[0]) * 0.5
	if _stays:
		share = 0.5
	_camera.fov = lerpf(shot[5], shot[6], share)
	_camera.look_at_from_position((shot[1] as Vector3).lerp(shot[2], share), (shot[3] as Vector3).lerp(shot[4], share))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key >= KEY_0 and key <= KEY_8:
			_free = false
			_stays = key != KEY_0
			_shot = maxi(key - KEY_1, 0)
			_time = 0.0
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_free = true
		_camera.rotation.y -= event.relative.x * 0.004
		_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * 0.004, -1.5, 1.5)
		_camera.rotation.z = 0.0
