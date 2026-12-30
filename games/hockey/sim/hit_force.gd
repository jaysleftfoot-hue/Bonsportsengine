class_name HitForce
extends RefCounted
## How hard one player hits another. Worked out once for each hit, in this one place, and everything that comes of it follows
## from it: where the two of them go, how long he staggers, whether he goes down, and how likely and how bad an injury is.
##
## The man who hits brings his weight, the speed he really comes in with, and what his strength and his checking make of it. There is no hit
## without speed: somebody who catches up with a man from behind leans on him and doesn't flatten him. The man who is hit
## has his own weight, strength and balance against it, and his legs if he saw it coming. How much of him is hit matters as much as the
## speed: straight through the middle he gets all of it, and a shoulder that only brushes past him gives him very little. Most hits are a shoulder and a push.
## Caught square with speed, by somebody big and strong who knows how to do it, is another matter.

## Closing slower than this, in m/s, it is only a bump. The bodies deal with that by themselves, and nobody writes down a hit.
const LEAST := 3.6
## Two bodies touch when the one is heading for less than this far beside the middle of the other, in metres: two half chests with their
## pads on. This much of it still counts as dead on.
const TOUCH := 0.64
const DEAD_ON := 0.12
## Less of him than this is brushing past, and no hit.
const BRUSH := 0.15
## What is left of a blow that only just catches him.
const SCRAPE := 0.2
## What a usual checker adds with his legs and his shoulder, as a share of the speed the two come together with: when he only gets a piece
## of him, and when he gets all of him.
const DRIVE := Vector2(0.05, 0.55)
## What a point of checking and a point of strength add to that. Somebody of USUAL in both drives as he always has.
const CHECKING := 0.012
const STRENGTH := 0.011
const USUAL := 70.0
## Closing speeds, in m/s, between which catching somebody square starts to count, and how much it adds at the most.
const SPEED := Vector2(3.5, 8.0)
const SQUARE := 0.35
## How much of a push a strong man takes in his legs and his body instead of being moved by it, for each point of strength.
const STANDS := 0.0055
## The share of a blow along his skates that tips him over.
const ALONG := 0.75
## The share of being driven into the boards that tips him over.
const BOARDS := 0.45
## A player of usual balance goes down from this much, in m/s, and each point of balance is worth this. Most men stay on their feet, even after a good hit.
const DOWN := 5.3
const BALANCE := 0.018
## A hit he feels this much, in m/s, hurts as often as the average one. How fast that grows with the force, and where it ends.
const HURTS_AT := 2.9
const HURTS_POWER := 2.5
const HURTS_MOST := 8.0
## From how light to how heavy a blow injuries get worse, in m/s.
const BAD := Vector2(2.0, 7.0)

## What is still to be done to the speed of the man who is hit and of the one who hits him, in m/s.
var change := Vector2.ZERO
var back := Vector2.ZERO
## How hard it lands on him, in m/s: how much of it his legs, his balance and his edges have to deal with. Everything below
## follows from this.
var force := 0.0
## How fast the two really came together, in m/s.
var speed := 0.0
## How much of him was hit, from 0 for a scrape to 1 for dead on.
var contact := 0.0
var kind := "glancing"
var falls := false
var stagger := 0.0
## The same for the man who hit: somebody light and weak bounces off a big one.
var bounce := 0.0
## How likely an injury is, against 1 for an average hit, and how bad it is if there is one, from 0 to 1.
var hurts := 0.0
var severity := 0.0
## Whether the boards were behind him.
var pinned := false


## A check. `closing` is how fast the two came at each other, `luck` from 0 to 1 how well he gets hold of him, and `braced` from 0 to 1 how
## much the other takes in his legs because he saw it coming.
static func check(by: LiveGame.Man, on: LiveGame.Man, closing: float, luck: float, braced: float) -> HitForce:
	var hit := HitForce.new()
	hit.speed = closing
	hit.contact = full(by, on)
	var way := toward(by, on)
	var share := lerpf(DRIVE.x, DRIVE.y, luck) * drives(by) * on.body.target
	# He can only drive through what he has got hold of.
	share *= hit.contact
	# However strong he is, his legs add no more than he already comes in with.
	var push := way * maxf(closing, 0.0) * minf(share, 1.0)
	# All of it from the speeds they came with. Their bodies may have met already in this step: then only the rest is still to come.
	var after := Contact.collide(by.vel_in + push, on.vel_in, Contact.weight(by.player), Contact.weight(on.player), way)
	var slowed := after[0] - push - by.vel_in
	var moved := (after[1] - on.vel_in) * stands(on)
	var skates := on.vel_in.normalized() if on.vel_in.length() > 0.8 else on.facing
	# Caught square he has nothing set against it, so more of the same blow goes through him.
	var caught := 1.0 + SQUARE * square(by, on, braced) * smoothstep(SPEED.x, SPEED.y, closing) * sqrt(luck)
	var tips := tipping(moved, skates) * (1.0 - braced) * on.body.tips * lands(hit.contact) * caught
	var ahead := on.pos + way * Contact.NEAR_BOARDS
	var inside := MatchDirector.inside_rink(ahead, 0.3)
	if not inside.is_equal_approx(ahead):
		# Pinned: the boards stop what the check gave him, and that is a second hit.
		var wall := ahead.direction_to(inside)
		var into := maxf(-(on.vel_in + moved).dot(wall), 0.0) * (1.0 + Contact.BOARDS_BOUNCE)
		tips = Vector2(tips, into * BOARDS * (1.0 - braced) * lands(hit.contact)).length()
		moved += wall * into
		hit.pinned = true
	var balance := on.body.feet(on.skate, on.checking)
	var how := Contact.result(tips, balance, true)
	hit.falls = tips > DOWN + (balance - USUAL) * BALANCE
	hit.stagger = how["stagger"]
	hit.bounce = clampf((slowed.length() * by.body.tips * lands(hit.contact) - 1.0) * 0.18 * (1.35 - by.body.feet(by.skate, by.checking) * 0.005), 0.0, 0.5)
	hit.back = by.vel_in + slowed - by.vel
	hit.change = on.vel_in + moved - on.vel
	hit._land(tips)
	return hit


## How much of a blow tips him over. Across his skates there is nothing to hold him, and that is all of it. Along them he can roll with it.
## Two who meet head on both bring their speed, so that is still a big one.
static func tipping(moved: Vector2, skates: Vector2) -> float:
	return Vector2(moved.cross(skates), moved.dot(skates) * ALONG).length()


## Somebody who runs right into him without having set out to. Their bodies have dealt with the push by themselves, so this only says
## how hard it was.
static func ran_into(by: LiveGame.Man, on: LiveGame.Man, closing: float, braced: float) -> HitForce:
	var hit := HitForce.new()
	hit.speed = closing
	hit.contact = full(by, on)
	var after := Contact.collide(toward(by, on) * closing, Vector2.ZERO, Contact.weight(by.player), Contact.weight(on.player), toward(by, on))
	hit._land(after[1].length() * stands(on) * (1.0 - braced) * on.body.tips * 0.8 * lands(hit.contact))
	return hit


## From the one to the other as they were the moment they touched. By the end of the step they have bounced apart already, and at speed that
## is far enough to be beside each other instead of in front.
static func toward(by: LiveGame.Man, on: LiveGame.Man) -> Vector2:
	return by.met[on] if by.met.has(on) else by.pos.direction_to(on.pos)


## How much of him is hit, from 0 to 1, like two cars: 1 when the one is heading straight for the middle of the other, and less and less
## the further beside it he goes. A broad man is easier to catch full.
static func full(by: LiveGame.Man, on: LiveGame.Man) -> float:
	var near := touch(by, on)
	var apart: Vector2 = by.met[on] * near if by.met.has(on) else on.pos - by.pos
	var beside := absf(apart.cross((by.vel_in - on.vel_in).normalized()))
	return clampf((near - beside) / (near - DEAD_ON), 0.0, 1.0)


## How far apart their middles are when their bodies touch, in metres. Broad men touch sooner.
static func touch(one: LiveGame.Man, two: LiveGame.Man) -> float:
	return TOUCH * (one.body.width + two.body.width) * 0.5


## The share of a blow that lands on him with this much contact.
static func lands(contact_made: float) -> float:
	return lerpf(SCRAPE, 1.0, contact_made)


## How hard he drives into somebody with his legs and his shoulder, against a usual checker.
static func drives(man: LiveGame.Man) -> float:
	return clampf(1.0 + (man.checking + man.body.power - USUAL) * CHECKING + (man.body.strength - USUAL) * STRENGTH, 0.4, 1.7)


## How much of a push moves him, against somebody of usual strength.
static func stands(man: LiveGame.Man) -> float:
	return clampf(1.0 - (man.body.strength - USUAL) * STANDS, 0.8, 1.2)


## How square he is caught, from 0 to 1: he didn't see it, he has only just got the puck or reaches for it, he is turning, or he is
## already off balance.
static func square(by: LiveGame.Man, on: LiveGame.Man, braced: float) -> float:
	if braced > 0.0:
		# He saw it coming.
		return 0.0
	var caught := 0.45
	caught += 0.25 * clampf(on.reach.length(), 0.0, 1.0)
	caught += 0.2 * clampf(absf(on.spin) / 3.0, 0.0, 1.0)
	caught += 0.25 if on.stagger > 0.0 else 0.0
	# Straight through the middle of him, not past his shoulder.
	return clampf(caught, 0.0, 1.0) * smoothstep(0.4, 0.9, full(by, on))


func _land(felt: float) -> void:
	force = felt
	kind = Contact.result(felt, USUAL, false)["kind"]
	hurts = minf(pow(felt / HURTS_AT, HURTS_POWER), HURTS_MOST)
	severity = smoothstep(BAD.x, BAD.y, felt)


## What goes into the note of the hit, for whoever wants to know how hard it was: the game's sounds, the paper, injuries.
func note(on: LiveGame.Man) -> Dictionary:
	return {"on": on.player.id, "force": force, "speed": speed, "contact": contact, "kind": kind, "hurts": hurts, "severity": severity}
