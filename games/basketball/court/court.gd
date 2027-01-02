class_name Court
extends Node3D
## A full college court, 94 by 50 feet, with two baskets. It lies around the middle of the world, the long way along x, and is
## made to be used by the 3D games later: everything that a ball can touch is solid.

const LONG := 94 * Build.FOOT
const WIDE := 50 * Build.FOOT
## From the baseline to the middle of the rim.
const HOOP_IN := 5.25 * Build.FOOT

var baskets: Array[Basket] = []


static func make(school: String, nickname: String, primary: Color, secondary: Color, sponsor := "", rules: GameRules = null) -> Court:
	var made := Court.new()
	made._floor(school, nickname, primary, secondary, sponsor, rules)
	for side in 2:
		var basket := Basket.make(primary, nickname)
		basket.position.x = (LONG / 2.0 - HOOP_IN) * (-1 if side == 0 else 1)
		basket.rotation.y = 0.0 if side == 0 else PI
		made.add_child(basket)
		made.baskets.append(basket)
	return made


func _floor(school: String, nickname: String, primary: Color, secondary: Color, sponsor: String, rules: GameRules) -> void:
	var size := CourtPrints.SIZE * Build.FOOT
	var body := StaticBody3D.new()
	add_child(body)
	Build.solid_box(body, Vector3(200, 1, 200), Vector3(0, -0.5, 0))
	var look := ShaderMaterial.new()
	look.shader = load("res://court/court.gdshader")
	look.set_shader_parameter("paint", primary)
	look.set_shader_parameter("prints", ImageTexture.create_from_image(CourtPrints.picture(school, nickname, primary, secondary, sponsor)))
	look.set_shader_parameter("floor_size", CourtPrints.SIZE)
	if rules and rules.is_pro:
		var arc := rules.arc / Build.FOOT
		var corner := rules.corner / Build.FOOT
		look.set_shader_parameter("lane_line", rules.lane / Build.FOOT)
		look.set_shader_parameter("arc", arc)
		look.set_shader_parameter("corner", corner)
		look.set_shader_parameter("corner_deep", HOOP_IN / Build.FOOT + sqrt(arc * arc - corner * corner))
	var plane := PlaneMesh.new()
	plane.size = size
	Build.mesh(self, plane, Vector3.ZERO, look)
