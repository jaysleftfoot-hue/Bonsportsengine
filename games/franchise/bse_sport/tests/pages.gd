extends SceneTree
## Looking at the pages may not change what happens: a franchise whose every page is opened after every step has to go the same
## way as one that nobody looks at.  -- <1 to 4, see trace.gd> [steps]

const Trace := preload("res://bse_sport/tests/trace.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var number := int(args[0])
	var steps := int(args[1]) if args.size() > 1 else 40
	var alone := Trace.make(number)
	var plain := BseRecorder.new(FranchiseReader.new(), true)
	plain.note(alone)
	for i in steps:
		FranchiseYear.step(alone)
		plain.note(alone)
	var app: Control = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var w := Trace.make(number)
	# No path: this franchise is never saved.
	app.show_world(w)
	var looked := BseRecorder.new(FranchiseReader.new(), true)
	looked.note(w)
	var opened := 0
	for i in steps:
		FranchiseYear.step(w)
		for section in app.sections.size():
			for page in app.sections[section][2].size():
				app.go(section, page)
				await process_frame
				opened += 1
		app.card(w.user.best())
		await process_frame
		looked.note(w)
	var parts := BseRecorder.parting(plain, looked)
	print("%s: %d steps, %d pages opened: %s" % [w.edition(), steps, opened, "the same" if parts.is_empty() else str(parts)])
	print("SAME" if parts.is_empty() else "NOT THE SAME")
	quit(int(not parts.is_empty()))
