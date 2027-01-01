class_name GridironOfficial
extends GridironFigure
## A football official: the stripes, white trousers, a cap (the referee's is white), no pads and no gloves.


func _outfit() -> String:
	return "res://bse/body/clothes/ball.glb"


## He wears no pads, so he keeps his own clothes.
func _sewn_for(_job: String) -> void:
	_parts["belt"].material_override = _belt_leather


func _shape() -> BodyShape:
	return BodyShape.new(player)


func dress(who: Player, club: Team, which: String, job_: String) -> void:
	super(who, club, which, job_)
	_jersey.set_shader_parameter("football", false)
	_jersey.set_shader_parameter("design", STRIPES)
	_jersey.set_shader_parameter("base", Color("f0f0ec"))
	_jersey.set_shader_parameter("trim", Color("151517"))
	_jersey.set_shader_parameter("accent", Color("151517"))
	_shorts.set_shader_parameter("football", false)
	# Plain white: only teams have a stripe.
	_shorts.set_shader_parameter("piped", false)
	_under.albedo_color = BLACK
	_show("crew", true)
	for name: String in ["color", "accent"]:
		_long_socks.set_shader_parameter(name, BLACK)
	_belt_leather.albedo_color = BLACK
	# He belongs to no team, so he has neither a name nor a player's number.
	for print: String in ["word", "number", "last_name"]:
		_jersey.set_shader_parameter(print, null)
	_skin_material.set_shader_parameter("gloved", 0.0)
	for name: String in ["strong", "under_sleeve"]:
		_skin_material.set_shader_parameter(name, 0.0)
	for name: String in ["left_arm", "right_arm"]:
		_skin_material.set_shader_parameter(name, Vector2(2, 2))
	for name: String in ["color", "plate"]:
		_cleats.set_shader_parameter(name, BLACK)
	_cleats.set_shader_parameter("accent", Color("2a2b30"))
	_cleats.set_shader_parameter("lace", BLACK)


## The vertical stripes of officials. No club has this design, so it isn't in Uniforms.DESIGNS.
const STRIPES := 14


## A cap hides neither.
func _under_helmet() -> void:
	pass


func _helmet_of(_club: Team) -> void:
	var own := PlayerLooks.size_of(player)
	var white := Color("f2f2ee")
	var hat := Gear.make("cap", white, white)
	hat.position = HAT
	hat.scale = Vector3(own.x, 1.0, own.z)
	_on("head").add_child(hat)
