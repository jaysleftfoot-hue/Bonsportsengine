class_name LiveSticks
extends RefCounted
## Sticks that snap or fly out of somebody's hands in a live game. It only ever happens on a slap shot: one hit about as
## hard as anyone can, or one he catches badly. He plays on without a stick until he has fetched another one from his bench,
## and what is left of the old one lies on the ice, where skates kick it and the puck can run into it.

## A slap shot that leaves faster than this, in m/s, can snap a stick, and how often one does that leaves FULL_HOWITZER faster still.
const HOWITZER := 40.5
const FULL_HOWITZER := 3.0
const SNAPS := 0.22
## One he catches worse than this (1 is clean) can cost him his stick as well, and how often the very worst does.
const BADLY := 0.72
const COSTS := 0.42
## And how often somebody average hits the ice so far behind the puck that it costs him his stick. With a man on top of him
## it happens more, and to good shooters less.
const MISTIMED := 0.026
## How often a badly caught one breaks the stick, instead of tearing it out of his hands.
const BREAKS := 0.62
## How long he still holds the top half of a broken one before he drops it, as the rules want him to.
const HOLDS_ON := 0.45
## How long it takes to be handed another one, in seconds, and how near the bench he has to be for it, in metres.
const HANDED := 0.5
const AT_BENCH := 1.3
## With a new one he goes back into play, and his line waits this long for him with its change, in seconds.
const BACK_IN := 15.0
## How fast a linesman gets around while he clears the ice, in m/s, and the longest a faceoff waits for him, in seconds.
const CLEARS := 4.5
const MOST_CLEARING := 28.0
## A stick as long as this, in metres, and how it slides.
const LONG := 1.45
const FRICTION := 1.6
const SPIN_STOPS := 1.8
const BOARDS_KEEP := 0.35
## One that comes down faster than this, in m/s, bounces, and keeps this much of that.
const BOUNCES_FROM := 1.2
const BOUNCES := 0.28
## How near its middle line a skate or a puck touches it, in metres.
const ROUND := 0.10


## A stick or half of one that nobody is playing with.
class Piece:
	var number := 0
	var player: Player
	var side := 0
	## "whole", "shaft" for the half in his hands, or "blade" for the half that flies off, and where along it broke, from its
	## top end in metres.
	var part := "whole"
	var cut := 0.0
	## Its middle, which way its blade end points, and how fast it slides and spins.
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var turn := 0.0
	var spin := 0.0
	## In the air: how high it is and how fast it rises, for how long it still flies and flew in all, and how often it turns over.
	var up := 0.0
	var rise := 0.0
	var air := 0.0
	var air_all := 0.0
	var flips := 0.0
	## Still in his hands for this much longer, in seconds.
	var held := 0.0
	## An official has picked it up: which of the four.
	var carried := false
	var carried_by := 0
	var kicked_at := -9.0
	## It fell out of the hands of somebody who was knocked down, and he is coming back for it. See DroppedSticks.
	var fell := false
	var wanted := false

	func length() -> float:
		return LONG if part == "whole" else (cut if part == "shaft" else LONG - cut)

	func way() -> Vector2:
		return Vector2.from_angle(turn)

	func lies() -> bool:
		return held <= 0.0 and not carried and up <= 0.0

	func ends() -> PackedVector2Array:
		return PackedVector2Array([pos - way() * length() * 0.5, pos + way() * length() * 0.5])


var pieces: Array[Piece] = []
## 1 in a real game. Tests turn it up to see many of them.
var often := 1.0
## Those of players who are knocked down.
var dropped := DroppedSticks.new()

var _made := 0


## He has just struck a slap shot, which leaves at this speed, caught this well (0 to 1). Returns how much of that speed it keeps.
func after_slap(game: LiveGame, man: LiveGame.Man, way: Vector2, speed: float, sits: float) -> float:
	if man.role == "G":
		return 1.0
	var hard := clampf((speed - HOWITZER) / FULL_HOWITZER, 0.0, 1.0)
	var bad := clampf((BADLY - sits) / BADLY, 0.0, 1.0)
	if hard > 0.0 and game._rng.randf() < SNAPS * lerpf(0.4, 1.0, hard) * often:
		# All of it had gone into the puck by then.
		_snap(game, man, way, 1.0)
		game._note("stick", man.side, man, {"how": "howitzer", "speed": speed})
		return 1.0
	var pressed := clampf((2.5 - game._room(man)) / 2.5, 0.0, 1.0)
	var mistimed := MISTIMED * exp((70.0 - man.shooting) * 0.025) * (1.0 + pressed)
	if game._rng.randf() < (COSTS * bad + mistimed) * often:
		var breaks := game._rng.randf() < BREAKS
		if breaks:
			_snap(game, man, way, 0.7)
		else:
			_fly(game, man, way)
		game._note("stick", man.side, man, {"how": "broken" if breaks else "lost", "speed": speed})
		return game._rng.randf_range(0.35, 0.6)
	return 1.0


## Any skater without a stick.
func anyone() -> bool:
	return _made > 0


func _loses(game: LiveGame, man: LiveGame.Man) -> void:
	man.bare = true
	man.handed = 0.0
	game.stats["sticks"] = int(game.stats.get("sticks", 0)) + 1


func _new_piece(man: LiveGame.Man, part: String, cut: float) -> Piece:
	_made += 1
	var piece := Piece.new()
	piece.number = _made
	piece.player = man.player
	piece.side = man.side
	piece.part = part
	piece.cut = cut
	pieces.append(piece)
	return piece


## The blade half goes after the puck, turning over in the air. The rest stays in his hands for a moment.
func _snap(game: LiveGame, man: LiveGame.Man, way: Vector2, hard: float) -> void:
	var rng := game._rng
	_loses(game, man)
	var cut := LONG * rng.randf_range(0.52, 0.72)
	var blade := _new_piece(man, "blade", cut)
	blade.pos = man.stick
	blade.turn = (man.stick - man.pos).angle()
	blade.vel = man.vel * 0.6 + way.rotated(rng.randfn(0.0, 0.35)) * rng.randf_range(4.0, 9.0) * hard
	blade.spin = rng.randf_range(-9.0, 9.0)
	_throw(blade, rng.randf_range(1.6, 3.6) * hard, float(rng.randi_range(1, 3)) * (1.0 if rng.randf() < 0.5 else -1.0))
	var shaft := _new_piece(man, "shaft", cut)
	shaft.held = HOLDS_ON * rng.randf_range(0.8, 1.4)
	_goes_with(shaft, man)


## All of it, out of his hands.
func _fly(game: LiveGame, man: LiveGame.Man, way: Vector2) -> void:
	var rng := game._rng
	_loses(game, man)
	var stick := _new_piece(man, "whole", 0.0)
	stick.pos = man.pos + (man.stick - man.pos) * 0.6
	stick.turn = (man.stick - man.pos).angle()
	stick.vel = man.vel * 0.7 + way.rotated(rng.randfn(0.0, 0.6)) * rng.randf_range(2.5, 5.0)
	stick.spin = rng.randf_range(3.0, 7.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	_throw(stick, rng.randf_range(0.8, 1.8), 0.0)


func _throw(piece: Piece, rise: float, flips: float) -> void:
	piece.up = 0.25
	piece.rise = rise
	piece.air_all = (rise + sqrt(rise * rise + 2.0 * PuckMotion.GRAVITY * piece.up)) / PuckMotion.GRAVITY
	piece.air = piece.air_all
	piece.flips = flips


func _goes_with(piece: Piece, man: LiveGame.Man) -> void:
	piece.pos = man.pos + man.facing * 0.35
	piece.turn = (man.stick - man.pos).angle()
	piece.vel = man.vel


# --- Every step ---

func step(game: LiveGame) -> void:
	dropped.step(game, self)
	if _made == 0:
		return
	for man in game.men:
		if man.bare and not man.leaving:
			_is_handed(game, man)
	for piece in pieces:
		if piece.carried or dropped.minds(piece):
			continue
		if piece.held > 0.0:
			_hold(game, piece)
			continue
		_slide(piece)
		if piece.up <= 0.0:
			_kick(game, piece)


## At the boards in front of his bench somebody holds another one out to him.
func _is_handed(game: LiveGame, man: LiveGame.Man) -> void:
	if man.pos.distance_to(bench_place(man)) > AT_BENCH or man.vel.length() > 3.0 or man.down > 0.0:
		man.handed = 0.0
		return
	man.handed += LiveGame.STEP
	if man.handed >= HANDED:
		gets_one(game, man)
		game._note("new_stick", man.side, man)


func gets_one(game: LiveGame, man: LiveGame.Man) -> void:
	man.bare = false
	man.handed = 0.0
	man.new_stick_at = game.clock
	man.busy_until = maxf(man.busy_until, game.clock + 0.2)


## A new stick is no line change: whether one of these is fetching one or has just got it, and his own shift is not up yet.
func plays_on(game: LiveGame, line: Array, shift: float) -> bool:
	return line.any(func(man: LiveGame.Man) -> bool: return man.shift <= shift and (man.bare or game.clock - man.new_stick_at < BACK_IN))


func _hold(game: LiveGame, piece: Piece) -> void:
	piece.held -= LiveGame.STEP
	for man in game.men:
		if man.player == piece.player:
			_goes_with(piece, man)
			if man.down > 0.0:
				piece.held = 0.0
	if piece.held <= 0.0:
		piece.held = 0.0
		# Dropped beside him, out of his own way.
		var aside := piece.vel.orthogonal().normalized() if piece.vel.length() > 0.5 else piece.way().orthogonal()
		piece.vel = piece.vel * 0.6 + aside * game._rng.randf_range(0.8, 1.8) * (1.0 if game._rng.randf() < 0.5 else -1.0)
		piece.spin = game._rng.randf_range(-3.0, 3.0)
		_throw(piece, 0.3, 0.0)
		piece.up = 0.8
		piece.air_all = (piece.rise + sqrt(piece.rise * piece.rise + 2.0 * PuckMotion.GRAVITY * piece.up)) / PuckMotion.GRAVITY
		piece.air = piece.air_all


func _slide(piece: Piece) -> void:
	var time := LiveGame.STEP
	piece.turn = wrapf(piece.turn + piece.spin * time, -PI, PI)
	if piece.up > 0.0:
		piece.up += piece.rise * time
		piece.rise -= PuckMotion.GRAVITY * time
		piece.air = maxf(piece.air - time, 0.0)
		if piece.up <= 0.0 and piece.rise < -BOUNCES_FROM:
			# It bounces, a little.
			piece.up = 0.001
			piece.rise *= -BOUNCES
			piece.air = 2.0 * piece.rise / PuckMotion.GRAVITY
			piece.vel *= 0.85
			piece.spin *= 0.75
		elif piece.up <= 0.0:
			piece.up = 0.0
			piece.rise = 0.0
			piece.air = 0.0
			piece.vel *= 0.75
			piece.spin *= 0.6
	else:
		piece.vel = piece.vel.move_toward(Vector2.ZERO, FRICTION * time)
		piece.spin = move_toward(piece.spin, 0.0, (SPIN_STOPS + absf(piece.spin) * 0.8) * time)
	piece.pos += piece.vel * time
	# Off the boards with whichever end gets there first, and never into the net.
	for end in piece.ends():
		var inside := MatchDirector.inside_rink(end, 0.05)
		var back := inside - end
		if back.length_squared() < 0.000001:
			continue
		piece.pos += back
		var wall := back.normalized()
		var into := piece.vel.dot(wall)
		if into < 0.0:
			piece.vel -= wall * into * (1.0 + BOARDS_KEEP)
			# The end that hit stays behind, so the rest of it swings round.
			piece.spin += clampf((end - piece.pos).cross(wall) * -into * 1.5, -5.0, 5.0)
	piece.pos = PuckMotion.out_of_net(piece.pos)


## Whoever skates over it kicks it along.
func _kick(game: LiveGame, piece: Piece) -> void:
	if game.clock - piece.kicked_at < 0.35:
		return
	var ends := piece.ends()
	for man in game.men:
		if man.vel.length() < 1.5 or man.pos.distance_squared_to(piece.pos) > 2.0 or piece.wanted and man.player == piece.player:
			continue
		var near := Geometry2D.get_closest_point_to_segment(man.pos, ends[0], ends[1])
		if near.distance_to(man.pos) > ROUND + 0.14:
			continue
		piece.kicked_at = game.clock
		var aside := man.vel.normalized().orthogonal()
		aside *= signf((piece.pos - man.pos).dot(aside) + 0.0001)
		var push := man.vel * 0.45 + aside * 0.8
		piece.vel += push
		piece.spin += clampf((near - piece.pos).cross(push) * 3.0, -6.0, 6.0)
		return


## The puck slides into a stick on the ice, and comes off it another way. Returns whether it did.
func turns_puck(game: LiveGame, before: Vector2) -> bool:
	if pieces.is_empty() or game.puck.pos.y > 0.05:
		return false
	var at := game.puck_at()
	for piece in pieces:
		if not piece.lies():
			continue
		var ends := piece.ends()
		var crosses: Variant = Geometry2D.segment_intersects_segment(before, at, ends[0], ends[1])
		if crosses == null:
			continue
		var speed := game.puck_speed()
		var out := piece.way().orthogonal()
		out *= -signf(speed.dot(out)) if speed.dot(out) != 0.0 else 1.0
		var into := (speed - piece.vel).dot(out)
		if into >= 0.0:
			continue
		var met: Vector2 = crosses
		var goes := speed - out * into * 1.3
		var on := met + out * (PuckMotion.RADIUS + 0.02)
		game.puck.pos = Vector3(on.x, game.puck.pos.y, on.y)
		game.puck.vel = Vector3(goes.x, 0.0, goes.y)
		piece.vel += out * into * 0.3
		piece.spin += clampf((met - piece.pos).cross(out * into) * 1.2, -6.0, 6.0)
		game._trail_via(before, met, before.distance_to(met) / maxf(before.distance_to(at), 0.001))
		game.stats["off_a_stick"] = int(game.stats.get("off_a_stick", 0)) + 1
		return true
	return false


# --- What he does without one ---

## Where he fetches one: at the boards in front of the nearest part of his own bench.
func bench_place(man: LiveGame.Man) -> Vector2:
	var half := Benches.half(man.side)
	return Vector2(half * clampf(man.pos.x * half, 2.0, 9.5), -Benches.HALF_WIDTH + 0.75)


## Without a stick he goes to get one, unless they are coming at his own net: then he stays and plays with his body.
func directs(game: LiveGame, man: LiveGame.Man, attacking: bool) -> bool:
	if not man.bare or man.leaving:
		return false
	var at := game.puck_at().x * game.dir(man.side)
	var own := dropped.place(man, bench_place(man))
	if own != Vector2.INF and (attacking or at >= -LiveGame.BLUE + 3.0 or dropped.right_there(man)):
		game._go(man, own, man.top())
		man.look = dropped.looks(man)
		return true
	if not attacking and at < -LiveGame.BLUE + 3.0:
		return false
	game._go(man, bench_place(man), man.top())
	man.look = Vector2.ZERO
	return true


## While play is stopped he gets one before he lines up.
func fetches(game: LiveGame, man: LiveGame.Man) -> bool:
	if not man.bare:
		return false
	var own := dropped.place(man, bench_place(man))
	game._go(man, bench_place(man) if own == Vector2.INF else own, 6.5)
	man.look = Vector2.ZERO if own == Vector2.INF else dropped.looks(man)
	return true


## How long a linesman needs to pick up everything that lies on the ice and bring it to the bench.
func clearing() -> float:
	var there := pieces.filter(func(piece: Piece) -> bool: return not piece.wanted)
	if there.is_empty():
		return 0.0
	var left := there.map(func(piece: Piece) -> Vector2: return piece.pos + piece.vel)
	var at := Vector2.ZERO
	var way := 0.0
	while not left.is_empty():
		var next: Vector2 = left[0]
		for spot: Vector2 in left:
			if at.distance_squared_to(spot) < at.distance_squared_to(next):
				next = spot
		way += at.distance_to(next)
		at = next
		left.erase(next)
	way += at.distance_to(Vector2(0, -Benches.HALF_WIDTH))
	return minf(6.0 + way / CLEARS + there.size() * 1.5, MOST_CLEARING)


## The puck is about to be dropped: the ice is clear, and everybody has a stick.
func at_drop(game: LiveGame) -> void:
	pieces.clear()
	for man in game.men:
		if man.bare:
			gets_one(game, man)


## An official has brought it to the bench.
func take_away(piece: Piece) -> void:
	pieces.erase(piece)
