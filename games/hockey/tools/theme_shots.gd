extends SceneTree
## Pictures of the menus in the themes, and a check that everything written on them can be read.
## Run from the project folder, with a window:
##   godot --path . --script res://tools/theme_shots.gd -- out=C:/pictures themes=future,vintage size=1280x720 text=Normal screens=start,office
## Without `out` it only checks. With `time=1` it measures how long a frame takes instead.

const SCREENS := ["menu", "load", "start", "office", "roster", "player", "settings", "standings", "lines", "leaders", "tactics", "scouting", "trade", "coaches", "goalie", "playoffs", "schedule", "draft", "news", "free"]
const TABS := {"office": "Home", "roster": "Rosters", "standings": "Standings", "lines": "Lines", "leaders": "Leaders", "tactics": "Tactics", "scouting": "Scouting", "trade": "Trades", "coaches": "Coaches", "playoffs": "Playoffs", "schedule": "Schedule", "draft": "Draft", "news": "Newspaper", "free": "Free agents"}

var options := {"out": "", "themes": "", "size": "1280x720", "text": "Normal", "screens": "start,office,roster,player,settings", "team": "", "time": ""}
var bad := 0
var league: League


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		options[word.get_slice("=", 0)] = word.get_slice("=", 1)
	await process_frame
	var size := Vector2i(int(str(options["size"]).get_slice("x", 0)), int(str(options["size"]).get_slice("x", 1)))
	root.borderless = true
	root.size = size
	root.position = Vector2i.ZERO
	UiKit.text_size = options["text"]
	if options["time"]:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	root.add_child(Portraits.new())
	league = LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 7)
	league.luck.seed = 7
	var team: Team = null
	for one in league.teams:
		if one.id == options["team"]:
			team = one
	Owner.hire(league, team if team else league.teams[3])
	SeasonCycle.let_assistant_handle(league)
	while league.phase == League.PRESEASON:
		SeasonCycle.let_assistant_handle(league)
		SeasonCycle.advance(league)
	league.sim_until(league.day + 25)
	# Two saves of its own for the main menu, removed at the end.
	Saves.folder = "user://theme_shots_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Saves.folder)
	for i in 2:
		Saves.save(league, Saves.new_path())
	print("ready after %.1f s" % (Time.get_ticks_msec() / 1000.0))
	var names: PackedStringArray = str(options["themes"]).split(",") if options["themes"] else PackedStringArray(MenuLook.ids())
	for name in names:
		for screen: String in str(options["screens"]).split(","):
			if screen in SCREENS:
				await _take(name, screen)
	for path in Saves.files():
		DirAccess.remove_absolute(Saves._card_path(path))
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(Saves.folder.path_join(Saves.CARDS))
	DirAccess.remove_absolute(Saves.folder)
	print("ALL READABLE" if bad == 0 else "%d TO LOOK AT" % bad)
	quit()


func _take(name: String, screen: String) -> void:
	UiKit.look_id = name
	var frame := Control.new()
	frame.theme = UiKit.make_theme(null if screen == "start" else league.user_team)
	root.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.fit_window(root)
	var shown: Control
	if screen == "start":
		shown = StartScreen.new()
	elif screen == "menu":
		shown = MainMenu.new()
		shown.card = Saves.latest()
	elif screen == "load":
		shown = LoadScreen.new()
	elif screen == "settings":
		shown = SettingsScreen.new()
		shown.league = league
	else:
		shown = HubScreen.new()
		shown.league = league
	frame.add_child(shown)
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if TABS.has(screen):
		shown.open_tab(TABS[screen])
		if screen == "trade":
			# With an offer on the table, so that the bar has something to say.
			var page: Node = shown.find_children("*", "TradeTab", true, false)[0]
			page.add_player(page._offer.teams[1].roster[3])
			page._toggle(league.user_team.roster[5], 0)
	elif screen in ["player", "goalie"]:
		var best: Player = null
		for player in league.user_team.roster:
			if (player.position == "G") == (screen == "goalie") and (best == null or player.overall() > best.overall()):
				best = player
		shown.open_player(best)
	await create_timer(1.6).timeout
	if options["time"]:
		await _measure(name, screen)
	else:
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if options["out"]:
			image.save_png("%s/%s_%s.png" % [options["out"], name, screen])
		_check(name, screen, frame, image)
	frame.queue_free()
	await process_frame


func _measure(name: String, screen: String) -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for i in 30:
		await process_frame
	var whole: Array[float] = []
	var cpu := 0.0
	var gpu := 0.0
	var from := Time.get_ticks_usec()
	while Time.get_ticks_usec() - from < 2500000:
		var start := Time.get_ticks_usec()
		await process_frame
		whole.append((Time.get_ticks_usec() - start) / 1000.0)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	whole.sort()
	print("%-9s %-9s frame %.2f ms (middle), %.2f ms (slowest 5%%), drawing cpu %.2f gpu %.2f, calls %d" % [name, screen, whole[whole.size() / 2], whole[whole.size() * 95 / 100], cpu / whole.size(), gpu / whole.size(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


## Every word on the screen: its color against what is behind it, and whether it fits its place.
func _check(name: String, screen: String, frame: Control, image: Image) -> void:
	var scale := Vector2(image.get_size()) / root.get_visible_rect().size
	for node in frame.find_children("*", "Control", true, false):
		var text := ""
		var color := Color.WHITE
		if node is Label:
			text = (node as Label).text
			color = node.get_theme_color("font_color") if node.label_settings == null else node.label_settings.font_color
		elif node is Button:
			text = (node as Button).text
			var key := "font_color"
			if node.disabled:
				continue
			if node.button_pressed:
				key = "font_pressed_color"
			elif node.has_focus():
				key = "font_focus_color"
			color = node.get_theme_color(key)
		if text.strip_edges() == "" or not (node as Control).is_visible_in_tree():
			continue
		var area := (node as Control).get_global_rect()
		var up := node.get_parent()
		var seen := area.intersection(root.get_visible_rect())
		var alpha := 1.0
		var at: Node = node
		while at is CanvasItem:
			alpha *= at.modulate.a * (at.self_modulate.a if at == node else 1.0)
			at = at.get_parent()
		while up is Control:
			if (up as Control).clip_contents or up is ScrollContainer:
				seen = seen.intersection((up as Control).get_global_rect())
			up = up.get_parent()
		if seen.size.x < 4 or seen.size.y < 6 or alpha < 0.05:
			continue
		if node is Label:
			var label := node as Label
			var size := label.get_theme_font_size("font_size")
			var wide := label.get_theme_font("font").get_string_size(label.text.to_upper() if label.uppercase else label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF and not "\n" in label.text and wide > label.size.x + 1.5:
				print("CUT    %s %s: \"%s\" needs %d has %d" % [name, screen, label.text, wide, label.size.x])
				bad += 1
			# Only the place under the words counts, not the empty rest of a wide label.
			if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and label.autowrap_mode == TextServer.AUTOWRAP_OFF and wide > 4.0:
				area.size.x = minf(area.size.x, wide)
				seen.size.x = minf(seen.size.x, wide)
		if seen.size.x < area.size.x - 1 or seen.size.y < area.size.y - 1:
			if area.end.x > root.get_visible_rect().end.x + 1:
				print("OUT    %s %s: \"%s\"" % [name, screen, text])
				bad += 1
			continue
		# What is behind the words is the color most of the place has.
		var counts := {}
		var box := Rect2i(Rect2(seen.position * scale, seen.size * scale)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		var most := -1
		var inks := Color(color, 1.0)
		for y in range(box.position.y, box.end.y, 2):
			for x in range(box.position.x, box.end.x, 2):
				var pixel := image.get_pixel(x, y)
				var key := pixel.r8 / 10 * 65536 + pixel.g8 / 10 * 256 + pixel.b8 / 10
				counts[key] = int(counts.get(key, 0)) + 1
				# The letters themselves can cover more of the place than what is behind them.
				if absi(pixel.r8 - inks.r8) + absi(pixel.g8 - inks.g8) + absi(pixel.b8 - inks.b8) > 36 and counts[key] > int(counts.get(most, 0)):
					most = key
		var behind := Color8(most / 65536 * 10 + 5, most / 256 % 256 * 10 + 5, most % 256 * 10 + 5)
		var ink := behind.lerp(Color(color, 1.0), color.a * alpha)
		var contrast := Palette.contrast(ink, behind)
		if contrast < 4.3:
			print("FAINT  %s %s: \"%s\" %.1f, #%s on #%s" % [name, screen, text.left(40), contrast, ink.to_html(false), behind.to_html(false)])
			bad += 1
