class_name PlayerFigure
extends Node3D
## One basketball player in 3D: a body in his school's uniform with his own build, face, hair and gear. Made the same way as the
## skaters of BonHockey. wear() dresses it as anybody, and play() moves it.

const MODEL := preload("res://assets/shared/body/player.glb")
const LIMB_SHADER := preload("res://players/limb.gdshader")
const UNIFORM_SHADER := preload("res://players/uniform.gdshader")
const SHOE_SHADER := preload("res://players/shoe.gdshader")
const MATERIALS := "res://assets/shared/players/materials/"
const LOOPS: Array[String] = ["stand", "ready", "defend", "slide", "hold", "dribble", "run", "drive", "cheer", "photo_hips", "photo_carry", "photo_chest", "photo_offer", "photo_folded"]
const MOVED: Array[String] = ["pelvis", "ball"]
const WHITE := Color("eeeeec")
const BLACK := Color("17181b")
## The parts of the arm or leg that sleeves cover, from the shoulder or hip to the wrist or ankle.
const ARM_SLEEVES := {"short": Vector2(0.28, 0.68), "medium": Vector2(0.15, 0.80), "long": Vector2(0.15, 0.935)}
const LEG_SLEEVES := {"calf": Vector2(0.60, 0.90), "knee": Vector2(0.38, 0.66), "three-quarter": Vector2(0.22, 0.72), "full": Vector2(0.22, 0.90)}
const SOCKS := {"ankle": 0.120, "crew": 0.20, "high": 0.20}

## "official" or "coach" for those who don't play, and what they wear.
var staff := ""
var player: Player
var team: Team
var skeleton: Skeleton3D
var animations: AnimationPlayer
var looks: PlayerLooks
var ball: Node3D

var _model: Node3D
var _parts := {}
var _skins := {}
var _rest := {}
var _grip: BallGrip
var _skin_material := ShaderMaterial.new()
var _jersey := ShaderMaterial.new()
var _shorts := ShaderMaterial.new()
var _worn := {}

static var _moves: AnimationLibrary
static var _kinds := {}


func _init() -> void:
	_model = MODEL.instantiate()
	add_child(_model)
	skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	animations = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if str(part.name).begins_with("PreviewBall"):
			part.queue_free()
			continue
		_parts[str(part.name)] = part
		_skins[str(part.name)] = part.skin
		_belt(part)
		JointSkin.fix(part)
	for index in skeleton.get_bone_count():
		_rest[skeleton.get_bone_name(index)] = skeleton.get_bone_rest(index)
	_skin_material.shader = LIMB_SHADER
	_skin_material.set_shader_parameter("grain", PlayerLooks.grain())
	_skin_material.set_shader_parameter("pores", load(MATERIALS + "pores.png"))
	for cloth: ShaderMaterial in [_jersey, _shorts]:
		cloth.shader = UNIFORM_SHADER
		cloth.set_shader_parameter("is_shorts", cloth == _shorts)
		_covered(cloth, "mesh", 0.15, 1.3)
	for part: Array in [["shoe", 0, "leather", 0.20, 0.7], ["sole", 1, "rubber", 0.12, 0.8], ["lace", 2, "nylon", 0.10, 1.0], ["sock", 3, "nylon", 0.30, 1.0], ["arm", 4, "nylon", 0.30, 0.8], ["leg", 4, "nylon", 0.30, 0.8], ["knee", 4, "nylon", 0.20, 1.2], ["elbow", 4, "nylon", 0.20, 1.2], ["ankle", 4, "nylon", 0.20, 1.4], ["wristband", 4, "nylon", 0.12, 1.6]]:
		var material := ShaderMaterial.new()
		material.shader = SHOE_SHADER
		material.set_shader_parameter("part", part[1])
		_covered(material, part[2], part[3], part[4])
		_worn[part[0]] = material
	_worn["skin"] = _skin_material
	_worn["jersey"] = _jersey
	_worn["shorts"] = _shorts
	for name: String in _parts:
		(_parts[name] as MeshInstance3D).material_override = _worn[name.get_slice("_", 0)]
	animations.remove_animation_library("")
	animations.add_animation_library("", _library())
	looks = PlayerLooks.new(skeleton)
	var held := BoneAttachment3D.new()
	held.bone_name = "ball"
	skeleton.add_child(held)
	_grip = BallGrip.new()
	_grip.rest = _rest
	skeleton.add_child(_grip)
	_grip.set_up(skeleton)
	ball = Ball.picture()
	held.add_child(ball)
	_grip.picture = ball


static var _belted := {}


## A waistband stays on the hips. As modelled it went down at the back with a bent thigh, and left a gap under the jersey.
static func _belt(part: MeshInstance3D) -> void:
	var name := str(part.name)
	if not name.begins_with("shorts") or _belted.has(part.mesh.get_rid()):
		return
	_belted[part.mesh.get_rid()] = true
	var hips := -1
	for i in part.skin.get_bind_count():
		if str(part.skin.get_bind_name(i)) == "pelvis":
			hips = i
	for surface in part.mesh.get_surface_count():
		var arrays := part.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var data: PackedByteArray = RenderingServer.mesh_get_surface(part.mesh.get_rid(), surface).get("skin_data", PackedByteArray())
		if hips < 0 or data.is_empty() or data.size() % points.size() != 0:
			continue
		var each := data.size() / points.size()
		var bones := each / 4
		var top := -INF
		for point in points:
			top = maxf(top, point.y)
		for i in points.size():
			var share := smoothstep(top - 0.20, top - 0.05, points[i].y)
			if share <= 0.0:
				continue
			var at := i * each
			var left := 65535
			var least := 0
			var own := -1
			for k in bones:
				var weight := int(data.decode_u16(at + bones * 2 + k * 2) * (1.0 - share))
				data.encode_u16(at + bones * 2 + k * 2, weight)
				left -= weight
				if data.decode_u16(at + k * 2) == hips:
					own = k
				if weight < data.decode_u16(at + bones * 2 + least * 2):
					least = k
			if own < 0:
				own = least
				left += data.decode_u16(at + bones * 2 + own * 2)
				data.encode_u16(at + own * 2, hips)
				data.encode_u16(at + bones * 2 + own * 2, 0)
			data.encode_u16(at + bones * 2 + own * 2, mini(data.decode_u16(at + bones * 2 + own * 2) + left, 65535))
		RenderingServer.mesh_surface_update_skin_region(part.mesh.get_rid(), surface, 0, data)


static func _covered(material: ShaderMaterial, picture: String, size: float, strength: float) -> void:
	material.set_shader_parameter("grain", PlayerLooks.grain())
	material.set_shader_parameter("surface", load(MATERIALS + picture + ".png"))
	material.set_shader_parameter("surface_size", size)
	material.set_shader_parameter("surface_strength", strength)


## The moves, without the parts that would undo a player's own build. Shared by everyone.
func _library() -> AnimationLibrary:
	if _moves == null:
		_moves = animations.get_animation_library("") if animations.has_animation_library("") else null
		if _moves == null:
			var model := MODEL.instantiate()
			_moves = (model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library("").duplicate(true)
			model.free()
		for name in _moves.get_animation_list():
			var move := _moves.get_animation(name)
			move.loop_mode = Animation.LOOP_LINEAR if str(name) in LOOPS else Animation.LOOP_NONE
			for track in range(move.get_track_count() - 1, -1, -1):
				var bone := str(move.track_get_path(track).get_concatenated_subnames())
				var kind := move.track_get_type(track)
				if kind == Animation.TYPE_SCALE_3D or (kind == Animation.TYPE_POSITION_3D and not bone in MOVED):
					move.remove_track(track)
	return _moves


func play(move: String, blend := 0.2) -> void:
	animations.play(move, blend)


## Stands still at one moment of a move, for pictures.
func hold(move: String, at := 0.0) -> void:
	animations.play(move)
	animations.seek(at, true)
	animations.pause()


## Dresses the figure. which is home, away or alternate.
func wear(new_player: Player, new_team: Team, which := "home") -> void:
	player = new_player
	team = new_team if new_team else nobodys_team()
	PlayerRandomizer.fill(player, "%d/%s" % [player.id, player.full_name()])
	var shape := BodyShape.new(player)
	shape.apply(_model, skeleton, _rest)
	_grip.shape = shape
	# Parts that hang on the skeleton in the same way share one skin, or every bone would be sent once for each of them.
	var fitted := {}
	for name: String in _parts:
		var kind := _skin_kind(name)
		if not fitted.has(kind):
			fitted[kind] = shape.fitted(_skins[name])
		(_parts[name] as MeshInstance3D).skin = fitted[kind]
	looks.wear(player, team)
	var tone := PlayerLooks.TONES[int(player.looks["skin"]) - 1]
	_skin_material.set_shader_parameter("tone", tone)
	_skin_material.set_shader_parameter("flush", float(player.looks["redness"]) / 100.0)
	_skin_material.set_shader_parameter("luck", Vector2(fmod(player.id * 0.618, 1.0), fmod(player.id * 0.414, 1.0)))
	_wear_uniform(Uniforms.kit(team, which))
	_wear_gear(Uniforms.kit(team, which))
	_dress_staff()


## The same for all parts whose skins are the same.
func _skin_kind(name: String) -> int:
	if not _kinds.has(name):
		var skin: Skin = _skins[name]
		var binds: Array = []
		for i in skin.get_bind_count():
			binds.append([skin.get_bind_name(i), skin.get_bind_bone(i), skin.get_bind_pose(i)])
		_kinds[name] = str(binds).hash()
	return _kinds[name]


## Players without a team wear a plain grey practice uniform.
static func nobodys_team() -> Team:
	var nobody := Team.new()
	nobody.id = "NONE"
	nobody.school = " "
	nobody.name = " "
	nobody.primary = Color("39434f")
	nobody.secondary = Color("aab6c2")
	nobody.uniform = {"home": {"design": "classic", "base": "#59626d", "word": " ", "lines": 1}}
	return nobody


func _show(name: String, shown: bool) -> void:
	(_parts[name] as MeshInstance3D).visible = shown


func _wear_uniform(kit: Dictionary) -> void:
	_show("jersey_round", kit["neck"] == "round")
	_show("jersey_vee", kit["neck"] == "vee")
	for length: String in ["short", "medium", "long"]:
		_show("shorts_" + length, player.gear["shorts"] == length)
	for on_leg: ShaderMaterial in [_skin_material, _worn["leg"], _worn["knee"]]:
		on_leg.set_shader_parameter("hem", {"short": 0.31, "medium": 0.40, "long": 0.515}[player.gear["shorts"]])
	var brand := Brands.of(team)
	for cloth: ShaderMaterial in [_jersey, _shorts]:
		for part: String in ["trim", "accent"]:
			cloth.set_shader_parameter(part, kit[part])
		cloth.set_shader_parameter("base", kit["base"] if cloth == _jersey else kit["shorts"])
		cloth.set_shader_parameter("design", Uniforms.DESIGNS.find(kit["design"]))
		cloth.set_shader_parameter("lines", int(kit["lines"]))
		cloth.set_shader_parameter("maker", Brands.mark(brand))
		cloth.set_shader_parameter("maker_ink", kit["ink"] if cloth == _jersey or Uniforms.contrast(kit["ink"], kit["shorts"]) > 2.0 else WHITE)
	_jersey.set_shader_parameter("word", Uniforms.word_picture(kit))
	_jersey.set_shader_parameter("number", Uniforms.number_picture(kit, player.number) if player.number > 0 else null)
	_jersey.set_shader_parameter("last_name", Uniforms.name_picture(kit, player.last_name) if team.id != "NONE" else null)
	_shorts.set_shader_parameter("mark", Uniforms.mark_picture(kit, team))


func _wear_gear(kit: Dictionary) -> void:
	var gear := player.gear
	var bright: Color = kit["trim"] if Uniforms.contrast(kit["trim"], WHITE) > 1.5 else team.primary
	var colored := func(choice: String) -> Color: return {"white": WHITE, "black": BLACK}.get(choice, bright)
	# Undershirt and socks.
	_skin_material.set_shader_parameter("shirt", {"none": -1.0, "tee": 0.40, "long sleeve": 0.97}[gear["undershirt"]])
	_skin_material.set_shader_parameter("shirt_color", colored.call(gear["undershirt_color"]))
	var sock: Color = {"white": WHITE, "black": BLACK}.get(gear["sock_color"], kit["socks"])
	var trim: Color = kit["trim"] if Uniforms.contrast(kit["trim"], sock) > 1.4 else (BLACK if Uniforms.contrast(sock, BLACK) > 4.0 else WHITE)
	_skin_material.set_shader_parameter("sock", 0.56 if gear["socks"] == "high" else 2.0)
	_skin_material.set_shader_parameter("sock_color", sock)
	_worn["sock"].set_shader_parameter("color", sock)
	_worn["sock"].set_shader_parameter("accent", trim if gear["socks"] == "crew" else sock)
	_worn["sock"].set_shader_parameter("mark_color", trim)
	_worn["sock"].set_shader_parameter("cut", SOCKS[gear["socks"]])
	_skin_material.set_shader_parameter("taped", _sides(gear["finger_tape"]))
	_wear_shoes(gear, kit)
	# Sleeves, bands and pads.
	var arms: Array = {"shooting arm": [player.hand], "other arm": ["R" if player.hand == "L" else "L"], "both arms": ["L", "R"]}[gear["sleeve_arm"]]
	var legs := _sides(gear["sleeve_leg"])
	for i in 2:
		var side: String = ["L", "R"][i]
		_show("arm_sleeve_" + side, gear["shooting_sleeve"] != "none" and side in arms)
		_show("leg_sleeve_" + side, gear["leg_sleeve"] != "none" and bool(legs[i]))
		_show("elbow_pad_" + side, _sides(gear["elbow_pad"])[i] != 0)
		_show("knee_pad_" + side, _sides(gear["knee_pad"])[i] != 0)
		_show("ankle_brace_" + side, _sides(gear["ankle_brace"])[i] != 0)
		for length: String in ["short", "medium", "long"]:
			# Nothing goes over a sleeve that ends at the wrist.
			_show("wristband_%s_%s" % [length, side], gear["wristband"] == length and _sides(gear["wristband_arm"])[i] != 0 and not (gear["shooting_sleeve"] == "long" and side in arms) and gear["undershirt"] != "long sleeve")
	_worn["arm"].set_shader_parameter("run", ARM_SLEEVES.get(gear["shooting_sleeve"], Vector2(0, 1)))
	_worn["arm"].set_shader_parameter("color", colored.call(gear["sleeve_color"]))
	_worn["leg"].set_shader_parameter("run", LEG_SLEEVES.get(gear["leg_sleeve"], Vector2(0, 1)))
	_worn["leg"].set_shader_parameter("color", colored.call(gear["leg_sleeve_color"]))
	_skin_material.set_shader_parameter("arm_color", colored.call(gear["sleeve_color"]))
	_skin_material.set_shader_parameter("leg_color", colored.call(gear["leg_sleeve_color"]))
	for i in 2:
		var on_arm: bool = gear["shooting_sleeve"] != "none" and ["L", "R"][i] in arms
		_skin_material.set_shader_parameter(["left_arm", "right_arm"][i], ARM_SLEEVES[gear["shooting_sleeve"]] if on_arm else Vector2(2, 2))
		_skin_material.set_shader_parameter(["left_leg", "right_leg"][i], LEG_SLEEVES[gear["leg_sleeve"]] if gear["leg_sleeve"] != "none" and bool(legs[i]) else Vector2(2, 2))
	_worn["wristband"].set_shader_parameter("color", colored.call(gear["wristband_color"]))
	for pad: String in ["elbow", "knee"]:
		_worn[pad].set_shader_parameter("color", colored.call(gear["leg_sleeve_color"]))
	_worn["ankle"].set_shader_parameter("color", BLACK if gear["sock_color"] == "black" else WHITE)


## The striped shirt of an official, or a coach's suit, both with long trousers.
func _dress_staff() -> void:
	var kind := ["", "official", "coach"].find(staff)
	if kind <= 0:
		return
	var suit: Color = [Color("23262d"), Color("2c3444"), Color("3a3b3f")][player.id % 3]
	var tie := team.primary if team.primary.get_luminance() > 0.03 else team.secondary
	_show("jersey_round", false)
	_show("jersey_vee", true)
	for cloth: ShaderMaterial in [_jersey, _shorts]:
		cloth.set_shader_parameter("staff", kind)
		cloth.set_shader_parameter("base", BLACK if kind == 1 else suit)
		cloth.set_shader_parameter("trim", tie)
		cloth.set_shader_parameter("design", 0)
	_skin_material.set_shader_parameter("staff", kind)
	_skin_material.set_shader_parameter("shirt_color", BLACK if kind == 1 else suit)
	_skin_material.set_shader_parameter("leg_color", BLACK if kind == 1 else suit)
	for side: String in ["left_leg", "right_leg"]:
		_skin_material.set_shader_parameter(side, Vector2(0.0, 1.5))
	for part: String in ["sole", "shoe", "lace", "sock"]:
		_worn[part].set_shader_parameter("color", BLACK if kind == 1 or part != "sock" else suit)
		_worn[part].set_shader_parameter("accent", BLACK)
		_worn[part].set_shader_parameter("mark_color", BLACK)
		_worn[part].set_shader_parameter("mark", null)
	_worn["sock"].set_shader_parameter("trousers", true)


static func _sides(choice: String) -> Vector2i:
	return Vector2i(int(choice in ["left", "both"]), int(choice in ["right", "both"]))


## His shoes: a model of the company his school has its deal with.
func _wear_shoes(gear: Dictionary, kit: Dictionary) -> void:
	var brand := Brands.of(team)
	var shoe := Brands.shoe(player, team)
	var main := team.primary
	var second: Color = team.secondary if Uniforms.contrast(team.secondary, main) > 1.6 else WHITE
	var colors: Array = {
		"white": [WHITE, main, WHITE], "black": [BLACK, second if Uniforms.contrast(second, BLACK) > 2.0 else WHITE, WHITE], "team": [main, second, WHITE], "team two-tone": [WHITE if kit["base"] == WHITE else second, main, second],
		"bright": [[Color("d8ff3e"), Color("ff5a36"), Color("38d5ff"), Color("ff4fa0")][player.id % 4], BLACK, WHITE],
	}[gear["shoe_color"]]
	_worn["shoe"].set_shader_parameter("color", colors[0])
	_worn["shoe"].set_shader_parameter("accent", colors[1])
	_worn["shoe"].set_shader_parameter("design", int(shoe["design"]))
	_worn["shoe"].set_shader_parameter("cut", 0.030 if shoe["cut"] == "low" else 0.0)
	_worn["shoe"].set_shader_parameter("mark", Brands.mark(brand))
	_worn["shoe"].set_shader_parameter("mark_color", colors[1])
	_worn["sole"].set_shader_parameter("color", colors[2])
	_worn["sole"].set_shader_parameter("accent", colors[1])
	_worn["lace"].set_shader_parameter("color", colors[0] if colors[0] != BLACK else WHITE)
	_worn["sock"].set_shader_parameter("mark", Brands.mark(brand))
