class_name MainMenu
extends Control
## The first screen of the game: go on with the league saved last, start a new one, load another, bring in mods and
## rosters, change the settings, or quit. Behind it is the arena and the best player of the team that is being managed,
## or of one of the league's teams when nothing is saved yet.

## The path of the save to go on with.
signal continue_pressed(path: String)
signal new_pressed
signal load_pressed
signal mods_pressed
signal settings_pressed
signal quit_pressed

const SIDE := 430.0
## The name of the game, on two lines. The name in project.godot stays "BonHockey", because the folder with
## everybody's saved leagues is called after it.
const GAME: Array[String] = ["Bon Sports", "Pro Hockey Manager"]

## The card of the league saved last, or {}, see Saves.
var card := {}
## The team in the picture when nothing is saved.
var guest: Team

var plates: Array[MenuPlate] = []
var _message: Label
## The picture of the theme behind the lines, or null in the usual look.
var _backdrop: Texture2D


## The team whose colors and arena the menu has, or null.
func team() -> Team:
	return card["team"] if not card.is_empty() else guest


func _ready() -> void:
	var shown := team()
	var art := TeamHero.make(self, 0, 0, 0)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.crest_spots = [0.86]
	art.crest_strength = 0.13
	art.show_teams([shown], shown)
	var star: Player = card.get("star") if not card.is_empty() else (HomeTab.star_of(guest) if guest else null)
	if star:
		_build_star(star, shown)
	if UiKit.look.id != MenuLook.DEFAULT and ResourceLoader.exists(UiKit.look.file("backdrop.webp")):
		_backdrop = load(UiKit.look.file("backdrop.webp"))
	# A dark plate behind the menu that leans like everything else, so that the picture never gets in the way.
	var shade := Control.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.draw.connect(_draw_shade.bind(shade))
	add_child(shade)
	var margins := UiKit.margin(self, 34, 26)
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side := UiKit.column(margins, 9)
	side.custom_minimum_size.x = SIDE
	side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_build_title(side)
	UiKit.spacer(side)
	if not card.is_empty():
		var resume := _plate(side, "Continue", "forward", func() -> void: continue_pressed.emit(card["path"]), describe(card))
		resume.is_main = true
		resume.crest = UiKit.team_picture(shown, 72)
	_plate(side, "New league", "roster", new_pressed.emit).is_main = card.is_empty()
	var load_plate := _plate(side, "Load", "open", load_pressed.emit)
	load_plate.icon_name = "history"
	load_plate.visible = not Saves.files().is_empty()
	_plate(side, "Mods and rosters", "folder", mods_pressed.emit)
	_plate(side, "Settings", "settings", settings_pressed.emit)
	_plate(side, "Quit", "leave", quit_pressed.emit)
	UiKit.spacer(side)
	_message = UiKit.paragraph(side, "", UiKit.BODY, UiKit.WARNING)
	show_message(UiKit.palette.problems[0] if not UiKit.palette.problems.is_empty() else "")
	_link_ends()
	plates[0].grab_focus.call_deferred()


func _plate(side: Node, title: String, icon: String, action: Callable, under := "") -> MenuPlate:
	var plate := MenuPlate.make(side, title, icon, action, under)
	plates.append(plate)
	return plate


## Down from the last line goes to the first, and up from the first to the last.
func _link_ends() -> void:
	var shown := plates.filter(func(plate: MenuPlate) -> bool: return plate.visible)
	for i in shown.size():
		var one: MenuPlate = shown[i]
		one.focus_neighbor_top = one.get_path_to(shown[i - 1])
		one.focus_neighbor_bottom = one.get_path_to(shown[(i + 1) % shown.size()])
		one.focus_previous = one.focus_neighbor_top
		one.focus_next = one.focus_neighbor_bottom


func _build_title(side: Node) -> void:
	var title := UiKit.column(side, -22)
	for line: Array in [[GAME[0], 82, UiKit.TEXT], [GAME[1], 45, UiKit.TEAM_SECOND if UiKit.look.id == MenuLook.DEFAULT else UiKit.ACCENT]]:
		var letters: int = line[1]
		while UiKit.title_font.get_string_size(str(line[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > SIDE:
			letters -= 1
		var words := UiKit.headline(title, str(line[0]).to_upper(), letters, line[2])
		words.add_theme_font_override("font", UiKit.title_font)


## Two lines about a saved league: whose it is with his record, and when it is there.
static func describe(of: Dictionary) -> String:
	return "%s   %s\n%s, %s" % [(of["team"] as Team).full_name(), of["record"], date_text(of), HubScreen.PHASE_NAMES.get(of["phase"], "")]


## The day it is in the league. Between seasons there is only the year, as in the office.
static func date_text(of: Dictionary) -> String:
	if not of["phase"] in [League.SEASON, League.PLAYOFFS]:
		return str(of["season"])
	var league := League.new()
	league.start_date = str(of["date"])
	league.year = str(of["date"]).left(4).to_int()
	return UiKit.date(league, 0, true)


## He stands at the right, down to the hips, with his name, number and letter on a plate.
func _build_star(star: Player, of: Team) -> void:
	Portraits.odds = card.get("odds", Portraits.odds)
	var figure := PortraitView.make(self, star, of, 0, Portraits.Kind.HALF)
	# His letter is on the plate, which would hide it in the corner of the picture.
	figure._letter = ""
	_place(figure)
	resized.connect(_place.bind(figure))
	var plate := Control.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.anchor_left = 1.0
	plate.anchor_right = 1.0
	plate.anchor_top = 1.0
	plate.anchor_bottom = 1.0
	plate.offset_left = -480
	plate.offset_top = -104
	plate.offset_right = 0
	plate.offset_bottom = -30
	plate.draw.connect(_draw_name.bind(plate, star, of))
	add_child(plate)


## As tall as the screen allows. The edge of the picture, which cuts off his arm, is behind the dark plate.
func _place(figure: Control) -> void:
	var from := Vector2(Portraits.SIZES[Portraits.Kind.HALF])
	var tall := size.y * 0.97
	figure.size = Vector2(from.x * tall / from.y, tall)
	figure.position = Vector2(SIDE + 34 + 34, size.y - tall)


func _draw_name(plate: Control, star: Player, of: Team) -> void:
	var lean := plate.size.y * UiKit.SLANT
	var color := Palette.deep_color(of.primary, of.secondary)
	plate.draw_colored_polygon(PackedVector2Array([Vector2(lean, 0), Vector2(plate.size.x, 0), plate.size, Vector2(0, plate.size.y)]), Color(color.darkened(0.25), 0.95))
	plate.draw_colored_polygon(PackedVector2Array([Vector2(lean, 0), Vector2(lean + 8, 0), Vector2(8, plate.size.y), Vector2(0, plate.size.y)]), UiKit.TEAM_SECOND)
	var number := str(star.number)
	var digits := UiKit.figure_fit(50)
	UiKit.draw_figure(plate, Vector2(lean + 22, 54), number, digits, Color.WHITE, true)
	var left := lean + 40 + UiKit.figure_font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, digits).x
	var letter := Captains.letter(star, of)
	if letter != "":
		plate.draw_texture_rect(Icons.patch(letter, of, 40), Rect2(plate.size.x - 64, (plate.size.y - 40) / 2, 40, 40), false)
	var room := plate.size.x - left - (80 if letter != "" else 34)
	var letters := 32
	var text := star.full_name().to_upper()
	while letters > UiKit.TITLE and UiKit.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		letters -= 1
	plate.draw_string(UiKit.title_font, Vector2(left, 38), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)
	plate.draw_string(UiKit.label_font, Vector2(left, 60), ("%s, %s" % [Positions.text(star), of.full_name()]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY, Color(1, 1, 1, 0.85))


func _draw_shade(shade: Control) -> void:
	var wide := SIDE + 34 + 40
	var lean := shade.size.y * UiKit.SLANT
	var place := PackedVector2Array([Vector2.ZERO, Vector2(wide + lean, 0), Vector2(wide, shade.size.y), Vector2(0, shade.size.y)])
	if _backdrop:
		# The picture of the theme, faint, so that the menu lies on something of its own.
		var spots := PackedVector2Array()
		for corner in place:
			spots.append(corner / Vector2(maxf(shade.size.x, 1.0), maxf(shade.size.y, 1.0)))
		shade.draw_colored_polygon(place, Color.WHITE, spots, _backdrop)
	shade.draw_colored_polygon(place, Color(UiKit.BACKGROUND, 0.7 if _backdrop else 0.94))
	for stripe: Array in [[0.0, 10.0, UiKit.TEAM_MARK], [16.0, 5.0, UiKit.TEAM_SECOND]]:
		var from: float = wide + stripe[0]
		shade.draw_colored_polygon(PackedVector2Array([Vector2(from + lean, 0), Vector2(from + lean + stripe[1], 0), Vector2(from + stripe[1], shade.size.y), Vector2(from, shade.size.y)]), stripe[2])


func show_message(text: String) -> void:
	_message.text = text
	_message.visible = text != ""
