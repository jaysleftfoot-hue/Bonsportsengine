class_name CheckLine
extends RefCounted
## How a defender goes for a check: whether it is a good moment, how early he starts, and what line he takes. All of it is how well he
## checks and his defensive sense together. A smart, good checker reads where the carrier will be and is there soon, straight through him.
## A poor one sees it late, skates at where the carrier was and only gets a piece of him. How hard it lands is up to HitForce.

## His checking accuracy counts here. How hard he hits is his checking power. It counts from this rating, and this many points of it are as much as one step of defensive sense.
const USUAL := 70.0
const POINTS := 14.0
const MOST := 2.0
## From how far away an ordinary checker starts his run, in metres, and what each step of knack adds.
const STARTS := 3.5
const EARLIER := 0.45
## How much of the way to the meeting point an ordinary checker reads, and what each step adds. At 1 he heads for the right place at once.
const READS := 0.7
const READS_MORE := 0.17
## How far beside the middle of him an ordinary checker's line goes, in metres, and what each step takes off.
const BESIDE := 0.26
const STRAIGHTER := 0.1


## How good he is at it, from -MOST to MOST, 0 for an ordinary checker.
static func knack(man: LiveGame.Man) -> float:
	return clampf(((man.checking + man.body.accuracy - USUAL) / POINTS + man.defends) * 0.5, -MOST, MOST)


## How near the carrier has to be before he starts his run, in metres.
static func starts(man: LiveGame.Man) -> float:
	return STARTS + EARLIER * knack(man)


## How far beside the carrier's middle his line will be this time, in metres. Drawn once for each check.
static func misses_by(man: LiveGame.Man, rng: RandomNumberGenerator) -> float:
	return rng.randfn(0.0, clampf(BESIDE - STRAIGHTER * knack(man), 0.05, 0.5))


## Seconds until he can meet somebody who keeps going as he does now.
static func meets_in(man: LiveGame.Man, on: LiveGame.Man) -> float:
	var gap := on.pos - man.pos
	var speed := maxf(man.top(), 1.0)
	var a := speed * speed - on.vel.length_squared()
	var b := gap.dot(on.vel)
	var root := b * b + a * gap.length_squared()
	if a < 0.5 or root < 0.0:
		return clampf(gap.length() / speed, 0.0, 1.0)
	return clampf((b + sqrt(root)) / a, 0.0, 1.0)


## How often he takes this chance, against 1. Somebody who knows how waits for a good one: the carrier close to his line and not
## skating away from him. Somebody who doesn't goes at anything.
static func takes(man: LiveGame.Man, on: LiveGame.Man) -> float:
	var way := man.pos.direction_to(on.pos)
	var comes := (man.vel - on.vel).dot(way)
	var good := smoothstep(0.0, 5.0, comes)
	return lerpf(1.0, 0.4 + 1.2 * good, clampf(0.5 + 0.25 * knack(man), 0.0, 1.0))


## Where he skates now, at full speed.
static func skates(man: LiveGame.Man, on: LiveGame.Man, beside: float) -> Vector2:
	var reads := clampf(READS + READS_MORE * knack(man), 0.2, 1.0)
	var there := on.pos + on.vel * meets_in(man, on) * reads
	var line := man.pos.direction_to(there)
	return (there + line.orthogonal() * beside - man.pos).normalized() * man.top()
