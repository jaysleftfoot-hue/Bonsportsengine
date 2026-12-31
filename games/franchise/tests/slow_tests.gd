extends SceneTree
## How long does every page take to open? In milliseconds, the slowest first.
## Start: --script res://tests/slow_tests.gd -- <edition>
func _initialize() -> void:
	var edition := OS.get_cmdline_user_args()[0]
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.begin(edition.get_slice("_", 0), edition.ends_with("college"), "")
	var path: String = app.path
	for now in 3:
		var rows: Array = []
		for section in app.sections.size():
			for page in app.sections[section][2].size():
				app.trail.clear()
				var at := Time.get_ticks_usec()
				app.go(section, page)
				await process_frame
				rows.append([(Time.get_ticks_usec() - at) / 1000.0, app.sections[section][2][page][0]])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print(edition, " ", app.world.phase, ": ", ", ".join(rows.slice(0, 7).map(func(row: Array) -> String: return "%s %.0f" % [row[1], row[0]])))
		if now == 0:
			for i in 60:
				Season.step(app.world)
		else:
			while app.world.phase in ["season", "playoffs"]:
				Season.step(app.world)
			app.refresh() if app.has_method("refresh") else app.go(0, 0)
	DirAccess.remove_absolute(path)
	quit()
