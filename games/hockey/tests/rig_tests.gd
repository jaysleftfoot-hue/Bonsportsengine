extends "res://tests/test_base.gd"
## Checks the player skeletons and what the models say about themselves (assets/hockey/pro/players/rig.json), that mixes of clips keep
## the stick on the ice and in both hands, and that a blow on a body shows the way physics says. Run from the project folder:
##   godot --headless --path . --script res://tests/rig_tests.gd
## Add `-- data`, `build`, `mixes` or `impact` for one part. tests/rig_scan.gd checks the clips themselves.

const MODELS: Array[String] = ["skater", "goalie", "official"]
const HINGES: Array[String] = ["forearm_L", "forearm_R", "shin_L", "shin_R"]
## A few clips fold an elbow or a knee a little further than a real one goes (the top arm at a faceoff, the knees in a fall).
const OVER_FOLDED := 0.26
## Where the game had the steel and the blade written out before the models said so themselves.
const OLD_STEEL: Array[Vector3] = [Vector3(0.125, 0.007, 0.190), Vector3(0.125, 0.0, 0.160), Vector3(0.125, 0.0, -0.075), Vector3(0.125, 0.006, -0.098)]
const OLD_BLADE: Array[Vector3] = [Vector3(0, -0.995, 0.928), Vector3(-0.003, -0.995, 1.073), Vector3(-0.018, -0.986, 1.178)]
const MIXES: Array = [["ready", "draw"], ["ready", "lined_up"], ["skate", "draw"], ["cruise", "skate"], ["glide", "draw"], ["ready", "battle"]]

var _seen := {}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "data" in only:
		_test_data()
	if only.is_empty() or "build" in only:
		await _test_builds()
	if only.is_empty() or "mixes" in only:
		await _test_mixes()
	if only.is_empty() or "impact" in only:
		await _test_impact()
	_finish()


func _test_data() -> void:
	print("What the models say about themselves")
	for model in MODELS:
		var rig := RigData.of(model)
		var scene: Node = (load("res://assets/hockey/pro/players/%s.glb" % model) as PackedScene).instantiate()
		var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		var off := 0.0
		for point in rig.points():
			var bone := skeleton.find_bone(rig.bone_of(point))
			off = maxf(off, INF if bone < 0 else (skeleton.get_bone_global_rest(bone) * rig.local(point)).distance_to(rig.on_model(point)))
		_check(off < 0.001, "  %s: all %d named places are where the skeleton has them (%.2f mm off at most)" % [model, rig.points().size(), off * 1000.0])
		var missing := 0
		for bone: String in rig.bones():
			var index := skeleton.find_bone(bone)
			var parent := skeleton.get_bone_parent(index) if index >= 0 else -1
			if index < 0 or (skeleton.get_bone_name(parent) if parent >= 0 else "") != rig.bones()[bone]["parent"]:
				missing += 1
		_check(missing == 0 and rig.bones().size() == skeleton.get_bone_count(), "  %s: the %d bones and their parents are the skeleton's" % [model, skeleton.get_bone_count()])
		var total := 0.0
		var sized := 0
		for part: String in rig.parts():
			var one: Dictionary = rig.parts()[part]
			total += float(one.get("mass", 0.0))
			sized += 1 if float(one["radius"]) > 0.005 and float(one["radius"]) < 0.4 and skeleton.find_bone(one["bone"]) >= 0 else 0
		_check(absf(total - 1.0) < 0.002 and sized == rig.parts().size(), "  %s: %d parts with a size each, and their weights add up to the whole player (%.3f)" % [model, sized, total])
		# Elbows and knees are hinges: in every key of every clip they turn about their own X, the way that folds them, and
		# never further than they can.
		var crooked := 0.0
		var least := INF
		var most := -INF
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			for hinge: String in HINGES.slice(0, 2 if model == "goalie" else 4):
				var track := animation.find_track(NodePath("%s:%s" % [str(animation.track_get_path(0)).get_slice(":", 0), hinge]), Animation.TYPE_ROTATION_3D)
				var rest := skeleton.get_bone_rest(skeleton.find_bone(hinge)).basis.get_rotation_quaternion()
				for key in animation.track_get_key_count(track):
					var turn: Quaternion = rest.inverse() * (animation.track_get_key_value(track, key) as Quaternion)
					var angle := 2.0 * atan2(turn.x, turn.w)
					crooked = maxf(crooked, Vector2(turn.y, turn.z).length())
					least = minf(least, angle)
					most = maxf(most, angle)
		var limit := rig.limit("shin_L", "x")
		_check(crooked < 0.01 and least > -0.02 and most < limit.y + OVER_FOLDED, "  %s: %s only fold about their own X, the right way, from %.0f to %.0f degrees in all %d clips (they are said to go to %.0f)" % [model, "elbows" if model == "goalie" else "elbows and knees", rad_to_deg(least), rad_to_deg(most), player.get_animation_list().size(), rad_to_deg(limit.y)])
		var same := rig.clips().size() == player.get_animation_list().size()
		var lowest := INF
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			same = same and rig.clips().has(clip) and absf(float(rig.clips()[clip]["seconds"]) - animation.length) < 0.02
			var track := animation.find_track(NodePath("%s:stick_target" % str(animation.track_get_path(0)).get_slice(":", 0)), Animation.TYPE_POSITION_3D)
			for key in animation.track_get_key_count(track) if track >= 0 else 0:
				lowest = minf(lowest, (animation.track_get_key_value(track, key) as Vector3).y)
		_check(same, "  %s: the clips listed are the ones in the model, with their lengths" % model)
		_check(lowest > -0.0005, "  %s: every clip says where it wants the blade, never under the ice (lowest %.3f m)" % [model, lowest])
		if model != "official":
			var footing := SkaterFigure.Footing.new(skeleton, model == "goalie")
			var steel := 0.0
			for i in 4:
				steel = maxf(steel, (skeleton.get_bone_global_rest(footing.legs[0][2]) * footing._steel[0][i]).distance_to(OLD_STEEL[i]))
			var blade := 0.0
			for i in footing._blade.size():
				blade = maxf(blade, absf((skeleton.get_bone_global_rest(footing._stick) * footing._blade[i]).y - OLD_BLADE[i].y))
			_check(steel < 0.001 and blade < 0.002, "  %s: the skates' steel and the blade's edge are where the game had them written out (%.1f and %.1f mm off)" % [model, steel * 1000.0, blade * 1000.0])
			footing.free()
		scene.free()


## Half of one clip and half of another, with the game's own corrections on top.
## A copy of a player with another build.
func _built(player: Player, height: float, weight: float, shoulders: float, legs: float) -> Player:
	var made := Player.from_dict(player.to_dict())
	made.looks["height"] = height
	made.looks["weight"] = weight
	made.looks["shoulders"] = shoulders
	made.looks["legs"] = legs
	made.age = 27
	return made


func _test_builds() -> void:
	print("The build of one player")
	var rig := RigData.of("skater")
	var base := rig.body()
	_check(float(base["shoulder_width"]) > 0.45 and float(base["shoulder_width"]) < 0.70 and float(base["shoulder_depth"]) > 0.22 and float(base["shoulder_depth"]) < 0.42
			and float(base["hip_width"]) > 0.32 and float(base["hip_width"]) < 0.55,
			"  the model's padded body is %.0f cm across the shoulders and %.0f deep, and %.0f across the hips" % [float(base["shoulder_width"]) * 100.0, float(base["shoulder_depth"]) * 100.0, float(base["hip_width"]) * 100.0])
	for model in MODELS:
		var shares := 0.0
		var body := RigData.of(model).body()
		for group: String in body["ready"]["weight"]:
			shares += float(body["ready"]["weight"][group]["share"])
		_check(absf(shares - 1.0) < 0.002 and float(body["ready"]["centre_of_mass"]) < float(body["upright"]["centre_of_mass"]) and float(body["ready"]["centre_of_mass"]) > float(body["ready"]["knees"]),
				"  %s: trunk, arms and legs are the whole of him, and his weight sits lower in his stance (%.2f m) than standing (%.2f m)" % [model, float(body["ready"]["centre_of_mass"]), float(body["upright"]["centre_of_mass"])])
	var league := _new_league()
	var team := league.teams[0]
	var someone: Player = team.roster[0]
	var usual := _built(someone, BodyShape.MODEL_HEIGHT, BodyShape.MODEL_BUILD * pow(BodyShape.MODEL_HEIGHT / 100.0, 2.0), 50, 50)
	var same := rig.build(usual)
	var off := 0.0
	for key: String in ["shoulder_width", "shoulder_depth", "hip_width"]:
		off = maxf(off, absf(float(same[key]) - float(base[key])))
	for key: String in ["shoulders", "hips", "knees", "head_top"]:
		off = maxf(off, absf(float(same[key]) - float(base["ready"][key])))
	# His arms are longer than the model's, so his stick gets a little further.
	var further := float(same["blade_reach"]) - float(base["ready"]["blade_reach"])
	_check(absf(further) < 0.05 and absf(float(same["centre_of_mass"]) - float(base["ready"]["centre_of_mass"])) < 0.01, "  with longer arms: his blade %.0f mm from the model's" % (further * 1000.0))
	_check(off < 0.001, "  a player of the model's own size gets the model's numbers (%.1f mm off at most)" % (off * 1000.0))
	_check(absf(float(same["weight"]) - Contact.weight(usual)) < 0.001 and absf(float(same["trunk"]) + float(same["arms"]) + float(same["legs"]) - float(same["weight"])) < 0.2,
			"  he weighs what body contact says (%.1f kg): trunk %.1f, arms %.1f, legs %.1f" % [float(same["weight"]), float(same["trunk"]), float(same["arms"]), float(same["legs"])])
	var small := rig.build(_built(someone, 170, 72, 50, 50))
	var big := rig.build(_built(someone, 203, 112, 50, 50))
	var grows := true
	for key: String in ["shoulders", "hips", "knees", "head_top", "centre_of_mass", "blade_reach", "blade_reach_most", "weight"]:
		grows = grows and float(small[key]) < float(same[key]) and float(same[key]) < float(big[key])
	_check(grows, "  a taller, heavier player is higher everywhere and reaches further: shoulders %.2f, %.2f and %.2f m, weight at %.2f, %.2f and %.2f m, blade at most %.2f, %.2f and %.2f m away"
			% [float(small["shoulders"]), float(same["shoulders"]), float(big["shoulders"]), float(small["centre_of_mass"]), float(same["centre_of_mass"]), float(big["centre_of_mass"]),
			float(small["blade_reach_most"]), float(same["blade_reach_most"]), float(big["blade_reach_most"])])
	var lean := rig.build(_built(someone, 186, 78, 50, 50))
	var heavy := rig.build(_built(someone, 186, 106, 50, 50))
	_check(float(heavy["shoulder_depth"]) > float(lean["shoulder_depth"]) + 0.01 and float(heavy["hip_width"]) > float(lean["hip_width"]) + 0.01 and absf(float(heavy["hips"]) - float(lean["hips"])) < 0.001,
			"  a heavy one of the same height is thicker, not taller: %.0f against %.0f cm deep at the chest, %.0f against %.0f across the hips"
			% [float(heavy["shoulder_depth"]) * 100.0, float(lean["shoulder_depth"]) * 100.0, float(heavy["hip_width"]) * 100.0, float(lean["hip_width"]) * 100.0])
	var narrow := rig.build(_built(someone, 186, 90, 0, 50))
	var wide := rig.build(_built(someone, 186, 90, 100, 50))
	var short_legs := rig.build(_built(someone, 186, 90, 50, 0))
	var long_legs := rig.build(_built(someone, 186, 90, 50, 100))
	_check(float(wide["shoulder_width"]) > float(narrow["shoulder_width"]) + 0.05 and float(long_legs["hips"]) > float(short_legs["hips"]) + 0.03
			and absf(float(long_legs["head_top"]) - float(short_legs["head_top"])) < 0.02,
			"  shoulders and legs count: %.0f to %.0f cm across, hips %.2f to %.2f m up for the same height" % [float(narrow["shoulder_width"]) * 100.0, float(wide["shoulder_width"]) * 100.0, float(short_legs["hips"]), float(long_legs["hips"])])
	var standing := rig.build(usual, "upright")
	_check(float(standing["shoulders"]) > float(same["shoulders"]) + 0.1 and float(standing["head_top"]) > 1.9, "  standing straight he is taller than in his stance (shoulders %.2f against %.2f m)" % [float(standing["shoulders"]), float(same["shoulders"])])
	var bends: Dictionary = same["bends"]
	_check(float(bends["trunk"]["forward"]) > float(bends["trunk"]["back"]) and float(bends["knees"]["back"]) == 0.0 and float(bends["hips"]["forward"]) > 90.0 and float(bends["trunk"]["twist"]) > 20.0,
			"  how far he bends: trunk %s, hips %s, knees %s" % [bends["trunk"], bends["hips"], bends["knees"]])
	# Against the figures the game draws, in their stance.
	var prints := JerseyPrints.new()
	root.add_child(prints)
	for build: Array in [[170, 72, 50, 50], [186, 90, 50, 50], [203, 112, 50, 50], [190, 95, 100, 0], [180, 80, 0, 100]]:
		var player := _built(someone, build[0], build[1], build[2], build[3])
		var figure := SkaterFigure.new()
		figure.setup(team, true, false, prints)
		root.add_child(figure)
		figure.become(player)
		figure._footing.grip = 1.0
		for i in 4:
			figure._skeleton.set_bone_pose_position(0, figure._skeleton.get_bone_pose_position(0))
			await process_frame
		var skeleton := figure._skeleton
		var seen := {}
		for point: String in ["shoulder", "hip", "knee"]:
			seen[point] = ((skeleton.global_transform * rig.at(skeleton, point + "_L")).y + (skeleton.global_transform * rig.at(skeleton, point + "_R")).y) / 2.0
		var across := (skeleton.global_transform * rig.at(skeleton, "shoulder_L")).distance_to(skeleton.global_transform * rig.at(skeleton, "shoulder_R"))
		var blade := skeleton.global_transform * rig.at(skeleton, "blade_mid") - (skeleton.global_transform * rig.at(skeleton, "hip_L") + skeleton.global_transform * rig.at(skeleton, "hip_R")) / 2.0
		var says := rig.build(player)
		var joints := float(says["shoulder_width"]) - 2.0 * float(rig.parts()["upper_arm_L"]["radius"]) * BodyShape.new(player).even * (1.0 + BodyShape.THICKER["upper"].x * BodyShape.new(player).heavy)
		var worst := maxf(maxf(absf(float(seen["shoulder"]) - float(says["shoulders"])), absf(float(seen["hip"]) - float(says["hips"]))), absf(float(seen["knee"]) - float(says["knees"])))
		_check(worst < 0.03 and absf(across - joints) < 0.02 and absf(Vector2(blade.x, blade.z).length() - float(says["blade_reach"])) < 0.05,
				"  %d cm, %d kg, shoulders %d, legs %d: the figure has his shoulders, hips and knees within %.0f mm of what is said (%.2f, %.2f, %.2f m), his shoulder joints %.0f mm and his blade %.0f mm (it is %.2f m away)"
				% [build[0], build[1], build[2], build[3], worst * 1000.0, float(says["shoulders"]), float(says["hips"]), float(says["knees"]), absf(across - joints) * 1000.0, absf(Vector2(blade.x, blade.z).length() - float(says["blade_reach"])) * 1000.0, Vector2(blade.x, blade.z).length()])
		figure.free()
	prints.free()


func _test_mixes() -> void:
	print("Mixed clips")
	var scene: Node = (load("res://assets/hockey/pro/players/skater.glb") as PackedScene).instantiate()
	root.add_child(scene)
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var footing := SkaterFigure.Footing.new(skeleton, false)
	skeleton.add_child(footing)
	footing.grip = 1.0
	# As the game rests the skeleton: in the ready stance, see SkaterFigure._rest_ready().
	var stance := player.get_animation("ready")
	var turns := SkaterFigure._middle_turns(player, stance)
	for track in stance.get_track_count():
		var bone := skeleton.find_bone(stance.track_get_path(track).get_concatenated_subnames())
		var rest := skeleton.get_bone_rest(bone)
		if stance.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			rest.basis = Basis(turns.get(stance.track_get_path(track), stance.rotation_track_interpolate(track, 0.0)))
		elif stance.track_get_type(track) == Animation.TYPE_POSITION_3D:
			rest.origin = stance.position_track_interpolate(track, 0.0)
		skeleton.set_bone_rest(bone, rest)
	for mix: Array in MIXES:
		var graph := AnimationNodeBlendTree.new()
		for i in 2:
			var clip := AnimationNodeAnimation.new()
			clip.animation = mix[i]
			graph.add_node("c%d" % i, clip)
		graph.add_node("mix", AnimationNodeBlend2.new())
		graph.connect_node("mix", 0, "c0")
		graph.connect_node("mix", 1, "c1")
		graph.connect_node("output", 0, "mix")
		var tree := AnimationTree.new()
		tree.tree_root = graph
		scene.add_child(tree)
		tree.anim_player = tree.get_path_to(player)
		tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		tree.active = true
		_seen = {"high": 0.0, "low": 0.0, "top": 0.0, "hand": 0.0, "n": 0}
		var watch := _watch_stick.bind(skeleton, footing)
		footing.modification_processed.connect(watch)
		for share: float in [0.25, 0.5, 0.75]:
			tree.set("parameters/mix/blend_amount", share)
			for step in 6:
				tree.advance(0.137)
				await process_frame
		footing.modification_processed.disconnect(watch)
		_check(int(_seen["n"]) >= 18 and float(_seen["high"]) < 0.015 and float(_seen["low"]) > -0.004 and float(_seen["top"]) < 0.03 and float(_seen["hand"]) < 0.015,
				"  %s mixed with %s: the blade stays on the ice (%.0f to %.0f mm) and the stick in both hands (%.0f and %.0f mm off it)" % [mix[0], mix[1], float(_seen["low"]) * 1000.0, float(_seen["high"]) * 1000.0, float(_seen["top"]) * 1000.0, float(_seen["hand"]) * 1000.0])
		tree.free()
	scene.free()


func _watch_stick(skeleton: Skeleton3D, footing: SkaterFigure.Footing) -> void:
	var stick := skeleton.get_bone_global_pose(footing._stick)
	var height := footing.blade_height(stick)
	_seen["high"] = maxf(_seen["high"], height)
	_seen["low"] = minf(_seen["low"], height)
	var along := (stick * footing._blade[0] - stick.origin).normalized()
	for hand in 2:
		var fist: Vector3 = skeleton.get_bone_global_pose([footing._top_arm, footing._arm][hand][2]) * Vector3(0, SkaterFigure.Footing.FIST, 0) - stick.origin
		_seen[["top", "hand"][hand]] = maxf(_seen[["top", "hand"][hand]], (fist - along * fist.dot(along)).length())
	_seen["n"] += 1


## Where the places a blow shows in are, as the figure was last drawn.
func _note(figure: SkaterFigure) -> void:
	var skeleton := figure._skeleton
	var rig := RigData.of("skater")
	# In the world, where he faces -z and +x is his right.
	for point: String in ["shoulder_L", "shoulder_R", "head_top", "middle", "ankle_L", "ankle_R", "chest_front", "wrist_L"]:
		_seen[point] = skeleton.global_transform * rig.at(skeleton, point)
	_seen["blade"] = figure._footing.blade_height(skeleton.get_bone_global_pose(figure._footing._stick))
	_seen["head_turn"] = skeleton.get_bone_global_pose(skeleton.find_bone("head")).basis.get_rotation_quaternion()
	_seen["chest_turn"] = skeleton.get_bone_global_pose(skeleton.find_bone("chest")).basis.get_rotation_quaternion()
	_seen["n"] = int(_seen.get("n", 0)) + 1


## Lets the blow work for a while and returns what the body looked like at the end, or when `point` was furthest from
## where it started if one is named.
func _after(figure: SkaterFigure, seconds: float, point := "", from := {}) -> Dictionary:
	var best := {}
	var left := seconds
	while left > 0.0:
		figure.impact.advance(1.0 / 60.0)
		# A change in the pose makes the skeleton work everything out again.
		figure._skeleton.set_bone_pose_position(0, figure._skeleton.get_bone_pose_position(0))
		await process_frame
		left -= 1.0 / 60.0
		if point != "" and (best.is_empty() or (_seen[point] as Vector3).distance_to(from[point]) > (best[point] as Vector3).distance_to(from[point])):
			best = _seen.duplicate()
	return _seen.duplicate() if point == "" else best


func _test_impact() -> void:
	print("Blows on a body")
	var league := _new_league()
	var team := league.teams[0]
	var prints := JerseyPrints.new()
	root.add_child(prints)
	var figure := SkaterFigure.new()
	figure.setup(team, true, false, prints)
	root.add_child(figure)
	figure.become(team.roster[0])
	figure._footing.grip = 1.0
	figure.posed.connect(_note.bind(figure))
	var impact := figure.impact
	_check(not impact.active, "  nothing is worked out for a player nobody has touched")
	var calm: Dictionary = await _after(figure, 0.1)
	# A shoulder driven back: 300 N·s is a 90 kg man losing 3.3 m/s on him. The figure faces -z in the world, so +z is back.
	var back := Vector3(0, 0, 300)
	impact.strike("upper_arm_L", back)
	await _after(figure, 0.15)
	var reels := impact.reeling()
	await _after(figure, 3.0)
	impact.strike("upper_arm_L", back)
	var hit: Dictionary = await _after(figure, 0.5, "shoulder_L", calm)
	var gone: Vector3 = (hit["shoulder_L"] as Vector3) - (calm["shoulder_L"] as Vector3)
	var other: Vector3 = (hit["shoulder_R"] as Vector3) - (calm["shoulder_R"] as Vector3)
	_check(gone.z > 0.06 and gone.z < 0.6, "  a blow on the left shoulder drives it back (%.0f cm)" % (gone.z * 100.0))
	_check(gone.z > other.z + 0.03, "  and turns his body: the other shoulder goes less far (%.0f cm)" % (other.z * 100.0))
	# The game moves him on at his new speed at once, so on him his skates are left behind: the other way.
	var feet: Vector3 = ((hit["ankle_L"] as Vector3) - (calm["ankle_L"] as Vector3) + (hit["ankle_R"] as Vector3) - (calm["ankle_R"] as Vector3)) / 2.0
	_check(feet.z < -0.08 and feet.z > -0.5 and absf(feet.y) < 0.09, "  his skates are left behind (%.0f cm the other way) and stay on the ice" % (-feet.z * 100.0))
	# The stick goes where his hands go, so a hard blow lifts it a little.
	_check(float(hit["blade"]) > -0.003 and float(hit["blade"]) < 0.12, "  and his blade stays near the ice (%.0f mm)" % (float(hit["blade"]) * 1000.0))
	_check(reels > 0.1 and reels < 1.0, "  he is reeling, but has not lost his feet (%.2f of the way)" % reels)
	var later: Dictionary = await _after(figure, 3.0)
	var left := 0.0
	for point: String in ["shoulder_L", "head_top", "middle", "wrist_L"]:
		left = maxf(left, (later[point] as Vector3).distance_to(calm[point]))
	_check(left < 0.004 and not impact.active, "  three seconds later he is back as he was, and nothing is worked out any more (%.1f mm off)" % (left * 1000.0))

	# The head is left behind by a blow on the chest, and whips after it.
	impact.strike("chest", back)
	var early: Dictionary = await _after(figure, 0.07)
	var chest_turn: Quaternion = (early["chest_turn"] as Quaternion) * (calm["chest_turn"] as Quaternion).inverse()
	var head_turn: Quaternion = (early["head_turn"] as Quaternion) * (calm["head_turn"] as Quaternion).inverse()
	_check(chest_turn.get_angle() > 0.03 and head_turn.get_angle() < chest_turn.get_angle() * 0.8, "  hit in the chest, his head stays behind at first: the chest has turned %.1f degrees and the head %.1f" % [rad_to_deg(chest_turn.get_angle()), rad_to_deg(head_turn.get_angle())])
	await _after(figure, 3.0)

	# Harder blows, lighter men and higher hits move him more.
	var reach := {}
	for trial: Array in [["soft", "chest", 150.0, 92.0], ["hard", "chest", 300.0, 92.0], ["heavy", "chest", 300.0, 112.0], ["light", "chest", 300.0, 76.0], ["low", "pelvis", 300.0, 92.0], ["high", "head", 300.0, 92.0]]:
		impact.weight = trial[3]
		impact.strike(trial[1], Vector3(0, 0, trial[2]))
		var worst: Dictionary = await _after(figure, 0.6, "head_top", calm)
		reach[trial[0]] = (worst["head_top"] as Vector3).distance_to(calm["head_top"])
		await _after(figure, 3.0)
	impact.weight = BodyImpact.WEIGHT
	_check(reach["hard"] > reach["soft"] * 1.5, "  twice as hard a blow throws his head further: %.0f cm against %.0f" % [reach["hard"] * 100.0, reach["soft"] * 100.0])
	_check(reach["light"] > reach["hard"] * 1.08 and reach["heavy"] < reach["hard"] * 0.95, "  a light man goes further than a heavy one: %.0f, %.0f and %.0f cm at 76, 92 and 112 kg" % [reach["light"] * 100.0, reach["hard"] * 100.0, reach["heavy"] * 100.0])
	_check(reach["high"] > reach["hard"] and reach["hard"] > reach["low"], "  and the higher it lands the further his head goes: %.0f cm on the hips, %.0f on the chest, %.0f on the head" % [reach["low"] * 100.0, reach["hard"] * 100.0, reach["high"] * 100.0])

	# From the side, and from what the game knows: a change of speed and a height.
	impact.knock(Vector2(2.5, 0.0), 1.25)
	var sideways: Dictionary = await _after(figure, 0.5, "head_top", calm)
	var went: Vector3 = (sideways["head_top"] as Vector3) - (calm["head_top"] as Vector3)
	_check(went.x > 0.05 and absf(went.z) < went.x, "  knocked sideways at 2.5 m/s he goes that way (%.0f cm across, %.0f along)" % [went.x * 100.0, went.z * 100.0])
	await _after(figure, 3.0)

	# A bump, a solid check and a heavy hit, as the game's own collisions give them (see tests/rig_hits_film.gd).
	var kinds := {}
	for change: float in [1.3, 2.6, 4.4]:
		impact.still()
		await _after(figure, 0.1)
		impact.knock(Vector2(change, 0.0), 1.25)
		var reeled := 0.0
		var far := 0.0
		for i in 60:
			var now: Dictionary = await _after(figure, 1.0 / 60.0)
			reeled = maxf(reeled, impact.reeling())
			far = maxf(far, (now["shoulder_L"] as Vector3).distance_to(calm["shoulder_L"]))
		kinds[change] = [far, reeled, impact.steps(), impact.lets_go()]
		var after: Dictionary = await _after(figure, 3.0)
		kinds[change].append((after["head_top"] as Vector3).distance_to(calm["head_top"]))
	_check(kinds[1.3][0] > 0.05 and kinds[1.3][0] < 0.3 and kinds[1.3][2] == 0, "  a bump of 1.3 m/s is a bump: his shoulder goes %.0f cm and he takes no step" % (kinds[1.3][0] * 100.0))
	_check(kinds[2.6][0] > kinds[1.3][0] * 1.7 and kinds[2.6][0] > 0.3 and kinds[2.6][2] >= 1, "  a solid check of 2.6 m/s rocks him: %.0f cm, and %d steps to stay up" % [kinds[2.6][0] * 100.0, kinds[2.6][2]])
	_check(kinds[4.4][0] > kinds[2.6][0] * 1.25 and kinds[4.4][1] > 0.75 and kinds[4.4][2] >= 2, "  a heavy hit of 4.4 m/s staggers him: %.0f cm, %d steps, reeling %.2f of the way to losing his feet" % [kinds[4.4][0] * 100.0, kinds[4.4][2], kinds[4.4][1]])
	_check(kinds[1.3][4] < 0.005 and kinds[2.6][4] < 0.005 and kinds[4.4][4] < 0.005, "  and three seconds after each he stands as he did")
	impact.still()
	await _after(figure, 0.1)

	# Nothing breaks him: no joint goes past what it can, and he stays above the ice.
	impact.strike("head", Vector3(4000, -3000, 6000))
	var low := INF
	var bent := 0.0
	for i in 40:
		var now: Dictionary = await _after(figure, 1.0 / 60.0)
		low = minf(low, (now["middle"] as Vector3).y)
		for joint in impact._turn.size():
			bent = maxf(bent, impact._turn[joint].length() - impact._most[joint])
	_check(bent < 0.001 and low > 0.3, "  a blow no man could give bends no joint past its limit, and his hips stay %.2f m up" % low)
	impact.still()
	await _after(figure, 0.2)

	# Losing his feet: he goes over the way he was sent, and gets up where he was.
	impact.go_down(Vector2(0, 1))
	var down: Dictionary = await _after(figure, 1.2)
	var fell: Vector3 = (down["head_top"] as Vector3) - (calm["head_top"] as Vector3)
	_check(fell.z > 0.7 and (down["head_top"] as Vector3).y < 0.6 and (down["head_top"] as Vector3).y > 0.1 and (down["middle"] as Vector3).y < 0.5, "  sent down backwards he goes over backwards: his head ends %.2f m back and %.2f m up, his hips %.2f m up" % [fell.z, (down["head_top"] as Vector3).y, (down["middle"] as Vector3).y])
	impact.get_up()
	var up: Dictionary = await _after(figure, 4.0)
	_check((up["head_top"] as Vector3).distance_to(calm["head_top"]) < 0.004 and not impact.active, "  and when he is told to get up he ends as he was")

	# Onto his front: his arms go out to break it, and he ends flat with his hands on the ice. He faces -z.
	impact.go_down(Vector2(0, -1))
	var falling: Dictionary = await _after(figure, 0.22)
	var reaches: float = (falling["shoulder_L"] as Vector3).z - (falling["wrist_L"] as Vector3).z
	var let_go := impact.lets_go()
	var flat: Dictionary = await _after(figure, 1.2)
	var lowest := INF
	for point: String in ["head_top", "middle", "shoulder_L", "shoulder_R", "wrist_L", "ankle_L", "ankle_R"]:
		lowest = minf(lowest, (flat[point] as Vector3).y)
	_check(reaches > 0.15 and let_go > 0.5, "  sent down forwards his arm goes out in front of him (%.0f cm ahead of his shoulder) and lets go of the stick" % (reaches * 100.0))
	_check((flat["head_top"] as Vector3).y < 0.5 and (flat["middle"] as Vector3).y < 0.35 and (flat["shoulder_L"] as Vector3).y < 0.45 and (flat["wrist_L"] as Vector3).y < 0.2 and (flat["ankle_L"] as Vector3).y < 0.3
			and (flat["ankle_L"] as Vector3).z > (flat["middle"] as Vector3).z + 0.4 and lowest > -0.02,
			"  and he ends flat on his front: head %.2f m up, hips %.2f, shoulders %.2f, his hand %.2f, his skates %.2f m behind his hips, nothing under the ice"
			% [(flat["head_top"] as Vector3).y, (flat["middle"] as Vector3).y, (flat["shoulder_L"] as Vector3).y, (flat["wrist_L"] as Vector3).y, (flat["ankle_L"] as Vector3).z - (flat["middle"] as Vector3).z])
	impact.get_up()
	up = await _after(figure, 4.0)
	_check((up["head_top"] as Vector3).distance_to(calm["head_top"]) < 0.004 and impact.lets_go() == 0.0, "  and gets up as he was, with both hands on his stick")
	figure.free()
	prints.free()
