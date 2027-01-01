extends SceneTree
## Pictures of the defense's playbook. Start: --script res://tests/defense_shots.gd -- <folder>
func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	Motion.still = true
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w := World.make("football", false)
	app.show_world(w)
	for call: String in ["4-3 Over Cover 3 Sky", "Nickel Fire Zone Nickel", "Goal Line Man"]:
		var front: String = GridCalls.CALLS[call]["front"]
		app.set_meta("call", call)
		app.set_meta("front", front)
		app.visit("Roster")
		app.visit("Defense")
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png(folder + "/defense_%s.png" % front.replace(" ", "_"))
	for job: int in [1, 2]:
		app.dive(BookPages.hire.bind(job), "Coordinators")
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png(folder + "/hire_%d.png" % job)
	quit()
