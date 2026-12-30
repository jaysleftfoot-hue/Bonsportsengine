class_name HockeyFrame
extends RefCounted
## Everything that can be seen at one moment of a live hockey game, as basketball's LiveFrame is for basketball: numbers and
## words only, copied, with nothing in it that still belongs to the game. A picture can be drawn between two of these.
## The replays don't use it yet, they still keep their own pictures (see ReplayRecorder).

## What is kept of each man, by the names LiveGame.Man has for it. It is what LiveDirector and the 3D view read of him.
const MAN: Array[StringName] = [
	&"side", &"role", &"pos", &"vel", &"facing", &"spin", &"accel", &"stagger", &"leaving", &"knock",
	&"down", &"down_for", &"up_for", &"falls", &"post", &"low", &"covering",
	&"stick", &"reach", &"stick_vel", &"along", &"one_hand", &"backhand", &"back_move", &"bare",
	&"doing", &"do_at", &"swings", &"swing_at", &"lead", &"kind", &"follow", &"follow_until", &"hurt",
]
## And of each stick on the ice that nobody plays with.
const PIECE: Array[StringName] = [
	&"number", &"side", &"part", &"cut", &"pos", &"vel", &"turn", &"spin", &"up", &"rise", &"air", &"air_all", &"flips",
	&"held", &"carried", &"carried_by",
]

var time := 0.0
var played := 0.0
var phase := 0
var period := 1
## The puck, and the way it took in the step that led here.
var puck := Vector3.ZERO
var puck_vel := Vector3.ZERO
var trail := PackedVector3Array()
## The id of the man who has it, 0 when nobody does.
var owner := 0
var spot := Vector2.ZERO
var goals: Array = [0, 0]
var shots: Array = [0, 0]
## By the player's id: what is named in MAN, and "to", the id of the man he is about to pass to.
var men := {}
var pieces: Array = []


## The moment the game is at. The game itself is only read.
static func take(game: LiveGame) -> HockeyFrame:
	var made := HockeyFrame.new()
	made.time = game.clock
	made.played = game.played
	made.phase = game.phase
	made.period = game.period
	made.puck = game.puck.pos
	made.puck_vel = game.puck.vel
	made.trail = game.puck.trail.duplicate()
	made.owner = game.owner.player.id if game.owner else 0
	made.spot = game._spot
	made.goals = (game.stats["goals"] as Array).duplicate()
	made.shots = (game.stats["shots"] as Array).duplicate()
	for man in game.men:
		var pose := {}
		for key in MAN:
			pose[key] = man.get(key)
		pose[&"to"] = man.do_to.player.id if man.do_to else 0
		made.men[man.player.id] = pose
	for piece in game.sticks.pieces:
		var lies := {&"player": piece.player.id}
		for key in PIECE:
			lies[key] = piece.get(key)
		made.pieces.append(lies)
	return made


## As plain numbers and words, to keep in a file, and back.
func to_data() -> Array:
	return [time, played, phase, period, puck, puck_vel, trail, owner, spot, goals, shots, men, pieces]


static func from_data(data: Array) -> HockeyFrame:
	var made := HockeyFrame.new()
	made.time = data[0]
	made.played = data[1]
	made.phase = data[2]
	made.period = data[3]
	made.puck = data[4]
	made.puck_vel = data[5]
	made.trail = data[6]
	made.owner = data[7]
	made.spot = data[8]
	made.goals = data[9]
	made.shots = data[10]
	made.men = data[11]
	made.pieces = data[12]
	return made


## Where a man is drawn `share` of the way from this moment to the next one: { pos, facing, stick }. Somebody who only
## comes on in the next one is where he is then.
func between(next: HockeyFrame, id: int, share: float) -> Dictionary:
	var after: Dictionary = next.men[id]
	var before: Dictionary = men.get(id, after)
	return {
		"pos": (before[&"pos"] as Vector2).lerp(after[&"pos"], share),
		"facing": Vector2.from_angle(lerp_angle((before[&"facing"] as Vector2).angle(), (after[&"facing"] as Vector2).angle(), share)),
		"stick": (before[&"stick"] as Vector2).lerp(after[&"stick"], share),
	}


## Where the puck is drawn then: along the way it really took, off the boards and posts too, not straight across.
func puck_between(next: HockeyFrame, share: float) -> Vector3:
	var way := next.trail
	if way.size() < 2 or way[0].distance_to(puck) > 3.0:
		return puck.lerp(next.puck, share)
	if not way[-1].is_equal_approx(next.puck):
		# Now and then the game puts a loose puck down a little elsewhere at the very end of a step.
		way = way.duplicate()
		way.append(next.puck)
	var along := clampf(share, 0.0, 1.0) * (way.size() - 1)
	var i := mini(int(along), way.size() - 2)
	return way[i].lerp(way[i + 1], along - i)
