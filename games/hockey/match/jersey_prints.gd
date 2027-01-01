class_name JerseyPrints
extends Node
## Draws names, numbers and crests for jerseys. Each one is drawn once and then reused.

const BACK_SIZE := Vector2i(512, 608)
const CREST_SIZE := Vector2i(512, 512)
const NUMBER_TALL := 1.18
const LETTER_SIZE := Vector2i(128, 144)

var _backs := {}
var _crests := {}
var _letters := {}


func back_for(player: Player, team: Team) -> Texture2D:
	if not _backs.has(player.id):
		var viewport := _new_viewport(BACK_SIZE)
		var font := TeamArt.font(team)
		add_text(viewport, player.last_name.to_upper(), Rect2(0, 0, BACK_SIZE.x, 104), 84, Color.WHITE, 0, font)
		# Tall and narrow as on real shirts, and big enough to read from the stands.
		var number := add_text(viewport, str(player.number), Rect2(10, 90, BACK_SIZE.x - 20, 500), 430, Color.WHITE, 48, font)
		number.pivot_offset = number.size * 0.5
		number.scale.y = NUMBER_TALL
		_backs[player.id] = keep_small(viewport)
	return _backs[player.id]


## The captain's C or an alternate's A in the team's lettering.
func letter_for(letter: String, team: Team) -> Texture2D:
	var key := team.id + letter
	if not _letters.has(key):
		var viewport := _new_viewport(LETTER_SIZE)
		add_text(viewport, letter, Rect2(8, 0, LETTER_SIZE.x - 16, LETTER_SIZE.y), 116, Color.WHITE, 16, TeamArt.font(team))
		_letters[key] = keep_small(viewport)
	return _letters[key]


## A plain round badge with the team's short name, for teams without a logo picture.
func crest_for(team: Team) -> Texture2D:
	if not _crests.has(team.id):
		var viewport := _new_viewport(CREST_SIZE)
		_add_ring(viewport, 0, 26)
		_add_ring(viewport, 42, 8)
		add_text(viewport, team.id, Rect2(72, 0, CREST_SIZE.x - 144, CREST_SIZE.y), 210)
		_crests[team.id] = keep_small(viewport)
	return _crests[team.id]


func _add_ring(viewport: SubViewport, inset: int, width: int) -> void:
	var ring := Panel.new()
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color.WHITE
	style.set_border_width_all(width)
	style.set_corner_radius_all(CREST_SIZE.x / 2)
	style.corner_detail = 20
	ring.add_theme_stylebox_override("panel", style)
	ring.position = Vector2.ONE * inset
	ring.size = Vector2(CREST_SIZE) - Vector2.ONE * inset * 2.0
	viewport.add_child(ring)


func _new_viewport(size: Vector2i) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	return viewport


## A picture drawn once, with smaller and smaller copies of itself. What a viewport draws has none of those, and seen from the stands a number
## of it breaks up into loose pixels. Empty at first, and filled in as soon as it has been drawn.
static func keep_small(viewport: SubViewport) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return viewport.get_texture()
	var kept := ImageTexture.create_from_image(Image.create_empty(viewport.size.x, viewport.size.y, true, Image.FORMAT_RGBA8))
	_copy_over(viewport, kept)
	return kept


## Twice, as its text may not be ready the first time.
static func _copy_over(viewport: SubViewport, kept: ImageTexture) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for wait: int in [2, 8]:
		for i in wait:
			await tree.process_frame
			if not is_instance_valid(viewport) or not viewport.is_inside_tree():
				return
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_instance_valid(viewport) or not viewport.is_inside_tree():
			return
		var drawn := viewport.get_texture().get_image()
		if drawn == null or drawn.is_empty():
			return
		drawn.convert(Image.FORMAT_RGBA8)
		drawn.generate_mipmaps()
		kept.update(drawn)


## Draws a picture that never changes again in the next few frames, as its text may not be ready in the first one.
static func draw_soon(viewport: SubViewport) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for i in 4:
		for j in 2:
			await tree.process_frame
		if not is_instance_valid(viewport):
			return
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## Centres text in the area, shrinking it until it fits the width. Outlines are drawn in black.
static func add_text(viewport: SubViewport, text: String, area: Rect2, size: int, color := Color.WHITE, outline := 0, font: Font = null) -> Label:
	if font == null:
		var usual := SystemFont.new()
		usual.font_names = PackedStringArray(["Impact", "Arial Black", "Arial", "sans-serif"])
		usual.font_weight = 700
		font = usual
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if width > area.size.x:
		size = int(size * area.size.x / width)
	var label := Label.new()
	label.text = text
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", outline)
	viewport.add_child(label)
	return label
