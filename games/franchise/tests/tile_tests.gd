extends SceneTree
## Every game opens with a main menu of its own, and the way to the other games is the gallery. -- (no words)

var bad := 0


func _initialize() -> void:
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	_check(app.only != "", "without a word it is a game too, never a page with all of them")
	var seen := {}
	for one: Array in app.EDITIONS:
		var edition := "%s_%s" % [one[0], "college" if one[1] else "pro"]
		app.only = edition
		app.title()
		await process_frame
		await process_frame
		var names: Array = app.find_children("*", "Press", true, false).filter(func(press: Press) -> bool: return not press.is_queued_for_deletion()).map(func(press: Press) -> String: return press.text if press.text != "" else press.tooltip_text)
		_check(names.size() >= 4, "%s has its own menu with %d choices" % [edition, names.size()])
		seen[app.look.get_script().resource_path] = true
	_check(seen.size() == app.EDITIONS.size(), "%d games, %d looks" % [app.EDITIONS.size(), seen.size()])
	_check(FileAccess.file_exists((app.gallery() as String).path_join("gallery.gd")), "the gallery is found")
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 1))


func _check(good: bool, words: String) -> void:
	print("PASS  " if good else "FAIL  ", words)
	if not good:
		bad += 1
