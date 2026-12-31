extends SceneTree
## Takes pictures of the stadium from set places. PEOPLE=off leaves out the players.

const SHOTS := {
	"high": [Vector3(-14, 27, 62), Vector3(-5, 0, 2), 34.0],
	"air": [Vector3(-150, 95, 105), Vector3(0, 0, 0), 48.0],
	"behind": [Vector3(-21, 5.2, 2.8), Vector3(4, 0.6, 2.8), 50.0],
	"line": [Vector3(-6.3, 1.1, 11.5), Vector3(-6.4, 0.75, 2.8), 34.0],
	"passer": [Vector3(-7.4, 1.7, 4.9), Vector3(-11.1, 1.15, 2.8), 38.0],
	"rusher": [Vector3(-9.0, 1.0, 4.6), Vector3(-5.4, 0.7, 2.2), 42.0],
	"corner": [Vector3(-8.6, 1.5, -11.0), Vector3(-3.0, 0.9, -15.4), 44.0],
	"posts": [Vector3(18, 2.0, 14), Vector3(56, 7.0, -2), 52.0],
	"judge": [Vector3(-14.8, 1.6, 9.0), Vector3(-17.4, 1.1, 9.2), 44.0],
}

func _initialize() -> void:
	root.size = Vector2i(1600, 900)
	var park := Stadium.new()
	root.add_child(park)
	print("fans ", park.fans_in)
	if OS.get_environment("PEOPLE") != "off" and ResourceLoader.exists("res://field/lineup.gd"):
		root.add_child(load("res://field/lineup.gd").new())
	var camera := Camera3D.new()
	camera.far = 1800.0
	camera.near = 0.1
	root.add_child(camera)
	camera.current = true
	var only := OS.get_environment("ONLY").split(",", false)
	for i in 12:
		await process_frame
	for name: String in SHOTS:
		if only.size() > 0 and not name in only:
			continue
		var shot: Array = SHOTS[name]
		camera.fov = shot[2]
		camera.look_at_from_position(shot[0], shot[1])
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % name)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	quit()
