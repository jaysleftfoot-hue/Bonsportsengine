class_name PlayerLooks
extends RefCounted
## Gives a PlayerFigure one player's head, hair, beard and headgear, from Player.looks and Player.gear. Taken over from
## BonHockey. The options are listed in PlayerRandomizer, and the models come from tools/players/build_heads.py.
##
## Pictures and gear are shared by everyone. A head is made for each player from one model, see HeadShapes.

const HEADS_MODEL := preload("res://assets/shared/body/heads.glb")
const FACES := "res://assets/shared/players/faces/"
const SKIN_SHADER := preload("res://players/skin.gdshader")
const HAIR_SHADER := preload("res://players/hair.gdshader")
const FUZZ_SHADER := preload("res://players/fuzz.gdshader")
const ROPE_SHADER := preload("res://players/rope.gdshader")
const BROW_SHADER := preload("res://players/brow.gdshader")
const BEARD_SHADER := preload("res://players/beard.gdshader")
const EYE_SHADER := preload("res://players/eye.gdshader")

## The cheek's colour for every skin tone.
const TONES: Array[Color] = [
	Color("d0a088"), Color("cc967a"), Color("c69072"), Color("bf8763"), Color("ad7752"), Color("966344"), Color("7f5036"), Color("68402b"), Color("533222"), Color("40271b"),
]
## The skin pictures for each complexion, for light, medium and dark tones, and the colour of the cheek in each picture.
const COMPLEXIONS: Array[Array] = [
	["light_0", "light_1", "light_2", "light_3", "light_4", "light_5"],
	["light_1", "asian_1", "light_2", "light_0", "light_5", "light_3"],
	["dark_0", "dark_1", "dark_2", "dark_1", "dark_2", "dark_0"],
]
const CHEEKS := {
	"asian_1": Vector3(0.720, 0.411, 0.257), "dark_0": Vector3(0.094, 0.038, 0.018), "dark_1": Vector3(0.132, 0.045, 0.021), "dark_2": Vector3(0.178, 0.062, 0.033),
	"light_0": Vector3(0.849, 0.470, 0.294), "light_1": Vector3(0.660, 0.387, 0.252), "light_2": Vector3(0.703, 0.404, 0.254),
	"light_3": Vector3(0.841, 0.462, 0.313), "light_4": Vector3(0.837, 0.450, 0.295), "light_5": Vector3(0.749, 0.313, 0.140),
}
## The picture of each eye colour, how much of its colour is left, and what it is dyed.
const EYES := {
	"blue": ["blue", 0.55, Color(1.00, 1.08, 1.18)], "light blue": ["lightblue", 0.50, Color(0.78, 0.84, 0.92)], "grey": ["grey", 0.6, Color(0.66, 0.74, 0.82)],
	"green": ["green", 0.40, Color(1.02, 1.00, 0.78)], "hazel": ["brownlight", 0.70, Color(0.85, 0.80, 0.66)], "brown": ["brownlight", 0.62, Color(0.46, 0.32, 0.22)],
}
const HAIR_COLORS := {
	"black": Color("15110f"), "dark brown": Color("2a1c13"), "brown": Color("4a3120"), "light brown": Color("6f4f33"),
	"dark blond": Color("8a6a45"), "blond": Color("b39363"), "auburn": Color("55301f"), "red": Color("84482a"),
}
## How thick the eyebrows are.
const BROWS := {"light": 0.8, "normal": 1.3, "heavy": 2.2}
## How far back the hairline is, and how much further at the temples, in metres.
const HAIRLINES := {"low": [0.0, 0.0], "high": [0.006, 0.004], "receding": [0.009, 0.026]}
## Hairstyles that are layers over the scalp instead of locks: how many, and how long on the sides and on top, in metres.
const FUZZY := {
	"buzz cut": [4, 0.0018, 0.0026], "crew cut": [7, 0.0028, 0.0080], "caesar": [7, 0.0032, 0.0062], "waves": [5, 0.0020, 0.0042], "fade": [8, 0.0011, 0.0095], "tight curls": [11, 0.0090, 0.0185],
	"high top": [18, 0.0030, 0.0420], "tall high top": [22, 0.0030, 0.0680], "mini afro": [14, 0.0170, 0.0230], "afro": [18, 0.0330, 0.0400], "big afro": [22, 0.0560, 0.0640], "curly mohawk": [18, 0.0260, 0.0360],
	"sponge curls": [14, 0.0130, 0.0240],
}
const CURLED: Array[String] = ["tight curls", "high top", "tall high top", "mini afro", "afro", "big afro", "curly mohawk", "sponge curls"]
const FLAT_TOPS: Array[String] = ["high top", "tall high top"]
## The width of a curl in metres, where it isn't the usual one.
const CURL_SIZES := {"sponge curls": 0.0082, "curly mohawk": 0.0062, "big afro": 0.0055}
## Styles made of ropes: their model, how often they wind per metre, and whether they are plaited.
const ROPES := {
	"locs": ["locs", 110.0, false], "short locs": ["short_locs", 110.0, false], "long locs": ["long_locs", 110.0, false], "tied locs": ["tied_locs", 110.0, false], "loc bun": ["loc_bun", 110.0, false],
	"sponge twists": ["sponge_twists", 170.0, false], "twists": ["twists", 150.0, false], "loc mohawk": ["short_locs", 110.0, false],
	"braids": ["braids", 85.0, true], "zigzag braids": ["zigzag_braids", 85.0, true], "box braids": ["box_braids", 95.0, true], "long box braids": ["long_box_braids", 95.0, true], "braided ponytail": ["tied_locs", 95.0, true],
}
## How much of the scalp shows as shadow between the hair, where it isn't all of it.
const SCALPS := {"bald": 0.22, "buzz cut": 0.98, "braids": 0.62, "zigzag braids": 0.62, "box braids": 1.0, "long box braids": 1.0}
## How far from the middle a mohawk reaches, in metres.
const STRIPS := {"curly mohawk": 0.040, "loc mohawk": 0.054}
## Where on the head a fade ends, and over how many metres it runs out.
const FADES := {"none": [0.0, 0.03], "low taper": [1.752, 0.040], "mid fade": [1.792, 0.050], "high fade": [1.822, 0.055]}
## The fade each style is always cut with when the player's own is lower.
const LEAST_FADE := {"fade": "mid fade", "curly top": "low taper", "high top": "mid fade", "tall high top": "high fade"}
## Bleached or dyed ends, and how much of the hair they take.
const TIPS := {"none": [Color.BLACK, 0.0], "blond": [Color("a98048"), 0.55], "bronze": [Color("8a4f26"), 0.6], "copper": [Color("8c4220"), 0.55], "platinum": [Color("cfc0a0"), 0.6], "team": [Color.WHITE, 0.55]}
const DESIGNS: Array[String] = ["none", "hard part", "side lines"]
const PAINTED_BEYOND := 17.0
## For every kind of beard: its number in hairline.gdshaderinc, and how thickly short hairs grow on the skin itself.
const BEARDS := {
	"clean": [1, 0.10], "stubble": [1, 0.60], "heavy stubble": [2, 0.85], "scruff": [8, 0.80], "moustache": [3, 0.85],
	"moustache and stubble": [9, 0.85], "goatee": [4, 0.85], "chin beard": [5, 0.85], "trimmed beard": [10, 0.90],
	"short beard": [6, 0.95], "full beard": [7, 1.0],
}
## The hair of the longer kinds: which cards in heads.glb, how much of their length is left, how far they stand off the skin,
## the share of all cards that grow, and the share of those with only a few loose hairs.
const WHISKERS := {
	"scruff": ["short", 0.50, 0.55, 1.0, 1.0], "moustache": ["short", 1.0, 1.0, 1.0, 0.1], "moustache and stubble": ["short", 1.0, 1.0, 1.0, 0.1], "goatee": ["short", 1.0, 1.0, 1.0, 0.15],
	"chin beard": ["long", 0.80, 0.9, 0.9, 0.15], "trimmed beard": ["short", 0.68, 0.7, 1.0, 0.65], "short beard": ["short", 1.0, 1.0, 1.0, 0.35], "full beard": ["long", 1.0, 1.0, 0.9, 0.1],
}
## The eyebrow pictures.
const BROW_PICTURES: Array[int] = [1, 4, 5, 8, 9, 12]
## The numbers in Player.looks that push his face one way or the other, by the shape in heads.glb that each belongs to. 50 leaves
## the face as it is.
const FEATURES := {"jaw": "jaw", "chin": "chin", "cheeks": "cheeks", "nose_size": "nose_size", "nose_bridge": "nose_bridge", "nose_width": "nose_width", "mouth_width": "mouth", "eye_size": "eyes", "ears": "ears"}
## What every face gets on top. The eyes of the model are open 20 mm across and its mouth is 43 mm wide, where men measure about 30
## and 52: small features on a wide face.
const EVERYBODY := {"eyes": 1.9, "mouth": 0.9, "cheekbones": 0.35, "brow_height": -0.25}
## How far a feature goes at 0 and 100. Jaws and cheeks less than the rest, or a man looks squeezed.
const FURTHEST := {"jaw": 0.95, "cheeks": 0.95, "chin": 1.1, "nose_size": 1.2, "nose_width": 1.3}
## How much jaw each of the twenty faces is given to be a normal width, from 1 to 20.
const NARROW: Array[float] = [-0.15, 0.25, 0.0, 0.0, -0.45, 0.20, -0.45, 0.55, -0.10, 0.0, 0.0, -0.30, 0.50, 0.15, 0.0, -0.25, 0.15, 0.10, 0.05, -0.25]
## Small differences that his "details" number decides: how strong each usually is.
const DETAILS := {
	"cheekbones": 0.45, "nose_tip": 0.45, "nose_ball": 0.55, "lips": 0.50, "mouth_height": 0.45, "eye_gap": 0.50, "eye_slant": 0.45, "eye_fold": 0.45, "brow_height": 0.40,
	"brow_angle": 0.45, "temples": 0.45, "forehead": 0.45, "ear_lobes": 0.5, "cleft": 0.45, "square": 0.28,
	"uneven_jaw": 0.28, "uneven_nose": 0.40, "uneven_eyes": 0.35, "uneven_mouth": 0.25, "uneven_ears": 0.5,
}
## What each expression does to the face without a helmet on. During a game everyone is more serious.
const EXPRESSIONS := {"relaxed": {}, "slight smile": {"smile": 0.75}, "smile": {"grin": 1.15}, "smirk": {"smirk": 0.55, "smile": 0.35}, "serious": {"stern": 0.85}}
const CHEERING := {"grin": 1.0, "parted": 0.45}
## Both ends of a scar on the first head: across and up.
const SCARS := {"none": Vector4.ZERO, "cheek": Vector4(0.044, 1.739, 0.054, 1.718), "chin": Vector4(-0.004, 1.667, -0.014, 1.661), "brow": Vector4(-0.032, 1.791, -0.037, 1.774)}

const HEADGEAR: Array[String] = ["gear_headband_thin", "gear_headband_medium", "gear_headband_wide", "gear_goggles", "gear_goggles_lens", "gear_goggles_strap", "gear_face_mask", "gear_face_mask_strap"]

## The head itself. The figure turns its shadow on and off.
var head: MeshInstance3D

var _player: Player
var _team: Team
var _skin := ShaderMaterial.new()
var _hair := ShaderMaterial.new()
var _fuzz := ShaderMaterial.new()
var _rope := ShaderMaterial.new()
var _beard := ShaderMaterial.new()
var _brow := ShaderMaterial.new()
## What the head was last made from, so that it isn't made again for nothing.
var _made_from := ""
var _skin_binds: Skin
var _hair_mesh: MeshInstance3D
var _beard_mesh: MeshInstance3D
var _headgear := {}
var _moves := Vector4.ZERO


func _init(skeleton: Skeleton3D) -> void:
	_skin.shader = SKIN_SHADER
	_skin.set_shader_parameter("detail", load(FACES + "skin_detail.png"))
	_hair.shader = HAIR_SHADER
	_brow.shader = BROW_SHADER
	# Before the goggles or mask in front of them.
	for soft: ShaderMaterial in [_hair, _fuzz, _beard, _brow]:
		soft.render_priority = -1
	_hair.set_shader_parameter("picture", load(FACES + "strands.png"))
	_fuzz.shader = FUZZ_SHADER
	_rope.shader = ROPE_SHADER
	_beard.shader = BEARD_SHADER
	_beard.set_shader_parameter("picture", load(FACES + "whiskers.png"))
	for material: ShaderMaterial in [_skin, _fuzz, _beard, _rope]:
		material.set_shader_parameter("grain", grain())
		material.set_shader_parameter("pores", load(PlayerFigure.MATERIALS + "pores.png"))
	head = _add_part("Head", skeleton, true)
	_hair_mesh = _add_part("Hair", skeleton, false)
	_beard_mesh = _add_part("Beard", skeleton, false)
	for part in HEADGEAR:
		_headgear[part] = _add_part(part.to_pascal_case(), skeleton, false)
		(_headgear[part] as MeshInstance3D).mesh = _part(part)["mesh"]


static func _add_part(title: String, skeleton: Skeleton3D, shadow: bool) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = title
	if not shadow:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton.add_child(part)
	part.skeleton = NodePath("..")
	return part


## The look on his face, one of EXPRESSIONS. Empty for his usual one.
var expression := ""


## Gives the figure this player's head. The same player always looks the same.
func wear(player: Player, team: Team) -> void:
	_player = player
	_team = team
	_wear_face()
	_wear_beard()
	_wear_hair()
	_wear_gear()


## Another look on his face, such as a grin after a win.
func make_face(new_expression: String) -> void:
	expression = new_expression
	_make_head()
	_wear_beard()


# --- Face ---

## What his face does now: each of HeadShapes.MOVES from 0 to 1. Nothing is sent that nobody could see.
func move_face(blink: float, breath: float, strain: float, joy: float) -> void:
	var now := Vector4(blink, breath, strain, joy)
	if now.distance_squared_to(_moves) < 0.0004 and now != Vector4.ZERO:
		return
	if now == _moves or head.mesh == null or head.mesh.get_blend_shape_count() < 4:
		return
	_moves = now
	for i in 4:
		head.set_blend_shape_value(i, now[i])
	if _beard_mesh.visible:
		_beard.set_shader_parameter("opened", Vector3(breath, strain, joy))


## The colour of his hair, and the share of it that has gone grey.
func _hair_color() -> Color:
	return HAIR_COLORS[_player.looks["hair"]]


func _grey() -> float:
	return clampf((_player.age - 34) / 14.0, 0.0, 0.5)


## A colour with this share of grey hairs in it, as the skin shows it from under the hair.
static func _greyed(color: Color, share: float) -> Color:
	return color.srgb_to_linear().lerp(Color(0.30, 0.28, 0.25), share).linear_to_srgb()


func _wear_face() -> void:
	var looks := _player.looks
	var tone := int(looks["skin"])
	var picture: String = COMPLEXIONS[0 if tone <= 3 else (1 if tone <= 5 else 2)][int(looks["complexion"]) - 1]
	var target := TONES[tone - 1].srgb_to_linear()
	_skin.set_shader_parameter("picture", load("%sskin_%s.jpg" % [FACES, picture]))
	_skin.set_shader_parameter("tint", Vector3(target.r, target.g, target.b) / CHEEKS[picture])
	_skin.set_shader_parameter("tone", TONES[tone - 1])
	_skin.set_shader_parameter("age", clampf((_player.age - 20) / 18.0, 0.0, 1.0))
	# Blood shows less through darker skin.
	_skin.set_shader_parameter("flush", float(looks["redness"]) / 100.0 * clampf(1.15 - tone * 0.09, 0.2, 1.0))
	_skin.set_shader_parameter("freckles", float(looks["freckles"]) / 100.0)
	_skin.set_shader_parameter("scar", SCARS[looks["scar"]])
	var details := int(looks["details"])
	_skin.set_shader_parameter("luck", Vector2(fmod(details * 0.618, 1.0), fmod(details * 0.414, 1.0)))
	_brow.set_shader_parameter("color", _hair_color().lerp(HAIR_COLORS["dark brown"], 0.35))
	_brow.set_shader_parameter("thickness", BROWS[looks["brows"]])
	var number := BROW_PICTURES[details % BROW_PICTURES.size()]
	# The widest one is for heavy eyebrows only.
	_brow.set_shader_parameter("picture", load("%sbrow_%d.png" % [FACES, 4 if number == 9 and looks["brows"] != "heavy" else number]))
	_make_head()


## Makes his head, unless he already has it on.
func _make_head() -> void:
	var from := "%s/%d/%s" % [JSON.stringify(_player.looks), _player.age, expression]
	if from == _made_from:
		return
	_made_from = from
	_skin_binds = HeadShapes.sized(_part("face")["skin"], size_of(_player))
	head.mesh = HeadShapes.made(shapes_of(_player, expression))
	_moves = Vector4.ZERO
	_beard.set_shader_parameter("opened", Vector3.ZERO)
	for part: MeshInstance3D in [head, _hair_mesh, _beard_mesh] + _headgear.values():
		part.skin = _skin_binds
	for surface in head.mesh.get_surface_count():
		var part := head.mesh.surface_get_material(surface).resource_name
		head.set_surface_override_material(surface, {"skin": _skin, "eye": _eye(_player.looks["eyes"]), "brow": _brow, "lash": _lashes(), "teeth": _teeth()}[part])


## How much of every shape in heads.glb goes into a player's head. The same player always gets the same ones.
static func shapes_of(player: Player, expression_now := "") -> Dictionary:
	var looks := player.looks
	var amounts := {"face_%d" % looks["face"]: 1.0}
	for feature: String in FEATURES:
		amounts[FEATURES[feature]] = (float(looks[feature]) - 50.0) / 50.0 * float(FURTHEST.get(feature, 1.4))
	var luck := RandomNumberGenerator.new()
	luck.seed = int(looks["details"]) * 7919
	for detail: String in DETAILS:
		amounts[detail] = clampf(luck.randfn(0.0, DETAILS[detail]), -1.1, 1.1)
	for feature: String in EVERYBODY:
		amounts[feature] = float(amounts.get(feature, 0.0)) + float(EVERYBODY[feature])
	# A narrow head does not get a pointed jaw on top, nor a square one a jaw like a box.
	var narrow: float = NARROW[int(looks["face"]) - 1] if int(looks["face"]) <= NARROW.size() else 0.0
	amounts["jaw"] = clampf(amounts["jaw"] + amounts["square"] * 0.4 + narrow, -0.55, 0.60) - amounts["square"] * 0.4
	amounts["aged"] = clampf((player.age - 23) / 15.0, 0.0, 1.0) * luck.randf_range(0.6, 1.1)
	var mood: Dictionary = CHEERING if expression_now == "cheering" else EXPRESSIONS[looks["expression"] if expression_now == "" else expression_now]
	for name: String in mood:
		amounts[name] = mood[name]
	return amounts


## How wide, tall and long his head is compared with the model.
static func size_of(player: Player) -> Vector3:
	var luck := fmod(int(player.looks["details"]) * 0.271, 1.0) - 0.5
	return Vector3(1.0 + (float(player.looks["face_width"]) - 50.0) / 50.0 * 0.075, 1.0 + (float(player.looks["face_length"]) - 50.0) / 50.0 * 0.060, 1.0 + luck * 0.05)


## The kind of beard he has: the youngest can only grow so much.
func beard_now() -> String:
	var kind: String = _player.looks["beard"]
	if _player.age < 19 and kind in ["trimmed beard", "short beard", "full beard"]:
		kind = "scruff"
	return kind


func _wear_beard() -> void:
	var kind := beard_now()
	var beard: Array = BEARDS[kind]
	# Beards grow in slowly.
	var density := clampf(float(_player.looks["beard_density"]) / 100.0 * clampf((_player.age - 15) / 8.0, 0.4, 1.0), 0.0, 1.0)
	# A little redder than the hair on his head, blond ones most.
	var color := _hair_color().lerp(Color("7a4524"), lerpf(0.09, 0.30, clampf(_hair_color().get_luminance() * 3.0, 0.0, 1.0)))
	color = color.lerp(Color("c89a62"), 0.45 * smoothstep(0.30, 0.55, _hair_color().get_luminance()))
	# Dark beards are never quite black, or they would be one flat shape in the lights of a rink.
	color = color.lerp(Color("463c35"), 0.42 * clampf(1.0 - color.get_luminance() / 0.2, 0.0, 1.0))
	_skin.set_shader_parameter("beard_kind", beard[0])
	_fuzz.set_shader_parameter("beard_kind", beard[0])
	_skin.set_shader_parameter("beard_depth", float(beard[1]) * lerpf(0.55, 1.0, density))
	_skin.set_shader_parameter("beard_color", _greyed(color, _grey() * 1.3))
	_beard_mesh.visible = WHISKERS.has(kind)
	if _beard_mesh.visible:
		var hair: Array = WHISKERS[kind]
		_beard_mesh.mesh = HeadShapes.beard(_part("beard_" + hair[0])["mesh"], kind, beard[0] in [3, 4, 5, 9], beard[0] in [3, 9], hair[3])
		_beard_mesh.extra_cull_margin = 0.05
		_beard.set_shader_parameter("held_points", HeadShapes.held_points(head.mesh))
		_beard.set_shader_parameter("size", size_of(_player))
		_beard.set_shader_parameter("cut", hair[1])
		_beard.set_shader_parameter("loft", hair[2])
		_beard.set_shader_parameter("loose", hair[4])
		_beard_mesh.material_override = _beard
		_beard_mesh.visibility_range_end = PAINTED_BEYOND
		_beard.set_shader_parameter("beard_kind", beard[0])
		_beard.set_shader_parameter("density", lerpf(0.45, 1.0, density))
		_beard.set_shader_parameter("color", color)
		_beard.set_shader_parameter("grey", _grey() * 1.3)


func _wear_hair() -> void:
	var style: String = _player.looks["hair_style"]
	var line: Array = HAIRLINES[_player.looks["hairline"]]
	# A receding hairline takes its time.
	var share := clampf((_player.age - 21) / 9.0, 0.15, 1.0) if _player.looks["hairline"] == "receding" else 1.0
	for material: ShaderMaterial in [_skin, _hair, _fuzz, _beard]:
		material.set_shader_parameter("hairline", line[0] * share)
		material.set_shader_parameter("receding", line[1] * share)
	_skin.set_shader_parameter("hair_color", _greyed(_hair_color(), _grey()))
	_skin.set_shader_parameter("scalp", SCALPS.get(style, 1.0))
	var steps := FADES.keys()
	var fade: Array = FADES[steps[maxi(steps.find(_player.looks.get("fade", "none")), steps.find(LEAST_FADE.get(style, "none")))]]
	var tips: Array = TIPS[_player.looks.get("hair_tips", "none")]
	var tip_color: Color = tips[0]
	if _player.looks.get("hair_tips", "none") == "team":
		tip_color = _team.primary if _team.primary.get_luminance() > 0.03 else _team.secondary
	var band: float = {"thin": 0.0085, "medium": 0.0155, "wide": 0.0230}.get(_player.gear["headband"], 0.0)
	for material: ShaderMaterial in [_skin, _hair, _fuzz, _rope]:
		material.set_shader_parameter("fade", fade[0] if style != "bald" else 0.0)
		material.set_shader_parameter("fade_length", fade[1])
		material.set_shader_parameter("strip", STRIPS.get(style, 0.0))
		material.set_shader_parameter("lineup", 1.0 if _player.looks.get("lineup", "natural") == "sharp" else 0.0)
		# Only hair short enough to shave a line into.
		material.set_shader_parameter("design", DESIGNS.find(_player.looks.get("hair_design", "none")) if FUZZY.has(style) and FUZZY[style][1] < 0.018 else 0)
		if material != _skin:
			material.set_shader_parameter("tip_color", tip_color)
			# Nobody dyes what is nearly shaved off.
			material.set_shader_parameter("tips", 0.0 if FUZZY.has(style) and FUZZY[style][1] < 0.008 else tips[1])
	_fuzz.set_shader_parameter("band", band)
	_hair_mesh.visible = style != "bald"
	if not _hair_mesh.visible:
		return
	if FUZZY.has(style):
		_hair_mesh.mesh = HeadShapes.layers(head.mesh, FUZZY[style][0])
		_fuzz.set_shader_parameter("hair_length", Vector2(FUZZY[style][1], FUZZY[style][2]))
	else:
		var model: String = "hair_" + (ROPES[style][0] if ROPES.has(style) else style.replace(" ", "_"))
		_hair_mesh.mesh = _part(model)["mesh"]
		if band > 0.0:
			_hair_mesh.mesh = HeadShapes.banded(_hair_mesh.mesh, model, band, _band_out())
	var material := _fuzz if FUZZY.has(style) else (_rope if ROPES.has(style) else _hair)
	material.set_shader_parameter("color", _hair_color())
	material.set_shader_parameter("grey", _grey())
	material.set_shader_parameter("curls", style in CURLED)
	material.set_shader_parameter("curl_size", CURL_SIZES.get(style, 0.0046))
	material.set_shader_parameter("flat_top", style in FLAT_TOPS)
	if ROPES.has(style):
		material.set_shader_parameter("winds", ROPES[style][1])
		material.set_shader_parameter("plait", ROPES[style][2])
	material.set_shader_parameter("wet", {"slicked back": 1.0, "man bun": 0.45, "flow": 0.45, "swept back": 0.25}.get(style, 0.0))
	_hair_mesh.material_override = material
	_hair_mesh.visibility_range_end = 0.0 if not FUZZY.has(style) or FUZZY[style][2] > 0.01 else PAINTED_BEYOND


## How far his hair holds a headband off his head, in metres.
func _band_out() -> float:
	var style: String = _player.looks["hair_style"]
	if FUZZY.has(style) or style == "bald":
		return 0.0
	return (0.002 if style.ends_with("braids") and not style.contains("box") else 0.007) if ROPES.has(style) else 0.004


# --- Gear ---

func _wear_gear() -> void:
	var gear := _player.gear
	var bright := _team.primary if _team.primary.get_luminance() > 0.03 else _team.secondary
	var eyewear: String = gear["eyewear"].replace(" ", "_")
	for part in HEADGEAR:
		var piece: MeshInstance3D = _headgear[part]
		piece.visible = part == "gear_headband_" + str(gear["headband"]) or part.begins_with("gear_" + eyewear)
	var band := ShaderMaterial.new()
	band.shader = preload("res://players/shoe.gdshader")
	band.set_shader_parameter("part", 5)
	band.set_shader_parameter("shine", 0.0)
	band.set_shader_parameter("outward", _band_out())
	var color: Color = {"white": Color("ececea"), "black": Color("17181b")}.get(gear["headband_color"], bright)
	band.set_shader_parameter("color", color)
	band.set_shader_parameter("mark", Brands.mark(Brands.of(_team)))
	band.set_shader_parameter("mark_color", Color.WHITE if color.get_luminance() < 0.4 else Color("17181b"))
	for width: String in ["thin", "medium", "wide"]:
		(_headgear["gear_headband_" + width] as MeshInstance3D).material_override = band
	(_headgear["gear_goggles"] as MeshInstance3D).material_override = _plain(Color("17181b") if _player.id % 3 else bright, 0.35, 0.0)
	(_headgear["gear_goggles_lens"] as MeshInstance3D).material_override = _glass("clear")
	(_headgear["gear_face_mask"] as MeshInstance3D).material_override = _glass("mask")
	for strap: String in ["gear_goggles_strap", "gear_face_mask_strap"]:
		(_headgear[strap] as MeshInstance3D).material_override = _plain(Color("17181b"), 0.9, 0.0)


# --- Shared by everyone ---

static var _grain: ImageTexture


## Soft noise without a seam, which nearly every surface uses.
static func grain() -> Texture2D:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.012
		noise.fractal_octaves = 4
		var image := noise.get_seamless_image(512, 512)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


static var _parts := {}
static var _shared := {}


## A model from heads.glb: { mesh, skin }.
static func _part(name: String) -> Dictionary:
	if _parts.is_empty():
		var scene := HEADS_MODEL.instantiate()
		for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_parts[str(part.name)] = {"mesh": part.mesh, "skin": part.skin}
		scene.free()
		HeadShapes.read(_parts["face"]["mesh"])
		HeadShapes.read_beards(_parts["beard_points"]["mesh"])
	return _parts[name]


static func _eye(color: String) -> ShaderMaterial:
	if not _shared.has("eye " + color):
		var eye := ShaderMaterial.new()
		eye.shader = EYE_SHADER
		var about: Array = EYES[color]
		eye.set_shader_parameter("picture", load("%seye_%s.png" % [FACES, about[0]]))
		eye.set_shader_parameter("strength", about[1])
		eye.set_shader_parameter("dye", Vector3(about[2].r, about[2].g, about[2].b))
		_shared["eye " + color] = eye
	return _shared["eye " + color]


static func _teeth() -> StandardMaterial3D:
	return _plain(Color(0.66, 0.61, 0.54), 0.25, 0.0)

static func _lashes() -> ShaderMaterial:
	if not _shared.has("lash"):
		var lash := ShaderMaterial.new()
		lash.shader = BROW_SHADER
		lash.render_priority = -1
		lash.set_shader_parameter("picture", load(FACES + "lash.png"))
		lash.set_shader_parameter("thickness", 0.6)
		lash.set_shader_parameter("color", Color(0.03, 0.02, 0.015))
		_shared["lash"] = lash
	return _shared["lash"]


static func _glass(kind: String) -> StandardMaterial3D:
	if not _shared.has(kind):
		var glass := _plain(Color(0.85, 0.9, 0.95, 0.05), 0.05, 0.0).duplicate() as StandardMaterial3D
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.metallic_specular = 0.9
		match kind:
			"mask":
				glass.albedo_color = Color(0.92, 0.95, 0.97, 0.16)
				glass.roughness = 0.12
				glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shared[kind] = glass
	return _shared[kind]


static func _plain(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var key := "%s/%.2f" % [color.to_html(), roughness]
	if not _shared.has(key):
		var plain := StandardMaterial3D.new()
		plain.albedo_color = color
		plain.roughness = roughness
		plain.metallic = metallic
		_shared[key] = plain
	return _shared[key]
