class_name MatchDirector
extends RefCounted
## What the 3D view shows: the players, the puck, the score and the clock, one step of the game at a time. LiveDirector
## fills it in from the game that is being played. The figures, the officials, the cameras and the TV graphics read it.
##
## It has no nodes, so it can run with or without a view. Positions are Vector2(x, z) in metres and
## match the rink scene. Side 0 is home, 1 is away.

enum Phase {LINE_UP, PLAY, WHISTLE, FINISHED}

const STEP := 0.05

const HALF_LENGTH := 30.48
const HALF_WIDTH := 12.954
const CORNER_RADIUS := 8.534
const GOAL_LINE := 27.127
const BLUE_LINE := 7.77
const END_DOT := Vector2(21.03, 6.7)

## From the middle of a player to the blade of his stick.
const STICK := 0.9
## And to a puck on his forehand: this far to his left, and this far in front. In the 3D view everyone shoots left for now.
const BLADE := Vector2(0.32, 1.02)
## How long before letting go a passer makes his move.
const PASS_MOVE := 0.1
## Seconds the puck falls at a faceoff.
const DROP_TIME := 0.4


class Skater:
	var player: Player
	var side := 0
	var role := ""
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var facing := Vector2.RIGHT
	## On the way off the ice.
	var leaving := false
	## For goalies: whether he's on his way across.
	var slides := false
	## The last big move ("shoot", "pass" or "save") and how many there have been, for the view to animate.
	var move := ""
	var move_count := 0
	## Where he was and how fast he went before this step, for the view to draw what is in between.
	var was := Vector2.ZERO
	var was_vel := Vector2.ZERO
	## How his speed is changing, in m/s².
	var accel := Vector2.ZERO
	## Where he's heading. It follows where he should be with a little delay.
	var aim := Vector2.INF
	## How fast his body is turning, in radians a second.
	var spin := 0.0
	## What bumps and checks have done to his speed since the view last looked. The view clears it.
	var knock := Vector2.ZERO
	## Seconds left off balance, and seconds left on the ice after a fall.
	var stagger := 0.0
	var down := 0.0
	var falls := 0
	## How long this fall keeps him down altogether, and the last part of it, spent getting up.
	var down_for := 0.0
	var up_for := 0.0
	## How he carries himself while play is stopped, such as "hug" or "tired", for the view to act out. See Stoppage.
	var mood := ""
	## What he's looking at while play is stopped, or infinite for nothing in particular.
	var gaze := Vector3.INF
	## Whether he means to touch someone: a hug, a shove or a pat on the pads.
	var is_close := false
	## The post a goalie is hugging: 1 for the one on his left, -1 for the right and 0 for neither, and whether he is down on
	## the ice there.
	var post := 0
	var is_low := false
	## Where a goalie thinks the puck is, or infinite when he just looks at it.
	var sees := Vector2.INF

	## How soon a shot he starts leaves his stick, in seconds.
	var strikes_in := 0.35

	func start_move(name: String) -> void:
		move = name
		move_count += 1

	func place(spot: Vector2) -> void:
		pos = spot
		was = spot
		was_vel = vel
		accel = Vector2.ZERO

	## Where to draw him, `ahead` seconds into the step that was just made.
	func seen(ahead: float) -> Vector2:
		return was.cubic_interpolate(pos, pos - was_vel * STEP * 2.0, was + vel * STEP * 2.0, clampf(ahead / STEP, 0.0, 1.0))


## What is known of the game so far. See LiveGame.result().
var result: GameResult
var goals: Array[int] = [0, 0]
var shots: Array[int] = [0, 0]
var phase := Phase.LINE_UP
var period := 1
## Seconds left in the period.
var clock := 0.0
## Everyone who can be seen, including players coming on and going off.
var skaters: Array[Skater] = []
var puck := Vector2.ZERO
var puck_vel := Vector2.ZERO
var puck_height := 0.0
var carrier: Skater
## The side that just scored, or -1. Lasts until the next faceoff.
var celebrating := -1
## Everyone in uniform, by side.
var dressed: Array[Array] = [[], []]
## The player who just got a penalty, until the next faceoff.
var sent_off: Player
## What the camera should look at while play is stopped, or null.
var stoppage: Stoppage
var faceoff_spot := Vector2.ZERO
## How often the puck was sent on its way, so that the view notices each time.
var launches := 0
## What was hit hard during the last step, for the view: { what ("body", "boards", "glass", "post" or "net"), at (x, height, z), speed }
var thuds: Array[Dictionary] = []

var _rules: Dictionary
var _teams: Array[Team]
var _players := {}
## Where the puck was during the last step.
var _trail := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## Whether the linesman's arm is up for icing.
var _sent_early := false
var _past_break := false


func _init(home: Team, away: Team, rules: Dictionary) -> void:
	_rules = rules
	_teams = [home, away]
	for team in _teams:
		for player in team.everyone():
			_players[player.id] = player


func is_finished() -> bool:
	return phase == Phase.FINISHED


func is_overtime() -> bool:
	return false


func period_text() -> String:
	return "P%d" % period


## Which way a side is shooting: 1 towards +x, -1 towards -x. Teams swap ends each period.
func attack_direction(side: int) -> float:
	return 1.0 if (side == 0) == (period % 2 == 1) else -1.0


## Seconds since the last faceoff, or below zero until the next one. INF when nothing is acted out for it here.
func from_faceoff(_ahead: float) -> float:
	return INF


## The side that won the last faceoff, how the puck left it, and a number that no other faceoff has.
func last_draw() -> Array:
	return [-1, Vector2.ZERO, 0]


func time_to_faceoff() -> float:
	return 0.0


## For the score graphic: { skaters (per side, without the extra one for a goalie), left (seconds until that changes,
## or 0 when nobody is short), empty (per side, whether the goalie is off) }.
func strength() -> Dictionary:
	return {"skaters": [5, 5], "left": 0.0, "empty": [false, false]}


## Whether play has stopped and nobody lines up again: the end of a period or the game.
func is_period_over() -> bool:
	return false


## How much of the period is left, from 0 to 1.
func clock_share() -> float:
	return 0.0


## Whether a goalie has the puck in his glove or under him, where nobody sees it.
func is_covered() -> bool:
	return false


## Where to draw the puck, `ahead` seconds into the step that was just made: (x, height, z).
func puck_seen(ahead: float) -> Vector3:
	var at := clampf(ahead / STEP, 0.0, 1.0) * (_trail.size() - 1)
	var from := mini(int(at), _trail.size() - 2)
	return _trail[from].lerp(_trail[from + 1], at - from)


func step() -> void:
	pass


## Simulates the rest of the period, a bit at a time so that the picture never freezes. Between periods it is the next one.
func start_sim_period() -> void:
	_past_break = is_period_over()


## Goes on with it for so many milliseconds. Returns whether the period is over, or the game.
func sim_period(milliseconds: int) -> bool:
	var until := Time.get_ticks_msec() + milliseconds
	while not is_finished():
		if _past_break:
			_past_break = is_period_over()
		elif is_period_over():
			return true
		if Time.get_ticks_msec() >= until:
			return false
		step()
	return true


func puck_holder() -> Skater:
	return carrier


## Seconds until he shoots or passes, or infinite.
func lets_go_in() -> float:
	return INF


func pass_way() -> Vector2:
	return Vector2.ZERO


func puck_soon(_ahead: float, _seconds: float) -> Vector2:
	return puck


## Where somebody who isn't on the ice is: { spot, standing, in_box }, or {} if he isn't here.
func resting_place(_player: Player, _side: int) -> Dictionary:
	return {}


func skater_for(id: int) -> Skater:
	for skater in skaters:
		if skater.player.id == id:
			return skater
	return null


## The closest point inside the boards.
static func inside_rink(point: Vector2, margin: float) -> Vector2:
	var inset := Vector2(HALF_LENGTH - CORNER_RADIUS, HALF_WIDTH - CORNER_RADIUS)
	var corner := point.abs() - inset
	var radius := CORNER_RADIUS - margin
	if corner.x > 0.0 and corner.y > 0.0:
		if corner.length() <= radius:
			return point
		return (inset + corner.normalized() * radius) * point.sign()
	return point.clamp(-inset - Vector2.ONE * radius, inset + Vector2.ONE * radius)


## Pushes a point out of a circle around each net.
static func outside_nets(point: Vector2, radius: float) -> Vector2:
	var net := Vector2(signf(point.x) * (GOAL_LINE + 0.7), 0)
	var offset := point - net
	if offset.length_squared() >= radius * radius or offset.is_zero_approx():
		return point
	return net + offset.normalized() * radius
