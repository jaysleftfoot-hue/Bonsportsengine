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
## The upper arm is longer than the forearm, by more than the model's: how much of what the arms have goes to each.
const UPPER_ARM := 1.075
const FOREARM := 0.929
## Basketball players are long in the leg and small in the head next to the model: from the belt down is about six tenths of them.
const LEGGY := 0.022
const HEAD := 0.90
## How far above its joint the head goes.
const SKULL := 0.200
## The frame of a basketball player next to the model's: broad shoulders over a narrow waist, and hips close together.
## Shoulders and hips in metres for each side, and how much wider and deeper each part is.
const BROAD := 0.017
const HIPS_IN := 0.012
const FRAME := {
	"pelvis": Vector2(-0.045, -0.030), "spine": Vector2(-0.015, -0.015), "chest": Vector2(-0.010, 0.0), "neck": Vector2(0.070, 0.070),
	"upper": Vector2(0.040, 0.040), "twist": Vector2(0.020, 0.020),
}
const HEAVY_BUILD := 0.075
const MOST_HEAVY := 2.2
## How much wider and deeper a heavy of 1 makes each part of the body.
const THICKER := {
	"pelvis": Vector2(0.090, 0.115), "spine": Vector2(0.125, 0.165), "chest": Vector2(0.055, 0.075), "clavicle": Vector2(0.050, 0.050), "upper": Vector2(0.095, 0.095),
	"forearm": Vector2(0.065, 0.065), "twist": Vector2(0.050, 0.050), "thigh": Vector2(0.090, 0.090), "shin": Vector2(0.065, 0.065), "neck": Vector2(0.050, 0.050),
}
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
## The size of what the bones leave alone.
var even := 1.0
## How far each shoulder is moved out, in metres.
var shoulders := 0.0
## The size of his feet next to the rest that no bone makes longer: a shoe grows nearly as much as the man.
var feet := 1.0
## From lean below 0 to heavy above it.
var heavy := 0.0
var fit := 0.0


func _init(player: Player) -> void:
	var looks := player.looks
	var tall := player.height / MODEL_HEIGHT
	even = pow(tall, EVEN_SHARE)
	feet = pow(tall, 0.85 - EVEN_SHARE)
	var bones := (TOP * tall / even + SKULL * (1.0 - HEAD) - UNCHANGING) / (TOP - UNCHANGING)
	legs = bones * (1.0 + LEGGY + LEG_RANGE * _swing(looks["legs"]))
	# What the legs gain, the back loses.
	trunk = bones - (legs - bones) * LEG / BACK
	# As heavy as he is for the space his bones take up.
	heavy = clampf((sqrt(player.weight / MODEL_WEIGHT / tall) / even - 1.0) / HEAVY_BUILD, -MOST_HEAVY, MOST_HEAVY)
	shoulders = BROAD + WIDER * _swing(looks["shoulders"]) + HEAVY_WIDER * heavy + SHOULDER * 0.45 * (bones - 1.0)
	arms = (player.wingspan * 0.0254 / even / 2.0 - SHOULDER - shoulders - HAND) / ARM
	fit = FITS[looks["jersey_fit"]]


static func _swing(value: Variant) -> float:
	return (float(value) - 50.0) / 50.0


## How high his skeleton's floor is, in its own space.
func floor_height() -> float:
	return ANKLE * (legs - feet)


## Sets the size of the model and its bones. `rest` holds the rests as they were modelled, by bone.
func apply(model: Node3D, skeleton: Skeleton3D, rest: Dictionary) -> void:
	model.scale = Vector3.ONE * even
	# The animations move the hips for the model's own legs.
	skeleton.motion_scale = legs
	model.position.y = -floor_height() * even
	skeleton.set_bone_pose_scale(skeleton.find_bone("head"), Vector3.ONE * HEAD)
	for side in ["_L", "_R"]:
		skeleton.set_bone_pose_scale(skeleton.find_bone("foot" + side), Vector3.ONE * feet)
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
			start.x -= signf(start.x) * HIPS_IN
		elif kind == "forearm":
			start *= arms * UPPER_ARM
		elif kind in ["twist", "hand"]:
			start *= arms * FOREARM
		elif kind in ["shin", "foot"]:
			start *= legs
		else:
			continue
		var now := Transform3D(own.basis, over.inverse() * start)
		skeleton.set_bone_rest(index, now)
		skeleton.set_bone_pose_position(index, now.origin)


## His trunk in his jersey and shorts, measured on the model, from the bottom up: [bone, how high, half as wide, back, front].
const TRUNK := [
	["pelvis", 0.95, 0.245, -0.176, 0.103], ["pelvis", 1.02, 0.230, -0.183, 0.098], ["pelvis", 1.09, 0.205, -0.175, 0.098],
	["spine", 1.17, 0.197, -0.150, 0.118], ["spine", 1.24, 0.190, -0.143, 0.116], ["spine", 1.31, 0.168, -0.150, 0.107],
	["chest", 1.38, 0.168, -0.152, 0.105], ["chest", 1.45, 0.190, -0.152, 0.103], ["chest", 1.52, 0.162, -0.155, 0.100],
]
## The same for a leg of the shorts, from the hip to the knee: the middle of it at both ends, and how thick it and the bare leg are.
const LEG_FROM := Vector3(0.150, 0.95, -0.032)
const LEG_TO := Vector3(0.172, 0.60, -0.018)
const CLOTH := 0.118
const BARE := 0.078
## Where each length of shorts ends on that line.
const HEMS := {"short": 0.50, "medium": 0.74, "long": 1.0}


## The shape his own arms stay out of, for `BseOwnBody`. rest holds the rests as they were modelled.
func own_body(skeleton: Skeleton3D, rest: Dictionary, shorts: String) -> BseOwnBody:
	var at := {}
	for index in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(index)
		at[skeleton.get_bone_name(index)] = (at[skeleton.get_bone_name(parent)] as Transform3D if parent >= 0 else Transform3D()) * (rest[skeleton.get_bone_name(index)] as Transform3D)
	var rings := []
	for row: Array in TRUNK:
		var bone: String = row[0]
		var from: Transform3D = at[bone]
		var thicker: Vector2 = (THICKER[bone] as Vector2) * heavy + (FRAME[bone] as Vector2) + Vector2.ONE * float(LOOSER.get(bone, 0.0)) * fit
		var wide := (1.0 + thicker.x) * (1.0 + shoulders / SHOULDER * 0.8 if bone == "chest" else 1.0)
		var deep := 1.0 + thicker.y
		var middle := Vector3(0, (float(row[1]) - from.origin.y) * trunk, ((float(row[3]) + float(row[4])) * 0.5 - from.origin.z) * deep)
		var back := from.basis.orthonormalized().inverse()
		rings.append([skeleton.find_bone(bone), Transform3D(back, back * middle), Vector2(float(row[2]) * wide, (float(row[4]) - float(row[3])) * 0.5 * deep)])
	var tubes := []
	var thick := 1.0 + (THICKER["thigh"] as Vector2).x * heavy
	for side: String in ["_L", "_R"]:
		var from: Transform3D = at["thigh" + side]
		var mirror := Vector3(1.0 if side == "_L" else -1.0, 1, 1)
		var line := ((at["shin" + side] as Transform3D).origin - from.origin).normalized()
		var size := _stretched(line, legs, thick)
		var back := from.basis.inverse()
		tubes.append([skeleton.find_bone("thigh" + side), back * (size * (LEG_FROM * mirror - from.origin)), back * (size * (LEG_TO * mirror - from.origin)), CLOTH * thick, BARE * thick, HEMS[shorts]])
	return BseOwnBody.new(rings, tubes)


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
		var thicker: Vector2 = THICKER.get(kind, Vector2.ZERO) * heavy + FRAME.get(kind, Vector2.ZERO) + Vector2.ONE * float(LOOSER.get(kind, 0.0)) * fit
		if bone == "neck":
			size = Basis.from_scale(Vector3(1.0 + thicker.x, 1.0, 1.0 + thicker.y))
		elif bone in ["pelvis", "spine", "chest"]:
			size = Basis.from_scale(Vector3(1.0 + thicker.x, trunk, 1.0 + thicker.y))
			if bone == "chest":
				size = size.scaled(Vector3(1.0 + shoulders / SHOULDER * 0.8, 1.0, 1.0))
		elif NEXT.has(bone.left(-2)) and starts.has(NEXT[bone.left(-2)] + bone.right(2)):
			var end: Vector3 = starts[NEXT[bone.left(-2)] + bone.right(2)]
			var longer := legs if kind in ["thigh", "shin"] else (1.0 + shoulders / SHOULDER if kind == "clavicle" else arms * (UPPER_ARM if kind == "upper" else FOREARM))
			size = _stretched((end - start).normalized(), longer, 1.0 + thicker.x)
		else:
			continue
		fitting.set_bind_pose(i, skin.get_bind_pose(i) * Transform3D(size, start - size * start))
	return fitting


## Makes things longer one way and thicker the other two.
static func _stretched(along: Vector3, longer: float, wider: float) -> Basis:
	var more := longer - wider
	return Basis(Vector3(wider, 0, 0) + along * along.x * more, Vector3(0, wider, 0) + along * along.y * more, Vector3(0, 0, wider) + along * along.z * more)
