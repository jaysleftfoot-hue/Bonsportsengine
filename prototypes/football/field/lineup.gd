class_name Lineup
extends Node3D
## Both teams right before the snap, third down and four from the 43, and the seven officials.

## Where the ball is, in yards from the 50 and from the middle.
const BALL := Vector2(-7, 3.08)
## Role, club, place in yards from the ball, number, height in inches, weight in pounds and name.
const SPOTS := [
	["center", 0, Vector2(-0.60, 0.03), 61, 76, 305, "Gus Holloway"], ["three", 0, Vector2(-0.95, -1.75), 72, 77, 315, "Dre Fontaine"], ["three", 0, Vector2(-0.95, 1.75), 66, 76, 318, "Nate Kowalski"],
	["two", 0, Vector2(-1.35, -3.6), 77, 78, 312, "Isaiah Munro"], ["two", 0, Vector2(-1.35, 3.6), 70, 78, 320, "Tobias Reed"], ["three", 0, Vector2(-1.1, 5.4), 86, 77, 252, "Cal Brandt"],
	["quarterback", 0, Vector2(-5.2, 0), 12, 76, 222, "Eli Marsh"], ["back", 0, Vector2(-5.4, -1.9), 28, 71, 214, "Dante Rowe"],
	["wide", 0, Vector2(-0.9, -20), 81, 74, 205, "Marcus Vale"], ["wide", 0, Vector2(-1.6, -11.5), 10, 71, 190, "Theo Banks"], ["wide", 0, Vector2(-1.5, 17), 17, 75, 212, "Jalen Price"],
	["three", 1, Vector2(1.0, -4.7), 91, 77, 268, "Rashad Cole"], ["three", 1, Vector2(1.0, -1.0), 97, 76, 310, "Moses Tuala"], ["three", 1, Vector2(1.0, 1.9), 94, 75, 322, "Bo Grady"], ["three", 1, Vector2(1.0, 6.3), 55, 76, 262, "Kendrick Shaw"],
	["backer", 1, Vector2(5.0, -2.6), 54, 73, 236, "Luke Ferris"], ["backer", 1, Vector2(4.8, 3.4), 50, 74, 240, "Andre Mills"],
	["cover", 1, Vector2(6.2, -19.6), 24, 72, 194, "Tariq Dunn"], ["cover", 1, Vector2(5.4, -11), 21, 70, 188, "Micah Lowe"], ["cover", 1, Vector2(6.0, 16.6), 2, 73, 198, "Devin Ash"],
	["cover", 1, Vector2(13, -7), 33, 73, 206, "Omar Quinn"], ["cover", 1, Vector2(12, 7), 26, 72, 209, "Jude Parrish"],
	["judge", 2, Vector2(-12, 7), 1, 73, 205, "A B"], ["judge", 2, Vector2(-12, -6.5), 2, 72, 210, "A B"], ["judge", 2, Vector2(0, 24.6), 3, 72, 200, "A B"], ["judge", 2, Vector2(0, -30.4), 4, 71, 198, "A B"],
	["judge", 2, Vector2(20, 24.6), 5, 73, 195, "A B"], ["judge", 2, Vector2(20, -30.4), 6, 72, 200, "A B"], ["judge", 2, Vector2(25, 0), 7, 74, 205, "A B"],
]

var men: Array[Footballer] = []


func _init() -> void:
	seed(11)
	var clubs := clubs()
	for i in SPOTS.size():
		var spot: Array = SPOTS[i]
		var who := Player.new()
		who.id = 701 + i * 37
		who.first_name = str(spot[6]).get_slice(" ", 0)
		who.last_name = str(spot[6]).get_slice(" ", 1) if spot[1] != 2 else " "
		who.number = spot[3]
		who.height = spot[4]
		who.wingspan = who.height + 1
		who.weight = spot[5]
		who.age = 23 + (i * 5) % 11 if spot[1] != 2 else 46
		who.hand = "R"
		PlayerRandomizer.fill(who, "gridiron/%d" % who.id)
		who.looks["hair_style"] = ["buzz cut", "bald", "crew cut"][i % 3]
		for part: String in ["headband", "eyewear", "shooting_sleeve", "leg_sleeve", "undershirt"]:
			who.gear[part] = "none"
		who.gear["socks"] = "crew"
		var man := Footballer.new()
		add_child(man)
		man.dress(who, clubs[spot[1]], "home" if spot[1] != 1 else "away", spot[0])
		var place: Vector2 = BALL + (spot[2] as Vector2)
		man.position = FootballPlan.at(place.x, place.y)
		var ahead := Vector3(1, 0, 0) if spot[1] == 0 else Vector3(-1, 0, 0)
		if spot[1] == 2:
			ahead = FootballPlan.at(BALL.x, BALL.y) - man.position
		man.rotation.y = atan2(ahead.x, ahead.z)
		# Linemen are wider than anyone in basketball.
		var wide := remap(clampf(who.weight, 220.0, 320.0), 220.0, 320.0, 1.0, 1.13)
		man.scale = Vector3(wide, 1.0, lerpf(1.0, wide, 0.8))
		man.play("stand", 0.0)
		man.animations.seek(i * 0.37, true)
		men.append(man)
	var ball := Footballer.football()
	ball.position = FootballPlan.at(BALL.x, BALL.y, 0.088)
	add_child(ball)


## The two teams and the officials.
static func clubs() -> Array[Team]:
	return [_club("MAD", "Madison", "Curds", Color("12294f"), Color("f2a922")), _club("TAM", "Tampa", "Sunburns", Color("a8231c"), Color("f4efe2")), _club("OFF", " ", " ", Color("15161a"), Color("e9e8e4"))]


static func _club(id: String, town: String, name: String, main: Color, second: Color) -> Team:
	var club := Team.new()
	club.id = id
	club.school = town
	club.name = name
	club.primary = main
	club.secondary = second
	# Shirt, trousers, number, its edge.
	var paint: Array = {"MAD": ["#152f5b", "#eceae2", "#f4f2ea", "#f2a922"], "TAM": ["#eeece6", "#a8231c", "#a8231c", "#2a0a08"], "OFF": ["#e6e6e4", "#15161a", "#15161a", "#15161a"]}[id]
	var kit := {"design": "classic", "neck": "vee", "base": paint[0], "shorts": paint[1], "word": " ", "lines": 0, "font": "college", "shape": "straight", "trim": paint[3] if id != "TAM" else "#f4efe2", "accent": paint[3], "ink": paint[2]}
	club.uniform = {"home": kit, "away": kit}
	return club
