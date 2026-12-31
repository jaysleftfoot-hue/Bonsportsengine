extends SceneTree
## Clicks every cover of the first page and walks over them with the arrow keys. -- (no words)

var bad := 0


func _initialize() -> void:
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	for i in MainMenu.GAMES.size():
		var one: Array = MainMenu.GAMES[i]
		_check(ResourceLoader.exists("res://art/covers/%s.webp" % one[0]), "%s has a cover" % one[1])
		if not (one[5] as Array).is_empty():
			continue
		app.only = ""
		app.title()
		await process_frame
		await process_frame
		var spot := root.get_final_transform() * (MainMenu._spot(i) + MainMenu.COVER / 2.0)
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.position = spot
			click.global_position = spot
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			root.push_input(click)
			await process_frame
		_check(app.only == one[0], "a click on %s opens its own menu" % one[1])
	app.only = ""
	app.title()
	await process_frame
	await process_frame
	for step: Array in [["", 0], ["ui_right", 1], ["ui_right", 2], ["ui_down", 6], ["ui_left", 5], ["ui_up", 1]]:
		if step[0] != "":
			for down: bool in [true, false]:
				var key := InputEventAction.new()
				key.action = step[0]
				key.pressed = down
				root.push_input(key)
				await process_frame
		var on := root.gui_get_focus_owner()
		var want := MainMenu._spot(step[1]) + MainMenu.COVER / 2.0
		_check(on != null and on.get_global_rect().get_center().distance_to(want) < 4.0, "%s goes to %s" % [step[0] if step[0] != "" else "at first the light", MainMenu.GAMES[step[1]][1]])
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 1))


func _check(good: bool, words: String) -> void:
	print("PASS  " if good else "FAIL  ", words)
	if not good:
		bad += 1
