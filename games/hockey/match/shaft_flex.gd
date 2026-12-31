class_name ShaftFlex
extends RefCounted
## How a stick's shaft bends when he leans on it for a shot, and springs back when the puck is away. His top hand and the blade on the ice
## hold its ends, and his lower hand pushes between them, so it bows out towards the shot there: a beam held at both ends with a load on
## it. How much depends on how hard that man can push, by his weight and strength, and on how stiff his shaft is. Only how it looks: what
## the puck does is all the engine's.

## The share of his weight he gets onto the shaft: with a slap shot, and with a wrist shot or a backhand.
const LEANS_SLAP := 0.9
const LEANS_WRIST := 0.6
## When he does it, in seconds from when the puck leaves: it starts, it is all on, and it is all off again. A slap shot's blade hits the ice
## just before the puck, and a wrist shot is leaned on all the way from behind him.
const SLAP := Vector3(-0.06, -0.012, 0.02)
const WRIST := Vector3(-0.17, -0.03, 0.02)
## A shaft's flex is the pounds that bend it an inch in the middle, held at two points this far apart, in metres. Players use about half
## of what they weigh in pounds.
const HELD_APART := 1.07
const POUNDS_AN_INCH := 175.1
const FLEX := Vector2(70.0, 112.0)
## How often it swings to and fro in a second when it is let go, and how soon that dies away in his gloves.
const SWINGS := 15.0
const DIES := 0.28
## No shaft is bent further than this, in metres: it would break.
const MOST := 0.095
const LEAST := 0.002

## How far it is bent where the lower hand is, in metres, below 0 when it swings back the other way.
var bend := 0.0
## 1 for a forehand and -1 for a backhand.
var way := 1.0

var _speed := 0.0
var _load := 0.0
var _stiff := 1.0
var _at := INF
var _phases := WRIST


## `leaves_in` is how long until the puck goes.
func starts(move: String, leaves_in: float, weight: float, strength: float) -> void:
	_phases = SLAP if move == "shoot" else WRIST
	way = -1.0 if move == "backhand" else 1.0
	_load = weight * 9.81 * (LEANS_SLAP if move == "shoot" else LEANS_WRIST) * (0.7 + strength * 0.004)
	_stiff = clampf(weight * 1.1, FLEX.x, FLEX.y) * POUNDS_AN_INCH
	_at = -leaves_in


func still() -> void:
	bend = 0.0
	_speed = 0.0
	_at = INF


## `hand` is how far down the shaft his lower hand is, and `length` how long it is to the heel, in metres.
func advance(time: float, hand: float, length: float, holds: float) -> void:
	if _at == INF and absf(bend) < LEAST and absf(_speed) < 0.02:
		bend = 0.0
		return
	if time <= 0.0:
		return
	_at += time
	if _at > 0.6:
		_at = INF
	var on := smoothstep(_phases.x, _phases.y, _at) * (1.0 - smoothstep(0.0, _phases.z, _at)) if _at < INF else 0.0
	var beyond := maxf(length - hand, 0.0)
	var wants := minf(16.0 * _load * on * holds * pow(hand * beyond, 2.0) / (_stiff * pow(HELD_APART, 3.0) * length), MOST)
	# A weight on a spring, worked out exactly, so that it is the same however fast the pictures come.
	var pace := TAU * SWINGS
	var fades := DIES * pace
	var turns := pace * sqrt(1.0 - DIES * DIES)
	var off := bend - wants
	var push := (_speed + fades * off) / turns
	var left := exp(-fades * time)
	bend = wants + left * (off * cos(turns * time) + push * sin(turns * time))
	_speed = left * (_speed * cos(turns * time) - (fades * push + turns * off) * sin(turns * time))
	bend = clampf(bend, -MOST, MOST)
