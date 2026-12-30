class_name LiveJoints
extends RefCounted
## How far every joint of a figure is bent, in degrees, measured from the finished skeleton, and how far real ones go.
## It is for tests: it doesn't trust what LiveBody meant to do.

## The least and the most for a player who isn't hurt, with a few degrees to spare for a trained body.
const RANGES := {
	"elbow": Vector2(-2, 152), "arm back": Vector2(-180, 62), "arm across": Vector2(-180, 52), "arm roll": Vector2(-100, 100),
	"arm behind him": Vector2(-180, 12), "raised arm back": Vector2(-180, 46),
	"wrist bend": Vector2(-80, 80), "wrist side": Vector2(-38, 38), "arm up": Vector2(-91, 91),
	"collar up": Vector2(-10, 40), "knee": Vector2(-2, 150), "knee to toes": Vector2(-40, 40), "ankle": Vector2(-32, 60),
	"thigh back": Vector2(-180, 40), "back bend": Vector2(-30, 75),
	"knuckle": Vector2(-25, 95), "finger": Vector2(-5, 115), "fingertip": Vector2(-5, 80), "thumb": Vector2(-20, 70),
}

var skeleton: Skeleton3D
var _rest := {}


func _init(of: Skeleton3D) -> void:
	skeleton = of


func _at(name: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(name)).origin


func _rested(name: String) -> Transform3D:
	return skeleton.get_bone_global_rest(skeleton.find_bone(name))


## How a bone is turned from the way it was modelled.
func _turned(name: String) -> Basis:
	return skeleton.get_bone_global_pose(skeleton.find_bone(name)).basis.orthonormalized() * _rested(name).basis.orthonormalized().inverse()


func measure() -> Dictionary:
	var found := {}
	var chest := _turned("chest")
	var pelvis := _turned("pelvis")
	found["back bend"] = rad_to_deg((pelvis.inverse() * chest * Vector3.UP).angle_to(Vector3.UP))
	for side: String in ["_L", "_R"]:
		var out := 1.0 if side == "_L" else -1.0
		var shoulder := _at("upper_arm" + side)
		var elbow := _at("forearm" + side)
		var wrist := _at("hand" + side)
		var upper := (elbow - shoulder).normalized()
		var fore := (wrist - elbow).normalized()
		found["elbow" + side] = rad_to_deg(upper.angle_to(fore))
		var seen := chest.inverse() * upper
		found["arm back" + side] = rad_to_deg(asin(clampf(-seen.z, -1, 1)))
		found["arm up" + side] = rad_to_deg(asin(clampf(seen.y, -1, 1)))
		found["arm across" + side] = rad_to_deg(asin(clampf(-seen.x * out, -1, 1)))
		# Behind his back an upper arm hardly comes in towards the spine, and one that is up doesn't go far back.
		found["arm behind him" + side] = rad_to_deg(asin(clampf(-seen.x * out, -1, 1))) if seen.z < -0.10 else -90.0
		found["raised arm back" + side] = rad_to_deg(asin(clampf(-seen.z, -1, 1))) if seen.y > -0.35 else -90.0
		# The way the elbow folds, against the way it would with an arm that just swung there.
		if upper.angle_to(fore) > 0.2:
			var hinge := chest.inverse() * upper.cross(fore).normalized()
			found["arm roll" + side] = rad_to_deg(LiveBody.arm_roll(seen, hinge, out))
		var hand := _turned("hand" + side)
		var straight := (_rested("hand" + side).origin - _rested("twist" + side).origin).normalized()
		var fingers := (_rested("middle_1" + side).origin - _rested("hand" + side).origin).normalized()
		var normal := fingers.cross(_rested("index_1" + side).origin - _rested("pinky_1" + side).origin).normalized() * out
		# Seen from the hand: where the forearm comes from.
		var from := hand.inverse() * fore
		var was := straight
		var over := normal.cross(fingers).normalized()
		found["wrist bend" + side] = rad_to_deg(atan2(from.dot(normal), from.dot(fingers)) - atan2(was.dot(normal), was.dot(fingers)))
		found["wrist side" + side] = rad_to_deg(asin(clampf(from.dot(over), -1, 1)) - asin(clampf(was.dot(over), -1, 1)))
		# The worst of four fingers: folded to the palm is above 0 and bent over the back of the hand below it.
		var worst := {"knuckle": 0.0, "finger": 0.0, "fingertip": 0.0}
		for name: String in ["index", "middle", "ring", "pinky"]:
			var lines: Array[Vector3] = [hand * fingers]
			for part in 3:
				var bone := skeleton.get_bone_global_pose(skeleton.find_bone("%s_%d%s" % [name, part + 1, side]))
				lines.append(bone.basis.y.normalized())
			var hinge := hand * fingers.cross(normal).normalized()
			for part in 3:
				var bent := rad_to_deg(lines[part].signed_angle_to(lines[part + 1], hinge))
				var joint: String = ["knuckle", "finger", "fingertip"][part]
				if absf(bent) > absf(worst[joint]):
					worst[joint] = bent
		for joint: String in worst:
			found[joint + side] = worst[joint]
		var thumb: Array[Vector3] = []
		for part in 3:
			thumb.append(skeleton.get_bone_global_pose(skeleton.find_bone("thumb_%d%s" % [part + 1, side])).basis.y.normalized())
		found["thumb" + side] = rad_to_deg(maxf(thumb[0].angle_to(thumb[1]), thumb[1].angle_to(thumb[2])))
		var collar := _turned("clavicle" + side)
		var line := (_rested("upper_arm" + side).origin - _rested("clavicle" + side).origin).normalized()
		found["collar up" + side] = rad_to_deg(asin((chest.inverse() * collar * line).y) - asin(line.y))
		var hip := _at("thigh" + side)
		var knee := _at("shin" + side)
		var ankle := _at("foot" + side)
		var thigh := (knee - hip).normalized()
		var shin := (ankle - knee).normalized()
		found["knee" + side] = rad_to_deg(thigh.angle_to(shin))
		found["thigh back" + side] = rad_to_deg(asin(clampf(-(pelvis.inverse() * thigh).z, -1, 1)))
		var toes := _turned("foot" + side) * Vector3.BACK
		found["ankle" + side] = rad_to_deg(toes.angle_to(-shin)) - 90.0
		if thigh.angle_to(shin) > 0.25:
			var bends := (-(thigh + shin) * 0.0 + (thigh - shin)).normalized()
			var flat := (bends - shin * bends.dot(shin)).normalized()
			var foot := (toes - shin * toes.dot(shin)).normalized()
			found["knee to toes" + side] = rad_to_deg(flat.signed_angle_to(foot, shin))
	return found
