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
		var who := Player.new()
		who.id = 701 + body.id * 37
		who.first_name = "A"
		who.last_name = ["Holloway", "Fontaine", "Kowalski", "Munro", "Reed", "Brandt", "Marsh", "Rowe", "Vale", "Banks", "Price", "Cole", "Tuala", "Grady", "Shaw", "Ferris", "Mills", "Dunn", "Lowe", "Ash", "Quinn", "Parrish"][body.id % 22]
		var place: String = (body as Man).place
		who.number = _number(place, body.id)
		who.height = roundi(body.size * 1.93 / 0.0254)
		who.wingspan = who.height + 1
		who.weight = roundi(body.pounds())
		who.age = 22 + body.id % 11
		who.hand = "R"
		PlayerRandomizer.fill(who, "gridiron/%d" % who.id)
		who.looks["hair_style"] = ["buzz cut", "bald", "crew cut"][body.id % 3]
		for part: String in ["headband", "eyewear", "shooting_sleeve", "leg_sleeve", "undershirt"]:
			who.gear[part] = "none"
		who.gear["socks"] = "crew"
		var man: GridironFigure = GridironOfficial.new() if body.team == 2 else GridironFigure.new()
		add_child(man)
		man.dress(who, clubs[body.team % 2], "home" if body.team == 0 else "away", _job(place))
		men.append(man)
		_then.append(body.x.duplicate())
	ball = GridironFigure.football()
	add_child(ball)
	_ball_then = _ball_now()
	draw(1.0, 0.0)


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
	for body in snap.crowd.men:
		var was := _then[body.id]
		for i in BseAthlete.POINTS:
			p[i] = was[i].lerp(body.x[i], share)
		_hands(men[body.id].wearer, body, p, at.origin)
		men[body.id].wearer.lay(p, body.limp, delta)


## What he looks at and what his hands are for.
func _hands(wearer: BseWearer, body: BseAthlete, p: PackedVector3Array, ball_at: Vector3) -> void:
	var has := snap.ball.holder == body
	var free := snap.ball.holder == null
	var front := body.facing.z
	wearer.eyes = ball_at if not has and (body.team == 1 or free) else Vector3.INF
	for i in 2:
		wearer.palms[i] = Vector3.ZERO
		wearer.shut[i] = 0.45
		if body.limp:
			wearer.shut[i] = 0.3
			continue
		if body.pose == "three" and i == 1:
			wearer.palms[i] = -front
			wearer.tips[i] = Vector3.DOWN + front * 0.3
			wearer.shut[i] = 0.2
		elif body.pose == "block":
			wearer.palms[i] = front
			wearer.tips[i] = Vector3.UP + front * 0.4
			wearer.shut[i] = 0.25
		elif has and i == 1:
			wearer.palms[i] = ball_at - p[7 + i]
			wearer.tips[i] = (p[7 + i] - p[5 + i]).normalized()
			wearer.shut[i] = 0.5
		elif free and p[7 + i].distance_to(ball_at) < 0.9:
			wearer.palms[i] = ball_at - p[7 + i]
			wearer.tips[i] = Vector3.UP + (p[7 + i] - p[5 + i]).normalized() * 0.7
			wearer.shut[i] = 0.25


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
