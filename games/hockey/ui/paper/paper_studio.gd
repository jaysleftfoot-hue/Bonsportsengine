class_name PaperStudio
extends Node
## Takes one posed picture for the newspaper: several of the game's own skater figures on a sheet of ice, with
## the cup if the plan asks for it. The figures are made one a frame, so the page never stops, and everything is
## put away as soon as the picture is taken. Pictures are kept by key, so a page that is opened again has its
## picture at once.
##
## A plan is { size: Vector2i, camera: [from, at, fov], people: [...], cup: { at, high, gold } (optional) }.
## Each of the people is { player, team, home (dark jersey), at: Vector3, turn (degrees), pose, bare (no helmet),
## off (parts not shown) }. Poses: "stand", "sit", "ready" (in his stance), "cheer", "shake", "slump",
## and "photo": posed by PhotoPose, with { style, luck, seat, look, hands, mood, gloves } as it wants them.

const KEPT := 8
## Frames to wait before starting, so that the page itself is drawn first.
const PAGE_FIRST := 4
const STICK: Array[String] = ["stick", "tape"]
const HEAD: Array[String] = ["helmet", "visor", "fitting", "strap", "mask"]
const HANDS: Array[String] = ["glove", "glove_trim"]

static var _kept := {}
## For measurements: key -> { figures, figures_ms, worst_ms, total_ms, frames }.
static var timings := {}
## How far the hands in the last pictures were from what they hold, in metres: key -> the worst of them.
static var grips := {}

var _key := ""
var _plan := {}
var _done := Callable()
var _view: SubViewport
var _prints: JerseyPrints
var _hidden := StandardMaterial3D.new()
var _next := 0
var _step := 0
var _wait := PAGE_FIRST
var _started := 0
var _frames := 0
var _spent := 0.0
var _worst := 0.0
var _figures: Array[SkaterFigure] = []


## The picture if it is kept. If not, null: it is taken in the background under `owner`, and `when_ready` gets it.
static func shoot(owner: Node, key: String, plan: Dictionary, when_ready: Callable) -> Texture2D:
	if _kept.has(key):
		var picture: Texture2D = _kept[key]
		_kept.erase(key)
		_kept[key] = picture
		return picture
	var studio := PaperStudio.new()
	studio._key = key
	studio._plan = plan
	studio._done = when_ready
	owner.add_child(studio)
	return null


static func forget() -> void:
	_kept.clear()


func _ready() -> void:
	_started = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	_frames += 1
	if _wait > 0:
		_wait -= 1
		return
	var from := Time.get_ticks_usec()
	var people: Array = _plan["people"]
	match _step:
		0:
			_build()
			_step = 1
		1:
			if _next < people.size():
				_add(people[_next])
				_next += 1
			else:
				_step = 2
		2:
			_view.render_target_update_mode = SubViewport.UPDATE_ONCE
			_step = 3
		3:
			_step = 4
		4:
			_finish()
			return
	var took := (Time.get_ticks_usec() - from) / 1000.0
	_spent += took
	_worst = maxf(_worst, took)


func _build() -> void:
	_hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hidden.albedo_color = Color.TRANSPARENT
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.size = _plan["size"]
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_prints = JerseyPrints.new()
	_view.add_child(_prints)
	var camera := Camera3D.new()
	_view.add_child(camera)
	var shot: Array = _plan["camera"]
	camera.fov = shot[2]
	camera.look_at_from_position(shot[0], shot[1])
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.2, 0.21, 0.23)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.72, 0.78, 0.9)
	air.environment.ambient_light_energy = 0.6
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_view.add_child(air)
	for light: Array in [[Vector3(-38, 150, 0), 1.0, true], [Vector3(-20, 215, 0), 0.45, false], [Vector3(-30, 40, 0), 0.7, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_energy = light[1]
		sun.shadow_enabled = light[2]
		sun.directional_shadow_max_distance = 30.0
		_view.add_child(sun)
	# The ice, and the boards with the dark of the stands above them.
	# Grey rather than white, so that a white jersey does not vanish into them.
	_box(Vector3(0, -0.05, 0), Vector3(60, 0.1, 40), Color(0.6, 0.63, 0.68))
	_box(Vector3(0, 0.55, 6.0), Vector3(60, 1.1, 0.2), Color(0.42, 0.44, 0.48))
	_box(Vector3(0, 0.1, 5.88), Vector3(60, 0.2, 0.06), Color(0.2, 0.2, 0.22))
	for thing: Dictionary in _plan.get("boxes", []):
		_box(thing["at"], thing["size"], thing["color"])
	if _plan.has("cup"):
		var cup := BonCup.make(1, _plan["cup"])
		cup.transform = _plan["cup"].get("pose", Transform3D(Basis.IDENTITY, _plan["cup"].get("at", Vector3.ZERO)))
		_view.add_child(cup)


func _box(at: Vector3, size: Vector3, color: Color) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.7
	box.material_override = paint
	box.position = at
	_view.add_child(box)


func _add(person: Dictionary) -> void:
	var player: Player = person["player"]
	if person.has("coach"):
		var coach := CoachFigure.new()
		_view.add_child(coach)
		_figures.append(coach)
		coach.dress_coach(player, person["team"], _prints)
		coach.stand_at(person["at"])
		return
	var figure := SkaterFigure.new()
	figure.setup(person["team"], bool(person.get("home", true)), player.is_goalie(), _prints)
	_view.add_child(figure)
	_figures.append(figure)
	if person.has("mood"):
		figure.show_expression(str(person["mood"]))
	figure.become(player)
	var bare := bool(person.get("bare", true))
	if bare:
		figure.bare_head()
	figure.show_number(false)
	figure.position = person["at"]
	figure.rotation_degrees.y = float(person.get("turn", 0.0))
	var pose := str(person.get("pose", "stand"))
	var off: Array = (person.get("off", []) as Array).duplicate()
	if pose == "photo":
		var missed := PhotoPose.new().pose(figure, person)
		for side: String in missed:
			grips[_key] = maxf(float(grips.get(_key, 0.0)), float(missed[side]))
		if not bool(person.get("gloves", false)) and not player.is_goalie():
			PhotoPose.take_gloves_off(figure, player)
			off.append_array(HANDS)
		_hide(figure, player, off, bare)
		return
	var tree: AnimationTree = figure.find_children("*", "AnimationTree", true, false)[0]
	tree.set("parameters/sit/blend_amount", 0.0 if pose in ["ready", "shake", "slump"] else 1.0)
	tree.set("parameters/stand/blend_amount", 0.0 if pose == "sit" else 1.0)
	if not player.is_goalie():
		if pose == "cheer":
			figure._cheer_clip.animation = "cheer"
			tree.set("parameters/cheer/blend_amount", 1.0)
		elif pose in ["shake", "slump"]:
			figure._mood_clip.animation = pose
			figure._mood_layer.filter_enabled = true
			tree.set("parameters/mood/blend_amount", 1.0)
	tree.advance(0.4)
	if person.has("reach"):
		# The pose is done, so the arms can be turned by hand towards what they hold.
		tree.active = false
		figure.process_mode = Node.PROCESS_MODE_DISABLED
		var skeleton: Skeleton3D = figure.find_children("*", "Skeleton3D", true, false)[0]
		for side: String in person["reach"]:
			_reach(skeleton, side, person["reach"][side])
	_hide(figure, player, off, bare)


## Leaves out the parts of him that are not in the picture.
func _hide(figure: SkaterFigure, player: Player, off: Array, bare: bool) -> void:
	if bare:
		off.append_array(HEAD)
		if player.is_goalie():
			# The cage of his mask and its clips.
			off.append_array(["steel", "holder"])
	for body: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		if body.name == "Head" or body.mesh == null:
			continue
		for i in body.mesh.get_surface_count():
			var made_of := body.mesh.surface_get_material(i)
			if made_of and made_of.resource_name in off:
				body.set_surface_override_material(i, _hidden)


## Points an arm at a place in the picture: the upper arm most of the way, the forearm the rest.
static func _reach(skeleton: Skeleton3D, side: String, target: Vector3) -> void:
	var into := skeleton.global_transform.affine_inverse()
	var goal := into * target
	var upper := skeleton.find_bone("upper_arm_" + side)
	var fore := skeleton.find_bone("forearm_" + side)
	var hand := skeleton.find_bone("hand_" + side)
	if upper < 0 or fore < 0 or hand < 0:
		return
	var shoulder := skeleton.get_bone_global_pose(upper).origin
	var down := (into.basis * Vector3.DOWN).normalized()
	_aim(skeleton, upper, fore, ((goal - shoulder).normalized() * 0.75 + down * 0.25).normalized())
	_aim(skeleton, fore, hand, (goal - skeleton.get_bone_global_pose(fore).origin).normalized())


static func _aim(skeleton: Skeleton3D, bone: int, child: int, towards: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	var now := (skeleton.get_bone_global_pose(child).origin - pose.origin).normalized()
	if now.is_equal_approx(towards) or now.length() < 0.5:
		return
	var axis := now.cross(towards)
	if axis.length() < 0.0001:
		return
	pose.basis = Basis(axis.normalized(), now.angle_to(towards)) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


func _finish() -> void:
	var picture := _view.get_texture().get_image()
	picture.generate_mipmaps()
	var texture := ImageTexture.create_from_image(picture)
	_kept[_key] = texture
	while _kept.size() > KEPT:
		_kept.erase(_kept.keys()[0])
	timings[_key] = {"figures": _figures.size(), "figures_ms": _spent, "worst_ms": _worst, "total_ms": (Time.get_ticks_usec() - _started) / 1000.0, "frames": _frames}
	if _done.is_valid():
		_done.call(texture)
	queue_free()
