extends SceneTree
## Takes pictures of the ballpark from set places. PEOPLE=off leaves out the players.

const SHOTS := {
	"high": [Vector3(0, 24, 42), Vector3(0, 0, -45), 52.0],
	"plate": [Vector3(3.2, 1.9, 7.5), Vector3(0, 1.2, -18), 42.0],
	"center": [Vector3(6, 9, -119), Vector3(0, 1, -5), 12.0],
	"third": [Vector3(-22, 2.2, -4), Vector3(10, 1.5, -25), 48.0],
	"air": [Vector3(-125, 95, 95), Vector3(0, 0, -45), 50.0],
	"wall": [Vector3(-20, 1.7, -88), Vector3(-45, 5, -122), 60.0],
	"batter": [Vector3(3.4, 1.5, -1.6), Vector3(-0.9, 1.0, 0.2), 38.0],
	"behind": [Vector3(-3.6, 1.7, 5.5), Vector3(0.2, 0.9, -1), 40.0],
	"pitcher": [Vector3(-3.6, 1.6, -19.6), Vector3(0, 1.15, -18.8), 34.0],
	"short": [Vector3(-9.2, 1.3, -37.5), Vector3(-11, 0.95, -41.4), 34.0],
	"mound": [Vector3(4, 1.3, -24), Vector3(-1.0, 0.8, -17), 42.0],
}

func _initialize() -> void:
	root.size = Vector2i(1600, 900)
	var park := Ballpark.new()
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
