class_name Lineup
extends Node3D
## Everyone on the field for one pitch: nine fielders, the batter, the next one, umpires and base coaches.

const NAMES := ["Cole Barrow", "Mateo Ruiz", "Danny Okafor", "Wes Halloran", "Andre Pickett", "Jun Tanaka", "Luis Cardona", "Tyrell Banks", "Owen Strand", "Nico Ferrante", "Marcus Dell", "Sam Whitlock", "Ray Dunne", "Gil Porter", "Hector Salas", "Abe Lindqvist"]
## Role, club, place in feet, and where he faces.
const SPOTS := [
	["pitcher", 0, Vector2(0.2, 61.6), "third"], ["catcher", 0, Vector2(0, -4.6), "mound"], ["field", 0, Vector2(74, 92), "plate"], ["field", 0, Vector2(34, 138), "plate"],
	["field", 0, Vector2(-36, 136), "plate"], ["field", 0, Vector2(-68, 90), "plate"], ["deep", 0, Vector2(-152, 235), "plate"], ["deep", 0, Vector2(6, 312), "plate"], ["deep", 0, Vector2(150, 240), "plate"],
	["batter", 1, Vector2(-3.05, 0.7), "east"], ["deck", 1, Vector2(37, -6), "mound"], ["umpire", 2, Vector2(0.9, -7.8), "mound"], ["umpire", 2, Vector2(74, 86), "plate"], ["umpire", 2, Vector2(-78, 86), "plate"],
	["coach", 1, Vector2(80, 52), "plate"], ["coach", 1, Vector2(-80, 52), "plate"],
]

var men: Array[Ballplayer] = []


func _init() -> void:
	seed(7)
	var clubs: Array[Team] = [_club("MAD", "Madison", "Curds", Color("12294f"), Color("f2a922"), "home"), _club("TAM", "Tampa", "Sunburns", Color("a8231c"), Color("f4efe2"), "away"), _club("UMP", " ", " ", Color("20242b"), Color("8d949e"), "home")]
	for i in SPOTS.size():
		var spot: Array = SPOTS[i]
		var who := Player.new()
		who.id = 401 + i * 37
		who.first_name = str(NAMES[i]).get_slice(" ", 0)
		who.last_name = str(NAMES[i]).get_slice(" ", 1)
		who.number = [34, 12, 25, 4, 2, 17, 7, 22, 48, 27, 9, 0, 0, 0, 53, 61][i] as int
		who.height = [76, 73, 75, 71, 72, 74, 73, 74, 75, 75, 73, 73, 74, 72, 71, 72][i] as int
		who.wingspan = who.height + 1
		who.weight = [215, 218, 230, 185, 190, 212, 205, 195, 220, 225, 205, 225, 215, 210, 205, 210][i] as int
		who.age = 24 + (i * 5) % 12
		who.hand = "L" if i in [2, 8] else "R"
		PlayerRandomizer.fill(who, "ball/%d" % who.id)
		if not who.looks["hair_style"] in ["bald", "buzz cut", "crew cut", "caesar", "waves", "fade"]:
			who.looks["hair_style"] = ["buzz cut", "crew cut", "caesar"][i % 3]
		for part: String in ["headband", "eyewear", "shooting_sleeve", "leg_sleeve"]:
			who.gear[part] = "none"
		who.gear["undershirt"] = "none"
		who.gear["socks"] = "crew"
		var man := Ballplayer.new()
		add_child(man)
		man.dress(who, clubs[spot[1]], "away" if spot[1] == 1 else "home", spot[0])
		var place: Vector2 = spot[2]
		man.position = FieldPlan.at(place, FieldPlan.mound(place) * FieldPlan.FOOT if spot[0] == "pitcher" else 0.0)
		var target: Vector2 = {"plate": Vector2.ZERO, "mound": Vector2(0, 60), "third": place + Vector2(-10, 0), "east": place + Vector2(10, 0)}[spot[3]]
		var ahead := FieldPlan.at(target) - FieldPlan.at(place)
		man.rotation.y = atan2(ahead.x, ahead.z)
		man.play("stand", 0.0)
		man.animations.seek(i * 0.37, true)
		men.append(man)


func _club(id: String, town: String, name: String, main: Color, second: Color, which: String) -> Team:
	var club := Team.new()
	club.id = id
	club.school = town
	club.name = name
	club.primary = main
	club.secondary = second
	var base := {"MAD": "#f1efe8", "TAM": "#8f9399", "UMP": "#1b1e24"}[id] as String
	var below := {"MAD": "#f1efe8", "TAM": "#8f9399", "UMP": "#4a4e55"}[id] as String
	club.uniform = {which: {"design": "classic", "neck": "vee", "base": base, "shorts": below, "word": name if id == "MAD" else town, "lines": 0, "font": "script" if id != "UMP" else "college", "shape": "rising" if id != "UMP" else "straight", "trim": "#" + main.to_html(false), "accent": "#" + second.to_html(false), "ink": "#" + main.to_html(false)}}
	return club
