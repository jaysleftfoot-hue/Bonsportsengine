extends SceneTree
## A scratch demo of BodyImpact for looking at, not for checking: one player glides along and is hit as real collisions in
## the game hit him, from a light bump to a hit that puts him on the ice. Nothing here is the game: the player is moved the
## way the game would move him (his speed changes by the knock, and he slides when he is down). Needs a window:
##   godot --path . --fixed-fps 60 --resolution 1280x720 --script res://tests/rig_hits_film.gd -- <folder> [scene number]
## Writes every second frame as a picture (30 a second) and prints what each hit did to him.

## What is shown: a title, his change of speed in m/s (x to his left, y to his front), how high it lands as a share of his
## shoulder height, which way he goes down ("" if he stays up), and where the camera stands (his "front" or his "side").
const SCENES: Array = [
	["A light bump: 1.3 m/s", Vector2(-1.3, 0.0), 1.0, "", "front"],
	["A solid check: 2.6 m/s", Vector2(-2.6, 0.3), 1.0, "", "front"],
	["A heavy hit he rides out: 4.2 m/s", Vector2(-4.1, 0.9), 1.0, "", "front"],
	["Hit from the front at 3.4 m/s", Vector2(0.4, -3.4), 0.95, "", "side"],
	["A big hit in open ice: 5.2 m/s, and down", Vector2(-0.8, -5.1), 1.0, "back", "side"],
	["Run over from behind: 4.8 m/s, and down on his front", Vector2(0.5, 4.8), 0.9, "front", "side"],
	["Taken out from the side: 5.0 m/s, and down", Vector2(-5.0, 0.4), 0.8, "side", "front"],
]
const BEFORE := 0.8
const AFTER := 2.7
const DOWN_FOR := 1.5
const GLIDE := 2.5

var _figure: SkaterFigure
var _label: Label
## Where the places that are measured were when he was last drawn, in the skeleton's space, and his hips in the world.
var _seen := {}
var _hips := Vector3.ZERO


func _note() -> void:
	var rig := RigData.of("skater")
	for point: String in ["shoulder_L", "shoulder_R", "head_top", "middle"]:
		_seen[point] = rig.at(_figure._skeleton, point)
	_hips = _figure._skeleton.global_transform * (_seen["middle"] as Vector3)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var arguments := OS.get_cmdline_user_args()
	var folder: String = arguments[0]
	_stage()
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var team := league.teams[0]
	var prints := JerseyPrints.new()
	root.add_child(prints)
	_figure = SkaterFigure.new()
	_figure.setup(team, true, false, prints)
	root.add_child(_figure)
	var player: Player = team.roster[0]
	_figure.become(player)
	_figure._footing.grip = 1.0
	_figure.impact.weight = Contact.weight(player)
	_figure.posed.connect(_note)
	var build := RigData.of("skater").build(player)
	print("PLAYER %d cm, %.0f kg in his gear, shoulders %.2f m up in his stance" % [int(player.looks["height"]), Contact.weight(player), float(build["shoulders"])])
	var frame := 0
	var only := int(arguments[1]) if arguments.size() > 1 else -1
	for number in SCENES.size():
		if only >= 0 and number != only:
			continue
		frame = await _play(SCENES[number], float(build["shoulders"]), folder, frame)
	quit()


func _play(scene: Array, shoulders: float, folder: String, frame: int) -> int:
	var impact := _figure.impact
	var skeleton := _figure._skeleton
	var rig := RigData.of("skater")
	impact.still()
	_figure.position = Vector3.ZERO
	_label.text = scene[0]
	# He faces -z in the world and his left is -x.
	var change := Vector2(-(scene[1] as Vector2).x, -(scene[1] as Vector2).y)
	var speed := Vector3(0, 0, -GLIDE)
	var time := -BEFORE
	var hit := false
	var is_up := true
	var calm := {}
	var most := {"shoulder": 0.0, "head": 0.0, "lean": 0.0, "reel": 0.0, "low": INF, "over": 0.0}
	var tick := 0
	while time < AFTER + (DOWN_FOR + 1.4 if scene[3] != "" else 0.0):
		if time >= 0.0 and not hit:
			hit = true
			for point: String in ["shoulder_L", "shoulder_R", "head_top"]:
				calm[point] = _seen[point]
			impact.knock(change, shoulders * float(scene[2]))
			speed += Vector3(change.x, 0, change.y)
			if scene[3] != "":
				impact.go_down(change)
				is_up = false
		if not is_up and time > DOWN_FOR:
			impact.get_up()
			is_up = true
		# As the game moves him: on at his new speed, and slowing on the ice once he is down.
		if hit and (scene[3] != "" or time > 0.5):
			speed = speed.move_toward(Vector3.ZERO if scene[3] != "" else Vector3(0, 0, -GLIDE), (Contact.SLIDE_SLOWING if scene[3] != "" else 3.0) / 60.0)
		_figure.position += speed / 60.0
		impact.advance(1.0 / 60.0)
		_figure._tree.advance(0.0)
		# A change in the pose makes the skeleton work everything out again.
		skeleton.set_bone_pose_position(0, skeleton.get_bone_pose_position(0))
		var middle := Vector3(_hips.x, 0.9, _hips.z) if time > -BEFORE + 0.05 else _figure.position + Vector3(0, 0.9, 0)
		var from := Vector3(0.0, 0.6, -5.0) if scene[4] == "front" else Vector3(5.0, 0.6, 0.0)
		var camera := root.get_camera_3d()
		var looks := camera.position.lerp(middle + from, 1.0 if time <= -BEFORE + 0.05 else 0.3)
		camera.position = looks
		camera.look_at(Vector3(looks.x - from.x, 0.9, looks.z - from.z))
		await process_frame
		if hit:
			most["shoulder"] = maxf(most["shoulder"], maxf((_seen["shoulder_L"] as Vector3).distance_to(calm["shoulder_L"]), (_seen["shoulder_R"] as Vector3).distance_to(calm["shoulder_R"])))
			most["head"] = maxf(most["head"], (_seen["head_top"] as Vector3).distance_to(calm["head_top"]))
			var back: Vector3 = (_seen["head_top"] as Vector3) - (_seen["middle"] as Vector3)
			most["lean"] = maxf(most["lean"], rad_to_deg(back.angle_to(Vector3.UP)))
			most["reel"] = maxf(most["reel"], impact.reeling())
			most["low"] = minf(most["low"], (_seen["head_top"] as Vector3).y)
			most["over"] = maxf(most["over"], _past_limits(skeleton, rig))
		if tick % 2 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/f%04d.png" % [folder, frame])
			frame += 1
		tick += 1
		time += 1.0 / 60.0
	print("SCENE %s: shoulder moved %.0f cm on him, head %.0f cm, leaned %.0f degrees at most, reeling %.2f, steps %d, head as low as %.2f m, joints past their limits by %.1f degrees"
			% [scene[0], most["shoulder"] * 100.0, most["head"] * 100.0, most["lean"], most["reel"], impact.steps(), most["low"], most["over"]])
	return frame


## How far the worst of the joints a blow turns is past what it can do, in degrees, next to the animation's own pose.
func _past_limits(skeleton: Skeleton3D, rig: RigData) -> float:
	var worst := 0.0
	var impact := _figure.impact
	for i in impact._bones.size():
		worst = maxf(worst, rad_to_deg(impact._turn[i].length() - impact._most[i]))
	return worst


func _stage() -> void:
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.20, 0.23, 0.29)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	sky.environment.ambient_light_energy = 0.7
	root.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 145, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ice := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(120, 120)
	ice.mesh = sheet
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.86, 0.9, 0.94)
	ice.material_override = white
	root.add_child(ice)
	# Lines a metre apart, so that it shows how he moves over the ice.
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.62, 0.70, 0.80)
	for i in range(-40, 41):
		for across in 2:
			var line := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(80, 0.002, 0.03) if across == 0 else Vector3(0.03, 0.002, 80)
			line.mesh = box
			line.material_override = grey
			line.position = Vector3(0, 0.001, i) if across == 0 else Vector3(i, 0.001, 0)
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(line)
	var camera := Camera3D.new()
	camera.fov = 30
	root.add_child(camera)
	camera.current = true
	var layer := CanvasLayer.new()
	root.add_child(layer)
	_label = Label.new()
	_label.position = Vector2(40, 30)
	_label.add_theme_font_size_override("font_size", 34)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
