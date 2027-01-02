class_name RigData
extends RefCounted
## What the player models say about themselves, read from assets/hockey/pro/players/rig.json, which the model build writes
## (tools/players/rig_data.py). Named places on the skeleton, the size and weight of every part of the body, and how far
## each joint goes. Ask here instead of writing a bone's axes or a blade's corners into the code.
##
## Everything is in metres. "Local" is in a bone's own space, "model" on the upright model in the skeleton's space.
## Players differ in size (BodyShape): places follow the bones, the sizes of parts are those of the model all players start
## from, and build() gives the measures of one player's whole body.

const PATH := "res://assets/hockey/pro/players/rig.json"

static var _models := {}

## "skater", "goalie" or "official".
var model := ""
var _data := {}
## Looked up once, since the game asks every frame: places in their bone's space and on the model, and the middles of parts.
var _local := {}
var _model := {}
var _centre := {}


static func of(which: String) -> RigData:
	if _models.is_empty():
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		for name: String in ["skater", "goalie", "official"]:
			var rig := RigData.new()
			rig.model = name
			rig._data = all[name]
			for point: String in rig._data["points"]:
				rig._local[point] = _vector(rig._data["points"][point]["local"])
				rig._model[point] = _vector(rig._data["points"][point]["model"])
			for part: String in rig._data["parts"]:
				if rig._data["parts"][part].has("centre"):
					rig._centre[part] = _vector(rig._data["parts"][part]["centre"])
			_models[name] = rig
	return _models[which]


func has_point(name: String) -> bool:
	return (_data["points"] as Dictionary).has(name)


## The bone a named place moves with.
func bone_of(name: String) -> String:
	return _data["points"][name]["bone"]


## A named place in its bone's own space.
func local(name: String) -> Vector3:
	return _local[name]


## A named place on the upright model, in the skeleton's space.
func on_model(name: String) -> Vector3:
	return _model[name]


## Where a named place is now, in the skeleton's space.
func at(skeleton: Skeleton3D, name: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone_of(name))) * local(name)


## Half his width and depth in his gear at the "hips" and "ribs", and how thick a "thigh", "shin", "upper_arm" and
## "forearm" is at the upper and the lower joint, as measured on the model. `otherwise` for a model that doesn't say.
func worn(part: String, otherwise: Vector2) -> Vector2:
	var sizes: Dictionary = _data.get("worn", {})
	return Vector2(sizes[part][0], sizes[part][1]) if sizes.has(part) else otherwise


func points() -> PackedStringArray:
	return PackedStringArray((_data["points"] as Dictionary).keys())


## The parts of the body and stick by name: "bone", "from", "to", "radius", "centre", "half" and "mass" (a share of the
## player in his gear; the stick's two parts have "mass_kg" instead).
func parts() -> Dictionary:
	return _data["parts"]


## The middle of a part in its bone's space.
func centre(part: String) -> Vector3:
	return _centre[part]


## The joints by the bone that turns in them: "parent", "kind" ("hinge" or "ball"), "limits" in degrees about the bone's
## own x, y and z, "held" (how stiffly it is held, 0 to 1) and "ready" (its turn in the ready stance).
func joints() -> Dictionary:
	return _data["joints"]


## The furthest a joint goes either way about one of its axes, in radians. 0 for an axis it cannot turn about.
func limit(bone: String, axis: String) -> Vector2:
	var limits: Dictionary = _data["joints"][bone]["limits"]
	if not limits.has(axis):
		return Vector2.ZERO
	return Vector2(deg_to_rad(limits[axis][0]), deg_to_rad(limits[axis][1]))


## The clips by name: "seconds" and "loops".
func clips() -> Dictionary:
	return _data["clips"]


func bones() -> Dictionary:
	return _data["bones"]


static func _vector(numbers: Array) -> Vector3:
	return Vector3(numbers[0], numbers[1], numbers[2])


## What body contact needs to know about the model all players start from: see body() in tools/players/rig_data.py.
## Widths and depths of the padded body, heights "upright" and "ready" (the skating stance), the weight in three groups,
## and how far trunk, hips and knees bend ("bends", in degrees).
func body() -> Dictionary:
	return _data["body"]


## The same for one player, from his height, weight, shoulders and legs (BodyShape), standing "upright" or in the "ready"
## stance. Metres, kilograms and degrees:
## - shoulder_width, shoulder_depth, hip_width, hip_depth: of his padded body
## - shoulders, hips, knees, head_top, centre_of_mass: heights above the ice
## - shoulders_forward: how far his shoulders are in front of his hips
## - weight: all of him in his gear, and trunk, arms, legs: what each weighs (the head is with the trunk)
## - trunk_share, arms_share, legs_share: the same as shares
## - blade_reach: from the middle of his hips to the middle of his blade in the ready stance, along the ice.
##   blade_reach_most: the same with his top arm and stick stretched out and the blade on the ice
## - bends: { trunk, hips, knees }, each { forward, back, side or out and in, twist }, the same for everyone
## Looks never change a game: the sim may read this, but nothing here depends on what is drawn.
func build(player: Player, stance := "ready") -> Dictionary:
	var shape := BodyShape.new(player)
	# His own length of arm is only drawn.
	var arms := shape.arms / shape.own_arms
	var base: Dictionary = _data["body"]
	var pose: Dictionary = base[stance]
	var made := {}
	made["shoulder_width"] = shape.even * (float(base["shoulder_width"]) + 2.0 * shape.shoulders + 2.0 * float(_data["parts"]["upper_arm_L"]["radius"]) * BodyShape.THICKER["upper"].x * shape.heavy)
	made["shoulder_depth"] = shape.even * float(base["shoulder_depth"]) * (1.0 + BodyShape.THICKER["chest"].y * shape.heavy)
	made["hip_width"] = shape.even * float(base["hip_width"]) * (1.0 + BodyShape.THICKER["pelvis"].x * shape.heavy)
	made["hip_depth"] = shape.even * float(base["hip_depth"]) * (1.0 + BodyShape.THICKER["pelvis"].y * shape.heavy)
	var hips := _leg_height(float(pose["hips"]), shape)
	var above := shape.even * shape.trunk
	made["hips"] = hips
	made["knees"] = _leg_height(float(pose["knees"]), shape)
	made["shoulders"] = hips + above * (float(pose["shoulders"]) - float(pose["hips"]))
	# Head, neck and helmet are the same size for everyone but for `even`.
	made["head_top"] = float(made["shoulders"]) + shape.even * (float(pose["head_top"]) - float(pose["shoulders"]))
	made["shoulders_forward"] = above * float(pose["shoulders_forward"])
	var weight := Contact.weight(player)
	var groups: Dictionary = pose["weight"]
	var middle := 0.0
	for group: String in groups:
		var share := float(groups[group]["share"])
		made[group + "_share"] = share
		made[group] = weight * share
		var height := float(groups[group]["height"])
		middle += share * (_leg_height(height, shape) if group == "legs" else hips + above * height)
	made["weight"] = weight
	made["centre_of_mass"] = middle
	if base.has("stick"):
		var ready: Dictionary = base["ready"]
		# His stance does not widen as much as his arms and stick get longer.
		# And with his elbow where a real one is (BodyShape.ABOVE_ELBOW) his hands are a little closer to him in it. Only the tests read this.
		made["blade_reach"] = shape.even * float(ready["blade_reach"]) * (1.0 + (arms - 1.0) * 0.3) * 0.965
		var high := _leg_height(float(ready["hips"]), shape) + above * (float(ready["shoulders"]) - float(ready["hips"]))
		var long := shape.even * (float(base["arm"]) * arms + float(base["stick"]) + shape.stick)
		made["blade_reach_most"] = above * float(ready["shoulders_forward"]) + sqrt(maxf(long * long - high * high, 0.0))
	made["bends"] = base["bends"]
	return made


## A height on the model's legs, for legs of this player's length with his skates on the ice.
static func _leg_height(height: float, shape: BodyShape) -> float:
	return shape.even * (BodyShape.ANKLE + maxf(height - BodyShape.ANKLE, 0.0) * shape.legs) if height > BodyShape.ANKLE else shape.even * height
