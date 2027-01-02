class_name Basket
extends Node3D
## A basket with its stand. The middle of the rim is above this node's place, ten feet up, and the court is towards +x.

signal scored(ball: Ball)

const HEIGHT := 10 * Build.FOOT
const RIM := 9 * Build.INCH
const STEEL := 0.3125 * Build.INCH
## From the middle of the rim to the glass.
const GLASS := 15 * Build.INCH
const BOARD := Vector2(72, 42) * Build.INCH

var net: BasketNet
var _above := {}
var _words := ""
var _time: Label3D


static func make(color: Color, words := "") -> Basket:
	var made := Basket.new()
	made._words = words
	made._build(color)
	return made


func _build(color: Color) -> void:
	var white := Build.paint(Color(0.95, 0.95, 0.95), 0.4)
	var steel := Build.paint(Color(0.3, 0.31, 0.33), 0.45, 0.2)
	var orange := Build.paint(Color(0.93, 0.24, 0.05), 0.32, 0.25)
	var pad := Build.paint(color, 0.55)
	var body := StaticBody3D.new()
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = 0.12
	body.physics_material_override.absorbent = true
	body.physics_material_override.friction = 0.5
	add_child(body)

	# The board. Its lower edge is six inches under the rim.
	var bottom := HEIGHT - 6 * Build.INCH
	var middle := bottom + BOARD.y / 2.0
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.82, 0.92, 0.95, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.metallic_specular = 0.7
	Build.box(self, Vector3(0.026, BOARD.y, BOARD.x), Vector3(-GLASS - 0.013, middle, 0), glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.solid_box(body, Vector3(0.05, BOARD.y, BOARD.x), Vector3(-GLASS - 0.025, middle, 0))
	_frame(white, Vector2(BOARD.x, BOARD.y), middle, 0.05, -GLASS + 0.001)
	_frame(white, Vector2(24, 18) * Build.INCH, HEIGHT + 9 * Build.INCH - 0.02, 0.05, -GLASS + 0.001)
	# The frame that holds the glass, and the pad along its lower edge.
	_frame(steel, BOARD + Vector2(0.05, 0.05), middle, 0.035, -GLASS - 0.03, 0.055)
	var edge := bottom - 0.028
	Build.box(self, Vector3(0.09, 0.055, BOARD.x + 0.09), Vector3(-GLASS - 0.02, edge, 0), pad)
	for side: float in [-1.0, 1.0]:
		Build.box(self, Vector3(0.09, 0.38, 0.05), Vector3(-GLASS - 0.02, bottom + 0.135, side * (BOARD.x / 2.0 + 0.022)), pad)

	# The rim: solid all the way around, from short bars.
	var ring := TorusMesh.new()
	ring.inner_radius = RIM
	ring.outer_radius = RIM + STEEL * 2.0
	ring.rings = 64
	ring.ring_segments = 12
	Build.mesh(self, ring, Vector3(0, HEIGHT - STEEL, 0), orange)
	for i in 28:
		var bar := CapsuleShape3D.new()
		bar.radius = STEEL
		bar.height = TAU * (RIM + STEEL) / 28.0 + STEEL * 2.0
		var angle := TAU * i / 28.0
		Build.solid(body, bar, Vector3(cos(angle) * (RIM + STEEL), HEIGHT - STEEL, sin(angle) * (RIM + STEEL)), Build.along(Vector3(-sin(angle), 0, cos(angle))))
	Build.box(self, Vector3(0.012, 0.13, 0.17), Vector3(-GLASS + 0.008, HEIGHT - 0.06, 0), orange)
	Build.box(self, Vector3(GLASS - RIM + 0.01, 0.022, 0.12), Vector3(-(GLASS + RIM) / 2.0 - 0.002, HEIGHT - STEEL, 0), orange)
	Build.solid_box(body, Vector3(GLASS - RIM, 0.022, 0.12), Vector3(-(GLASS + RIM) / 2.0, HEIGHT - STEEL, 0))
	for side: float in [-1.0, 1.0]:
		Build.bar(self, Vector3(-GLASS + 0.01, HEIGHT - 0.11, side * 0.06), Vector3(-RIM * 0.86, HEIGHT - 0.02, side * RIM * 0.58), 0.007, orange)
	for i in BasketNet.LOOPS:
		var angle := TAU * i / BasketNet.LOOPS
		Build.bar(self, Vector3(cos(angle) * (RIM + STEEL), HEIGHT - STEEL * 2.0, sin(angle) * (RIM + STEEL)), Vector3(cos(angle) * RIM, HEIGHT - STEEL * 2.0 - 0.014, sin(angle) * RIM), 0.0035, orange)
	net = BasketNet.new()
	net.position.y = HEIGHT - STEEL * 2.0 - 0.012
	add_child(net)
	_stand(body, steel, pad, color)
	_clock(steel)

	# Notices a ball that comes down through the rim.
	var zone := Area3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = RIM * 0.8
	tube.height = 0.5
	Build.solid(zone, tube, Vector3(0, HEIGHT, 0))
	zone.body_exited.connect(func(gone: Node3D) -> void: _above.erase(gone))
	zone.body_entered.connect(func(come: Node3D) -> void:
		if come is Ball:
			_above[come] = come.global_position.y > global_position.y + HEIGHT)
	add_child(zone)


func _physics_process(_delta: float) -> void:
	for ball: Ball in _above.keys():
		if _above[ball] and to_local(ball.global_position).y < HEIGHT - 0.1:
			_above[ball] = false
			scored.emit(ball)


## Four bars around a rectangle on the board.
func _frame(material: Material, size: Vector2, y: float, wide: float, x: float, deep := 0.003) -> void:
	for side: float in [-1.0, 1.0]:
		Build.box(self, Vector3(deep, wide, size.x), Vector3(x, y + side * (size.y - wide) / 2.0, 0), material)
		Build.box(self, Vector3(deep, size.y - wide * 2.0, wide), Vector3(x, y, side * (size.x - wide) / 2.0), material)


## The arm behind the glass and the padded base, well behind the baseline.
func _stand(body: StaticBody3D, steel: Material, pad: Material, color: Color) -> void:
	var back := -GLASS - 0.05
	var y := HEIGHT + 0.12
	for side: float in [-1.0, 1.0]:
		# A frame like an H holds the glass.
		Build.beam(self, Vector3(back - 0.03, HEIGHT - 0.1, side * 0.42), Vector3(back - 0.03, HEIGHT + 0.86, side * 0.42), 0.05, 0.05, steel)
		Build.beam(self, Vector3(back - 0.05, y + 0.42, side * 0.4), Vector3(back - 0.75, y + 0.12, side * 0.13), 0.05, 0.05, steel)
		Build.beam(self, Vector3(-3.55, 1.0, side * 0.24), Vector3(-1.15, y + 0.1, side * 0.13), 0.11, 0.09, steel)
		Build.beam(self, Vector3(-4.5, 0.95, side * 0.24), Vector3(-1.75, y + 0.02, side * 0.13), 0.07, 0.07, steel)
	Build.beam(self, Vector3(-1.9, y + 0.1, 0), Vector3(back - 0.02, y + 0.1, 0), 0.16, 0.16, steel)
	Build.box(self, Vector3(0.05, 0.12, 0.9), Vector3(back - 0.03, y + 0.1, 0), steel)
	Build.bar(self, Vector3(-3.1, 1.3, 0), Vector3(-2.2, 2.6, 0), 0.05, Build.paint(Color(0.7, 0.72, 0.75), 0.25, 0.9))
	# The base has a thick pad towards the court.
	Build.box(self, Vector3(2.0, 0.62, 1.05), Vector3(-4.1, 0.43, 0), steel)
	Build.box(self, Vector3(1.9, 0.06, 1.12), Vector3(-4.1, 0.77, 0), pad)
	var front := BoxMesh.new()
	front.size = Vector3(0.32, 1.02, 1.3)
	Build.mesh(self, front, Vector3(-3.0, 0.57, 0), pad)
	var nose := CapsuleMesh.new()
	nose.radius = 0.16
	nose.height = 1.3
	Build.mesh(self, nose, Vector3(-3.0, 1.06, 0), pad).rotation.x = PI / 2.0
	Build.beam(self, Vector3(-3.17, 1.15, 0), Vector3(-2.2, 2.42, 0), 0.24, 0.5, pad)
	Build.solid_box(body, Vector3(2.3, 1.2, 1.3), Vector3(-4.0, 0.6, 0))
	for x: float in [-3.3, -4.9]:
		for side: float in [-1.0, 1.0]:
			Build.bar(self, Vector3(x, 0.07, side * 0.5), Vector3(x, 0.07, side * 0.58), 0.07, steel)
	var ink := Color.WHITE if color.get_luminance() < 0.45 else Color.BLACK
	Build.words(self, _words.to_upper(), 0.24, Vector3(-2.836, 0.6, 0), ink).rotation.y = PI / 2.0


## The shot clock on top of the board.
func _clock(steel: Material) -> void:
	var y := HEIGHT + 1.32
	Build.box(self, Vector3(0.12, 0.5, 0.72), Vector3(-GLASS - 0.25, y, 0), steel)
	Build.beam(self, Vector3(-GLASS - 0.25, y - 0.2, 0), Vector3(-GLASS - 0.2, HEIGHT + 0.3, 0), 0.05, 0.05, steel)
	_time = Build.words(self, "30", 0.36, Vector3(-GLASS - 0.188, y - 0.03, 0), Color(1.0, 0.16, 0.08), true)
	_time.rotation.y = PI / 2.0


## What the clock above the board says. Dark when nothing is left to count.
func show_time(seconds: int) -> void:
	var text := str(seconds) if seconds >= 0 else ""
	if _time.text != text:
		_time.text = text


## How fast a ball has to leave from `from` to drop through the middle of this rim. `steep` is the angle in degrees.
func throw_from(from: Vector3, steep := 52.0) -> Vector3:
	var gap := global_position + Vector3(0, HEIGHT, 0) - from
	var flat := Vector3(gap.x, 0, gap.z)
	var far := maxf(flat.length(), 0.01)
	# Never so flat that it comes down at less than 45 degrees, where the rim leaves no room.
	var angle := maxf(deg_to_rad(steep), atan(1.0 + 2.0 * gap.y / far))
	var pull := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var speed := sqrt(pull * far * far / (2.0 * cos(angle) ** 2 * (far * tan(angle) - gap.y)))
	return flat / far * speed * cos(angle) + Vector3(0, speed * sin(angle), 0)
