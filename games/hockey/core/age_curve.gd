class_name AgeCurve
extends RefCounted
## What age does to a body, read whenever a game or a picture needs it. Nothing in here is ever written down: his ratings and his
## weight stay what they are, and Development alone decides how good he becomes. At the same ratings a teenager is lighter, has
## quicker legs and is easier to push around, and past thirty the first step is a little slower.
##
## Real top speeds of NHL skaters slide from their middle twenties on, forwards score most around 25 and play their best
## all-round hockey at 27 or 28. How weight changes with age is an estimate: nobody publishes it. Nothing here uses the league's
## own dice, so a player always ages the same way.

## How far a part of him stands above or below what his rating says at an age, in points. After 31 nothing more is added: from
## then on his ratings themselves go down, the legs first, and it would count twice.
const YOUNG := {
	"acceleration": [[17, 4.5], [20, 3.5], [24, 1.5], [27, 0.0], [31, -2.0]],
	"skating": [[17, 3.0], [20, 2.5], [24, 1.2], [27, 0.0], [31, -1.6]],
	"strength": [[17, -9.0], [20, -6.0], [23, -2.0], [26, 0.0], [31, 1.0]],
	"balance": [[17, -7.0], [20, -4.5], [23, -1.5], [26, 0.0], [31, 0.5]],
	"checking_power": [[17, -5.0], [20, -3.5], [23, -1.0], [26, 0.0], [31, 0.5]],
}
## What a body weighs at an age, against what it weighs at 27. It fills out until the middle twenties and thickens slowly later.
const WEIGHT := [[16, 0.90], [18, 0.93], [20, 0.957], [22, 0.978], [24, 0.992], [27, 1.0], [31, 1.004], [35, 1.018], [40, 1.035]]
## How much players differ in that: some fill out a lot and others stay lean.
const OWN_WAY := 0.35
## Someone built like this already has no more to put on, in kg per square metre.
const FULL := 28.0


## A value from one of the tables above, at any age.
static func at(points: Array, age: float) -> float:
	if age <= float(points[0][0]):
		return float(points[0][1])
	for i in range(1, points.size()):
		if age <= float(points[i][0]):
			return lerpf(float(points[i - 1][1]), float(points[i][1]), inverse_lerp(float(points[i - 1][0]), float(points[i][0]), age))
	return float(points[-1][1])


## How far a part of a skater stands above or below his rating for it because of his age, in points.
static func tilt(part: String, age: int) -> float:
	return at(YOUNG[part], age) if age > 0 else 0.0


## What he weighs at his age, in kilograms. What is saved with him is his weight as a grown man.
static func weight(player: Player) -> float:
	var grown := float(player.looks.get("weight", 90.0))
	if player.age <= 0:
		return grown
	var by := filled_out(player.age, own_way(player.looks)) - 1.0
	if by > 0.0:
		var build := grown / pow(float(player.looks.get("height", 186.0)) / 100.0, 2.0)
		by *= clampf((FULL - build) / 2.0, 0.0, 1.0)
	return grown * (1.0 + by)


## What a body weighs at this age against what it weighs at 27, for this player.
static func filled_out(age: int, own: float) -> float:
	return 1.0 + (at(WEIGHT, age) - 1.0) * (1.0 + own * OWN_WAY)


## His own way of putting weight on, from about -2 to 2. It goes by something that never changes and is in every save.
static func own_way(looks: Dictionary) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("weight/%d/%d" % [int(looks.get("details", 0)), int(looks.get("height", 0))])
	return clampf(rng.randfn(0.0, 1.0), -2.0, 2.0)
