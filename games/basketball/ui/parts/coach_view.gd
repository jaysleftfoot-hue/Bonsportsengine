class_name CoachView
extends TextureRect
## A coach in his suit. The tie has the color of his school.

const SHADER := preload("res://assets/shared/coaches/coach.gdshader")
## How many pictures there are, and how many of them, the last ones, are of older men.
const PICTURES := 14
const GREY := 5


static func make(parent: Node, coach: Dictionary, team: Team, place: Rect2) -> CoachView:
	var number := int(coach["face"]) % PICTURES
	number = PICTURES - GREY + number % GREY if int(coach["age"]) >= 54 else number % (PICTURES - GREY)
	var view := CoachView.new()
	view.texture = load("res://assets/shared/coaches/coach_%02d.webp" % number)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("tint", load("res://assets/shared/coaches/coach_%02d_tint.webp" % number))
	look.set_shader_parameter("main", team.primary if team else Color("5a626e"))
	look.set_shader_parameter("second", team.secondary if team else Color("c9ced6"))
	view.material = look
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(view)
	view.position = place.position
	view.size = place.size
	return view
