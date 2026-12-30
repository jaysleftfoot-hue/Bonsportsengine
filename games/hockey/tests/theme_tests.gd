extends "res://tests/test_base.gd"
## Checks the menu themes: that each is complete, can be read, and that the player's own file still wins.
## Run from the project folder with:
##   godot --headless --path . --script res://tests/theme_tests.gd

const FONT_USES: Array[String] = ["text", "bold", "label", "heading", "title", "number", "caption", "figure"]
const OWN := "user://test_theme.json"

var _stage: Control


func _initialize() -> void:
	await process_frame
	root.size = UiKit.SMALLEST
	root.content_scale_size = UiKit.SMALLEST
	_stage = Control.new()
	root.add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_test_list()
	var league := _new_league()
	for id in MenuLook.ids():
		_test_files(id)
		_test_colors(id, league)
		_test_fonts(id)
		await _test_drawing(id)
	_test_default()
	_test_own_file()
	_test_choice()
	_finish()


func _test_list() -> void:
	var ids := MenuLook.ids()
	_check(ids.size() == 6 and ids[0] == MenuLook.DEFAULT, "there are five themes besides the usual look, which is first")
	_check(not "tampa" in MenuLook.for_roblox() and not "chicago" in MenuLook.for_roblox() and MenuLook.for_roblox().size() == 4, "the fan themes are kept out of the Roblox version")
	var titles := {}
	for id in ids:
		titles[MenuLook.about(id).get("title", "")] = true
	_check(titles.size() == 6 and not titles.has(""), "every theme has a name of its own")
	_check(MenuLook.of("nothing").id == MenuLook.DEFAULT, "a theme that isn't there gives the usual look")


func _test_files(id: String) -> void:
	if id == MenuLook.DEFAULT:
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MenuLook.colors_path(id)))
	var missing := []
	for key: String in ["background", "panel", "stripe", "raised", "line", "text", "muted", "accent", "go", "good", "warning", "bad", "ratings"]:
		if not data.has(key):
			missing.append(key)
	_check(missing.is_empty(), "%s: every color is given %s" % [id, missing])
	_check(str(data["_look"].get("id")) == id and data["_look"].get("roblox") is bool, "%s: the file says which theme it is and whether Roblox may have it" % id)
	_check(ResourceLoader.exists(MenuLook.FOLDER + id + "/backdrop.webp"), "%s: it has a picture behind the pages" % id)
	var licences := Array(DirAccess.get_files_at(MenuLook.FOLDER + id + "/fonts")).filter(func(name: String) -> bool: return name.begins_with("OFL"))
	_check(not licences.is_empty(), "%s: the licences lie next to the fonts" % id)


## Everything written with these colors has to have a contrast of 4.5, whichever team the user has.
func _test_colors(id: String, league: League) -> void:
	var faint := {}
	for team: Team in [null] + league.teams:
		UiKit.make_theme(team, id)
		var pairs := {
			"text on row": [UiKit.TEXT, UiKit.row_plate(0.62)], "team": [UiKit.ON_TEAM, UiKit.TEAM_BAR], "team, quiet": [UiKit.ON_TEAM_MUTED, UiKit.TEAM_BAR],
			"go": [Palette.ink_on(UiKit.GO), UiKit.GO], "main button": [Palette.ink_on(UiKit.TEAM_FILL), UiKit.TEAM_FILL]}
		for behind: String in ["PANEL", "STRIPE"]:
			var under: Color = UiKit.PANEL if behind == "PANEL" else UiKit.STRIPE
			for word: Array in [["text", UiKit.TEXT], ["muted", UiKit.MUTED], ["accent", UiKit.ACCENT], ["good", UiKit.GOOD], ["warning", UiKit.WARNING], ["bad", UiKit.BAD]]:
				pairs["%s on %s" % [word[0], behind]] = [word[1], under]
			for rating: int in [45, 55, 65, 72, 80, 90]:
				pairs["rating %d on %s" % [rating, behind]] = [UiKit.rating_color(rating), under]
		for name: String in pairs:
			# The themes aim higher than the least that can be read: 5.5, and 7 for ordinary words.
			var wanted := Palette.READABLE
			if id != MenuLook.DEFAULT and name.contains(" on ") and name != "text on row":
				wanted = 7.0 if name.begins_with("text") or name.begins_with("muted") else 5.5
			if Palette.contrast(pairs[name][0], pairs[name][1]) < wanted:
				faint["%s %.1f" % [name, Palette.contrast(pairs[name][0], pairs[name][1])]] = team.id if team else ""
	_check(faint.is_empty(), "%s: everything can be read, with every team %s" % [id, faint])
	# Buttons have colors of their own.
	var theme := UiKit.make_theme(league.teams[3], id)
	var weak := []
	for type in MenuLook.BUTTONS:
		for pair: Array in [["normal", "font_color"], ["hover", "font_hover_color"], ["pressed", "font_pressed_color"]]:
			var box := theme.get_stylebox(pair[0], type)
			var fill: Color = box.get("fill") if box is LookBox else (box as StyleBoxFlat).bg_color
			var behind: Color = (UiKit.TEAM_BAR if type == "BarButton" else UiKit.PANEL).lerp(Color(fill, 1.0), fill.a)
			var ink := theme.get_color(pair[1], type)
			if Palette.contrast(ink, behind) < 4.4:
				weak.append("%s %s %.1f" % [type, pair[0], Palette.contrast(ink, behind)])
	_check(weak.is_empty(), "%s: the words on buttons can be read %s" % [id, weak])


func _test_fonts(id: String) -> void:
	UiKit.make_theme(null, id)
	var fonts := {"text": UiKit.plain_font, "bold": UiKit.bold_font, "label": UiKit.label_font, "heading": UiKit.head_font, "title": UiKit.title_font, "number": UiKit.number_font, "caption": UiKit.caption_font, "figure": UiKit.figure_font}
	var wrong := []
	for use in FONT_USES:
		var font: FontVariation = fonts[use]
		if id != MenuLook.DEFAULT and (UiKit.look.font(use).is_empty() or font.base_font == ThemeDB.fallback_font or font.base_font == null):
			wrong.append(use + " is missing")
		for letter in "AZaz09$%-.,'":
			if not font.has_char(letter.unicode_at(0)):
				wrong.append("%s has no %s" % [use, letter])
		# Tall lines would push the pages apart.
		if use != "title" and font.get_height(20) > 28.0:
			wrong.append("%s is %.0f tall" % [use, font.get_height(20)])
	var number := UiKit.number_font
	if absf(number.get_string_size("1111", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x - number.get_string_size("8888", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) > 1.0:
		wrong.append("the figures in tables are not all as wide as each other")
	_check(wrong.is_empty(), "%s: every font is there and fits %s" % [id, wrong])


## Every shape can be drawn, at sizes from nothing to large, and leaves out nothing the usual look has.
func _test_drawing(id: String) -> void:
	_stage.theme = UiKit.make_theme(null, id)
	var drawn := [0]
	var easel := Control.new()
	easel.size = Vector2(400, 300)
	_stage.add_child(easel)
	easel.draw.connect(func() -> void:
		for area: Rect2 in [Rect2(0, 0, 3, 2), Rect2(5, 5, 40, 12), Rect2(5, 30, 300, 120)]:
			for kind: String in ["row", "lit", "header", "arrow", "track", "knob", "tag", "strip", "game"]:
				UiKit.plate(easel, area, UiKit.STRIPE, kind)
			for kind: String in ["hero", "tile", "card", "table"]:
				UiKit.look.frame(easel, area, kind)
			for share: float in [0.0, 0.01, 0.5, 1.0]:
				Meter.draw_bar(easel, area, share, UiKit.GOOD)
				UiKit.look.dial(easel, area.get_center(), 20.0, maxf(share, 0.02), UiKit.GOOD)
			UiKit.sheet().draw(easel.get_canvas_item(), area)
			drawn[0] += 1)
	var box := UiKit.panel(_stage, "A heading")
	await process_frame
	await process_frame
	await process_frame
	_check(drawn[0] >= 3 and box.get_child_count() > 0, "%s: panels, bars, dials and plates are drawn at every size" % id)
	UiKit.clear(_stage)


## Matches on TV and everyone who never chose a theme get exactly the look of before.
func _test_default() -> void:
	UiKit.make_theme(null, "vintage")
	UiKit.make_theme(null, MenuLook.DEFAULT)
	_check(UiKit.PANEL == Color("0f151e") and UiKit.SLANT == 0.24 and UiKit.FIGURE_SCALE == 0.84 and not UiKit.is_light and UiKit.NIGHT == UiKit.PANEL, "going back to the usual look leaves nothing of a theme behind")


func _write(data: Dictionary) -> void:
	var file := FileAccess.open(OWN, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))


func _test_own_file() -> void:
	var path := MenuLook.colors_path("vintage")
	_write({"accent": "#123456"})
	var own := Palette.read(OWN, path)
	_check(own.colors["accent"] == Color("123456") and own.colors["panel"] == Color("f5e9cd"), "a color in the player's file wins over the theme, and the theme keeps the rest")
	_check(Palette.read(OWN).colors["accent"] == Color("123456"), "it wins over the usual look too")
	# A whole copy of the usual file with one line changed.
	var copy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Palette.DEFAULT_PATH))
	copy["good"] = "#0a5a2a"
	_write(copy)
	own = Palette.read(OWN, path)
	_check(own.colors["good"] == Color("0a5a2a") and own.colors["panel"] == Color("f5e9cd") and own.own_lines == 1, "a full copy only changes what the player changed in it")
	var themed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	themed["text"] = "#000000"
	_write(themed)
	own = Palette.read(OWN, path)
	_check(own.colors["text"] == Color("000000") and own.colors["panel"] == Color("f5e9cd") and own.problems.is_empty(), "a copy of the theme itself works as well %s" % [own.problems])
	var file := FileAccess.open(OWN, FileAccess.WRITE)
	file.store_string("{ broken")
	file.close()
	own = Palette.read(OWN, path)
	_check(own.colors["panel"] == Color("f5e9cd") and own.problems.size() == 1, "a damaged file is told and the theme stays")
	DirAccess.remove_absolute(OWN)


func _test_choice() -> void:
	var before := UiKit.look_id
	UiKit.choose_look("cartoon")
	UiKit.look_id = MenuLook.DEFAULT
	UiKit.load_options()
	_check(UiKit.look_id == "cartoon", "the chosen theme is remembered")
	UiKit.choose_look("no such theme")
	UiKit.load_options()
	_check(UiKit.look_id == MenuLook.DEFAULT, "a theme that is gone falls back to the usual look")
	UiKit.choose_look(before)
	UiKit.make_theme()
	var settings := SettingsScreen.new()
	_stage.add_child(settings)
	var rows := settings.find_children("*", "OptionRow", true, false)
	_check(not rows.is_empty() and (rows[0] as OptionRow).title == "Theme" and (rows[0] as OptionRow).items.size() == 6, "Theme is the first setting, with six to choose from")
