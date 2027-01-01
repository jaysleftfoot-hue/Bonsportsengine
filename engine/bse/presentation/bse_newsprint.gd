class_name BseNewsprint
extends RefCounted
## The type, the colors and the small parts of a newspaper: ink on paper, apart from a game's own menus. Every game has a
## style of its own, a dictionary from a file: paper, ink and spot (colors, spot may be "team"), mast, head and text (fonts
## from press_fonts), mast_size, head_size, head_weight, caps, plan (see BseFrontPage) and photo (0 black and white, 1 color).

const FOLDER := "res://bse/presentation/press_fonts/"
## A photograph as it comes off the press: clean tones on the paper, as much color as the paper prints, and a light grain.
const PRESS := "shader_type canvas_item;
uniform vec3 ink; uniform vec3 paper; uniform float color_part = 0.5;
float grain(vec2 at) { return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	float light = clamp((dot(picture.rgb, vec3(0.299, 0.587, 0.114)) - 0.04) * 1.14, 0.0, 1.0);
	vec3 gray = mix(ink, paper, mix(light, smoothstep(0.0, 1.0, light), 0.5));
	vec3 printed = mix(gray, mix(ink, paper, picture.rgb), color_part);
	printed += (grain(floor(FRAGCOORD.xy)) - 0.5) * 0.035;
	COLOR = vec4(printed, picture.a);
}"

static var _files := {}
static var _shader: Shader

var style := {}
var paper := Color("efe9da")
var ink := Color("1c1a17")
var soft := Color("5c564c")
var spot := Color("8c1d18")
var _fonts := {}


static func make(new_style: Dictionary, team := Color("1c1a17"), second := Color.WHITE) -> BseNewsprint:
	var press := BseNewsprint.new()
	press.style = new_style
	press.paper = Color(str(new_style.get("paper", "efe9da")))
	press.ink = Color(str(new_style.get("ink", "1c1a17")))
	press.soft = press.ink.lerp(press.paper, 0.32)
	if str(new_style.get("spot", "team")) == "team":
		# The team's color, as dark as it has to be for white letters on it.
		press.spot = team if team.get_luminance() < 0.55 or second.get_luminance() > team.get_luminance() else second
		while press.spot.get_luminance() > 0.2:
			press.spot = press.spot.darkened(0.12)
	else:
		press.spot = Color(str(new_style["spot"]))
	return press


## "mast", "head", "text", "bold" (heavier text) or "small" (tables and captions).
func font(use: String) -> Font:
	if _fonts.has(use):
		return _fonts[use]
	var made := FontVariation.new()
	var server := TextServerManager.get_primary_interface()
	var wanted := str(style.get({"mast": "mast", "head": "head"}.get(use, "text"), "SourceSerif4"))
	made.base_font = _file(wanted)
	made.fallbacks = [ThemeDB.fallback_font]
	if wanted in ["PlayfairDisplay", "SourceSerif4", "Rokkitt"]:
		var weight: int = {"mast": 900, "head": int(style.get("head_weight", 800)), "text": 420, "bold": 700, "small": 480}[use]
		made.variation_opentype = {server.name_to_tag("wght"): weight}
		made.opentype_features = {server.name_to_tag("lnum"): 1, server.name_to_tag("tnum"): int(use == "small")}
	_fonts[use] = made
	return made


static func _file(name: String) -> Font:
	if not _files.has(name):
		var path := FOLDER + name + ".ttf"
		_files[name] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _files[name]


func words(parent: Node, text: String, use: String, size: int, color: Variant = null) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font(use))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color if color is Color else ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


## Words that go on in the next line.
func wrapped(parent: Node, text: String, use: String, size: int, color: Variant = null) -> Label:
	var label := words(parent, text, use, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_constant_override("line_spacing", 1 if use in ["text", "bold"] else -4)
	return label


## Running text, filled from edge to edge.
func paragraph(parent: Node, text: String, size := 16) -> Label:
	var label := wrapped(parent, text, "text", size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_FILL
	# A short line stays short, also when it is the only one.
	label.justification_flags = TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_SKIP_LAST_LINE
	return label


## The big line. The longer it is, the smaller it gets.
func headline(parent: Node, text: String, share := 1.0, color: Variant = null) -> Label:
	var size := float(style.get("head_size", 44)) * share
	if text.length() > 34:
		size *= clampf(34.0 / text.length() + 0.18, 0.56, 1.0)
	var label := wrapped(parent, text.to_upper() if style.get("caps", false) else text, "head", roundi(size), color)
	label.add_theme_constant_override("line_spacing", -roundi(size * 0.22))
	return label


## A line across. Weight 2 is a thick and a thin one.
func rule(parent: Node, weight := 1, color: Variant = null) -> Control:
	var line := Control.new()
	var drawn: Color = color if color is Color else Color(ink, 0.9 if weight > 1 else 0.5)
	line.custom_minimum_size.y = 6 if weight == 2 else weight
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void:
		line.draw_rect(Rect2(0, 0, line.size.x, 3 if weight == 2 else weight), drawn)
		if weight == 2:
			line.draw_rect(Rect2(0, 5, line.size.x, 1), drawn))
	parent.add_child(line)
	return line


func divider(parent: Node) -> Control:
	var line := Control.new()
	line.custom_minimum_size.x = 1
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void: line.draw_rect(Rect2(Vector2.ZERO, line.size), Color(ink, 0.4)))
	parent.add_child(line)
	return line


## The title of a box. Papers that print in color put it on a bar.
func section(parent: Node, title: String) -> void:
	if style.get("bars", false):
		var bar := PanelContainer.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("panel", filled(spot, 8, 2))
		parent.add_child(bar)
		words(bar, title.to_upper(), "small", 15, Color.WHITE)
		return
	rule(parent, 2)
	words(parent, title, "bold", 17)


func filled(color: Color, side: float, top: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	return box


func column(parent: Node, gap := 6, wide := 0.0) -> VBoxContainer:
	var box := VBoxContainer.new()
	return _box(box, parent, gap, wide)


func row(parent: Node, gap := 16) -> HBoxContainer:
	var box := HBoxContainer.new()
	return _box(box, parent, gap, 0.0)


static func _box(box: BoxContainer, parent: Node, gap: int, wide: float) -> BoxContainer:
	box.add_theme_constant_override("separation", gap)
	box.custom_minimum_size.x = wide
	box.size_flags_horizontal = Control.SIZE_FILL if wide > 0.0 else Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


## The sheet of paper everything lies on.
func sheet(parent: Node) -> VBoxContainer:
	var page := PanelContainer.new()
	var box := filled(paper, 28, 16)
	box.content_margin_bottom = 24
	box.shadow_color = Color(0, 0, 0, 0.5)
	box.shadow_size = 8
	page.add_theme_stylebox_override("panel", box)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(page)
	return column(page, 7)


func table(parent: Node, columns: Array, rows: Array, line := 25.0) -> BseNewsTable:
	return BseNewsTable.make(parent, self, columns, rows, line)


## Gives a picture the look of a printed photograph.
func printed() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PRESS
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter("ink", Vector3(ink.r, ink.g, ink.b))
	material.set_shader_parameter("paper", Vector3(paper.r, paper.g, paper.b).lerp(Vector3.ONE, 0.35))
	material.set_shader_parameter("color_part", float(style.get("photo", 0.5)))
	return material
