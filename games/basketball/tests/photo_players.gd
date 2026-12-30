extends SceneTree
## Takes pictures of players in 3D. It isn't a test.
## godot --path . --script res://tests/photo_players.gd -- <folder> <what: team, heads, sizes, moves, gear, shoes> [team number] [seed]

var _camera: Camera3D
var _league: League


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1600, 900)
	root.msaa_3d = Viewport.MSAA_4X
	var loader := LeagueLoader.new()
	_league = loader.load_league(LeagueLoader.DEFAULT_PACK, int(args[3]) if args.size() > 3 else 5)
	if _league == null:
		print(loader.error)
		quit(1)
		return
	var team := _league.teams[int(args[2]) if args.size() > 2 else 0]
	_build_studio(team)
	match args[1]:
		"team":
			await _line(team.roster.slice(0, 7), team, ["photo_hips", "stand", "photo_carry", "photo_folded", "hold", "ready", "photo_offer"], ["home", "away", "alternate", "home", "away", "alternate", "home"])
			await _look(Vector3(0, 1.25, 7.6), Vector3(0, 1.02, 0), 38.0, args[0], "team")
			await _look(Vector3(0, 1.25, -7.6), Vector3(0, 1.02, 0), 38.0, args[0], "team_back")
			await _look(Vector3(-2.6, 1.5, 3.1), Vector3(-2.1, 1.3, 0), 34.0, args[0], "team_close")
		"grip":
			# How the hands lie on the ball, from two sides.
			for pose: String in ["photo_carry", "photo_offer", "photo_chest"]:
				await _line(team.roster.slice(1, 2), team, [pose], ["home"], 0.0)
				var one: PlayerFigure = get_nodes_in_group("figures")[0]
				for i in 5:
					await process_frame
				var ball := one.ball.global_position
				for side in 2:
					await _look(ball + [Vector3(-0.35, 0.15, 0.95), Vector3(-0.95, -0.10, -0.15)][side], ball, 26.0, args[0], "grip_%s_%d" % [pose, side])
		"heads":
			for row in 3:
				var players: Array[Player] = []
				for i in 6:
					players.append(_league.teams[row * 20 + 3].roster[i])
				await _line(players, _league.teams[row * 20 + 3], ["stand"], ["home", "away", "alternate"])
				var middle := 0.0
				for one: PlayerFigure in get_nodes_in_group("figures"):
					var head := one.skeleton.global_transform * one.skeleton.get_bone_global_pose(one.skeleton.find_bone("head"))
					one.position.y = 1.7 - head.origin.y
					one.position.x *= 0.42
				await _look(Vector3(0, 1.80, 4.2), Vector3(middle, 1.70, 0), 20.0, args[0], "heads_%d" % row)
		"hair":
			var styles: Array = PlayerRandomizer.LOOKS["hair_style"]["options"].slice(1)
			var wish := args[4] if args.size() > 4 else ""
			if wish != "":
				styles = Array(wish.split(","))
			for sheet in ceili(styles.size() / 14.0):
				for one in get_nodes_in_group("figures"):
					one.free()
				for i in 14:
					if sheet * 14 + i >= styles.size():
						break
					var style: String = str(styles[sheet * 14 + i])
					for view in 2:
						var player := team.roster[i % team.roster.size()]
						var curly: bool = PlayerLooks.CURLED.has(style) or PlayerLooks.ROPES.has(style) or style in ["waves", "fade", "caesar"]
						player.looks.merge({"hair_style": style, "skin": 7 + i % 3 if curly else 3, "hair": "black" if curly else "brown", "beard": "clean", "hairline": "low", "lineup": "sharp" if curly else "natural", "complexion": 1,
							"fade": ["none", "mid fade", "low taper", "high fade"][i % 4] if curly else "none", "hair_tips": ["none", "none", "blond", "copper", "none"][i % 5] if curly else "none", "hair_design": "none", "expression": "relaxed", "face": 1 + i}, true)
						player.gear.merge({"headband": "none", "eyewear": "none"}, true)
						var figure := PlayerFigure.new()
						root.add_child(figure)
						figure.add_to_group("figures")
						figure.wear(player, team, "home")
						for part in figure.skeleton.get_children():
							if part is MeshInstance3D and not (part.name in ["Head", "Hair", "Beard"] or str(part.name).begins_with("Gear")):
								part.visible = false
						figure.rotation_degrees.y = 28.0 if view == 0 else -125.0
						figure.hold("stand")
						var head := figure.skeleton.global_transform * figure.skeleton.get_bone_global_pose(figure.skeleton.find_bone("head"))
						figure.position = Vector3((i % 7 - 3) * 0.44 - head.origin.x, 1.7 - i / 7 * 0.94 - view * 0.47 - head.origin.y, -(i / 7 * 2 + view) * 0.9)
				_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				_camera.size = 1.85
				root.size = Vector2i(2000, 1200)
				await _look(Vector3(0, 1.06, 6), Vector3(0, 1.06, 0), 30.0, args[0], "hair_%d" % sheet)
		"sizes":
			var players: Array[Player] = []
			for size: Array in [[68, 160, 72], [72, 200, 76], [76, 195, 80], [80, 170, 90], [81, 289, 86], [84, 240, 88], [90, 340, 96]]:
				var player := PlayerMaker.make(_league, 60, "SF", 2)
				player.height = size[0]
				player.weight = size[1]
				player.wingspan = size[2]
				player.number = 10 + players.size()
				players.append(player)
			await _line(players, team, ["stand"], ["home"])
			await _look(Vector3(0, 1.3, 8.4), Vector3(0, 1.12, 0), 36.0, args[0], "sizes")
			await _line(players, team, ["hold"], ["away"])
			await _look(Vector3(0, 1.3, 8.4), Vector3(0, 1.12, 0), 36.0, args[0], "sizes_hold")
			await _line(players, team, ["dribble"], ["away"], 0.3)
			await _look(Vector3(0, 1.3, 8.4), Vector3(0, 1.12, 0), 36.0, args[0], "sizes_dribble")
		"moves":
			var moves := [["dribble", 0.1], ["run", 0.2], ["drive", 0.4], ["shoot", 0.5], ["dunk", 0.6], ["pass", 0.5], ["defend", 0.1]]
			await _line(team.roster.slice(0, 7), team, moves.map(func(one: Array) -> String: return one[0]), ["home", "away"], 0.0, moves.map(func(one: Array) -> float: return one[1]))
			await _look(Vector3(0, 1.7, 9.4), Vector3(0, 1.1, 0), 28.0, args[0], "moves")
		"gear":
			var sets := [{"headband": "wide", "shooting_sleeve": "long", "sleeve_arm": "shooting arm", "leg_sleeve": "full", "sleeve_leg": "left", "shorts": "short"}, {"headband": "thin", "wristband": "short", "wristband_arm": "both", "shorts": "medium", "knee_pad": "both", "socks": "high"},
				{"eyewear": "goggles", "wristband": "long", "wristband_arm": "left", "elbow_pad": "right", "shorts": "long", "socks": "ankle"}, {"eyewear": "face mask", "undershirt": "tee", "leg_sleeve": "calf", "sleeve_leg": "both", "shorts": "medium"},
				{"undershirt": "long sleeve", "undershirt_color": "black", "finger_tape": "both", "leg_sleeve": "three-quarter", "leg_sleeve_color": "black", "sleeve_leg": "both", "shorts": "short"}, {"headband": "medium", "shooting_sleeve": "medium", "sleeve_arm": "both arms", "finger_tape": "left", "ankle_brace": "both", "socks": "ankle"},
				{"shooting_sleeve": "short", "sleeve_arm": "other arm", "wristband": "medium", "wristband_arm": "right", "leg_sleeve": "knee", "sleeve_leg": "right"}]
			var players: Array[Player] = []
			for i in sets.size():
				var player := team.roster[i]
				for key: String in ["headband", "eyewear", "shooting_sleeve", "wristband", "elbow_pad", "knee_pad", "finger_tape", "leg_sleeve", "ankle_brace", "undershirt"]:
					player.gear[key] = "none"
				player.gear.merge(sets[i], true)
				players.append(player)
			await _line(players, team, ["photo_hips", "ready", "stand"], ["home", "away"])
			await _look(Vector3(-1.6, 1.25, 5.0), Vector3(-1.6, 1.02, 0), 38.0, args[0], "gear_a")
			await _look(Vector3(1.7, 1.25, 5.0), Vector3(1.7, 1.02, 0), 38.0, args[0], "gear_b")
		"shoes":
			var shown := 0
			for team_now: Team in _one_of_each():
				for one in get_nodes_in_group("figures"):
					one.free()
				var players: Array[Player] = []
				for i in 4:
					team_now.roster[i].gear.merge({"shoe": i, "shoe_color": ["white", "team", "black", "bright"][i], "socks": ["crew", "ankle", "crew", "high"][i], "leg_sleeve": "none", "ankle_brace": "none"}, true)
					players.append(team_now.roster[i])
				await _line(players, team_now, ["stand"], ["home"], 0.0, [], 0.55, 52.0)
				await _look(Vector3(0, 0.45, 2.4), Vector3(0, 0.16, 0), 22.0, args[0], "shoes_%s" % team_now.brand)
				shown += 1
		"uniforms":
			# Eight sheets of forty schools. The third argument is which half to do, the fifth the uniform.
			var which := str(args[4]) if args.size() > 4 else "home"
			for sheet in range(int(args[2]) * 4, int(args[2]) * 4 + 4):
				for one in get_nodes_in_group("figures"):
					one.free()
				for i in 40:
					var team_now := _league.teams[sheet * 40 + i]
					var figure := PlayerFigure.new()
					root.add_child(figure)
					figure.add_to_group("figures")
					var man := team_now.roster[i % 5]
					man.height = 78
					man.wingspan = 82
					man.weight = 205
					figure.wear(man, team_now, which)
					figure.position = Vector3((i % 10 - 4.5) * 0.92, 3.0 + (3 - i / 10) * 2.12, 0)
					figure.hold("stand")
				_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				_camera.size = 8.7
				root.size = Vector2i(1500, 1400)
				await _look(Vector3(0, 7.25, 8), Vector3(0, 7.25, 0), 30.0, args[0], "uniforms_%s_%d" % [which, sheet])
	quit()


func _one_of_each() -> Array[Team]:
	var found := {}
	for team in _league.teams:
		if not found.has(team.brand):
			found[team.brand] = team
	var teams: Array[Team] = []
	teams.assign(found.values())
	return teams


func _build_studio(team: Team) -> void:
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.16, 0.18, 0.22)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.75, 0.80, 0.9)
	air.environment.ambient_light_energy = 0.45
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(air)
	for light: Array in [[Vector3(-42, 28, 0), 1.0, true], [Vector3(-25, -60, 0), 0.4, false], [Vector3(-30, 180, 0), 0.7, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		sun.shadow_enabled = light[2]
		sun.directional_shadow_max_distance = 20.0
		sun.shadow_normal_bias = 3.0
		root.add_child(sun)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	floor.mesh = plane
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.50, 0.36, 0.22)
	wood.roughness = 0.9
	wood.metallic_specular = 0.1
	floor.material_override = wood
	root.add_child(floor)
	_camera = Camera3D.new()
	root.add_child(_camera)
	_camera.current = true


func _line(players: Array, team: Team, moves: Array, kits: Array, at := 0.0, times := [], gap := 1.02, turn := 0.0) -> void:
	for one in get_nodes_in_group("figures"):
		one.free()
	for i in players.size():
		var figure := PlayerFigure.new()
		root.add_child(figure)
		figure.add_to_group("figures")
		var started := Time.get_ticks_usec()
		figure.wear(players[i], team, kits[i % kits.size()])
		if i == 1:
			print("dressing took %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
		figure.position.x = (i - (players.size() - 1) / 2.0) * gap
		figure.rotation_degrees.y = turn
		figure.hold(moves[i % moves.size()], times[i] if times.size() > i else at)
	for i in 6:
		await process_frame


func _look(from: Vector3, to: Vector3, wide: float, folder: String, name: String) -> void:
	_camera.fov = wide
	_camera.look_at_from_position(from, to)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	print("kept ", name)
