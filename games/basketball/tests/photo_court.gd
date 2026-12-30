extends SceneTree
## Takes pictures of the court, the baskets and the ball. It isn't a test.
## godot --path . --script res://tests/photo_court.gd -- <folder> ["sizes" for the three sizes of gym]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://leagues/default/league.json"))
	var team: Dictionary = data["teams"][0]
	if OS.get_cmdline_user_args().size() > 1:
		var eye := Camera3D.new()
		root.add_child(eye)
		eye.fov = 68.0
		for size in 3:
			var one: Dictionary = data["teams"][size * 90 + 7]
			var place := Gym.make(one["school"], one["name"], Color(one["primary"]), Color(one["secondary"]), data["sponsors"], ["Conference champions"], size)
			root.add_child(place)
			eye.current = true
			eye.look_at_from_position(Vector3(-12, 5.5, 13.5), Vector3(4, 4.2, -2))
			for i in 30:
				await process_frame
			await _keep(folder, "gym_%d" % size)
			place.free()
		quit()
		return
	Engine.physics_ticks_per_second = 120
	var gym := Gym.make(team["school"], team["name"], Color(team["primary"]), Color(team["secondary"]), data["sponsors"], ["Conference champions", "Bon Four", "National champions", "Conference champions", "Undefeated at home"])
	root.add_child(gym)
	# A game that is under way, for the screens.
	var other: Dictionary = data["teams"][14]
	var score := Jumbotron.empty_data(team["name"], Color(team["primary"]), CourtPrints.ink_on(Color(team["primary"]), Color(team["secondary"])), other["name"], Color(other["primary"]), CourtPrints.ink_on(Color(other["primary"]), Color(other["secondary"])))
	score["home"].merge({"points": 68, "fouls": 6, "timeouts": 2, "players": [[3, "Perry", 21, 2], [11, "Gray", 14, 3], [24, "Collins", 12, 1], [33, "Wood", 9, 4], [50, "Spencer", 8, 2]]}, true)
	score["away"].merge({"points": 66, "fouls": 8, "timeouts": 1, "players": [[1, "Olson", 18, 3], [5, "Rogers", 16, 2], [15, "Fallon", 13, 4], [32, "Greer", 11, 2], [44, "Cooper", 6, 3]]}, true)
	score.merge({"clock": "1:07", "period": "2nd half", "ball": 1}, true)
	gym.show_data(score)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	var ball := Ball.new()
	gym.add_child(ball)
	ball.freeze = true
	gym.follow(ball)
	ball.position = Vector3(8.4, Ball.RADIUS, 1.0)
	ball.rotation = Vector3(0.5, 0.7, 0.3)
	for i in 40:
		await process_frame
	var hoop := gym.court.baskets[1].global_position
	for shot: Array in [
			["court", Vector3(-3, 7.2, 19.5), Vector3(0, 3.6, -1.0), 62.0], ["above", Vector3(0, 14.6, 0.01), Vector3(0, 0, 0), 72.0],
			["jumbotron", Vector3(-9.5, 4.6, 14.5), Vector3(0, 10.4, 0), 42.0], ["jumbotron_end", Vector3(15.5, 5.0, 4.0), Vector3(0, 10.5, 0), 36.0],
			["basket", hoop + Vector3(-3.6, 2.0, 3.0), hoop + Vector3(0.4, 2.7, 0), 50.0], ["stand", hoop + Vector3(-1.5, 1.9, 5.6), hoop + Vector3(1.6, 1.9, 0), 55.0],
			["ball", ball.position + Vector3(-0.42, 0.2, 0.42), ball.position, 32.0]]:
		gym.scoreboard.visible = shot[0] != "above"
		camera.fov = shot[3]
		camera.look_at_from_position(shot[1], shot[2], Vector3.UP if shot[0] != "above" else Vector3.FORWARD)
		await _keep(folder, shot[0])
	# A shot from the top of the arc.
	var from := Vector3(5.2, 2.2, 1.2)
	ball.throw(from, gym.court.baskets[1].throw_from(from))
	camera.fov = 45.0
	camera.look_at_from_position(hoop + Vector3(-1.7, 2.75, 1.5), hoop + Vector3(0, 2.8, 0))
	var in_net := 0
	for i in 400:
		await physics_frame
		if ball.position.y < 2.95 and Vector2(ball.position.x - hoop.x, ball.position.z).length() < 0.3 and ball.linear_velocity.y < 0.0:
			in_net += 1
			if in_net == 3:
				await _keep(folder, "swish")
				break
	quit()


func _keep(folder: String, name: String) -> void:
	paused = true
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	paused = false
	print("kept ", name)
