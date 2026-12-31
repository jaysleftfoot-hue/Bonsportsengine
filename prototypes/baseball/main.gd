extends Node3D
## Shows the ballpark. Without input the cameras cut round it like on television. Keys 1 to 8 pick a camera, 0 goes back to the
## tour, and holding the right mouse button with W A S D flies about freely.

## Seconds, from, to, looking at (start and end), and how wide the lens is (start and end).
const TOUR := [
	[6.0, Vector3(-16, 50, -150), Vector3(18, 42, -146), Vector3(0, 0, -34), Vector3(0, 0, -34), 58.0, 56.0],
	[5.0, Vector3(0, 25, 44), Vector3(0, 19, 36), Vector3(0, 0, -45), Vector3(0, 2, -48), 52.0, 48.0],
	[5.0, Vector3(5, 8.5, -119), Vector3(5, 8.5, -119), Vector3(0.2, 1.0, -8), Vector3(0.2, 0.9, -4), 11.0, 8.0],
	[4.0, Vector3(3.6, 1.35, -1.9), Vector3(3.1, 1.6, -0.9), Vector3(-0.8, 1.1, 0.3), Vector3(-0.8, 1.15, 0.3), 40.0, 36.0],
	[4.0, Vector3(-3.4, 1.4, -20.6), Vector3(-3.7, 1.7, -18.0), Vector3(0, 1.3, -18.8), Vector3(0, 1.3, -18.8), 38.0, 34.0],
	[4.0, Vector3(-3.9, 1.7, 5.6), Vector3(-2.6, 1.8, 6.0), Vector3(0.3, 1.0, -2), Vector3(0.3, 1.0, -3), 42.0, 42.0],
	[4.0, Vector3(-9.0, 1.2, -37.0), Vector3(-9.9, 1.25, -37.0), Vector3(-11, 1.1, -41.4), Vector3(-11, 1.1, -41.4), 36.0, 34.0],
	[5.0, Vector3(-24, 2.0, -3), Vector3(-20, 2.4, 2), Vector3(12, 3.5, -26), Vector3(8, 3.5, -28), 50.0, 50.0],
]

var _camera := Camera3D.new()
var _time := 0.0
var _shot := 0
var _stays := false
var _free := false


func _ready() -> void:
	add_child(Ballpark.new())
	add_child(Lineup.new())
	_camera.near = 0.1
	_camera.far = 1800.0
	add_child(_camera)
	_camera.current = true
	var label := Label.new()
	label.text = "BASEBALL PROTOTYPE   -   %s" % Bse.POWERED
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
