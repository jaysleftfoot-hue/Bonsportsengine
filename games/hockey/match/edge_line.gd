class_name EdgeLine
extends RefCounted
## A skate glides along its steel and hardly at all across it. The clips don't know how fast he goes or where he is turning, so here each
## skate that is on the ice is turned to run along the line it really takes over the ice: from the hip most of all, and the rest in the
## ankle, as far as they go. The skate stays where it is, only which way it points changes. A hard stop is meant to skid and is left alone.
## Footing runs it on every picture, before it does anything about the stick.

## From how fast on a skate has a line, and all of it, in metres a second.
const GLIDES := Vector2(0.4, 1.0)
## How far the toes turn out and in from where his hips face, in radians.
const OUT := 1.0
const IN := 0.55
## How much of it the hip does, and the most that the ankle does, in radians.
const HIP := 0.6
const ANKLE := 0.4
## Further across than the first a skate begins to skid and past the second it does, in radians.
const SKIDS := Vector2(1.25, 1.52)
## This high a skate is on the ice, and this high it is in the air, in metres.
const ON_ICE := Vector2(0.015, 0.05)
## How quickly a skate comes round, in shares a second and in radians a second at most.
const COMES_ROUND := 28.0
const PACE := 13.0
## How quickly it is noticed where a skate goes, in shares a second. Nobody's skate goes this much otherwise than he does, in metres a second.
const NOTICES := 50.0
const APART := 6.0

## How fast he goes, in the world, and how much of a hard stop he is in, from 0 to 1.
var speed := Vector2.ZERO
var stops := 0.0
## How far each skate is turned from where the clip has it, in radians.
var turned := PackedFloat32Array([0.0, 0.0])

## Where each skate touches the ice, in the world, or infinite when it doesn't, and whether it just came off it from a push.
var stands: Array[Vector3] = [Vector3.INF, Vector3.INF]
var leaves: Array[bool] = [false, false]
var left_from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

var _was: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _goes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


func forget() -> void:
	stands.fill(Vector3.INF)
	leaves.fill(false)
	_was.fill(Vector3.INF)
	turned.fill(0.0)


func run(skeleton: Skeleton3D, footing: SkaterFigure.Footing, delta: float) -> void:
	var place := skeleton.global_transform
	var back := place.basis.orthonormalized().inverse()
	var body := Vector3(speed.x, 0, speed.y)
	var hips := skeleton.get_bone_global_pose(footing._pelvis).basis.orthonormalized() * skeleton.get_bone_global_rest(footing._pelvis).basis.orthonormalized().inverse()
	var ahead := (hips * Vector3.BACK * Vector3(1, 0, 1)).normalized()
	for i in 2:
		var leg: PackedInt32Array = footing.legs[i]
		var foot := skeleton.get_bone_global_pose(leg[2])
		var steel: PackedVector3Array = footing._steel[i]
		var front := foot * steel[1]
		var rear := foot * steel[2]
		var middle := (front + rear) * 0.5
		if delta > 0.0:
			var now := place * middle
			var goes := (now - _was[i]) / delta if _was[i].is_finite() else body
			goes.y = 0.0
			var up := smoothstep(ON_ICE.x, ON_ICE.y, minf(front.y, rear.y))
			_goes[i] = body if goes.distance_to(body) > APART else _goes[i].lerp(goes, 1.0 - exp(-NOTICES * delta))
			_was[i] = now
			if up < 0.5:
				stands[i] = now
			elif up == 1.0 and stands[i].is_finite():
				left_from[i] = stands[i]
				stands[i] = Vector3.INF
				leaves[i] = true
			# In the air it is brought round to where he goes, so that it comes down gliding.
			var way := back * _goes[i].lerp(body, up)
			var toes := (front - rear) * Vector3(1, 0, 1)
			var wants := 0.0
			if way.length() > GLIDES.x and toes.length_squared() > 0.0001:
				var off := toes.signed_angle_to(way, Vector3.UP)
				if absf(off) > PI / 2.0:
					# Forwards and backwards are both along the steel.
					off -= signf(off) * PI
				var out := signf(skeleton.get_bone_global_rest(leg[0]).origin.x)
				var from := ahead.signed_angle_to(toes, Vector3.UP) * out
				wants = off * smoothstep(GLIDES.x, GLIDES.y, way.length()) * smoothstep(SKIDS.y, SKIDS.x, absf(off)) * (1.0 - stops)
				# Not past what his hip and ankle do, and nothing that the clip does already is taken back.
				wants = clampf(from + wants * out, minf(-IN, from), maxf(OUT, from)) * out - from * out
			turned[i] += clampf((wants - turned[i]) * (1.0 - exp(-COMES_ROUND * delta)), -PACE * delta, PACE * delta)
		if absf(turned[i]) < 0.004:
			continue
		var ankle := clampf(turned[i] * (1.0 - HIP), -ANKLE, ANKLE)
		_turn_leg(skeleton, leg, foot.origin, turned[i] - ankle)
		foot.basis = Basis(Vector3.UP, turned[i]) * foot.basis
		var ankle_at := middle - foot.basis * ((steel[1] + steel[2]) * 0.5)
		footing.move_foot(skeleton, leg, foot, ankle_at - foot.origin)


## Turns thigh and shin as one piece about the line from hip to ankle, so that the knee stays the hinge it is.
func _turn_leg(skeleton: Skeleton3D, leg: PackedInt32Array, ankle: Vector3, angle: float) -> void:
	var thigh := skeleton.get_bone_global_pose(leg[0])
	var shin := skeleton.get_bone_global_pose(leg[1])
	# That line points down, so upwards it is the way the toes go.
	var round := Basis((thigh.origin - ankle).normalized(), angle)
	thigh.basis = round * thigh.basis
	shin = Transform3D(round * shin.basis, thigh.origin + round * (shin.origin - thigh.origin))
	skeleton.set_bone_global_pose(leg[0], thigh)
	skeleton.set_bone_global_pose(leg[1], shin)
