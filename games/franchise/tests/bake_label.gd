extends SceneTree
## Paints what the makers of GloveStyle sew on the straps of their gloves and press into the palms: watch/assets/gloves/label.png and
## stamp.png. The marks of the companies that also make shoes come from the college basketball game.
## [letters, size of the name, colors of field, frame and letters]
const LOOKS: Array = [["OleoScript-Bold", 88, "8d1b1f", "e9dcc0", "fbf4e2"], ["RacingSansOne-Regular", 78, "173a7a", "c8a23a", "f5f2e8"], ["RacingSansOne-Regular", 92, "111111", "e8541c", "ffffff"], ["Quantico-Bold", 70, "f0eee8", "141414", "141414"], ["Quantico-Bold", 46, "26282b", "b6b9bd", "ffffff"], ["SquadaOne-Regular", 72, "a3162b", "d8d6d0", "ffffff"]]
const MARKS: Array = ["<path d='M14 12 L46 12 C66 12 72 20 70 32 C69 40 62 46 54 48 C66 50 72 58 70 70 C68 84 56 90 42 90 L14 90 Z M32 26 L32 42 L42 42 C50 42 53 38 53 34 C53 29 49 26 43 26 Z M32 56 L32 75 L42 75 C50 75 54 71 54 65 C54 59 50 56 42 56 Z'/><path d='M76 20 L96 8 L90 26 L100 30 L82 38 Z'/>", "<path d='M2 20 L20 20 L29 62 L42 20 L56 20 L68 62 L78 20 L97 20 L77 86 L60 86 L49 48 L37 86 L20 86 Z'/>", "yikes", "adidnt", "achiever", "nobalance"]
func _initialize() -> void:
	var brands := {}
	var file := ProjectSettings.globalize_path("res://").path_join("../basketball/leagues/default/brands.json")
	for brand: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(file))["brands"]:
		brands[brand["id"]] = brand["mark"]
	for pass_ in 2:
		var view := SubViewport.new()
		view.size = Vector2i(512, 192 * 6) if pass_ == 0 else Vector2i(512, 256 * 6)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var back := ColorRect.new()
		back.color = Color.BLACK; back.size = view.size
		view.add_child(back)
		for i in 6:
			var look: Array = LOOKS[i]
			var tall := 192 if pass_ == 0 else 256
			var ink := Color(look[4]) if pass_ == 0 else Color.WHITE
			if pass_ == 0:
				for part: Array in [[look[3], Rect2(0, 0, 512, 192)], [look[2], Rect2(12, 12, 488, 168)]]:
					var ground := ColorRect.new()
					ground.color = Color(part[0]); ground.position = part[1].position + Vector2(0, i * tall); ground.size = part[1].size
					view.add_child(ground)
			var image := Image.new()
			var mark: String = MARKS[i] if MARKS[i].begins_with("<") else str(brands[MARKS[i]])
			image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256' viewBox='-4 -4 108 108'><g fill='#ffffff'>%s</g></svg>" % mark.replace("#000000", "#ffffff"))
			var logo := TextureRect.new()
			logo.texture = ImageTexture.create_from_image(image)
			logo.modulate = ink
			logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			logo.size = Vector2(92, 92) if pass_ == 0 else Vector2(112, 112)
			logo.position = Vector2(26, i * tall + 28) if pass_ == 0 else Vector2(200, i * tall + 6)
			view.add_child(logo)
			for k in 2:
				var words := Label.new()
				words.text = GloveStyle.MAKERS[i][k]
				words.add_theme_font_override("font", load("res://assets/shared/fonts/lettering/%s.ttf" % (look[0] if k == 0 else "Quantico-Bold")))
				words.add_theme_color_override("font_color", ink)
				words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				var place := Rect2(122, 22, 372, 104) if pass_ == 0 else Rect2(0, 116, 512, 96)
				if k == 1:
					place = Rect2(16, 134, 480, 36) if pass_ == 0 else Rect2(0, 212, 512, 36)
				# As large as the room lets it be.
				var font: Font = words.get_theme_font("font"); var size := 110 if k == 0 else 27
				while size > 10 and font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > place.size.x - 6.0: size -= 1
				words.add_theme_font_size_override("font_size", mini(size, int(look[1]) + 24) if k == 0 else size)
				words.position = place.position + Vector2(0, i * tall); words.size = place.size
				view.add_child(words)
		for i in 5: await process_frame
		view.get_texture().get_image().save_png("res://assets/baseball/shared/gloves/%s.png" % ["label", "stamp"][pass_])
	quit()
