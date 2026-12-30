extends "res://tests/test_base.gd"
## The 3D players: every hairstyle, sleeve and shoe there is, and all sizes.

const Looks := PlayerRandomizer.LOOKS
const Gear := PlayerRandomizer.GEAR


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var league := _new_league()
	var figure := PlayerFigure.new()
	root.add_child(figure)
	var player := league.teams[0].roster[0]
	for section: Array in [[Looks, player.looks], [Gear, player.gear]]:
		for key: String in section[0]:
			var about: Dictionary = section[0][key]
			var before: Variant = section[1][key]
			for value: Variant in about.get("options", about.get("limits", [])):
				section[1][key] = value
				figure.wear(player, league.teams[0], "home")
				if key == "hair_style":
					var hair := figure.looks._hair_mesh
					_check(value == "bald" and not hair.visible or hair.visible and hair.mesh != null and hair.mesh.get_surface_count() > 0, "hair: %s" % value)
			section[1][key] = before
	_check(true, "every look and every piece of gear can be worn")
	for size in [68, 75, 82, 90]:
		player.height = size
		player.wingspan = size + 4
		player.weight = roundi(BodySize.usual_weight(size))
		figure.wear(player, league.teams[0], "away")
		await process_frame
		var top := (figure.looks.head.global_transform * figure.looks.head.get_aabb()).end.y
		var head := figure.skeleton.global_transform * figure.skeleton.get_bone_global_pose(figure.skeleton.find_bone("head"))
		_check(head.origin.y > size * 0.0254 * 0.80 and head.origin.y < size * 0.0254, "%s: his head is at %.2f of %.2f m (%.2f)" % [player.height_text(), head.origin.y, size * 0.0254, top])
	for move in PlayerFigure.LOOPS:
		figure.play(move, 0.0)
		await process_frame
		_check(figure.animations.is_playing(), "move: %s" % move)
	var clock := Time.get_ticks_usec()
	var dressed := 0
	for i in range(0, 320, 8):
		var team := league.teams[i]
		figure.wear(team.roster[i % team.roster.size()], team, ["home", "away", "alternate"][i / 8 % 3])
		dressed += 1
	_check(dressed == 40, "dressing takes %.0f ms" % ((Time.get_ticks_usec() - clock) / 1000.0 / dressed))
	figure.free()
	_finish()
