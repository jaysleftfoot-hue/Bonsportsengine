class_name AgeLooks
extends RefCounted
## What the years do to how a player looks and how he carries himself, each in his own way: one is grey at 32 and another has
## not a white hair at 40. Everything comes from his age and from the "details" number in his looks, so it changes a little
## every season, never goes back, and is the same in every save, old ones too. The weight he puts on is in AgeCurve, because the
## game is played with it.

## When the average player finds his first grey hairs, how far players are from that, and how many years later he is as grey as he gets.
const GREYS_AT := 33.0
const GREYS_SPREAD := 3.5
const GREYS_FOR := 13.0
const MOST_GREY := 0.8
## A beard is ahead of the hair on his head by this many years.
const BEARD_FIRST := 2.5
## From when to when the skin gets its lines, and how many years the ice, the sun and the pucks put on or take off that.
const LINES := Vector2(20.0, 40.0)
const LINES_SPREAD := 2.0
## How much further back every hairline goes from 24 on, in metres at 40, for those whose hair stays and those who lose it: all of it
## alike (x), and more at the temples (y).
const RETREATS := {"low": Vector2(0.002, 0.006), "high": Vector2(0.004, 0.011), "receding": Vector2(0.006, 0.010)}
## Before this age the longest beards are still scruff.
const GROWN_BEARD := 22
const LONG_BEARDS: Array[String] = ["short beard", "full beard", "trimmed beard"]
## A stride of a teenager and of a man of 38 or more against that of one in his prime: how much speed it takes to need another one, and how
## long it lasts. A boy takes many light ones. An old hand takes few, and gets more out of each.
const STRIDE_NEEDS := Vector2(0.84, 1.16)
const STRIDE_LASTS := Vector2(0.92, 0.90)
## How much deeper a boy sits in his skates while he plays, and how much he comes up and down with every stride, in metres.
const SITS := 0.022
const BOUNCES := 0.022
## How much straighter an old hand holds his back, in radians: while he plays, and while nothing asks anything of him.
const STRAIGHT := 0.055
const RESTS := 0.150


## His own share of luck for one thing that ages, about -2 to 2.
static func _luck(player: Player, what: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [what, int(player.looks.get("details", 0))])
	return clampf(rng.randfn(0.0, 1.0), -2.0, 2.0)


## The share of his hair that has gone grey.
static func grey(player: Player, for_beard := false) -> float:
	var starts := GREYS_AT + _luck(player, "grey") * GREYS_SPREAD - (BEARD_FIRST if for_beard else 0.0)
	return MOST_GREY * smoothstep(0.0, 1.0, clampf((player.age - starts) / GREYS_FOR, 0.0, 1.0))


## How deep the lines in his skin are, from 0 to 1.
static func lines(player: Player) -> float:
	return clampf((player.age - LINES.x + _luck(player, "lines") * LINES_SPREAD) / (LINES.y - LINES.x), 0.0, 1.0)


## How far his hairline has gone back since he was young, in metres: everywhere and at the temples.
static func hairline(player: Player) -> Vector2:
	return (RETREATS[player.looks["hairline"]] as Vector2) * clampf((player.age - 24.0) / 16.0, 0.0, 1.0) * (1.0 + _luck(player, "hairline") * 0.4)


## What his age makes of the beard he would like to have.
static func beard(player: Player, kind: String) -> String:
	return "scruff" if player.age < GROWN_BEARD and kind in LONG_BEARDS else kind


## How he skates and stands, for SkaterFigure and BodyMotion.
static func carriage(player: Player) -> Carriage:
	var made := Carriage.new()
	if player.is_goalie():
		return made
	var young := smoothstep(0.0, 1.0, clampf((25.0 - player.age) / 6.0, 0.0, 1.0))
	var old := smoothstep(0.0, 1.0, clampf((player.age - 29.0) / 9.0, 0.0, 1.0))
	made.needs = lerpf(1.0, STRIDE_NEEDS.x, young) * lerpf(1.0, STRIDE_NEEDS.y, old)
	made.lasts = lerpf(1.0, STRIDE_LASTS.x, young) * lerpf(1.0, STRIDE_LASTS.y, old)
	made.sits = SITS * young
	made.bounces = BOUNCES * young
	made.straight = STRAIGHT * old
	made.rests = RESTS * old
	return made


class Carriage:
	## Against a man in his prime: the speed that takes one more stride, and how long a stride lasts.
	var needs := 1.0
	var lasts := 1.0
	var sits := 0.0
	var bounces := 0.0
	var straight := 0.0
	var rests := 0.0

	func is_plain() -> bool:
		return sits < 0.001 and bounces < 0.001 and straight < 0.001

	## How low he sits (x, metres) and how far he straightens his back (y, radians): `easy` is 1 when he has nothing to do,
	## `stride` goes from 1 to 0 during each stride, and `moves` is how much he is skating at all, 0 to 1.
	func now(easy: float, stride: float, moves: float) -> Vector2:
		return Vector2((sits * (1.0 - easy) + bounces * sin(PI * clampf(stride, 0.0, 1.0))) * moves, lerpf(straight, rests, easy))
