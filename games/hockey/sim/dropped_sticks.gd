class_name DroppedSticks
extends RefCounted
## Sticks that go down with their players. Somebody who is knocked off his feet lets go of his: how hard he was hit decides
## how soon and how far it goes. It is a loose stick like any other then (see LiveSticks), and he plays without one until he
## has it back. Once he is getting up he reaches down for it if it lies near enough, and otherwise skates to it. After a
## light stumble he may hold on to it. All of it is part of the game, so it goes the same way whether anybody watches or not.

## The blow of a trip, and one that sends a stick as far as any, in metres a second: see LiveGame.Man.fell_force.
const TRIP := 3.0
const HARDEST := 7.5
## How often he holds on to it after the lightest stumble, and how hard a blow has to be (0 to 1) for nobody to do that.
const HOLDS_ON := 0.5
const NEVER_HOLDS := 0.2
## The blow stops him, and his stick flies on at the speed he had. How much of what his hands did with it goes with it, at
## most how fast that is in m/s, how far off that way it goes, in radians, and its spin and lift after the hardest blow.
const HANDS := 0.35
const MOST_HANDS := 3.0
const STRAYS := 0.15
const SPINS := 7.0
const LIFTED := 1.8
## Somebody on his feet who is hit this hard loses it too, this often: he is this long off balance, in seconds.
const ROCKED := 0.6
const LOSES := 0.08
## And neither of his hands can hold on to one that is caught on somebody while a blow tears the two apart: he is this
## long off balance, it goes through where the other one is this wide, and they part this fast, in seconds, metres and m/s.
const JOLTED := 0.45
const CAUGHT := 0.12
const TORN := 8.0
## The end of the shaft has to be this near for him to get his hand to it, in metres, and he can't be faster past it than
## this, in m/s. He goes to stand this near to it.
const REACHES := 0.72
const SLOW_ENOUGH := 1.6
const STANDS_OFF := 0.5
## He turns to it before he bends down: it is no further round than this from where he faces, in radians. How long that takes
## him is up to Skating.turn, there is no guess at it here.
const FACES := 0.9
## He comes to it from the end he holds, so that the blade is out in front of him and doesn't have to come round through him:
## it points no further round than this from where he faces, in radians. If he can't get there he is content with more after
## this long next to it, in seconds.
const AHEAD := 1.3
const BEHIND := 1.8
const PATIENT := 0.35
## Next to it he looks this far along the shaft instead of at the end of it, in metres: that turns him the way the blade is.
const ALONG := 0.6
## Bending down for it, and coming up with it, in seconds.
const BENDS := 0.4
const LIFTS := 0.5
## And it comes round no faster than this, in radians a second.
const ROUND := 4.0
## He can start on it while he is still getting up, with this much of that left.
const WHILE_RISING := 0.35
## If it lies this near he takes it whatever else is going on, in metres.
const RIGHT_THERE := 4.0
## Somebody on the ice is this wide, and a stick that lies in him is pushed out this fast, in metres and m/s.
const LIES_WIDE := 0.65
const PUSHED := 5.0
## How far the shaft stays off the net and the posts, in metres, and how much of its speed it bounces off them with.
const NET_ROOM := 0.05
const NET_KEEPS := 0.25


## A stick somebody is without, and how far he is with getting it back.
class Lost:
	var piece: LiveSticks.Piece
	var why := "fell"
	## How hard the blow was, from 0 to 1, and how fast he was going before it.
	var hard := 0.0
	var from := Vector2.ZERO
	## How long he has been bending down for it, and how long he has left coming up with it.
	var bends := 0.0
	var lifts := 0.0
	## How long coming up with it takes him, and how long he has been next to it.
	var takes := LIFTS
	var near := 0.0


## By man, and how many times each of them had fallen.
var _lost := {}
var _falls := {}
var _rocked := {}
## And how fast each was going the step before.
var _went := {}


func step(game: LiveGame, sticks: LiveSticks) -> void:
	for man in game.men:
		var before: int = _falls.get(man, 0)
		_falls[man] = man.falls
		if man.falls > before and man.down > 0.0 and man.role != "G" and not man.bare:
			var hard := _how_hard(man.fell_force)
			if game._rng.randf() >= HOLDS_ON * clampf(1.0 - hard / NEVER_HOLDS, 0.0, 1.0):
				_loses(game, sticks, man, hard, man.fell_from)
		elif man.stagger > JOLTED and float(_rocked.get(man, 0.0)) <= JOLTED and man.down <= 0.0 and man.role != "G" and not man.bare and man != game.owner and _is_caught(game, man):
			_loses(game, sticks, man, 0.3, man.vel)
			_lost[man].why = "twisted"
		elif man.stagger > ROCKED and float(_rocked.get(man, 0.0)) <= ROCKED and man.down <= 0.0 and man.role != "G" and not man.bare and man != game.owner:
			if game._rng.randf() < LOSES:
				_loses(game, sticks, man, 0.5, _went.get(man, man.vel))
				_lost[man].why = "rocked"
		_rocked[man] = man.stagger
		_went[man] = man.vel_in
	for man: LiveGame.Man in _lost.keys():
		var lost: Lost = _lost[man]
		if not man.bare or not lost.piece in sticks.pieces or lost.piece.carried or not man in game.men:
			# He has got another one, or this one was taken away.
			lost.piece.wanted = false
			lost.piece.held = 0.0
			_lost.erase(man)
			if lost.lifts > 0.0:
				sticks.pieces.erase(lost.piece)
			continue
		lost.piece.wanted = not man.leaving
		if lost.lifts > 0.0:
			_lifts(game, sticks, man, lost)
		else:
			_bends(man, lost)
	for man in game.men:
		_keep_out(man, sticks)
	for piece in sticks.pieces:
		if piece.fell and piece.held <= 0.0 and not piece.carried:
			_off_net(piece)


static func _is_caught(game: LiveGame, man: LiveGame.Man) -> bool:
	var hands := man.pos + man.facing * 0.35
	for other in game.men:
		if other != man and man.pos.distance_squared_to(other.pos) < 4.0 and (man.vel - other.vel).length() > TORN \
				and (other.pos - man.pos).dot(man.vel - other.vel) < 0.0 \
				and Geometry2D.get_closest_point_to_segment(other.pos, hands, man.stick).distance_to(other.pos) < CAUGHT:
			return true
	return false


static func _how_hard(force: float) -> float:
	return clampf((force - TRIP) / (HARDEST - TRIP), 0.0, 1.0)


func _loses(game: LiveGame, sticks: LiveSticks, man: LiveGame.Man, hard: float, from: Vector2) -> void:
	man.bare = true
	man.handed = 0.0
	game.stats["dropped"] = int(game.stats.get("dropped", 0)) + 1
	var lost := Lost.new()
	lost.hard = hard
	lost.from = from
	lost.piece = sticks._new_piece(man, "whole", 0.0)
	lost.piece.fell = true
	_lost[man] = lost
	_lets_go(game, sticks, man, lost)


## In his hands: the middle of it is between him and his blade.
func _goes_with(piece: LiveSticks.Piece, man: LiveGame.Man) -> void:
	piece.pos = man.pos + (man.stick - man.pos) * 0.55
	piece.turn = (man.stick - man.pos).angle()
	piece.vel = man.vel


## As he loses his feet, not once he lies there.
func _lets_go(game: LiveGame, sticks: LiveSticks, man: LiveGame.Man, lost: Lost) -> void:
	var piece := lost.piece
	_goes_with(piece, man)
	piece.held = 0.0
	var rng := game._rng
	# On the way he was going, whatever the blow did to him.
	var hands := (man.stick_vel - man.vel).limit_length(MOST_HANDS) * HANDS
	piece.vel = lost.from.rotated(rng.randfn(0.0, STRAYS)) * rng.randf_range(0.85, 1.0) + hands
	piece.spin = SPINS * lerpf(0.2, 1.0, lost.hard) * rng.randf_range(0.35, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	sticks._throw(piece, LIFTED * lerpf(0.1, 1.0, lost.hard) * rng.randf_range(0.5, 1.0), 0.0)
	piece.up = 0.45
	piece.air_all = (piece.rise + sqrt(piece.rise * piece.rise + 2.0 * PuckMotion.GRAVITY * piece.up)) / PuckMotion.GRAVITY
	piece.air = piece.air_all


## The end of the shaft, where his top hand goes.
static func _grip(piece: LiveSticks.Piece) -> Vector2:
	return piece.pos - piece.way() * (piece.length() * 0.5 - 0.08)


## Which way he turns for it: to its end from further away, and along the shaft once he stands over it.
static func _faces(man: LiveGame.Man, piece: LiveSticks.Piece) -> Vector2:
	var grip := _grip(piece)
	return grip + piece.way() * ALONG * smoothstep(REACHES * 2.0, REACHES * 0.7, man.pos.distance_to(grip)) - man.pos


func _bends(man: LiveGame.Man, lost: Lost) -> void:
	var piece := lost.piece
	var near := piece.up <= 0.0 and man.pos.distance_to(_grip(piece)) < REACHES + (0.12 if lost.bends > 0.0 else 0.0)
	var faces := _faces(man, piece)
	var off := absf(man.facing.angle_to(faces))
	var round_him := absf(man.facing.angle_to(piece.way()))
	if near and man.down <= 0.0:
		lost.near += LiveGame.STEP
	if near:
		man.look = faces
	if not near or round_him > (AHEAD if lost.near < PATIENT and lost.bends <= 0.0 else BEHIND) or off > FACES + (0.3 if lost.bends > 0.0 else 0.0) or man.leaving or man.stagger > 0.0 or man.down > man.up_for * WHILE_RISING or (man.vel - piece.vel).length() > SLOW_ENOUGH:
		# He straightens up again as he went down.
		lost.bends = maxf(lost.bends - LiveGame.STEP, 0.0)
		return
	lost.bends += LiveGame.STEP
	if lost.bends >= BENDS and man.down <= 0.0:
		lost.takes = maxf(LIFTS, round_him / ROUND)
		lost.lifts = lost.takes
		piece.held = lost.takes


func _lifts(game: LiveGame, sticks: LiveSticks, man: LiveGame.Man, lost: Lost) -> void:
	var piece := lost.piece
	_goes_with(piece, man)
	if man.down > 0.0:
		# Down again with it half way up: it falls beside him.
		lost.lifts = 0.0
		lost.bends = 0.0
		lost.from = man.vel
		lost.hard = 0.0
		_lets_go(game, sticks, man, lost)
		return
	lost.lifts -= LiveGame.STEP
	piece.held = maxf(lost.lifts, 0.001)
	if lost.lifts > 0.0:
		return
	man.bare = false
	man.handed = 0.0
	man.busy_until = maxf(man.busy_until, game.clock + 0.1)
	sticks.pieces.erase(piece)
	_lost.erase(man)


## Nobody lies on it, and one that flies about goes past people and not through them.
func _keep_out(man: LiveGame.Man, sticks: LiveSticks) -> void:
	for piece in sticks.pieces:
		if piece.held > 0.0 or piece.carried or piece.up <= 0.0 and man.down <= 0.0 or man.pos.distance_squared_to(piece.pos) > 2.0:
			continue
		var ends := piece.ends()
		var near := Geometry2D.get_closest_point_to_segment(man.pos, ends[0], ends[1])
		var off := near - man.pos
		if off.length() >= LIES_WIDE:
			continue
		var out := off.normalized() if off.length() > 0.02 else piece.way().orthogonal()
		piece.pos += out * minf(LIES_WIDE - off.length(), PUSHED * LiveGame.STEP)
		piece.vel -= out * minf((piece.vel - man.vel).dot(out), 0.0)


## It bounces off the net and the posts with all of its length.
func _off_net(piece: LiveSticks.Piece) -> void:
	var ends := piece.ends()
	var out := out_of_net(ends[0], ends[1])
	if out == Vector2.ZERO:
		return
	piece.pos += out
	var wall := out.normalized()
	piece.vel -= wall * minf(piece.vel.dot(wall), 0.0) * (1.0 + NET_KEEPS)
	piece.spin *= 0.8


## The shortest way out of the net for something straight that lies on the ice from one of these spots to the other.
static func out_of_net(from: Vector2, to: Vector2) -> Vector2:
	var side := signf(from.x + to.x)
	var low := Vector2(PuckMotion.GOAL_LINE - NET_ROOM, -PuckMotion.GOAL_HALF_WIDTH - NET_ROOM)
	var high := Vector2(PuckMotion.GOAL_LINE + PuckMotion.GOAL_DEPTH + NET_ROOM, PuckMotion.GOAL_HALF_WIDTH + NET_ROOM)
	var a := Vector2(from.x * side, from.y)
	var b := Vector2(to.x * side, to.y)
	if maxf(a.x, b.x) <= low.x or minf(a.x, b.x) >= high.x or maxf(a.y, b.y) <= low.y or minf(a.y, b.y) >= high.y:
		return Vector2.ZERO
	# The part of it that is within the net's width, and then how deep that is.
	var first := 0.0
	var last := 1.0
	for axis in 2:
		var goes := b[axis] - a[axis]
		if absf(goes) < 0.0001:
			continue
		var one := (low[axis] - a[axis]) / goes
		var two := (high[axis] - a[axis]) / goes
		first = maxf(first, minf(one, two))
		last = minf(last, maxf(one, two))
	if first >= last:
		return Vector2.ZERO
	var ways: Array[Vector2] = [Vector2(low.x - maxf(a.x, b.x), 0), Vector2(high.x - minf(a.x, b.x), 0), Vector2(0, low.y - maxf(a.y, b.y)), Vector2(0, high.y - minf(a.y, b.y))]
	# Straight across the line of it as well, past the corner it is on.
	var across := (b - a).orthogonal().normalized()
	if across != Vector2.ZERO:
		var least := INF
		var most := -INF
		for corner: Vector2 in [low, high, Vector2(low.x, high.y), Vector2(high.x, low.y)]:
			var off := (corner - a).dot(across)
			least = minf(least, off)
			most = maxf(most, off)
		ways.append(across * least)
		ways.append(across * most)
	var best := ways[0]
	for way in ways:
		if way.length_squared() < best.length_squared():
			best = way
	best *= 1.0 + 0.005 / maxf(best.length(), 0.01)
	return Vector2(best.x * side, best.y)


## Whether he looks after this one himself.
func minds(piece: LiveSticks.Piece) -> bool:
	return piece.fell and piece.held > 0.0


## Where he goes to get his own back, or INF if he has none out there or a new one from the bench is nearer.
func place(man: LiveGame.Man, bench: Vector2) -> Vector2:
	var lost: Lost = _lost.get(man)
	if lost == null or not lost.piece.wanted:
		return Vector2.INF
	if lost.bends > 0.0 or lost.lifts > 0.0:
		# Bending down for it he stays where he is.
		return man.pos
	var grip := _grip(lost.piece) + lost.piece.vel * 0.4
	if man.pos.distance_to(grip) > man.pos.distance_to(bench) + 2.0:
		return Vector2.INF
	var back := -lost.piece.way()
	return grip + back.rotated(clampf(back.angle_to(man.pos - grip), -AHEAD * 0.6, AHEAD * 0.6)) * STANDS_OFF


func right_there(man: LiveGame.Man) -> bool:
	var lost: Lost = _lost.get(man)
	return lost != null and lost.piece.wanted and man.pos.distance_to(_grip(lost.piece)) < RIGHT_THERE


func looks(man: LiveGame.Man) -> Vector2:
	return _faces(man, (_lost[man] as Lost).piece)


## For the picture: how far he is down to it, from 0 to 1, or, once he comes up with it, how long that takes him in
## seconds. And on his way up with it how much of that is left, from 1 to 0.
func reaches(player: Player) -> Vector2:
	for man: LiveGame.Man in _lost:
		if man.player == player:
			var lost: Lost = _lost[man]
			return Vector2(lost.takes if lost.lifts > 0.0 else clampf(lost.bends / BENDS, 0.0, 1.0), clampf(lost.lifts / lost.takes, 0.0, 1.0))
	return Vector2.ZERO
