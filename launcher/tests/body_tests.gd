extends SceneTree
## The shared body on its own, with a made-up figure and no sport: limbs keep their length and reach what they can, joints end where real
## ones do, feet on the floor don't slide, and hands that are pushed ease there.
## Run: godot --headless --path launcher -s res://tests/body_tests.gd

const TRIES := 4000
const UPPER := 0.30
const LOWER := 0.27
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# A skeleton takes no poses before the tree runs.
	await process_frame
	seed(7)
	_limbs()
	_skeleton()
	_arms()
	_held()
	_feet()
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _check(good: bool, what: String) -> void:
	print(("PASS  " if good else "FAIL  ") + what)
	_failed += int(not good)


func _any() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()


func _limbs() -> void:
	var length := 0.0
	var missed := 0.0
	var folds := 0.0
	for i in TRIES:
		var top := _any()
		var goal := top + _any() * randf_range(0.0, 0.9)
		var arm := BseLimb.solve(top, goal, UPPER, LOWER, _any(), BseArm.new().folds_to)
		length = maxf(length, maxf(absf(top.distance_to(arm[0]) - UPPER), absf(arm[0].distance_to(arm[1]) - LOWER)))
		var far := top.distance_to(goal)
		if far > BseLimb.nearest(UPPER, LOWER, BseArm.new().folds_to) and far < (UPPER + LOWER) * 0.997:
			missed = maxf(missed, arm[1].distance_to(goal))
		folds = maxf(folds, (arm[0] - top).angle_to(arm[1] - arm[0]))
	_check(length < 0.0001, "bones keep their length, whatever they reach for (off by %.6f m at most)" % length)
	_check(missed < 0.0001, "a hand gets to every place within reach (off by %.6f m)" % missed)
	_check(folds < BseArm.new().folds_to + 0.01, "and an elbow never folds further than one does (%.0f degrees)" % rad_to_deg(folds))


func _skeleton() -> void:
	var body := Skeleton3D.new()
	root.add_child(body)
	for i in 3:
		body.add_bone(["upper", "lower", "end"][i])
		if i:
			body.set_bone_parent(i, i - 1)
		body.set_bone_rest(i, Transform3D(Basis(Vector3.RIGHT, 0.2 * i), Vector3(0, [0.0, UPPER, LOWER][i], 0)))
	var limb := PackedInt32Array([0, 1, 2])
	var length := 0.0
	var missed := 0.0
	var turned := 0.0
	for i in 500:
		body.reset_bone_poses()
		var end := body.get_bone_global_pose(2)
		var by := _any() * 0.12
		BseLimb.move_end(body, limb, end, by)
		var at: Array[Vector3] = [body.get_bone_global_pose(0).origin, body.get_bone_global_pose(1).origin, body.get_bone_global_pose(2).origin]
		length = maxf(length, maxf(absf(at[0].distance_to(at[1]) - UPPER), absf(at[1].distance_to(at[2]) - LOWER)))
		if (end.origin + by).length() < (UPPER + LOWER) * 0.999:
			missed = maxf(missed, at[2].distance_to(end.origin + by))
		BseLimb.turn_joint(body, limb, randf_range(-1, 1))
		turned = maxf(turned, body.get_bone_global_pose(2).origin.distance_to(at[2]))
	_check(length < 0.0001 and missed < 0.0001, "the same on a skeleton: the end gets there and no bone stretches (%.6f and %.6f m)" % [missed, length])
	_check(turned < 0.0001, "an elbow turns and the hand stays (%.6f m)" % turned)
	body.queue_free()


func _arms() -> void:
	var can := BseArm.new()
	var worst := Vector3.ZERO
	var length := 0.0
	for i in TRIES:
		var chest := Basis(_any(), randf() * PI)
		var out := 1.0 if i % 2 else -1.0
		var wrist := chest * (_any() * randf_range(0.2, 0.56))
		var arm := can.stopped(BseLimb.solve(Vector3.ZERO, wrist, UPPER, LOWER, _any(), can.folds_to), Vector3.ZERO, wrist, UPPER, LOWER, chest, out)
		var way := chest.inverse() * arm[0].normalized()
		worst = worst.max(Vector3(-way.z - can.most_back(way.y), -way.x * out - can.most_across(way.z), 0))
		length = maxf(length, absf(arm[0].distance_to(arm[1]) - LOWER))
	_check(worst.x < 0.03 and worst.y < 0.03, "no arm goes further back or across than a shoulder does (%.3f, %.3f over)" % [worst.x, worst.y])
	_check(length < 0.0001, "and its bones keep their length there too")
	var bent := 0.0
	for i in TRIES:
		var line := _any()
		var normal := line.cross(_any()).normalized()
		var bends := can.bends_for(Basis.IDENTITY, Basis(_any(), randf() * PI), line, normal, can.wrist_to)
		bent = maxf(bent, maxf(absf(bends.x) - can.forearm_to, maxf(absf(bends.y) - can.wrist_to, absf(bends.z) - can.wrist_side_to)))
	_check(bent <= 0.0001, "no wrist bends or rolls further than one does")


func _held() -> void:
	var limits := [Vector2(-0.5, 1.2), Vector2(-0.6, 0.6), Vector2(-0.4, 0.4)]
	var over := 0.0
	var moved := 0.0
	for i in TRIES:
		var rest := Quaternion(_any(), randf() * PI)
		var now := rest * Quaternion(_any(), randf() * 3.0)
		var held: Array = BseJoints.held(rest, now, limits)
		var again: Array = BseJoints.held(rest, held[0], limits)
		over = maxf(over, again[1])
		if held[1] == 0.0:
			moved = maxf(moved, 0.0 if held[0] == now else 1.0)
	_check(over < 0.002, "a joint that is held in is inside its limits afterwards (%.5f over)" % over)
	_check(moved == 0.0, "and one that was inside isn't touched")


func _feet() -> void:
	var slides := 0.0
	var drags := 0.0
	var far := 0.0
	var both_up := 0
	var stands := 0
	for fast: float in [0.0, 0.8, 1.5, 3.0, 5.0, 7.0]:
		var two := BseFeet.new()
		two.place()
		var was: Array[Vector2] = [two.feet[0].at, two.feet[1].at]
		for i in 600:
			var turn := sin(i * 0.01) * 0.6
			two.face = Vector2(sin(turn), cos(turn))
			# Nobody is at full speed at once.
			two.speed = two.face * minf(fast, i * two.tick * 5.0)
			two.at += two.speed * two.tick
			var down := [two.feet[0].is_down, two.feet[1].is_down]
			two.follow()
			for k in 2:
				if down[k] and two.feet[k].is_down:
					var by := was[k].distance_to(two.feet[k].at)
					# In a sprint the tip of a shoe drags in the very last moment before it comes up.
					if two.walks() and two._stand - fposmod(two.phase - 0.5 * k, 1.0) < two.pace(fast) * two.tick * 1.1:
						drags = maxf(drags, by)
					else:
						slides = maxf(slides, by)
				was[k] = two.feet[k].at
				far = maxf(far, two.feet[k].at.distance_to(two.at))
			if fast < 1.6 and not two.feet[0].is_down and not two.feet[1].is_down:
				both_up += 1
		if fast == 0.0:
			stands = int(two.feet[0].is_down) + int(two.feet[1].is_down)
	_check(slides < 0.001, "a foot on the floor stays where it is, from standing to 7 m/s (%.5f m)" % slides)
	_check(drags < 0.07, "but for the last sixtieth of a second before it comes up in a sprint (%.3f m, known)" % drags)
	_check(far < 0.95, "no leg has to stretch to its foot (%.2f m at most)" % far)
	_check(both_up == 0, "a walk always has a foot on the floor")
	_check(stands >= 1, "and somebody who stands has too")
