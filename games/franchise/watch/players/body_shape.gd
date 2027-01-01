class_name BodyShape
extends RefCounted
## Gives a figure the build of one player, from his height, wingspan and weight. Taken over from BonHockey.
##
## Height comes from longer or shorter bones, and width from skins that are stretched to fit. That costs nothing while the game
## runs, and leaves heads, hands and shoes at a believable size.

## The figures are modelled at this height (inches) and weight (pounds).
const MODEL_HEIGHT := 76.0
const MODEL_WEIGHT := 195.0
## How much of the difference in height goes to everything alike. The bones do the rest.
const EVEN_SHARE := 0.35
## Heights on the model, in metres: the top of the head, and the part of it that no bone makes longer (head, neck and shoes).
const TOP := 1.945
const UNCHANGING := 0.42
const ANKLE := 0.0987
## Lengths of the leg from hip to ankle, the back from hip to neck, and the arm from shoulder to wrist.
const LEG := 0.975
const BACK := 0.538
const ARM := 0.597
## Half the distance between the shoulders on the model, and from the wrist to the tip of the fingers.
const SHOULDER := 0.193
const HAND := 0.195
const LEG_RANGE := 0.035
## The model has the long legs of a basketball player. Ball players have their hips at 0.53 of their height, and a slightly smaller head.
const LEGGY := -0.06
const HEAD := 0.93
## How far above its joint the head goes.
const SKULL := 0.200
## The frame of a ball player next to the model's: broad shoulders, strong hips and thick legs.
## Shoulders and hips in metres for each side, and how much wider and deeper each part is.
const BROAD := 0.017
const HIPS_IN := 0.012
## How much of the arm down to the wrist is above the elbow.
const UPPER_ARM := 0.55
const MODEL_UPPER := 0.492
const FRAME := {
	"pelvis": Vector2(-0.015, 0.015), "spine": Vector2(-0.030, -0.010), "chest": Vector2(-0.010, 0.0), "upper": Vector2(0.010, 0.010),
	"thigh": Vector2(0.025, 0.025), "neck": Vector2(0.060, 0.060),
}
const HEAVY_BUILD := 0.075
const MOST_HEAVY := 6.0
## How much wider and deeper a heavy of 1 makes each part of the body.
const THICKER := {
	"pelvis": Vector2(0.075, 0.095), "spine": Vector2(0.085, 0.120), "chest": Vector2(0.055, 0.075), "clavicle": Vector2(0.050, 0.050), "upper": Vector2(0.095, 0.095),
	"forearm": Vector2(0.080, 0.080), "twist": Vector2(0.060, 0.060), "thigh": Vector2(0.090, 0.090), "shin": Vector2(0.065, 0.065), "neck": Vector2(0.050, 0.050),
}
## Up to here weight is all over him. What he weighs beyond it sits round the middle, not on his arms and shoulders.
const SOLID := 1.7
const WIDER := 0.013
const HEAVY_WIDER := 0.007
const FITS := {"snug": -1.0, "regular": 0.0, "loose": 1.0}
const LOOSER := {"pelvis": 0.015, "spine": 0.030}
const BACKBONE: Array[String] = ["spine", "chest", "neck"]
## The bone at the other end of each bone that runs along a limb.
const NEXT := {"clavicle": "upper_arm", "upper_arm": "forearm", "forearm": "hand", "twist": "hand", "thigh": "shin", "shin": "foot"}

var legs := 1.0
var trunk := 1.0
var arms := 1.0
## The same for each part of the arm.
var upper_arms := 1.0
var forearms := 1.0
## The size of what the bones leave alone.
var even := 1.0
## How far each shoulder is moved out, in metres.
var shoulders := 0.0
## From lean below 0 to heavy above it.
var heavy := 0.0
## How his frame differs from the model's, and how far his hips are moved in. Another sport has other builds.
var frame := FRAME
var hips_in := HIPS_IN
var fit := 0.0
## How much of a belly he has: none, up to a big one of 1.
var belly := 0.0


func _init(player: Player) -> void:
	var looks := player.looks
	var tall := player.height / MODEL_HEIGHT
	even = pow(tall, EVEN_SHARE)
	var bones := (TOP * tall / even + SKULL * (1.0 - HEAD) - UNCHANGING) / (TOP - UNCHANGING)
	legs = bones * (1.0 + LEGGY + LEG_RANGE * _swing(looks["legs"]))
	# What the legs gain, the back loses.
	trunk = bones - (legs - bones) * LEG / BACK
	# As heavy as he is for the space his bones take up.
	heavy = clampf((sqrt(player.weight / MODEL_WEIGHT / tall) / even - 1.0) / HEAVY_BUILD, -MOST_HEAVY, MOST_HEAVY)
	belly = clampf((heavy - 1.1) / 2.4, 0.0, 1.25)
	shoulders = BROAD + WIDER * _swing(looks["shoulders"]) + HEAVY_WIDER * minf(heavy, SOLID) + SHOULDER * 0.45 * (bones - 1.0)
	arms = (player.wingspan * 0.0254 / even / 2.0 - SHOULDER - shoulders - HAND) / ARM
	upper_arms = arms * UPPER_ARM / MODEL_UPPER
	forearms = arms * (1.0 - UPPER_ARM) / (1.0 - MODEL_UPPER)
	fit = FITS[looks["jersey_fit"]]


static func _swing(value: Variant) -> float:
	return (float(value) - 50.0) / 50.0


## How high his skeleton's floor is, in its own space.
func floor_height() -> float:
	return ANKLE * (legs - 1.0)


## Sets the size of the model and its bones. `rest` holds the rests as they were modelled, by bone.
func apply(model: Node3D, skeleton: Skeleton3D, rest: Dictionary) -> void:
	model.scale = Vector3.ONE * even
	# The animations move the hips for the model's own legs.
	skeleton.motion_scale = legs
	model.position.y = -floor_height() * even
	skeleton.set_bone_pose_scale(skeleton.find_bone("head"), Vector3.ONE * HEAD)
	var turned := {}
	for index in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(index)
		var own: Transform3D = rest[bone]
		var parent := skeleton.get_bone_parent(index)
		var over: Basis = turned[parent] if parent >= 0 else Basis()
		turned[index] = over * own.basis
		var start := over * own.origin
		var kind := bone.get_slice("_", 0)
		if bone in BACKBONE or kind == "clavicle":
			start.y *= trunk
		elif kind == "upper":
			start.x += signf(start.x) * shoulders
		elif kind == "thigh":
			start.x -= signf(start.x) * hips_in
		elif kind == "forearm":
			start *= upper_arms
		elif kind in ["twist", "hand"]:
			start *= forearms
		elif kind in ["shin", "foot"]:
			start *= legs
		else:
			continue
		var now := Transform3D(own.basis, over.inverse() * start)
		skeleton.set_bone_rest(index, now)
		skeleton.set_bone_pose_position(index, now.origin)


## The skin of a model stretched to fit this build.
func fitted(skin: Skin) -> Skin:
	var starts := {}
	for i in skin.get_bind_count():
		starts[str(skin.get_bind_name(i))] = skin.get_bind_pose(i).affine_inverse().origin
	var fitting: Skin = skin.duplicate()
	for i in skin.get_bind_count():
		var bone := str(skin.get_bind_name(i))
		var start: Vector3 = starts[bone]
		var size := Basis()
		var kind := bone.get_slice("_", 0)
		var thicker: Vector2 = THICKER.get(kind, Vector2.ZERO) * _weighs(kind) + (frame.get(kind, Vector2.ZERO) as Vector2) + Vector2.ONE * float(LOOSER.get(kind, 0.0)) * fit
		if bone == "neck":
			size = Basis.from_scale(Vector3(1.0 + thicker.x, 1.0, 1.0 + thicker.y))
		elif bone in ["pelvis", "spine", "chest"]:
			size = Basis.from_scale(Vector3(1.0 + thicker.x, trunk, 1.0 + thicker.y))
			if bone == "chest":
				size = size.scaled(Vector3(1.0 + shoulders / SHOULDER * 0.8, 1.0, 1.0))
		elif NEXT.has(bone.left(-2)) and starts.has(NEXT[bone.left(-2)] + bone.right(2)):
			var end: Vector3 = starts[NEXT[bone.left(-2)] + bone.right(2)]
			var longer := legs if kind in ["thigh", "shin"] else (1.0 + shoulders / SHOULDER if kind == "clavicle" else (upper_arms if kind == "upper" else forearms))
			size = _stretched((end - start).normalized(), longer, 1.0 + thicker.x)
		else:
			continue
		fitting.set_bind_pose(i, skin.get_bind_pose(i) * Transform3D(size, start - size * start))
	return fitting


func _weighs(kind: String) -> float:
	var more := maxf(heavy - SOLID, 0.0)
	return heavy - more + more * float({"pelvis": 0.95, "spine": 1.15, "chest": 0.75, "thigh": 0.6, "neck": 0.9, "forearm": 0.6, "twist": 0.5, "upper": 0.55}.get(kind, 0.3))


## Makes things longer one way and thicker the other two.
static func _stretched(along: Vector3, longer: float, wider: float) -> Basis:
	var more := longer - wider
	return Basis(Vector3(wider, 0, 0) + along * along.x * more, Vector3(0, wider, 0) + along * along.y * more, Vector3(0, 0, wider) + along * along.z * more)
