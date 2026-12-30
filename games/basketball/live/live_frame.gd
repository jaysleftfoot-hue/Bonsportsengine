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
	## Whether each hand is on its way to something, and whether it is on the ball.
	var goes_left := false
	var goes_right := false
	var on_left := false
	var on_right := false
	var crouch := 0.0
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
	## The game is on, and he is in it.
	var alert := false


var time := 0.0
var ball := Vector3.ZERO
var spin := Vector3.ZERO
## By the player's id.
var men := {}


static func take(game: LiveGame) -> LiveFrame:
	var made := LiveFrame.new()
	made.time = game.time
	made.ball = game.ball.at
	made.spin = game.ball.spin
	for man: LiveMan in game.men + game.leaving:
		var pose := Pose.new()
		pose.at = man.at
		pose.high = man.high
		pose.speed = man.speed
		pose.face = man.face
		pose.left = man.hands[0]
		pose.right = man.hands[1]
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
		pose.up = man.is_up()
		pose.alert = man in game.men and (game.phase in [LiveGame.Phase.LIVE, LiveGame.Phase.TIP] or (game.phase == LiveGame.Phase.FREE and man.low > 0.5))
		pose.act = man.act
		pose.knock = man.knock
		man.knock = Vector2.ZERO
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
