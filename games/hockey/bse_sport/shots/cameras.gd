extends SceneTree
## A picture of a watched game from each of the three cameras, with the buttons. Arguments: the folder for the pictures.
## The camera chosen before is put back afterwards.

func _initialize() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var view := LiveMatch3D.new()
	view.setup(league.teams[7], league.teams[16], league.rules, dice, league.sponsors)
	var before := CameraChoice.choice()
	root.add_child(view)
	for i in 400:
		await process_frame
	for i in CameraChoice.CHOICES.size():
		for button: Button in view.find_children("*", "Button", true, false):
			if button.text == CameraChoice.WORDS[i]:
				button.button_pressed = true
				button.pressed.emit()
		for n in 90:
			await process_frame
		root.get_texture().get_image().save_png("%s/camera_%s.png" % [OS.get_cmdline_user_args()[0], CameraChoice.CHOICES[i]])
		print(CameraChoice.WORDS[i], " behind ", view._broadcast.behind, " ice ", view._broadcast.ice_level, " kept ", CameraChoice.choice())
	CameraChoice.set_choice(before)
	quit()
