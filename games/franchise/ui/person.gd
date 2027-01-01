class_name Person
extends TextureRect
## A player's portrait or a full-size star, wearing his team's colors.

## The baseball portraits with a beard, and one like it without.
const CLEAN := {13: 7, 14: 5, 15: 2, 20: 10, 23: 3, 24: 12, 25: 19}
const SHADER := preload("res://ui/person.gdshader")

## How many pictures of coaches there are, and how many of them, the last ones, are of older men.
const COACHES := 14
const GREY := 5

## Where the pictures of each sport are. Baseball and football use the same ones for pro and college.
const FOLDERS := {"baseball": "baseball/shared", "football": "football/shared", "basketball": "basketball/pro/faces", "coaches": "shared/coaches"}

static var _pictures := {}


static func picture(name: String) -> Texture2D:
	var key := ("coaches" if name.begins_with("coach_") else Look.worn().sport as String) + "/" + name
	if not _pictures.has(key):
		var path := "res://assets/%s/%s.webp" % [FOLDERS[key.get_slice("/", 0)], name]
		_pictures[key] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[key]


static func make(parent: Node, name: String, club: Club, place: Rect2, fade := 0.0, bright := 1.0) -> Person:
	var person := Person.new()
	person.texture = picture(name)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("tint", picture(name + "_tint"))
	look.set_shader_parameter("main", club.primary if club else Color("5a626e"))
	look.set_shader_parameter("second", club.secondary if club else Color("c9ced6"))
	look.set_shader_parameter("fade", fade)
	look.set_shader_parameter("bright", bright)
	person.material = look
	person.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	person.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	person.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(person)
	person.position = place.position
	person.size = place.size
	return person


## A coach in his suit. The tie has the color of his school.
static func coach(parent: Node, one: Dictionary, club: Club, place: Rect2) -> Person:
	var number := int(one["face"]) % COACHES
	# Older men have grey hair: those pictures come last.
	if int(one["age"]) >= 54:
		number = COACHES - GREY + number % GREY
	else:
		number = number % (COACHES - GREY)
	return make(parent, "coach_%02d" % number, club, place)


## The skin tones, from 1 to 10, that go with the baseball portraits. Light ones aren't listed.
const TONES := {0: [8, 10], 1: [8, 10], 3: [7, 9], 4: [8, 10], 5: [8, 10], 6: [8, 10], 7: [8, 10], 8: [4, 6], 9: [8, 10], 11: [3, 6], 13: [7, 9], 14: [8, 10], 16: [8, 10], 18: [4, 6], 21: [4, 7], 22: [8, 10], 23: [7, 9]}


static func tones(man: Man) -> Array:
	return TONES.get(CLEAN.get(man.face, man.face) if man.age < 20 else man.face, [1, 3])


## The big picture of a batter that looks most like him.
static func batter(man: Man) -> String:
	return "star_0" if tones(man)[0] >= 7 else "star_3"


static func face(parent: Node, man: Man, place: Rect2, club: Club = null) -> Person:
	# Teenagers have no beard.
	var number: int = CLEAN.get(man.face, man.face) if man.age < 20 and Look.worn().sport == Sport.BASEBALL else man.face
	return make(parent, "face_%02d" % number, club if club else man.club, place)
