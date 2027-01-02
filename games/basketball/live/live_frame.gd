class_name LiveFrame
extends RefCounted
## Everything that can be seen at one moment of a live game. The picture is drawn between two of these, and replays are old ones.

## One player at that moment.
class Pose:
	var at := Vector2.ZERO
	var high := 0.0
	var speed := Vector2.ZERO
	var face := Vector2.RIGHT
	var left := Vector3.ZERO
	var right := Vector3.ZERO
	## How fast each hand moves, in the world.
	var left_pace := Vector3.ZERO
	var right_pace := Vector3.ZERO
	## Whether each hand is on its way to something, and whether it is on the ball.
	var goes_left := false
	var goes_right := false
	var on_left := false
	var on_right := false
	var crouch := 0.0
	## How long until he takes off from one foot, 0 if he doesn't.
	var leaves := 0.0
	var toes := 0.0
	## He is at the line for a free throw.
	var free := false
	var low := 0.0
	var stoop := 0.0
	var up := false
	var act := LiveMan.Do.NOTHING
	var has_ball := false
	var dribbles := false
	var main_hand := 1
	var knock := Vector2.ZERO
	## Off his feet: see LiveMan.
	var fall := 0.0
	var on_back := true
	var fall_side := 0
	var fall_hard := 0.0
	## The dribble: which move, the hand it started in, how far it is (see LiveDribble), how far he folds over and how good he is.
	var trick := LiveDribble.Move.POUND
	var trick_hand := 1
	var beat := 0.0
	var hunch := 0.0
	var palm := Vector3.UP
	var handles := 50.0
	## A jump shot: his form, and how far he is, from 0 to 1 as he leaves the floor.
	var form: LiveShot.Form
	var shot := 0.0
	## How long ago the ball left his hands in a pass.
	var gone := 0.0
	## The middle of the rim he shoots at, and whether he goes up off one foot.
	var rim := Vector3.ZERO
	var one_foot := false
	## A dunk: how far it is (see LiveDunk, below 0 when he is in none), how many feet he goes up from, and which hands hold the rim.
	var dunk := -1.0
	var feet := 1
	## How far he is in a jump, and which recorded one his body follows (see LiveMan.leap_on).
	var leap := -1.0
	var leap_kind := 2
	var leap_take := 0
	## He keeps his shoulders square instead of throwing one of them at the rim.
	var square := false
	var hooks_left := false
	var hooks_right := false
	## How far his legs swing out from under his shoulders.
	var swing := Vector2.ZERO
	## The game is on, and he is in it.
	var alert := false
	## The other team has the ball.
	var defends := false
	## The engine knows where his feet are (see LiveSteps): the places, the way they point, which are down, how far one in the air is,
	## and how far he is in a double step.
	var knows_feet := false
	var foot_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	var foot_yaw: Array[float] = [0.0, 0.0]
	var foot_down: Array[bool] = [true, true]
	var foot_share: Array[float] = [0.0, 0.0]
	## Where a foot in the air comes down and after how many seconds, or that it only hangs there and nobody knows yet.
	var foot_to: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	var foot_left: Array[float] = [0.0, 0.0]
	var foot_hangs: Array[bool] = [false, false]
	var phase := 0.0
	var walks := false
	## The foot he jumps off in a layup or a dunk off one foot.
	var off_foot := 0
	## What he shows with his hands (see LiveGesture), for how long he has, and with main_hand.
	var sign := 0
	var signed := 0.0
	## How much the game has taken out of him, from 0 to 1.
	var tired := 0.0


var time := 0.0
var ball := Vector3.ZERO
var spin := Vector3.ZERO
## Somebody has the ball in his hands, and how fast it moves with them.
var held := false
var pace := Vector3.ZERO
## By the player's id. The officials and the coaches are in `others`.
var men := {}
var others := {}


## Between two places without a corner at either of them, for how fast it was at both. A step is too long for straight lines.
static func between(from: Vector3, from_pace: Vector3, to: Vector3, to_pace: Vector3, share: float) -> Vector3:
	var back := share - 1.0
	return (from * (1.0 + 2.0 * share) + from_pace * LiveGame.STEP * share) * back * back + (to * (3.0 - 2.0 * share) + to_pace * LiveGame.STEP * back) * share * share


static func take(game: LiveGame) -> LiveFrame:
	var made := LiveFrame.new()
	made.time = game.time
	made.ball = game.ball.at
	made.spin = game.ball.spin
	made.held = game.holder != null and not game.bouncing
	made.pace = (game.ball.at - game.ball_was) / LiveGame.STEP
	for man: LiveMan in game.men + game.leaving:
		var pose := Pose.new()
		pose.at = man.at
		pose.high = man.high
		pose.speed = man.speed
		pose.face = man.face
		pose.left = man.hands[0]
		pose.right = man.hands[1]
		pose.left_pace = man.hand_velocity(0, LiveGame.STEP)
		pose.right_pace = man.hand_velocity(1, LiveGame.STEP)
		pose.goes_left = man.goes[0] != null
		pose.goes_right = man.goes[1] != null
		pose.crouch = man.crouch
		pose.toes = man.toes
		pose.free = game.phase == LiveGame.Phase.FREE and man == game.free_shooter
		pose.low = man.low
		pose.stoop = man.stoop
		pose.hunch = man.hunch
		if man.act == LiveMan.Do.SHOOT:
			pose.form = man.plan.get("form")
			pose.shot = clampf(man.since / float(man.plan["up"]), 0.0, 1.0)
		elif man.act == LiveMan.Do.PASS and man.plan.has("up"):
			# The recorded pass takes 0.43 s from the belly until it is gone. He starts somewhere in it.
			pose.shot = clampf(1.0 - (float(man.plan["up"]) - man.since) / 0.43, 0.0, 1.0)
			pose.gone = maxf(man.since - float(man.plan.get("left", man.since)), 0.0)
		pose.rim = Vector3(game.hoop(man.side).x, Basket.HEIGHT, 0)
		pose.one_foot = man.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK] and man.plan.get("running", true) and man.plan.get("feet", 1) == 1
		pose.feet = man.plan.get("feet", 1) if man.act == LiveMan.Do.DUNK else 1
		pose.dunk = man.plan.get("on", -1.0) if man.act == LiveMan.Do.DUNK else -1.0
		pose.leap = man.leap_on()
		pose.leap_kind = man.leap_kind()
		pose.leap_take = man.leap_take()
		pose.square = man.act == LiveMan.Do.DUNK and man.plan.get("style", "") in ["reverse", "two", "back"]
		pose.hooks_left = man.grips[0] != null
		pose.hooks_right = man.grips[1] != null
		pose.swing = man.swing
		pose.leaves = float(man.plan["up"]) - man.since if (pose.one_foot or pose.feet == 2) and not man.is_up() and not man.plan.get("jumped", false) else 0.0
		pose.off_foot = man.plan.get("off", 1 - man.ball_hand) if pose.one_foot else 1 - man.ball_hand
		if man.steps and man.steps.on:
			pose.knows_feet = true
			pose.phase = man.steps.phase
			pose.walks = man.steps.walks()
			for i in 2:
				var foot := man.steps.feet[i]
				pose.foot_at[i] = foot.at
				pose.foot_yaw[i] = foot.yaw
				pose.foot_down[i] = foot.is_down
				pose.foot_share[i] = foot.share
				pose.foot_left[i] = man.steps.left(i)
				pose.foot_hangs[i] = man.steps.hangs(i)
				pose.foot_to[i] = man.steps.lands_at(i)
		pose.up = man.is_up()
		pose.tired = 1.0 - man.line.energy if man.line else 0.0
		pose.alert = man in game.men and (game.phase in [LiveGame.Phase.LIVE, LiveGame.Phase.TIP] or (game.phase == LiveGame.Phase.FREE and man.low > 0.5))
		pose.defends = pose.alert and man.side != game.attack
		pose.act = man.act
		pose.knock = man.knock
		pose.fall = man.fall
		pose.on_back = man.on_back
		pose.fall_side = man.fall_side
		pose.fall_hard = man.fall_hard
		pose.main_hand = man.ball_hand
		if game.holder == man:
			pose.has_ball = true
			pose.dribbles = game.dribbling
			if game.dribbling:
				pose.trick = game.handle.move
				pose.trick_hand = game.handle.from_hand
				pose.beat = game.handle.beat
				pose.palm = game.handle.palm
				pose.handles = man.player.rating("ball_handle")
			pose.on_left = not game.bouncing and man.hands[0].distance_to(game.ball.at) < 0.22 and (not game.dribbling or man.ball_hand == 0)
			pose.on_right = not game.bouncing and man.hands[1].distance_to(game.ball.at) < 0.22 and (not game.dribbling or man.ball_hand == 1)
		made.men[man.player.id] = pose
	return made
