extends SceneTree
## Makes the pictures behind the menu themes, ui/themes/<name>/backdrop.webp, from the shaders in tools/theme_art.
## Run from the project folder, with a window:
##   godot --path . --script res://tools/make_theme_art.gd -- future vintage
## Without names it makes all of them.

const SIZE := Vector2i(1920, 1080)


func _initialize() -> void:
	await process_frame
	var names := OS.get_cmdline_user_args()
	if names.is_empty():
		names = PackedStringArray(MenuLook.ORDER.slice(1))
	for name in names:
		var stage := SubViewport.new()
		stage.size = SIZE
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(stage)
		var canvas := ColorRect.new()
		canvas.size = SIZE
		canvas.material = ShaderMaterial.new()
		(canvas.material as ShaderMaterial).shader = load("res://tools/theme_art/%s.gdshader" % name)
		stage.add_child(canvas)
		for i in 4:
			await process_frame
		var path := "res://assets/hockey/pro/themes/%s/backdrop.webp" % name
		print("%s: %s" % [path, error_string(stage.get_texture().get_image().save_webp(path, true, 0.9))])
		stage.queue_free()
	quit()
