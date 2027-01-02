class_name LiveDribble
extends RefCounted
## The dribble. The palm meets the ball low on its way up, rides it up beside the hip and pushes it down again, so that the ball
## is in the hand for more than half of the time. A move is the same thing with another way for the hand and another place for the
## ball to come up. What a man tries depends on his ratings, his taste and where his defender is. What comes of it is up to the ball.

enum Move {POUND, CROSS, BETWEEN, BEHIND, HESI}

## For every move: how long the ball is in the hand, where it leaves the hand and where it comes up again. Places are ahead of
## him, out to the side and up, in metres for a man of 1.95 m. "out" is away from the body on the side of that hand.
const MOVES := {
	Move.POUND: {"on": 0.40, "leaves": Vector3(0.24, 0.38, 0.72), "meets": Vector3(0.27, 0.38, 0.64), "bow": Vector3(-0.08, 0.04, -0.03), "tilt": 0.30, "low": 0.40, "hard": 1.0},
	Move.CROSS: {"on": 0.36, "leaves": Vector3(0.30, 0.34, 0.62), "meets": Vector3(0.30, 0.42, 0.58), "bow": Vector3(-0.04, 0.18, -0.05), "tilt": 0.95, "low": 0.52, "hard": 1.15},
	Move.BETWEEN: {"on": 0.38, "leaves": Vector3(0.18, 0.34, 0.64), "meets": Vector3(0.10, 0.50, 0.60), "bow": Vector3(0.02, 0.12, -0.05), "tilt": 0.85, "low": 0.52, "hard": 1.25},
	Move.BEHIND: {"on": 0.44, "leaves": Vector3(-0.38, 0.20, 0.70), "meets": Vector3(-0.04, 0.44, 0.62), "bow": Vector3(-0.10, 0.34, 0.0), "tilt": 1.0, "low": 0.42, "hard": 1.45},
	Move.HESI: {"on": 0.58, "leaves": Vector3(0.26, 0.36, 0.80), "meets": Vector3(0.28, 0.39, 0.68), "bow": Vector3(-0.06, 0.05, 0.12), "tilt": 0.45, "low": 0.12, "hard": 1.0},
}
## How far the middle of the palm is from the middle of the ball.
const PALM := 0.12
## How much of a whole dribble the ball is in the hand, for the picture.
const HELD := 0.55

var game: LiveGame
var move := Move.POUND
## The hand it started in, and how far it is: 0 when the ball came into the hand, 1 when it comes into it again.
var from_hand := 1
var beat := 0.0
## From the middle of the ball to the palm.
var palm := Vector3(0, PALM, 0)

var _on := 0.3
## Where on the ball the hand was when he began to dribble. ZERO when the ball came up from the floor.
var _holds := Vector3.ZERO
var _start := Vector3.ZERO
var _start_speed := Vector3.ZERO
var _end := Vector3.ZERO
var _end_speed := Vector3.ZERO
var _air := 0.33


func _init(from: LiveGame) -> void:
	game = from


## Whether a move changes hands.
static func switches(which: Move) -> bool:
	return which in [Move.CROSS, Move.BETWEEN, Move.BEHIND]


static func sign_of(hand: int) -> float:
	return 1.0 if hand == 1 else -1.0


## The ball is in his hand: he decides what to do with it, and the hand starts on its way.
func take(man: LiveMan, fresh := false) -> void:
	game.bouncing = false
	game.hand_time = 0.0
	beat = 0.0
	from_hand = man.ball_hand
	move = Move.POUND if fresh else _choose(man)
	man.trick = move
	if move != Move.POUND:
		man.tricks += 1
		game.count("move " + str(Move.keys()[move]).to_lower())
		_fool(man)
	var how: Dictionary = MOVES[move]
	var fast := man.speed.length()
	var run := clampf((fast - 1.0) / 4.0, 0.0, 1.0)
	var skill := clampf((man.player.rating("ball_handle") - 40) / 55.0, 0.0, 1.0)
	_on = float(how["on"]) * lerpf(1.12, 0.90, skill) * lerpf(1.0, 0.62, run)
	if _tight(man) and move == Move.POUND:
		_on *= 0.8
	if fresh and game.phase == LiveGame.Phase.LIVE:
		# The first one is out in front of him at once: his pivot foot can't leave before the ball does.
		_on *= 0.7
	var side := sign_of(from_hand)
	var grips := man.hands[from_hand] - game.ball.at
	_holds = grips.normalized() if fresh and grips.length() > 0.05 and grips.length() < 0.35 else Vector3.ZERO
	_start = _seen(man, game.ball.at)
	_start_speed = Vector3.ZERO if fresh else _seen_way(man, game.ball.speed - Vector3(man.speed.x, 0, man.speed.y))
	_start_speed = _start_speed.limit_length(3.0)
	_end = _spot(man, how["leaves"], side, run)
	var there := _spot(man, how["meets"], -side if switches(move) else side, run)
	var down := _down(man, _end.y, there.y)
	_end_speed = Vector3((there.x - _end.x) / _air, (there.y - _end.y) / _air, -down * 0.8)
	_end_speed.y = clampf((there.y - _end.y) / _air, -2.6, 2.6)


## Once a step while the ball is in the hand or on its way.
func step(man: LiveMan) -> void:
	var how: Dictionary = MOVES[move]
	var side := sign_of(from_hand)
	var low: float = how["low"]
	if move == Move.POUND:
		low = 0.10 if game.phase == LiveGame.Phase.FREE else 0.44 if _tight(man) else (0.30 if man.speed.length() < 2.5 else 0.26)
	man.low = move_toward(man.low, low, 3.6 * LiveGame.STEP)
	# He folds over the ball when it is low, and comes up with it.
	var over := 0.10 + 0.52 * low
	if game.phase == LiveGame.Phase.FREE:
		over = 0.34
	man.hunch = move_toward(man.hunch, clampf(over - 0.16 * cos(TAU * (beat - 0.80)) * -1.0, 0.0, 1.0), 3.2 * LiveGame.STEP)
	if not game.bouncing:
		game.hand_time += LiveGame.STEP
		var u := clampf(game.hand_time / _on, 0.0, 1.0)
		beat = u * HELD
		# A smooth way from how the ball came to how it leaves.
		var at := _way(u)
		at += Vector3(how["bow"].x, how["bow"].y * side, 0.0) * sin(PI * u)
		at.z += float(how["bow"].z) * sin(PI * u)
		# He never carries it up to his chest or an arm's length out.
		var size := man.tall / 1.95
		at.z = _eased(at.z, maxf(0.72 * size, _start.z))
		at.y = signf(at.y) * _eased(absf(at.y), maxf(0.44 * size, absf(_start.y)))
		var tilt := lerpf(0.15, float(how["tilt"]), smoothstep(0.15, 0.85, u)) if move != Move.POUND else float(how["tilt"]) * sin(PI * u)
		var out := Vector3(-man.face.y, 0, man.face.x) * side
		palm = Vector3.UP * cos(tilt) + out * sin(tilt)
		if _holds != Vector3.ZERO and _holds.dot(palm) > -0.98:
			# Out of both hands the palm comes round from the side of the ball to the top of it. It isn't there at once.
			palm = _holds.slerp(palm, smoothstep(0.0, 0.7, u))
		palm *= PALM
		man.goes[from_hand] = man.from_him(at.x, at.y, maxf(at.z, 0.30)) + palm
		_other_hand(man, 1 - from_hand, u)
		if u >= 1.0:
			_push(man)
	else:
		beat = minf(HELD + (1.0 - HELD) * float(minf(_since_push(), _air)) / _air, 0.999)
		_meet(man)
		if switches(move):
			_guard(man, from_hand)
		else:
			_other_hand(man, 1 - from_hand, 0.0)


var _pushed_at := 0.0


## Past a limit only a third of the way counts.
static func _eased(value: float, most: float) -> float:
	return value if value < most else most + (value - most) * 0.33


func _since_push() -> float:
	return game.time - _pushed_at


func _way(u: float) -> Vector3:
	var u2 := u * u
	var u3 := u2 * u
	return _start * (2.0 * u3 - 3.0 * u2 + 1.0) + _start_speed * _on * (u3 - 2.0 * u2 + u) + _end * (3.0 * u2 - 2.0 * u3) + _end_speed * _on * (u3 - u2)


## A place seen from him: ahead, to his right, up.
func _seen(man: LiveMan, at: Vector3) -> Vector3:
	var off := Vector2(at.x, at.z) - man.at
	return Vector3(off.dot(man.face), off.dot(Vector2(-man.face.y, man.face.x)), at.y - man.high)


func _seen_way(man: LiveMan, way: Vector3) -> Vector3:
	var flat := Vector2(way.x, way.z)
	return Vector3(flat.dot(man.face), flat.dot(Vector2(-man.face.y, man.face.x)), way.y)


## A place from the table for his height, further ahead and higher when he runs, and lower with somebody close.
func _spot(man: LiveMan, from: Vector3, side: float, run: float) -> Vector3:
	var size := man.tall / 1.95
	var ahead := from.x + 0.22 * run
	var out := from.y * lerpf(1.0, 0.88, run)
	var up := from.z + 0.16 * run
	if _tight(man) and move == Move.POUND:
		up -= 0.08
		ahead -= 0.08
	return Vector3(ahead * size, out * side * size, up * size)


func _tight(man: LiveMan) -> bool:
	var near := game.mind.nearest_foe(man)
	return near != null and near.at.distance_to(man.at) < 1.5


## How fast the ball has to leave the hand to come up to a height with some speed left. It also notes how long that takes.
func _down(man: LiveMan, from: float, to: float) -> float:
	var left := lerpf(2.1, 1.7, clampf(man.speed.length() / 5.0, 0.0, 1.0))
	var up := sqrt(left * left + 2.0 * BallFlight.PULL * maxf(to - BallFlight.R, 0.1))
	var hits := up / BallFlight.FLOOR
	var down := sqrt(maxf(hits * hits - 2.0 * BallFlight.PULL * maxf(from - BallFlight.R, 0.0), 1.0))
	_air = maxf((hits - down) / BallFlight.PULL, 0.03) + (up - left) / BallFlight.PULL
	return down


## Pushes the ball at the floor so that it comes back up where a hand will be, ahead of a man who runs.
func _push(man: LiveMan) -> void:
	var how: Dictionary = MOVES[move]
	game.bouncing = true
	game.hand_time = 0.0
	game.dribbles += 1
	_pushed_at = game.time
	if switches(move):
		man.ball_hand = 1 - man.ball_hand
	var fast := man.speed.length()
	var run := clampf((fast - 1.0) / 4.0, 0.0, 1.0)
	var from := game.ball.at
	var spot := _spot(man, how["meets"], sign_of(man.ball_hand), run)
	var place := man.from_him(spot.x, spot.y, spot.z)
	var down := _down(man, from.y, spot.z)
	# He knows where he is going, and a good handler knows it better.
	# Faster legs have less left to speed up with.
	var next := man.speed + (man.want - man.speed).limit_length(man.push * _air * 0.45 * (1.0 - 0.75 * clampf(fast / (man.top * 0.8), 0.0, 1.0)))
	# Somebody stands in the way: he keeps the ball on his own side.
	for foe: LiveMan in game.fives[1 - man.side]:
		var gap := foe.at - man.at
		var far := gap.length()
		if far > 1.7 or far < 0.01:
			continue
		var line := gap / far
		var most := maxf((far - 0.62) / _air + minf(foe.speed.dot(line), 3.0), 0.0)
		var into := next.dot(line)
		if into > most:
			next -= line * (into - most)
	var along := Vector2(place.x - from.x, place.z - from.z) / _air + next
	# And inside the lines.
	along.x = clampf(along.x, (-LiveGame.HALF_LONG + 0.45 - from.x) / _air, (LiveGame.HALF_LONG - 0.45 - from.x) / _air)
	along.y = clampf(along.y, (-LiveGame.HALF_WIDE + 0.45 - from.z) / _air, (LiveGame.HALF_WIDE - 0.45 - from.z) / _air)
	var loose := (100.0 - man.player.rating("ball_handle")) * 0.0078 * (1.0 + fast * 0.10) * float(how["hard"])
	along += Vector2(game.rng.randfn(0, loose), game.rng.randfn(0, loose))
	game.ball.speed = Vector3(along.x, -down, along.y)
	game.ball.spin = Vector3(game.ball.speed.z, 0, -game.ball.speed.x) / BallFlight.R
	game.meet_in = _air
	game.meet_at = Vector3(from.x + along.x * _air, spot.z, from.z + along.y * _air)
	game.happened.emit("dribble", from)


## The hand goes where the ball will come up, and waits there for it.
func _meet(man: LiveMan) -> void:
	var run := clampf((man.speed.length() - 1.0) / 4.0, 0.0, 1.0)
	var top := _spot(man, MOVES[move]["meets"], 1.0, run).z
	var ball := game.ball
	var meet := ball.at
	var down := ball.speed.y < 0.0 and game.hand_time < 0.5
	for i in range(1, 17):
		var there := ball.ahead(i * LiveGame.STEP)
		game.meet_in = i * LiveGame.STEP
		if down:
			down = there.y < meet.y
		elif there.y < meet.y:
			break
		meet = there
		if not down and there.y >= top:
			break
	game.meet_at = meet
	palm = Vector3(0, PALM, 0)
	# The hand rides along with him, so only the rest of the way counts.
	var along := man.speed * game.meet_in
	man.goes[man.ball_hand] = Vector3(meet.x - along.x, maxf(meet.y, 0.45) + PALM - 0.01, meet.z - along.y)


## Whether the ball came into the hand.
func caught(man: LiveMan) -> bool:
	var ball := game.ball
	if game.hand_time < 0.5 or "floor" in ball.touched or ball.at.y < 0.38:
		return false
	var near := man.hands[man.ball_hand].distance_to(ball.at + Vector3(0, PALM - 0.01, 0))
	if near > 0.27 or ball.speed.y > 3.2:
		return false
	# He lets it come up to where he wants it.
	return ball.speed.y < 1.2 or ball.at.y > game.meet_at.y - 0.09


## The hand without the ball: it waits for a ball that comes over, or keeps the defender off.
func _other_hand(man: LiveMan, hand: int, u: float) -> void:
	if switches(move) and u > 0.15:
		var spot := _spot(man, MOVES[move]["meets"], sign_of(hand), 0.0)
		man.goes[hand] = man.from_him(spot.x + 0.06, spot.y * 1.12, spot.z + 0.13)
	else:
		_guard(man, hand)


func _guard(man: LiveMan, hand: int) -> void:
	if man.speed.length() > 3.0:
		man.goes[hand] = null
		return
	var side := sign_of(hand)
	var foe := game.mind.nearest_foe(man)
	# Nobody near: it hangs loose by his thigh.
	var ahead := 0.15
	var up := 0.42
	var wide := 0.27
	if foe:
		var gap := foe.at - man.at
		if gap.length() < 1.7 and gap.dot(man.face) > 0.0:
			# The forearm is up between them, but not in him.
			ahead = clampf(gap.length() - 0.55, 0.16, 0.36)
			up = 0.53
			wide = 0.19
	man.goes[hand] = man.from_him(ahead, side * wide, man.tall * up)


# --- What he tries ---

## Everybody has favourites: the same ratings don't mean the same moves.
static func taste(player: Player, which: Move) -> float:
	return 0.35 + 1.3 * fmod(player.id * 0.6180 + which * 0.377, 1.0)


func _choose(man: LiveMan) -> Move:
	var queue: Array = man.plan.get("moves", [])
	if not queue.is_empty():
		var next: Move = queue.pop_front()
		if queue.is_empty():
			man.plan.erase("moves")
		return next
	if man.plan.get("cross", false):
		man.plan.erase("cross")
		return best_switch(man)
	var foe := game.mind.nearest_foe(man)
	if foe == null or man == game.inbound or game.phase == LiveGame.Phase.FREE:
		return Move.POUND
	var gap := foe.at - man.at
	var far := gap.length()
	var skill := man.player.rating("ball_handle")
	var right := Vector2(-man.face.y, man.face.x)
	if far < 1.3 and gap.normalized().dot(right) * sign_of(man.ball_hand) > 0.35 and game.rng.randf() < 0.25 + skill * 0.005:
		# Away from a hand that reaches for it.
		return best_switch(man)
	if man.job == "" and far < 3.0 and gap.dot(man.face) > 0.0 and man.speed.length() < 2.6 and man.at.x * game.way(man.side) > 2.0:
		if game.rng.randf() < clampf((skill - 46) * 0.0120, 0.02, 0.5):
			return Move.HESI if game.rng.randf() < 0.42 * taste(man.player, Move.HESI) else best_switch(man)
	return Move.POUND


## Which way he brings the ball to his other hand.
func best_switch(man: LiveMan) -> Move:
	var skill := man.player.rating("ball_handle")
	var fast := man.speed.length()
	var tight := 0.5 if _tight(man) else 0.0
	var likes: Array[float] = [
		1.0 * taste(man.player, Move.CROSS) * (1.0 - tight * 0.6),
		clampf((skill - 48) / 24.0 + tight, 0.0, 1.8) * taste(man.player, Move.BETWEEN) if fast < 2.4 and skill > 48 else 0.0,
		clampf((skill - 60) / 34.0 + tight * 0.4, 0.0, 1.1) * taste(man.player, Move.BEHIND) if fast < 3.6 and skill > 58 else 0.0]
	var draw := game.rng.randf() * (likes[0] + likes[1] + likes[2])
	if draw < likes[0]:
		return Move.CROSS
	return Move.BETWEEN if draw < likes[0] + likes[1] else Move.BEHIND


## What he does before he goes, so that the ball ends up in the hand on that side.
func set_up(man: LiveMan, hand: int) -> Array:
	var foe := game.mind.nearest_foe(man)
	var skill := man.player.rating("ball_handle")
	var moves: Array = []
	if foe and foe.at.distance_to(man.at) < 2.3 and game.rng.randf() < clampf((skill - 42) * 0.014, 0.0, 0.7):
		if game.rng.randf() < 0.42 * taste(man.player, Move.HESI):
			moves.append(Move.HESI)
		elif skill > 62 and game.rng.randf() < (skill - 55) * 0.012:
			moves.append(best_switch(man))
	var turns := 0
	for one: Move in moves:
		turns += int(switches(one))
	if (man.ball_hand + turns) % 2 != hand % 2:
		moves.append(best_switch(man))
	return moves


## A move shows the defender something that isn't so. How much of it he believes is his ratings against the handler's.
func _fool(man: LiveMan) -> void:
	for foe: LiveMan in game.fives[1 - man.side]:
		if foe.mark != man or foe.at.distance_to(man.at) > 2.4:
			continue
		var sells := man.player.rating("ball_handle") * 0.6 + man.player.rating("agility") * 0.25 + man.player.rating("offensive_iq") * 0.15
		var reads := foe.player.rating("perimeter_defense") * 0.5 + foe.player.rating("defensive_iq") * 0.3 + foe.player.rating("agility") * 0.2
		var much := clampf(0.8 + (sells - reads) * 0.045 + game.rng.randfn(0, 0.45), 0.0, 3.0)
		if move == Move.HESI:
			# He thinks a shot is coming and steps up.
			foe.seen_speed = foe.seen_speed * (1.0 - much * 0.25) + (man.at - foe.at).normalized() * much * 0.8
		else:
			foe.seen_speed += Vector2(-man.face.y, man.face.x) * sign_of(from_hand) * much
		if much > 1.65 and game.rng.randf() < 0.35:
			# Caught with his weight on the wrong foot.
			foe.stagger = maxf(foe.stagger, 0.35)
			game.count("fooled")


## The way his body goes with the move, before he really goes anywhere: one way with the ball, then hard the other.
func sway(man: LiveMan) -> Vector2:
	var right := Vector2(-man.face.y, man.face.x) * sign_of(from_hand)
	if switches(move):
		return right * (1.0 if beat < HELD * 0.6 else -2.3)
	if move == Move.HESI:
		return man.face * 0.3
	return right * 0.35 * sin(TAU * beat)


## Still showing his man something, before the ball is on its way to where he goes.
func is_busy(man: LiveMan) -> bool:
	return man.plan.has("moves") or (move != Move.POUND and not game.bouncing)
