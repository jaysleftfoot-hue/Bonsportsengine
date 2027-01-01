class_name BseSurface
extends RefCounted
## The ground a game is played on: how hard a shoe holds on it, how even that is, and what a ball gets back from it. Real grass has good
## and bad spots, wears out where most of the play is and tears; artificial turf holds the same everywhere. Water takes grip from both,
## more from grass. All numbers are estimates; only their order follows what is known of shoes and fields.
## Nothing here changes during a play, so that any number of men may ask it at the same time.

## What it holds dry, how much of that water can take, how uneven it is, how much is gone where it is worn, and for a ball: how much
## of its speed comes back, how it rubs, and how much of its rolling is left
## every time it touches the ground.
const KINDS := {
	"grass": {"grip": 1.24, "water": 0.28, "uneven": 0.11, "worn": 0.10, "bounce": 0.56, "rub": 0.60, "rolls": 0.9935},
	"turf": {"grip": 1.32, "water": 0.13, "uneven": 0.015, "worn": 0.02, "bounce": 0.66, "rub": 0.52, "rolls": 0.9960},
}
## What bodies were tuned on: their stops and cuts are as their ratings say where the ground holds this much.
const USUAL := 1.3
## The size of a good or a bad spot, in metres.
const SPOT := 1.6

var kind := "turf"
var wet := 0.0
var grip := 1.3
var uneven := 0.0
var worn := 0.0
var bounce := 0.62
var rub := 0.55
var rolls := 0.995
## Half the length and half the width of the worn part, and where its middle is: the middle of the field as the play sees it.
var wears := Vector2(38.0, 7.0)
var middle := Vector2.ZERO
var _seed := 0


func _init(its_kind := "turf", how_wet := 0.0, seed_used := 0) -> void:
	kind = its_kind if KINDS.has(its_kind) else "turf"
	wet = clampf(how_wet, 0.0, 1.0)
	_seed = seed_used
	var of: Dictionary = KINDS[kind]
	grip = of["grip"] * (1.0 - of["water"] * wet)
	uneven = of["uneven"]
	worn = of["worn"]
	bounce = of["bounce"] * (1.0 - 0.18 * wet)
	rub = of["rub"] * (1.0 - 0.35 * wet)
	rolls = of["rolls"] * (1.0 - 0.002 * wet)


## How hard the ground holds a shoe at this place.
func holds(x: float, z: float) -> float:
	var at := (Vector2(x, z) - middle) / SPOT
	var i := Vector2i(floori(at.x), floori(at.y))
	var u := at - Vector2(i)
	u = u * u * (Vector2(3, 3) - 2.0 * u)
	var good := lerpf(lerpf(_spot(i.x, i.y), _spot(i.x + 1, i.y), u.x), lerpf(_spot(i.x, i.y + 1), _spot(i.x + 1, i.y + 1), u.x), u.y)
	return grip * (1.0 + uneven * good) * (1.0 - worn * how_worn(x, z))


## 0 as it was sown, 1 played bare.
func how_worn(x: float, z: float) -> float:
	return smoothstep(1.3, 0.5, absf(x - middle.x) / wears.x) * smoothstep(1.3, 0.5, absf(z - middle.y) / wears.y)


## From -1 to 1, the same for the same place every time.
func _spot(x: int, z: int) -> float:
	var n := (x * 374761393 + z * 668265263 + _seed * 1274126177) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 32767.5 - 1.0
