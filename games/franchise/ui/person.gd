class_name Person
extends TextureRect
## A player's portrait or a full-size star, wearing his team's colors.

const SHADER := preload("res://ui/person.gdshader")

static var _pictures := {}


static func picture(name: String) -> Texture2D:
	var key := Look.worn().sport + "/" + name
	if not _pictures.has(key):
		var path := "res://art/%s.webp" % key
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


static func face(parent: Node, man: Man, place: Rect2, club: Club = null) -> Person:
	return make(parent, "face_%02d" % man.face, club if club else man.club, place)
