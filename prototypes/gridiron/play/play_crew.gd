class_name PlayCrew
extends Node3D
## Draws a football play of the physics with the player models. Every bone comes from the bodies there, and nothing goes back.

var snap: Snap
var men: Array[GridironFigure] = []
var ball: Node3D
var _then: Array[PackedVector3Array] = []
var _ball_then := Transform3D.IDENTITY


func _init(its: Snap) -> void:
	snap = its
	var clubs := clubs()
	for body in snap.crowd.men:
		var man := _dressed(body, body.id, clubs)
		men.append(man)
		_then.append(body.x.duplicate())
	ball = GridironFigure.football()
	add_child(ball)
	_ball_then = _ball_now()
	draw(1.0, 0.0)
	_line_up(clubs)


## The rest of both teams on the sidelines, each standing his own way.
func _line_up(clubs: Array[Team]) -> void:
	for team in 2:
		var crowd := BseCrowd.new()
		for k in GridironSideline.KINDS:
			var place: String = ["LT", "HB", "WR", "MLB", "CB"][k]
			var body := Man.new(place, [77, 71, 73, 74, 71][k], [308, 212, 198, 240, 192][k], {})
			crowd.add(body)
			body.team = team
			body.pose = ["ready", "wait", "ready", "ready", "ready"][k]
			body.lean = [0.04, 0.50, 0.03, 0.06, 0.05][k]
			body.low = [0.99, 0.91, 0.99, 0.98, 0.99][k]
			body.stand_at(Vector3(0, 0, k * 4.0), 0.0)
		for k in 50:
			for body in crowd.men:
				# Hands on the hips, on the thighs, hanging, folded, or one on the hip.
				for i in 2:
					var side := 1.0 - 2.0 * i
					var rests: Vector3 = [Vector3(0.21, 1.04, 0.06), Vector3.INF, Vector3(0.31, 0.83, 0.06), Vector3(-0.11, 1.26 - 0.05 * i, 0.25), Vector3(0.21, 1.04, 0.06) if i == 0 else Vector3(0.30, 0.83, 0.05)][body.id]
					if rests.is_finite():
						body.hand_to[i] = Vector3(0, 0, body.id * 4.0) + Vector3(rests.x * side, rests.y, rests.z) * body.size
			crowd.tick(1.0 / 60)
		var posed: Array[GridironFigure] = []
		var lies: Array[PackedVector3Array] = []
		for body in crowd.men:
			var man := _dressed(body, 40 + team * 5 + body.id, clubs)
			var p := body.x.duplicate()
			for i in p.size():
				p[i] -= Vector3(0, 0, body.id * 4.0)
			man.wearer.eyes = Vector3.INF
			lies.append(p)
			# Under the turf until his model is frozen.
			man.position.y = -20.0
			posed.append(man)
		_waiting.append([posed, -1.0 if team == 0 else 1.0, lies])


var _waiting := []


func _ready() -> void:
	# The models take their poses when a frame is drawn, not before.
	for one: Array in _waiting:
		for k in one[0].size():
			one[0][k].wearer.lay(one[2][k], false, 0.0)
			one[0][k].hang(0.03, Vector3.ZERO)
	for k in 2:
		await get_tree().process_frame
	for one: Array in _waiting:
		var line := GridironSideline.new()
		add_child(line)
		line.line_up(one[0], one[1], 5 + int(one[1]))
		for man: GridironFigure in one[0]:
			man.queue_free()
	_waiting.clear()


var _taken := {}


func _dressed(body: BseAthlete, id: int, clubs: Array[Team]) -> GridironFigure:
	var who := Player.new()
	who.id = 701 + id * 37
	who.first_name = "A"
	who.last_name = ["Holloway", "Fontaine", "Kowalski", "Munro", "Reed", "Brandt", "Marsh", "Rowe", "Vale", "Banks", "Price", "Cole", "Tuala", "Grady", "Shaw", "Ferris", "Mills", "Dunn", "Lowe", "Ash", "Quinn", "Parrish"][id % 22]
	var place: String = (body as Man).place
	who.number = _number(place, id)
	# Nobody on the field wears a teammate's number.
	while _taken.has([body.team, who.number]):
		who.number += 1
	_taken[[body.team, who.number]] = true
	who.height = roundi(body.size * 1.93 / 0.0254)
	who.wingspan = who.height + 1
	who.weight = roundi(body.pounds())
	who.age = 22 + id % 11
	who.hand = "R"
	PlayerRandomizer.fill(who, "gridiron/%d" % who.id)
	who.looks["hair_style"] = ["buzz cut", "bald", "crew cut"][id % 3]
	for part: String in ["headband", "eyewear", "shooting_sleeve", "leg_sleeve", "undershirt"]:
		who.gear[part] = "none"
	who.gear["socks"] = "crew"
	var man: GridironFigure = GridironOfficial.new() if body.team == 2 else GridironFigure.new()
	add_child(man)
	man.dress(who, clubs[body.team % 2], "home" if body.team == 0 else "away", _job(place))
	return man


func _ball_now() -> Transform3D:
	return Transform3D(snap.ball.turn * Basis(Vector3.BACK, PI / 2.0), snap.ball.at)


## Before every step of the physics.
func remember() -> void:
	for body in snap.crowd.men:
		_then[body.id] = body.x.duplicate()
	_ball_then = _ball_now()


## The picture between the last two steps.
func draw(share: float, delta: float) -> void:
	var at := _ball_then.interpolate_with(_ball_now(), share)
	ball.transform = at
	var p := PackedVector3Array()
	p.resize(BseAthlete.POINTS)
	var all: Array[BseWearer] = []
	var heads := PackedVector3Array()
	for body in snap.crowd.men:
		all.append(men[body.id].wearer)
		heads.append(_then[body.id][2].lerp(body.x[2], share))
	BseWearer.beside_others(all, heads)
	for body in snap.crowd.men:
		var was := _then[body.id]
		for i in BseAthlete.POINTS:
			p[i] = was[i].lerp(body.x[i], share)
		_hands(men[body.id].wearer, body, p, at.origin)
		men[body.id].wearer.lay(p, body.limp, delta)
		men[body.id].hang(delta, body.speed)


## What he looks at and what his hands are for.
## Where the palm lies on a tucked ball, and which way its fingers go: towards its nose, outwards or inwards, and down or up.
const TOUCHES_IT := 0.11
static var PALM := Vector3(0.71, 0.82, -0.12)
static var TIPS := Vector3(0.03, 0.51, -0.30)


func _hands(wearer: BseWearer, body: BseAthlete, p: PackedVector3Array, ball_at: Vector3) -> void:
	var has := snap.ball.holder == body
	var free := snap.ball.holder == null
	var front := body.facing.z
	var snaps: bool = body.place == "C" and free and (not snap.snapped or snap._in_snap)
	wearer.eyes = ball_at if not has and (body.team == 1 or free) else Vector3.INF
	if has and snap.ball.how == 3 or body.place == "QB" and snap._hand_off >= 0.0 and snap.time < snap._hand_off + 0.35:
		# He looks it into the other one's arms.
		wearer.eyes = ball_at
	var passes := has and snap.ball.how == 2
	if passes:
		# Side on to the field, but he looks downfield to his man.
		wearer.eyes = snap.target.x[2] if snap.target else p[2] + Vector3(15.0, -1.0, 0)
	for i in 2:
		wearer.hangs[i] = body.hangs[i]
		wearer.palms[i] = Vector3.ZERO
		wearer.spots[i] = Vector3.INF
		wearer.holds[i] = Callable()
		wearer.shuns[i] = _outside.bind(ball_at) if snap.ball.holder and p[5 + i].distance_squared_to(ball_at) < 0.25 else Callable()
		wearer.rounds[i] = has and snap.ball.how == 0 and i == snap.ball.arm
		# Hands hang half open, each man's a little differently, and only close on something.
		var own := body.id * 0.618 - floorf(body.id * 0.618)
		wearer.shut[i] = {"ready": 0.14, "wait": 0.22, "loose": 0.28, "hips": 0.25, "set": 0.25}.get(body.pose, 0.42) + own * 0.08
		if body.pose == "ready":
			# Who has to run closes his hands loosely.
			wearer.shut[i] = lerpf(wearer.shut[i], 0.42, smoothstep(2.5, 4.5, body.speed.length()))
		if not has and (not free or snaps) and snap.ball.outside(p[7 + i] - ball_at + snap.ball.at) < (0.15 if snaps else TOUCHES_IT):
			# Whoever's hand comes against a held ball, it lies on it: he who just gave it away, or who reaches for it.
			var beside := (p[7 + i] - ball_at).normalized()
			wearer.spots[i] = ball_at + snap.ball.edge(beside)
			wearer.holds[i] = _outside.bind(ball_at)
			wearer.palms[i] = -beside
			wearer.tips[i] = (p[7 + i] - p[5 + i]).normalized()
			wearer.shut[i] = 0.2
			continue
		if body.limp and not has:
			wearer.shut[i] = 0.3
			continue
		if has and snap.ball.how == 3:
			if i == 1:
				# Held out in one hand as for a throw: the fingers over it, the thumb round the other side.
				wearer.holds[1] = _outside.bind(ball_at)
				wearer.palms[1] = snap.ball.palm_way()
				wearer.tips[1] = snap.ball.fingers
				wearer.spots[1] = ball_at + snap.ball.edge(-wearer.palms[1]) - snap.ball.fingers.slide(wearer.palms[1]).normalized() * snap.ball.raised
				wearer.shut[1] = 0.20
			else:
				wearer.shut[0] = 0.35
			continue
		if has and (i == (snap.ball.arm if snap.ball.how == 0 else 1) or (snap.ball.outside(p[7 + i] - ball_at + snap.ball.at) < 0.07 if snap.ball.how == 0 else p[7].distance_to(ball_at) < 0.42)):
			# The palm lies on the skin of the ball, on the side where his hand is.
			wearer.spots[i] = ball_at + snap.ball.edge((p[7 + i] - ball_at).normalized())
			wearer.holds[i] = _outside.bind(ball_at)
		if has and i == snap.ball.arm and snap.ball.how == 0:
			# The palm lies against the front of the ball from below and outside, and the fingers go over its nose.
			var nose := snap.ball.axis()
			if nose.dot(p[7 + i] - p[5 + i]) < 0.0:
				nose = -nose
			var turns := 1.0 if i == 1 else -1.0
			var inside := -BseOval.tucked(body, i)[2].slide(nose).normalized()
			var out := (nose * PALM.x - inside * PALM.y - nose.cross(inside) * turns * PALM.z).normalized()
			# On its way there the hand stays on the side of the ball where his arm is.
			var is_at := p[7 + i] - ball_at
			var away := smoothstep(0.05, 0.14, is_at.distance_to(snap.ball.edge(out) + out * 0.025)) * smoothstep(0.05, 0.09, is_at.length())
			out = out.lerp(is_at.normalized(), away).normalized()
			wearer.spots[i] = ball_at + snap.ball.edge(out)
			wearer.palms[i] = -out
			wearer.tips[i] = nose * TIPS.x + inside * TIPS.y + nose.cross(inside) * turns * TIPS.z
			wearer.shut[i] = 0.35
			continue
		if has and snap.ball.how == 1:
			# Each palm on its own side of the ball; the fingers go on the way his forearm comes, and a little up.
			var on := snap.ball.place_of(i) - snap.ball.at
			if p[7 + i].distance_to(ball_at + on) < 0.09:
				wearer.spots[i] = ball_at + snap.ball.edge(on.normalized())
				wearer.palms[i] = -on.normalized()
			else:
				wearer.palms[i] = ball_at - p[7 + i]
			wearer.tips[i] = (p[7 + i] - p[5 + i]).normalized() + body.facing.y * 0.35
			wearer.shut[i] = 0.35
			continue
		if passes and wearer.spots[i].is_finite():
			# Palms on the ball, fingers up and round its front.
			var nose := snap.ball.points.normalized()
			wearer.palms[i] = ball_at - p[7 + i]
			wearer.tips[i] = (Vector3.UP * 0.55 - body.facing.x * 0.80 - nose * 0.15) if i == 0 else (nose * 0.45 + snap.ball.laces * 0.9)
			if i == 1 and snap.ball.fingers.is_finite():
				wearer.palms[i] = snap.ball.palm_way()
				wearer.tips[i] = snap.ball.fingers
				wearer.spots[i] = ball_at + snap.ball.edge(-wearer.palms[i]) - snap.ball.fingers.slide(wearer.palms[i]).normalized() * snap.ball.raised
			wearer.shut[i] = 0.16 if i == 0 else 0.20
			continue
		if body.pose == "four" or body.pose == "three" and i == (body as Man).hand:
			wearer.palms[i] = -front
			wearer.tips[i] = Vector3.DOWN + front * 0.3
			wearer.shut[i] = 0.2
		elif body.pose == "block":
			wearer.palms[i] = front
			# Thumbs up, so the fingers go up and out: that is how a wrist can push.
			wearer.tips[i] = Vector3.UP * 0.6 + body.facing.x * (0.55 if i == 0 else -0.55) + (p[7 + i] - p[5 + i]).normalized() * 0.55
			wearer.shut[i] = 0.25
		elif has and wearer.spots[i].is_finite():
			wearer.palms[i] = ball_at - p[7 + i]
			wearer.tips[i] = (p[7 + i] - p[5 + i]).normalized() if snap.ball.how == 0 else Vector3.UP + front * 0.6
			wearer.shut[i] = 0.35
		elif free and body.hand_to[i].is_finite() and p[7 + i].distance_to(ball_at) < OPENS_AT:
			# Open hands wait for it: above his lower chest the fingers up and the thumbs in, below it palms up and the little fingers in.
			var below := smoothstep(0.0, -0.22 * body.size, (p[7 + i] - p[1]).dot(body.facing.y))
			var along := (p[7 + i] - p[5 + i]).normalized()
			var inward := body.facing.x * (-1.0 if i == 0 else 1.0)
			var comes := (ball_at - p[7 + i]).normalized()
			wearer.palms[i] = (comes + inward * 0.35).lerp(Vector3.UP + comes * 0.6 + inward * 0.25, below)
			wearer.tips[i] = (body.facing.y + along * 0.5).lerp(along + front * 0.6, below)
			wearer.shut[i] = 0.08


## How near the ball is when the hands that go for it open, in metres.
const OPENS_AT := 4.0


## How far a point is outside the ball as it is drawn now.
func _outside(spot: Vector3, ball_at: Vector3) -> float:
	return snap.ball.outside(spot - ball_at + snap.ball.at)


## What he does, for his gear.
static func _job(place: String) -> String:
	if place in ["C", "LG", "RG", "LT", "RT", "OL", "DT", "NT"]: return "line"
	if place in ["DE", "LE", "RE", "TE"]: return "end"
	return {"QB": "passer", "HB": "back", "FB": "back", "WR": "wide"}.get(place, "backer" if place.ends_with("LB") else "cover")


## Numbers go with the place, like in the professional league.
static func _number(place: String, id: int) -> int:
	match _job(place):
		"passer": return 7 + id % 9
		"back": return 20 + id % 15
		"wide": return 10 + (id * 7) % 10
		"line": return (50 if id < 11 else 90) + (id * 7) % (29 if id < 11 else 9)
		"end": return 81 + (id * 3) % 9 if place == "TE" else 90 + (id * 3) % 10
		"backer": return 50 + (id * 5) % 9
	return 20 + (id * 7) % 20


## Two made-up teams.
static func clubs() -> Array[Team]:
	return [_club("MAD", "Madison", "Curds", Color("12294f"), Color("f2a922"), ["#152f5b", "#eceae2", "#f4f2ea", "#f2a922", "#f2a922"]), _club("TAM", "Tampa", "Sunburns", Color("a8231c"), Color("f4efe2"), ["#eeece6", "#a8231c", "#a8231c", "#f4efe2", "#2a0a08"])]


## paint: shirt, trousers, number, stripe and the other stripe.
static func _club(id: String, town: String, name: String, main: Color, second: Color, paint: Array) -> Team:
	var club := Team.new()
	club.id = id
	club.school = town
	club.name = name
	club.primary = main
	club.secondary = second
	var kit := {"design": "classic", "neck": "vee", "base": paint[0], "shorts": paint[1], "word": " ", "lines": 0, "font": "college", "shape": "straight", "trim": paint[3], "accent": paint[4], "ink": paint[2]}
	if id == "MAD":
		kit["accent"] = "#eceae2"
	else:
		kit["trim"] = "#a8231c"
	club.uniform = {"home": kit, "away": kit}
	return club
