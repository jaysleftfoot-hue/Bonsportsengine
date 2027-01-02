class_name GridStadium
extends Stadium
## The football stadium as the home club's own: its name and colors in the end zones, its emblem in the middle, its fans, and a board
## that keeps the real score. It can be moved and turned under the play, which always runs along +x from the origin.

const PICTURE := Vector2i(4608, 2048)
const END := 384.0

var _home: Club
var _away: Club
var _turf := ShaderMaterial.new()
var _says := {}
## Held on to, because the drawing only happens after _paint is done.
var _lines: Texture2D = preload("res://watch/gridiron/paint.png")


func _init(home: Club, away: Club) -> void:
	_home = home
	_away = away
	super()


## Puts the line of scrimmage under the origin. way is 1 when the offense goes towards the video board's far end, else -1.
func put_under(spot: float, way: int) -> void:
	position.x = -(spot - 50.0) * FootballPlan.YARD
	rotation.y = 0.0 if way > 0 else PI
	for air: WorldEnvironment in find_children("*", "WorldEnvironment", true, false):
		air.environment.sky_rotation.y = rotation.y


func _ground() -> void:
	super()
	var floor_: MeshInstance3D = get_child(get_child_count() - 1)
	var was: ShaderMaterial = floor_.material_override if floor_.material_override else floor_.get_active_material(0)
	# The lines belong to the field and not to the world, so that they go with it.
	var code := was.shader.code.replace("(MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz", "VERTEX").replace("(INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz", "(inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz")
	_turf.shader = Shader.new()
	_turf.shader.code = code
	for name: String in ["grain", "half_wall", "corner", "paint"]:
		_turf.set_shader_parameter(name, was.get_shader_parameter(name))
	floor_.material_override = _turf
	_turf.set_shader_parameter("plastic", 0.0 if GridPlay.field_of(_home) == "grass" else 1.0)


## Paints both end zones and the middle. Needs two pictures of time.
func paint_it() -> void:
	var view := SubViewport.new()
	view.size = PICTURE
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := Control.new()
	sheet.size = PICTURE
	sheet.draw.connect(_paint.bind(sheet))
	view.add_child(sheet)
	add_child(view)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	if image and not image.is_empty():
		image.generate_mipmaps()
		_turf.set_shader_parameter("paint", ImageTexture.create_from_image(image))
	view.queue_free()


func _paint(on: Control) -> void:
	var middle := Rect2(2070, 860, 480, 340)
	for area: Rect2 in [Rect2(END, 0, middle.position.x - END, 2048), Rect2(middle.end.x, 0, 4608 - END - middle.end.x, 2048), Rect2(middle.position.x, 0, middle.size.x, middle.position.y), Rect2(middle.position.x, middle.end.y, middle.size.x, 2048 - middle.end.y)]:
		on.draw_texture_rect_region(_lines, area, area)
	var behind := Look.dark_enough(_home.primary, 4.0)
	var font: Font = load("res://assets/shared/fonts/BarlowCondensed-Bold.ttf")
	var ink := _home.secondary if Uniforms.contrast(_home.secondary, behind) > 2.5 else Color("f2f2ec")
	for k in 2:
		on.draw_rect(Rect2(0 if k == 0 else 4608 - END, 0, END, 2048), behind)
		var words := (_home.city if k == 0 else _home.name).to_upper()
		var high := 330
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
		var narrow := minf(1.15, 1820.0 / wide)
		on.draw_set_transform(Vector2(END / 2.0 if k == 0 else 4608 - END / 2.0, 1024), -PI / 2.0 if k == 0 else PI / 2.0, Vector2(narrow, 1.0))
		on.draw_string(font, Vector2(-wide / 2.0, font.get_ascent(high) * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, high, ink)
		on.draw_set_transform(Vector2.ZERO)
	Emblem.draw(on, _home, Rect2(2304 - 190, 1024 - 190, 380, 380), Sport.FOOTBALL)


## Every club's games have their own time of the afternoon: the shadow ends at the numbers in one place and near the hashes in another.
func _sun_up() -> float:
	return 31.0 + absi((_home.id + _home.name).hash()) % 6


func _shirt() -> Color:
	var roll := _rng.randf()
	if roll < 0.40:
		return _home.primary.srgb_to_linear() * 0.85
	if roll < 0.52:
		return _home.secondary.srgb_to_linear() * 0.85
	if roll < 0.58:
		return _away.primary.srgb_to_linear() * 0.85
	return super()


func _signs() -> void:
	var middle := _board_at() + Vector3(-0.85, 0, 0)
	var turn := Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	var say := func(words: String, high: float, up: float, along: float, color: Color, lit := true) -> Label3D:
		var made := Build.words(self, words, high, middle + Vector3(-0.12, up, along), color, lit)
		made.basis = turn
		return made
	Build.box(self, Vector3(0.1, 14.0, 44.0), middle, Build.paint(Color(0.010, 0.022, 0.045), 0.4, 0.0, 1.0))
	Build.box(self, Vector3(0.12, 5.2, 21.0), middle + Vector3(-0.03, 2.6, -10.9), Build.paint(Look.dark_enough(_home.primary, 4.0), 0.4, 0.0, 0.8))
	Build.box(self, Vector3(0.12, 5.2, 21.0), middle + Vector3(-0.03, 2.6, 10.9), Build.paint(Look.dark_enough(_away.primary, 4.0), 0.4, 0.0, 0.8))
	var white := Color(0.95, 0.97, 1.0)
	var gold := Color(1.0, 0.78, 0.25)
	say.call("%s STADIUM" % _home.name.to_upper(), 2.3, 9.15, 0.0, Color(1.0, 0.98, 0.92), false)
	for row: Array in [[_home.city, -14.0], [_away.city, 14.5]]:
		var town: Label3D = say.call(str(row[0]).to_upper(), 2.6, 2.6, row[1], white)
		town.pixel_size *= minf(1.0, 9.0 / maxf(str(row[0]).length(), 1.0))
	_says = {"home": say.call("0", 4.0, 2.6, -4.2, gold), "away": say.call("0", 4.0, 2.6, 4.2, white), "down": say.call("", 2.4, -3.6, -13.0, gold), "clock": say.call("", 2.4, -3.6, 1.5, white), "spot": say.call("", 2.0, -3.6, 14.5, white)}
	var backs := SurfaceTool.new()
	backs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := FootballPlan.wall.size()
	var k := 0
	for i in range(6, n - 4, 13):
		var ad: Array = ADS[k % ADS.size()]
		_run(i - 3, i + 3, -0.02, 0.18, -0.02, RAIL - 0.12, Color(str(ad[1])).srgb_to_linear(), backs)
		_on_wall(i, ad[0], 0.72, 0.68, Color(str(ad[2])), -0.10)
		k += 1
	Build.mesh(self, backs.commit(), Vector3.ZERO, _structure)
	var front := 1.5 + LOW_ROWS * 0.86 - 1.5 - 0.45
	var high := RAIL + 0.1 + LOW_ROWS * 0.37 + 6.4 + 0.65
	k = 0
	for i in range(5, n, 14):
		_on_wall(i, "GO %s" % _home.name.to_upper() if k % 2 == 0 else str(ADS[(k * 3 / 2) % ADS.size()][0]), 0.85, high, Color(1.0, 0.85, 0.35), front)
		k += 1


func write_board(words: Dictionary) -> void:
	for key: String in words:
		(_says[key] as Label3D).text = str(words[key])
