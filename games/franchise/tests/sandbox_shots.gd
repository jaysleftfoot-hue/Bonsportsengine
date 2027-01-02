extends SceneTree
## Pictures of sandbox mode and of the coordinators' books. Start: --script res://tests/sandbox_shots.gd -- <folder> <sport> [college]
var folder := ""
var app: Control

func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	folder = words[0]
	var college := words.has("college")
	Motion.still = true
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.dive(func(next: Canvas) -> void: Office.choose(next, words[1], college), "New league")
	await _keep("choose")
	app.set_meta("sandbox", true)
	var w := World.make(words[1], college)
	w.sandbox = true
	app.show_world(w)
	app.visit("Sandbox")
	await _keep("players")
	for kind: String in ["teams", "coaches", "league", "move"]:
		app.visit("Roster")
		(app.get_meta("sandbox_at") as Dictionary)["kind"] = kind
		(app.get_meta("sandbox_at") as Dictionary).erase("thing")
		app.visit("Sandbox")
		await _keep(kind)
	if words[1] == "football":
		for page: String in ["Playbook", "Defense", "Coaches", "Game plan"]:
			app.visit(page)
			await _keep(page.replace(" ", "_").to_lower())
	quit()

func _keep(name: String) -> void:
	for i in 14:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])
