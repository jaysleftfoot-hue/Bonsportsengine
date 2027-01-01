extends SceneTree
## Tries every way through the gallery: keys, mouse, wheel and gamepad. No game is started.
## godot --path . --script res://tests/gallery_tests.gd

var bad := 0
var main: Control


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _wait(90)
	var boxes: Gallery = main._gallery
	_say(main._games.size() == 7, "seven games are on the shelf")
	_say(main._games[boxes.at]["title"] == "Pro Hockey" or str(main._games[boxes.at]["title"]).to_upper() == "PRO HOCKEY", "hockey is in the middle")
	for one: Dictionary in main._games:
		var files := 0
		for i in 2:
			files += int(main._picture(one["cover"], "picture_%d" % (i + 1)) != null)
		_say(main._picture(one["cover"]) != null and files == 2 and str(one["about"]).length() > 40, "%s has a cover, two pictures and a text" % one["title"])
	# The middle and both ends.
	for i in 9:
		_key(KEY_RIGHT)
	_say(boxes.at == 6, "right goes to the last box and stays there")
	for i in 9:
		_key(KEY_LEFT)
	_say(boxes.at == 0, "left goes to the first box and stays there")
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_say(boxes.at == 1, "the wheel goes on by one")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_say(boxes.at == 0, "and back by one")
	_pad(JOY_BUTTON_DPAD_RIGHT)
	_say(boxes.at == 1, "so does the gamepad")
	boxes.go_to(3)
	await _wait(120)
	# A click on a box at the side chooses it, a click on the chosen one opens it.
	for number in [2, 4]:
		var spot := _at_box(number)
		_click(spot)
		_say(boxes.at == number and not main._inside, "a click on box %d chooses it" % number)
		await _wait(120)
		_click(_at_box(number))
		_say(main._inside and boxes.open, "a second click opens it")
		_key(KEY_ESCAPE)
		_say(not main._inside and not boxes.open, "escape goes back to the gallery")
		boxes.go_to(3)
		await _wait(120)
	_click(Vector2(640, 20))
	_say(not main._inside and boxes.at == 3, "a click beside the boxes does nothing")
	for open: int in [KEY_ENTER, KEY_A, KEY_SPACE]:
		_key(open)
		_say(main._inside, "%s opens the game" % OS.get_keycode_string(open))
		_key(KEY_RIGHT)
		_say(boxes.at == 3, "an opened box stays")
		_key(KEY_B)
		_say(not main._inside, "B goes back")
	_pad(JOY_BUTTON_A)
	_say(main._inside, "A on the gamepad opens it")
	_pad(JOY_BUTTON_B)
	_say(not main._inside, "B on the gamepad goes back")
	# The other pages and back.
	for way: Array in [[func() -> void: _key(KEY_Y), "Y"], [func() -> void: _pad(JOY_BUTTON_Y), "Y on the gamepad"], [func() -> void: _key(KEY_M), "M"], [func() -> void: _pad(JOY_BUTTON_START), "the menu button"]]:
		(way[0] as Callable).call()
		await _wait(3)
		_say(main._column.visible and not boxes.awake, "%s opens its page" % way[1])
		_key(KEY_RIGHT)
		_say(boxes.at == 3, "the boxes rest meanwhile")
		_key(KEY_ESCAPE)
		await _wait(3)
		_say(boxes.awake and not main._column.visible, "escape goes back")
	# What can be pressed on the two pages, and that every button of the old first page is somewhere.
	_say(_buttons() == ["GAME DETAILS", "SIMULATION LAB", "SETTINGS", "EXIT"], "the bar has its four buttons: %s" % [_buttons()])
	main._game()
	await _wait(3)
	_say(_buttons() == ["PLAY GAME", "BACK TO GALLERY"], "the second page has Play and Back: %s" % [_buttons()])
	for i in 7:
		boxes.go_to(i)
		main._game()
		await _wait(3)
		var text: Label = main.find_child("About", true, false)
		var parts := text.text.split("\n")
		var full := parts.size() >= 3
		for part in parts:
			full = full and part.count(". ") + 1 in [4, 5]
		_say(full and text.get_minimum_size().y <= 324.0, "the text of game %d has three full paragraphs and fits: %.0f" % [i, text.get_minimum_size().y])
	boxes.go_to(3)
	main._lab()
	await _wait(3)
	print("  the lab: ", _buttons())
	main._settings()
	await _wait(3)
	_say("Engine Diagnostics" in _buttons(), "the diagnostics are in the settings")
	main._main()
	# What a picture costs, without waiting for the screen.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await _wait(60)
	var gpu := 0.0
	var cpu := 0.0
	for i in 120:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()) / 120.0
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) / 120.0
	print("  a picture: %.2f ms on the graphics card, %.2f ms on the processor, %d draws" % [gpu, cpu, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("GALLERY: ", "ALL GOOD" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 1))


func _buttons() -> Array:
	return main.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.is_visible_in_tree() and not one.is_queued_for_deletion() and not one is CheckBox).map(func(one: Button) -> String: return one.text)


func _at_box(number: int) -> Vector2:
	return main._gallery._camera.unproject_position(main._gallery._boxes[number].global_position)


func _say(good: bool, what: String) -> void:
	if not good:
		bad += 1
	print("PASS  " if good else "FAIL  ", what)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _send(event: InputEvent) -> void:
	root.push_input(event, true)


func _key(code: int) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code as Key
		event.physical_keycode = code as Key
		event.pressed = down
		_send(event)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		_send(event)


func _wheel(way: MouseButton) -> void:
	_press(Vector2(640, 300), way)


func _click(spot: Vector2) -> void:
	_press(spot, MOUSE_BUTTON_LEFT)


func _press(spot: Vector2, button: MouseButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = spot
		event.global_position = spot
		event.button_index = button
		event.pressed = down
		_send(event)
