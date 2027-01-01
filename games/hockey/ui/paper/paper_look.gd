class_name PaperLook
extends RefCounted
## The newspaper's type, colors and small parts: a sheet of paper with black ink, apart from the game's own dark screens.

const FOLDER := "res://assets/shared/fonts/"
const PAPER := Color("efe7d3")
const PAPER_DARK := Color("e2d8bf")
const INK := Color("1d1a16")
const SOFT := Color("5b5448")
const WIDEST := 1240.0
## Names for the paper of a city. Made up, and unlikely to be the name of a real one.
const NAMES: Array[String] = [
	"Crease Chronicle", "Blue Line Bulletin", "Backcheck Bugle", "Icehouse Intelligencer", "Top Shelf Tribune", "Overtime Observer", "Slapshot Sentinel",
	"Evening Whistle", "Rink Record", "Breakaway Banner", "Penalty Box Press", "Morning Skate", "Puck Ledger", "Third Period Post", "Boards & Glass Gazette",
]
const WEEKLY := "The Weekly Whistle"

static var _fonts := {}

## How a photograph is printed: black ink in clean tones on the paper, a little of the team's colour kept as a spot
## colour so that two teams can be told apart, and a light grain. No coarse dots: faces and numbers must stay readable.
const HALFTONE := "shader_type canvas_item;
uniform vec3 ink = vec3(0.10, 0.09, 0.08);
uniform vec3 paper = vec3(0.93, 0.90, 0.82);
uniform float spot = 0.55;
float grain(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}
void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	float light = dot(picture.rgb, vec3(0.299, 0.587, 0.114));
	// More contrast in the middle tones, where faces and jerseys are.
	light = clamp((light - 0.06) * 1.18, 0.0, 1.0);
	light = mix(light, smoothstep(0.0, 1.0, light), 0.55);
	vec3 printed = mix(ink, paper, light);
	float most = max(picture.r, max(picture.g, picture.b));
	float least = min(picture.r, min(picture.g, picture.b));
	float colour = clamp((most - least) * 2.2, 0.0, 1.0) * spot;
	printed = mix(printed, picture.rgb * paper * 1.08, colour);
	printed += (grain(floor(FRAGCOORD.xy)) - 0.5) * 0.035;
	COLOR = vec4(mix(paper, printed, picture.a), 1.0);
}"


## "masthead", "head" (headlines), "text", "bold" (text, heavier) or "agate" (the small type of box scores).
static func font(use: String) -> Font:
	if _fonts.has(use):
		return _fonts[use]
	var made := FontVariation.new()
	var server := TextServerManager.get_primary_interface()
	var file: String = {"masthead": "UnifrakturMaguntia.ttf", "head": "PlayfairDisplay.ttf", "text": "SourceSerif4.ttf", "bold": "SourceSerif4.ttf"}.get(use, "")
	if file != "" and ResourceLoader.exists(FOLDER + file):
		made.base_font = load(FOLDER + file)
		made.fallbacks = [ThemeDB.fallback_font]
		if use == "head":
			made.variation_opentype = {server.name_to_tag("wght"): 800}
		elif use == "bold":
			made.variation_opentype = {server.name_to_tag("wght"): 700, server.name_to_tag("opsz"): 14}
		elif use == "text":
			made.variation_opentype = {server.name_to_tag("wght"): 420, server.name_to_tag("opsz"): 12}
		if use != "masthead":
			made.opentype_features = {server.name_to_tag("lnum"): 1}
	else:
		# The game's own narrow type, or whatever stands in when a font file is missing.
		made.base_font = UiKit.label_font if use == "agate" and UiKit.label_font else (UiKit.plain_font if UiKit.plain_font else ThemeDB.fallback_font)
		if use == "agate":
			made.opentype_features = {server.name_to_tag("tnum"): 1}
	_fonts[use] = made
	return made


## The name of a city's paper. The same city always gets the same one.
static func paper_name(team_id: String, city: String) -> String:
	var name := NAMES[absi(hash(team_id + "/paper")) % NAMES.size()]
	return "The %s %s" % [city, name] if city != "" else "The " + name


static func words(parent: Node, text: String, use: String, size: int, color := INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font(use))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


## Running text that wraps and fills its column from edge to edge.
static func paragraph(parent: Node, text: String, size := 15, use := "text", color := INK) -> Label:
	var label := words(parent, text, use, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_FILL
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_constant_override("line_spacing", 1)
	return label


## A line across the column. `weight` 2 is a double rule.
static func rule(parent: Node, weight := 1, color := INK) -> Control:
	var line := Control.new()
	line.custom_minimum_size.y = 5 if weight == 2 else weight
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void:
		if weight == 2:
			line.draw_rect(Rect2(0, 0, line.size.x, 2), color)
			line.draw_rect(Rect2(0, 4, line.size.x, 1), color)
		else:
			line.draw_rect(Rect2(Vector2.ZERO, line.size), color))
	parent.add_child(line)
	return line


## A line down between two columns.
static func divider(parent: Node) -> Control:
	var line := Control.new()
	line.custom_minimum_size.x = 1
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void: line.draw_rect(Rect2(Vector2.ZERO, line.size), Color(INK, 0.55)))
	parent.add_child(line)
	return line


## The small heading of a box: capitals between two rules.
static func section(parent: Node, title: String) -> void:
	rule(parent, 2)
	var label := words(parent, title.to_upper(), "agate", 14)
	label.add_theme_constant_override("outline_size", 0)
	rule(parent, 1, Color(INK, 0.6))


static func column(parent: Node, separation := 6) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


static func row(parent: Node, separation := 14) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


## The sheet itself: paper with a shadow under it.
static func sheet_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = PAPER_DARK
	style.set_border_width_all(1)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 5)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 18
	style.content_margin_bottom = 26
	return style


static func halftone() -> ShaderMaterial:
	if not _fonts.has("halftone"):
		var shader := Shader.new()
		shader.code = HALFTONE
		_fonts["halftone"] = shader
	var material := ShaderMaterial.new()
	material.shader = _fonts["halftone"]
	return material
