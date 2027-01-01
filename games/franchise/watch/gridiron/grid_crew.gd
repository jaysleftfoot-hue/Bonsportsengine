class_name GridCrew
extends GridCrewBase
## The men of a franchise game on the field. Each one is dressed once, in his club's colors and with his own number and name, and waits
## out of sight until he plays. 0 is the visitors' side, as in the box score.

const OFFICIALS := 5

## The visitors and the home club as the uniforms need them.
var teams: Array[Team] = []
var _kept := {}
var _officials: Array[GridironFigure] = []
## Gets the players on the sidelines, who go with the field.
var stands: Node3D


## What shoes tear out of the field.
var torn: BseTorn


func _init(away: Club, home: Club) -> void:
	torn = BseTorn.new(GridPlay.field_of(home))
	add_child(torn)
	teams = [team_of(away), team_of(home)]
	men.resize(22 + OFFICIALS)
	for i in 22 + OFFICIALS:
		_then.append(PackedVector3Array())
	ball = GridironFigure.football()
	add_child(ball)


## Colored at home, white on the road. What the trousers look like is the club's own.
static func team_of(club: Club) -> Team:
	var made := Team.new()
	made.id = "gridiron " + club.id
	made.school = club.city
	made.name = club.name
	made.primary = club.primary
	made.secondary = club.secondary
	var white := "#f1f0ea"
	var own := absi(hash(club.id + club.name))
	var main := "#" + club.primary.to_html(false)
	var second := "#" + club.secondary.to_html(false)
	var ink: String = second if Uniforms.contrast(club.secondary, club.primary) > 3.0 and own % 3 == 0 else (white if Uniforms.contrast(Color(white), club.primary) > 2.2 else "#15171c")
	var dark := "#" + (club.primary if Uniforms.contrast(Color(white), club.primary) > 2.6 else Color("15171c")).to_html(false)
	var kit := {"design": "classic", "neck": "vee", "word": " ", "lines": 0, "font": "college", "shape": "straight"}
	made.uniform = {
		"home": kit.merged({"base": main, "ink": ink, "shorts": [white, white, second, main][own % 4], "trim": second, "accent": ink}),
		"away": kit.merged({"base": white, "ink": dark, "shorts": [main, white, second, white][(own / 7) % 4], "trim": main, "accent": second})}
	return made


func has(man: Man) -> bool:
	return _kept.has(man)


func prepare(man: Man, side: int, place: String) -> GridironFigure:
	if _kept.has(man):
		return _kept[man]
	var who := Player.new()
	who.id = man.id
	who.first_name = man.first
	who.last_name = man.last
	who.number = man.number
	who.hand = "R"
	who.age = man.age
	PlayerRandomizer.fill(who, "gridiron %d %s" % [man.id, man.last])
	who.height = man.height
	who.wingspan = man.height + 1
	who.weight = man.weight
	_plain(who)
	var made := GridFigure.new()
	add_child(made)
	made.dress(who, teams[side], "away" if side == 0 else "home", _job(place))
	made.visible = false
	_kept[man] = made
	return made


func _plain(who: Player) -> void:
	for part: String in ["headband", "eyewear", "shooting_sleeve", "leg_sleeve", "undershirt"]:
		who.gear[part] = "none"
	who.gear["socks"] = "crew"


## The officials belong to no club: black and white.
func _nobodys() -> Team:
	var made := Team.new()
	made.id = "gridiron officials"
	made.primary = Color("15171c")
	made.secondary = Color("f1f0ea")
	var kit := {"design": "classic", "neck": "vee", "word": " ", "lines": 0, "font": "college", "shape": "straight", "base": "#f1f0ea", "ink": "#15171c", "shorts": "#f1f0ea", "trim": "#15171c", "accent": "#15171c"}
	made.uniform = {"home": kit, "away": kit}
	return made


func prepare_official(k: int) -> void:
	var who := Player.new()
	who.id = 900200 + k
	who.number = 0
	who.hand = "R"
	who.age = 46
	PlayerRandomizer.fill(who, "official %d" % k)
	who.height = [73, 72, 71, 74, 70][k]
	who.wingspan = who.height + 1
	who.weight = [205, 214, 190, 198, 184][k]
	_plain(who)
	var made := GridironOfficial.new()
	add_child(made)
	made.dress(who, _nobodys(), "home", "cover")
	made.visible = false
	_officials.append(made)


## Both benches. They belong to the stadium, so that they stay where they are when the play moves.
func bench(on: Node3D) -> void:
	stands = on
	torn.lies_on(on)
	_line_up([teams[1], teams[0]] as Array[Team])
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
		remove_child(line)
		stands.add_child(line)
		for man: GridironFigure in one[0]:
			man.queue_free()
	_waiting.clear()


func _ready() -> void:
	pass


## Everybody in this play comes out, and the others go out of sight.
func bring(play: GridPlay, side: int) -> void:
	snap = play
	torn.afresh()
	for man: GridironFigure in _kept.values() + _officials:
		man.visible = false
	for i in 22:
		var place: String = (play.crowd.men[i] as GridBody).place
		men[i] = prepare(play.people[i], side if i < 11 else 1 - side, place)
	for i in OFFICIALS:
		men[22 + i] = _officials[i]
	for man in men:
		man.visible = true
	ball.visible = true


## The play at a time of its film, in seconds from its first step.
func show_at(time: float, delta: float) -> void:
	var play := snap as GridPlay
	var at := clampf(time * 60.0, 0.0, play.film.size() - 1.0)
	play.rewind(int(at))
	remember()
	play.rewind(int(at) + 1)
	draw(at - int(at), delta)
	for body in play.crowd.men:
		if not body.limp:
			torn.treads(body.id, body.x[13], body.x[14], body.speed, delta)
	torn.moves(delta)
