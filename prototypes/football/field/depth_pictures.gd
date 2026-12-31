extends SceneTree
## Photographs both units for the franchise's depth chart: the field with their shadows, and the players in four skin tones
## without a background. A second picture says where a team's two colors go, as for the portraits.
## Start in a window: --script res://field/depth_pictures.gd -- <folder for the pictures>

## The page's field, in its own points, and how much finer the pictures are.
const FIELD := Vector2i(838, 572)
const FINE := 2
const LENS := 30.0
const DOWN := 30.0
const HIGH := 9.5
const TONES: Array[int] = [2, 4, 7, 9]
## Place, stance, column, row, height, weight. The same columns and rows as in the franchise's pages/football.gd.
const UNITS := {
	"offense": [["WR 1", "wide", 0, 0, 74, 200], ["LT 1", "two", 1, 0, 78, 316], ["LG 1", "three", 2, 0, 76, 314], ["C 1", "center", 3, 0, 75, 306], ["RG 1", "three", 4, 0, 76, 316], ["RT 1", "two", 5, 0, 77, 318], ["TE 1", "three", 6, 0, 77, 250],
		["WR 3", "wide", 1, 1, 71, 192], ["QB 1", "quarterback", 3, 1, 75, 220], ["WR 2", "wide", 6, 1, 73, 204], ["FB 1", "back", 2, 2, 72, 242], ["HB 1", "back", 3, 2, 70, 212]],
	"defense": [["CB 1", "cover", 0, 0, 71, 194], ["LE 1", "three", 1.5, 0, 77, 272], ["DT 1", "three", 2.5, 0, 75, 312], ["DT 2", "three", 3.5, 0, 76, 316], ["RE 1", "three", 4.5, 0, 77, 268], ["CB 2", "cover", 6, 0, 72, 196],
		["LOLB 1", "backer", 1, 1, 75, 246], ["MLB 1", "backer", 3, 1, 73, 238], ["ROLB 1", "backer", 5, 1, 75, 246], ["FS 1", "cover", 2, 2, 72, 202], ["SS 1", "cover", 4, 2, 73, 210]],
}
const ROWS: Array[float] = [500.0, 336.0, 177.0]

var folder := ""


func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	for unit: String in UNITS:
		await _ground(unit)
		for i in TONES.size():
			await _men(unit, i)
	quit()


func _camera(turn: Basis) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = LENS
	camera.near = 0.5
	camera.far = 900.0
	camera.transform = Transform3D(turn, Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-DOWN)), Vector3(0, HIGH, 0))
	return camera


## The place on the ground that is seen at a point of the page.
func _spot(column: float, row: int) -> Vector3:
	var seen := Vector2(65 + column * 118, ROWS[row]) - Vector2(FIELD) / 2.0
	var far := FIELD.y / 2.0 / tan(deg_to_rad(LENS / 2.0))
	var way := Basis(Vector3.RIGHT, deg_to_rad(-DOWN)) * Vector3(seen.x, -seen.y, -far)
	return Vector3(0, HIGH, 0) + way * (HIGH / -way.y)


func _put(unit: String, on: Node3D, main: Color, second: Color, tone: int) -> Array[Footballer]:
	var club := Team.new()
	club.id = "ANY"
	club.school = " "
	club.name = " "
	club.primary = main
	club.secondary = second
	var kit := {"design": "classic", "neck": "vee", "base": "#" + main.to_html(false), "shorts": "#d9d7cf", "word": " ", "lines": 0, "font": "college", "shape": "straight", "trim": "#" + second.to_html(false), "accent": "#" + second.to_html(false), "ink": "#f4f2ea"}
	club.uniform = {"home": kit, "away": kit}
	var men: Array[Footballer] = []
	var all: Array = UNITS[unit]
	for i in all.size():
		var row: Array = all[i]
		var who := Player.new()
		who.id = 901 + i * 41
		who.first_name = " "
		who.last_name = " "
		who.number = 1
		who.height = row[4]
		who.wingspan = who.height + 1
		who.weight = row[5]
		who.age = 26
		who.hand = "R"
		seed(i + 3)
		PlayerRandomizer.fill(who, "depth/%d" % who.id)
		who.looks["skin"] = TONES[tone]
		who.looks["hair_style"] = "buzz cut"
		for part: String in ["headband", "eyewear", "shooting_sleeve", "leg_sleeve", "undershirt"]:
			who.gear[part] = "none"
		who.gear["socks"] = "crew"
		var man := Footballer.new()
		on.add_child(man)
		man.dress(who, club, "home", row[1])
		for part: ShaderMaterial in [man._jersey, man._shorts]:
			for name: String in ["number", "last_name", "word", "maker", "mark"]:
				part.set_shader_parameter(name, null)
		for node in man.find_children("*", "MeshInstance3D", true, false):
			var paint := (node as MeshInstance3D).material_override as ShaderMaterial
			if paint == null and (node as MeshInstance3D).mesh and (node as MeshInstance3D).mesh.get_surface_count() > 0:
				paint = (node as MeshInstance3D).get_active_material(0) as ShaderMaterial
			if paint and paint.shader.resource_path.ends_with("helmet.gdshader"):
				paint.set_shader_parameter("mark", 0)
		man.position = _spot(row[2], row[3])
		# They look a little to the middle, so that nobody is only seen from the side.
		man.rotation.y = atan2(-man.position.x, 26.0)
		var wide := remap(clampf(who.weight, 220.0, 320.0), 220.0, 320.0, 1.0, 1.13)
		man.scale = Vector3(wide, 1.0, lerpf(1.0, wide, 0.8))
		man.play("stand", 0.0)
		man.stance._phase = i * 1.3
		man.animations.seek(i * 0.37, true)
		men.append(man)
	return men


## The field as television sees it, with the shadows of men who aren't there.
func _ground(unit: String) -> void:
	var view := SubViewport.new()
	view.size = FIELD * FINE
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(Stadium.new())
	# On the stadium's field they look along +x.
	var turned := Node3D.new()
	turned.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), FootballPlan.at(-3, 0))
	view.add_child(turned)
	for man in _put(unit, turned, Color.WHITE, Color.WHITE, 0):
		for node in man.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var camera := _camera(Basis.IDENTITY)
	turned.add_child(camera)
	camera.current = true
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_webp("%s/depth_%s_field.webp" % [folder, unit], true, 0.86)
	view.queue_free()


func _photo(unit: String, tone: int, main: Color, second: Color) -> Image:
	var stage := PlayerStage.new()
	stage.size = FIELD * FINE
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	for node in stage.get_children():
		if node is WorldEnvironment:
			# Straight light, so that a color added later looks like a painted one.
			(node as WorldEnvironment).environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		elif node is DirectionalLight3D:
			(node as DirectionalLight3D).directional_shadow_max_distance = 40.0
	var world := Node3D.new()
	stage.add_child(world)
	_put(unit, world, main, second, tone)
	var camera := _camera(Basis.IDENTITY)
	world.add_child(camera)
	camera.current = true
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var taken := stage.get_texture().get_image()
	taken.convert(Image.FORMAT_RGBA8)
	stage.queue_free()
	return taken


func _men(unit: String, tone: int) -> void:
	paused = false
	# Half as bright as the brightest paint, so that nothing is cut off.
	var half := Color(0.5, 0, 0).linear_to_srgb()
	var plain := await _photo(unit, tone, Color.BLACK, Color.BLACK)
	var painted := await _photo(unit, tone, half, Color(0, half.r, 0))
	var a := plain.get_data()
	var b := painted.get_data()
	var tint := PackedByteArray()
	tint.resize(plain.get_width() * plain.get_height() * 3)
	var light := PackedFloat32Array()
	for i in 256:
		light.append(Color(i / 255.0, 0, 0).srgb_to_linear().r)
	for i in plain.get_width() * plain.get_height():
		var full := a[i * 4 + 3]
		if full == 0:
			continue
		for k in 2:
			tint[i * 3 + k] = roundi(Color(clampf((light[b[i * 4 + k]] - light[a[i * 4 + k]]) * 2.0, 0.0, 1.0), 0, 0).linear_to_srgb().r * 255.0)
		if full < 255:
			for k in 3:
				a[i * 4 + k] = mini(roundi(a[i * 4 + k] * 255.0 / full), 255)
	Image.create_from_data(plain.get_width(), plain.get_height(), false, Image.FORMAT_RGBA8, a).save_webp("%s/depth_%s_%d.webp" % [folder, unit, tone], true, 0.86)
	Image.create_from_data(plain.get_width(), plain.get_height(), false, Image.FORMAT_RGB8, tint).save_webp("%s/depth_%s_%d_tint.webp" % [folder, unit, tone], true, 0.86)
	print(unit, " ", tone)
