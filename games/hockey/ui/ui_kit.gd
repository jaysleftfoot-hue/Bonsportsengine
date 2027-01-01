class_name UiKit
extends RefCounted
## The look of the menus in one place: colors, type sizes, spacing and every kind of button, plus
## small helpers for building screens. The colors come from theme.json, see Palette.

## Type sizes.
const TINY := 13
const SMALL := 14
const BODY := 15
const TITLE := 18
const HEADING := 24
const BIG := 36
## Space between things: inside a group, between panels, and round a screen.
const GAP := 4
const SPACE := 8
const EDGE := 14
## The forward slant of chosen tabs, bars and plates: sideways per unit of height.
static var SLANT := 0.24
## How long things take to appear, in seconds.
const QUICK := 0.13
## The fonts by what they are for: the game's own file in FONT_FOLDER, and the name a player's own file
## has in the "fonts" folder next to his theme.json. Without either, the font Godot brings is used.
const FONT_FOLDER := "res://assets/shared/fonts/"
## How big the figures' face is set against the size asked for: it is taller than the names' face.
static var FIGURE_SCALE := 0.84
## The dark edge round a light figure that sits on a colour or a picture: the panels' own dark blue, not
## black, and thin enough to lift the figure without being seen as an outline. Figures on the dark rows and
## panels have none, where it could not be seen, so each of them is drawn once.
const FIGURE_EDGE := Color(0.03, 0.045, 0.075, 0.9)
## Figures in labels get the edge from letters this high: the big ones stand on banners, tiles and pictures.
const FIGURE_EDGE_FROM := 24
## From letters this high the edge is two pixels and not one.
const FIGURE_EDGE_BIG := 40
const FONTS := {
	"text": "Barlow-Medium.ttf", "bold": "Barlow-Bold.ttf", "label": "BarlowCondensed-SemiBold.ttf",
	"heading": "BarlowCondensed-Bold.ttf", "title": "BarlowCondensed-BoldItalic.ttf",
	# The figures in tables, and the small capitals above values and columns. Another typeface for either is this one line.
	"number": "BarlowCondensed-SemiBold.ttf", "caption": "BarlowCondensed-SemiBold.ttf",
	# The big figures: ratings, stats, scores and records. After "@" is the weight of a file that holds every weight.
	"figure": "FjallaOne-Regular.ttf",
}
## The size of the screen, in the units used here, that everything has to fit on.
const SMALLEST := Vector2i(1280, 720)
const OPTIONS_PATH := "user://interface.cfg"
const TEXT_SIZES := {"Small": 0.88, "Normal": 1.0, "Large": 1.15}

static var BACKGROUND := Color("070a0f")
static var PANEL := Color("0f151e")
static var STRIPE := Color("151d28")
static var RAISED := Color("222d3b")
static var LINE := Color("2b3747")
static var ACCENT := Color("7fd0f5")
static var GO := Color("ffb52e")
static var TEXT := Color("eef3f9")
static var MUTED := Color("a3b2c4")
static var GOOD := Color("74dd98")
static var WARNING := Color("ffa264")
static var BAD := Color("ff8d86")
## The bar at the top in the user's team color, and what is written on it.
static var TEAM_BAR := Color("263242")
static var ON_TEAM := Color.WHITE
static var ON_TEAM_MUTED := Color("d0d8e0")
static var TEAM_LINE := Color("74c7f2")
## The team color for small marks on dark panels.
static var TEAM_MARK := Color("74c7f2")
## The team color for main buttons, which always stands out from a panel.
static var TEAM_FILL := Color("74c7f2")
## The plate behind table headings and the chosen screen: the team's first color, never lost on the dark page.
static var TEAM_PLATE := Color("222d3b")
## The team's second color for lines, stripes and lips: shifted as little as it takes to show on the plate
## and on a dark panel alike.
static var TEAM_SECOND := Color("7fd0f5")
## The same for the frame round what the keyboard is on.
static var TEAM_FOCUS := Color("7fd0f5")

## Dark, under white writing and pictures. The same as PANEL unless the panels are light.
static var NIGHT := Color("0f151e")
## Whether the panels are light and the writing dark.
static var is_light := false
## The chosen theme: its shapes, fonts and movements. See MenuLook.
static var look := MenuLook.new()
static var look_id := MenuLook.DEFAULT

static var palette := Palette.read()
static var plain_font: Font
static var bold_font: Font
## Narrow, for small headings, labels and tabs.
static var label_font: Font
## Narrow and heavy, for names, scores and big numbers.
static var head_font: Font
## The same leaning forward, for the biggest names.
static var title_font: Font
## Narrow figures that are all as wide as each other, for the columns of tables.
static var number_font: Font
## Heavy and leaning, for the figures that matter.
static var figure_font: Font
## Narrow capitals with a little air between them, for the small words above values and columns.
static var caption_font: Font
## "Small", "Normal" or "Large".
static var text_size := "Normal"
## False when the player asked for less motion.
static var motion := true
## True while a page is being opened, which is when its bars and numbers may move.
static var is_opening := false
static var _pictures := {}


## Reads theme.json again and rebuilds the look, in the colors of the user's team if there is one. `wanted` is
## another theme than the chosen one, such as for matches on TV, which always have the usual look.
static func make_theme(team: Team = null, wanted := look_id) -> Theme:
	look = MenuLook.of(wanted)
	SLANT = look.slant
	FIGURE_SCALE = look.figure_scale
	palette = Palette.read(Palette.OWN_PATH, MenuLook.colors_path(look.id))
	_pictures.clear()
	_take_colors(team)
	_make_fonts()
	var theme := Theme.new()
	theme.default_font = plain_font
	theme.default_font_size = BODY
	_style_text(theme)
	_style_buttons(theme)
	_style_boxes(theme)
	_style_lists(theme)
	_style_windows(theme)
	look.dress(theme)
	look.ink_buttons(theme)
	return theme


static func _take_colors(team: Team) -> void:
	var colors := palette.colors
	BACKGROUND = colors["background"]
	PANEL = colors["panel"]
	STRIPE = colors["stripe"]
	RAISED = colors["raised"]
	LINE = colors["line"]
	ACCENT = colors["accent"]
	GO = colors["go"]
	TEXT = colors["text"]
	MUTED = colors["muted"]
	GOOD = colors["good"]
	WARNING = colors["warning"]
	BAD = colors["bad"]
	is_light = Palette.luminance(PANEL) > 0.3
	NIGHT = colors["night"] if is_light else PANEL
	var fan := look.fan_colors()
	var known := team != null or not fan.is_empty()
	var first := fan[0] if not fan.is_empty() else (team.primary if team else RAISED)
	var second := fan[1] if not fan.is_empty() else (team.secondary if team else ACCENT)
	TEAM_BAR = Palette.bar_color(first) if known and palette.team_bar else RAISED
	ON_TEAM = Palette.ink_on(TEAM_BAR)
	ON_TEAM_MUTED = Palette.softer(ON_TEAM, TEAM_BAR, 0.25)
	TEAM_LINE = second
	TEAM_MARK = Palette.mark_color(first, second, STRIPE) if known else ACCENT
	TEAM_FILL = TEAM_BAR if known and palette.team_bar else ACCENT.darkened(0.12)
	if Palette.contrast(TEAM_FILL, PANEL) < 1.7:
		TEAM_FILL = TEAM_MARK
	TEAM_PLATE = TEAM_BAR if known and palette.team_bar else PANEL.lerp(RAISED, 0.85)
	# A black team gets charcoal, so that its plate still stands out from the page.
	while Palette.contrast(TEAM_PLATE, PANEL) < 1.3:
		TEAM_PLATE = TEAM_PLATE.darkened(0.04) if is_light else TEAM_PLATE.lightened(0.04)
	TEAM_SECOND = _seen_on(Color(second, 1.0), TEAM_PLATE, PANEL, 1.9) if known else TEAM_MARK
	TEAM_FOCUS = Palette.readable(Color(second, 1.0), PANEL, 4.5 if look.id == MenuLook.DEFAULT else 6.5) if known else ACCENT


## The color, or the nearest lighter or darker one that stands out from both backgrounds.
static func _seen_on(color: Color, first: Color, second: Color, wanted: float) -> Color:
	for target: Color in [Color.WHITE, Color.BLACK]:
		for step in 20:
			var tried := color.lerp(target, step / 20.0)
			if Palette.contrast(tried, first) >= wanted and Palette.contrast(tried, second) >= wanted:
				return tried
	return Palette.ink_on(first)


static func _make_fonts() -> void:
	plain_font = _font("text", 0.0, 1.0)
	bold_font = _font("bold", 0.55, 1.0)
	label_font = _font("label", 0.45, 0.86)
	head_font = _font("heading", 0.8, 0.86)
	title_font = _font("title", 0.8, 0.86)
	number_font = _font("number", 0.45, 0.86)
	figure_font = _font("figure", 0.8, 1.0)
	caption_font = _font("caption", 0.45, 0.86, 1)


## The player's own font, the game's, or a thicker and narrower version of the one Godot brings.
## Digits are all as wide as each other, so that columns of numbers line up.
static func _font(use: String, weight: float, width: float, air := 0) -> Font:
	var font := FontVariation.new()
	font.spacing_glyph = air
	font.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	for type: String in ["ttf", "otf"]:
		var own := "%s/fonts/%s.%s" % [Palette.OWN_FOLDER, use, type]
		var file := FontFile.new()
		if FileAccess.file_exists(own) and file.load_dynamic_font(own) == OK and file.has_char("A".unicode_at(0)):
			font.base_font = file
			break
	var themed := look.font(use)
	if font.base_font == null and not themed.is_empty():
		font.base_font = load(look.file("fonts/" + str(themed["file"])))
		font.spacing_glyph = int(themed.get("air", 0))
		var axes := {}
		for axis: String in themed.get("axes", {}):
			axes[TextServerManager.get_primary_interface().name_to_tag(axis)] = int(themed["axes"][axis])
		font.variation_opentype = axes
	var wanted := str(FONTS[use])
	var file_name := wanted.get_slice("@", 0)
	if font.base_font == null and ResourceLoader.exists(FONT_FOLDER + file_name):
		font.base_font = load(FONT_FOLDER + file_name)
		if wanted.contains("@"):
			font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): int(wanted.get_slice("@", 1))}
	if font.base_font:
		font.fallbacks = [ThemeDB.fallback_font]
		return font
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = weight
	font.variation_transform = Transform2D(Vector2(width, 0), Vector2(0, 1), Vector2.ZERO)
	return font


static func box(color: Color, side := 0.0, top := side, corners := 2) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.set_corner_radius_all(corners if corners != 2 else look.corner)
	result.content_margin_left = side
	result.content_margin_right = side
	result.content_margin_top = top
	result.content_margin_bottom = top
	return result


## A box that leans forward, for what is chosen and for the main buttons.
static func slab(color: Color, side := 0.0, top := side) -> StyleBoxFlat:
	var result := box(color, side, top, 0)
	result.skew = Vector2(SLANT, 0)
	return result


## The dark sheet that panels and tables lie on.
static func sheet(side := 12.0, top := 10.0, cut := 12.0) -> Sheet:
	var result := Sheet.new()
	result.content_margin_left = side
	result.content_margin_right = side
	result.content_margin_top = top
	result.content_margin_bottom = top
	# Nearly solid, like a plate, with a stripe in the team's color at the top.
	result.top = Color(PANEL.lightened(0.07), 0.97)
	result.bottom = Color(PANEL, 0.95)
	result.accent = TEAM_MARK
	result.accent_end = TEAM_SECOND
	result.light = Color(TEXT, 0.13)
	result.line = Color(LINE, 0.55)
	result.cut = cut
	return result


static func _outline(color: Color, width := 2, side := 0.0, top := side) -> StyleBoxFlat:
	var result := box(Color.TRANSPARENT, side, top)
	result.draw_center = false
	result.border_color = color
	result.set_border_width_all(width)
	return result


static func _style_text(theme: Theme) -> void:
	theme.set_color("font_color", "Label", TEXT)
	theme.set_constant("line_spacing", "Label", 2)
	theme.set_stylebox("panel", "TooltipPanel", _bordered(RAISED, LINE.lightened(0.2), 10, 7))
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_font_size("font_size", "TooltipLabel", SMALL)
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	theme.set_color("caret_color", "LineEdit", ACCENT)
	theme.set_color("selection_color", "LineEdit", Color(ACCENT, 0.35))
	# A dark slot with a line under it, not a box with an outline.
	theme.set_stylebox("normal", "LineEdit", _lipped(Color(BACKGROUND, 0.85), LINE.lightened(0.15), 10, 6))
	var typing := _outline(ACCENT)
	typing.set_border_width_all(0)
	typing.border_width_bottom = 2
	theme.set_stylebox("focus", "LineEdit", typing)


## A solid plate with a lip along the bottom.
static func _lipped(color: Color, lip: Color, side: float, top: float, thick := 2) -> StyleBoxFlat:
	var result := box(color, side, top, 0)
	result.border_color = lip
	result.border_width_bottom = thick
	return result


## A dark shade of the team's plate for a chosen row, on which white and every rating color can still be read.
static func row_plate(strength: float) -> Color:
	var plate := PANEL.lerp(TEAM_PLATE, strength)
	while Palette.contrast(TEXT, plate) < 5.5 or [45, 60, 70, 80, 95].any(func(rating: int) -> bool: return Palette.contrast(rating_color(rating), plate) < 3.2):
		if is_light:
			plate = plate.lerp(Color.WHITE, 0.08)
			if plate.get_luminance() > 0.97:
				break
		else:
			plate = plate.darkened(0.06)
	return plate


## The block behind the column of a table that matters most: the team's plate, lightened until it stands out
## from a row.
static func block_plate() -> Color:
	var color := TEAM_PLATE
	for step in 12:
		if Palette.contrast(color, STRIPE) >= 1.5:
			break
		color = color.darkened(0.06) if is_light else color.lightened(0.06)
	return color


## A color for writing on the pictures in a team's color and on NIGHT, which are dark in every theme.
static func on_night(color: Color) -> Color:
	return Palette.readable(color, NIGHT, 10.0) if is_light else color


## The color of the main buttons, as it can be read in writing on a panel.
static func go_ink() -> Color:
	return Palette.readable(GO, PANEL) if look.id == MenuLook.DEFAULT else Palette.readable(GO, STRIPE, 6.5)


## What lies behind a value in a color of its own, such as a rating. Fainter where the panels are light, so that it can be read.
static func behind_value(color: Color, strength: float) -> Color:
	return PANEL.lerp(color, strength * 0.4 if is_light else strength)


## A color as it is written on the light bar of a chosen row, which is the dark one where the panels are light.
static func on_chosen(color: Color) -> Color:
	return Palette.readable(color, TEXT) if is_light else color.darkened(0.5)


## A solid rectangle, in the shape the theme gives to things of its kind. See MenuLook.plate().
static func plate(on: CanvasItem, area: Rect2, color: Color, kind: String) -> void:
	if not look.plate(on, area, color, kind):
		on.draw_rect(area, color)


## The plate behind the headings of a table.
static func head_plate() -> Color:
	return TEAM_PLATE


static func _bordered(color: Color, border: Color, side: float, top: float) -> StyleBoxFlat:
	var result := box(color, side, top)
	result.border_color = border
	result.set_border_width_all(1)
	return result


## Every kind of button and all its states. The kinds are used with `theme_type_variation`.
static func _style_buttons(theme: Theme) -> void:
	for type: String in ["Button", "OptionButton", "MenuButton"]:
		_button_kind(theme, type, "", RAISED, TEXT)
		_line_button(theme, type)
	theme.set_icon("arrow", "OptionButton", Icons.of("more", 14))
	theme.set_constant("arrow_margin", "OptionButton", 8)
	theme.set_constant("modulate_arrow", "OptionButton", 1)
	_button_kind(theme, "MainButton", "Button", TEAM_FILL, Palette.ink_on(TEAM_FILL), 16, 5)
	_button_kind(theme, "GoButton", "Button", GO, Palette.ink_on(GO), 14, 5)
	for type: String in ["MainButton", "GoButton"]:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			(theme.get_stylebox(state, type) as StyleBoxFlat).skew = Vector2(SLANT, 0)
			(theme.get_stylebox(state, type) as StyleBoxFlat).set_corner_radius_all(0)
	_button_kind(theme, "DangerButton", "Button", RAISED, Palette.readable(BAD, RAISED))
	_line_button(theme, "DangerButton")
	_button_kind(theme, "QuietButton", "Button", Color.TRANSPARENT, MUTED, 7, 5)
	theme.set_stylebox("hover", "QuietButton", box(Color(TEXT, 0.09), 7, 5))
	for state: String in ["font_hover_color", "icon_hover_color"]:
		theme.set_color(state, "QuietButton", TEXT)
	for type: String in ["Button", "OptionButton", "MenuButton", "MainButton", "DangerButton"]:
		theme.set_font("font", type, label_font)
		theme.set_font_size("font_size", type, BODY + 1)
	theme.set_font("font", "Link", plain_font)
	theme.set_font_size("font_size", "Link", BODY)
	# On the team's bar.
	_button_kind(theme, "BarButton", "Button", _plate(), ON_TEAM, 8, 6)
	theme.set_stylebox("disabled", "BarButton", box(Color(_plate(), 0.5), 8, 6))
	theme.set_color("font_disabled_color", "BarButton", ON_TEAM_MUTED)
	theme.set_color("icon_disabled_color", "BarButton", Color(ON_TEAM, 0.35))
	# Words that open something: players, teams and panel headings.
	_button_kind(theme, "Link", "Button", Color.TRANSPARENT, TEXT, 0, 1)
	for state: String in ["font_hover_color", "font_pressed_color", "font_focus_color", "icon_hover_color"]:
		theme.set_color(state, "Link", ACCENT if state != "font_focus_color" else TEXT)
	_style_nav(theme)
	_style_segments(theme)
	theme.set_color("font_color", "CheckBox", TEXT)
	theme.set_color("font_hover_color", "CheckBox", ACCENT)
	theme.set_color("font_pressed_color", "CheckBox", TEXT)
	theme.set_color("font_hover_pressed_color", "CheckBox", ACCENT)
	theme.set_stylebox("focus", "CheckBox", _outline(ACCENT))


## Ordinary buttons: a solid plate with a darker lip, which turns to the team's color under the pointer. The
## ones that open a list have a stripe on the left. They stand straight, because whole cards are buttons too.
static func _line_button(theme: Theme, type: String) -> void:
	var face := RAISED.lerp(TEXT, 0.07)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var plate: StyleBoxFlat = theme.get_stylebox(state, type)
		plate.set_corner_radius_all(0)
		plate.bg_color = face if state == "normal" else (face.lerp(TEXT, 0.12) if state == "hover" else face.darkened(0.25))
		plate.border_color = BACKGROUND.lerp(face, 0.35) if state == "normal" else TEAM_MARK
		plate.border_width_bottom = 2
		if not type in ["Button", "DangerButton"]:
			# The team's first color down the side.
			plate.border_width_left = 4
			plate.border_color = TEAM_MARK if state == "normal" else TEAM_SECOND
	(theme.get_stylebox("disabled", type) as StyleBoxFlat).set_corner_radius_all(0)


## A shade of the team's bar for the buttons on it.
static func _plate() -> Color:
	var lighter := TEAM_BAR.lerp(ON_TEAM, 0.12)
	return lighter if Palette.contrast(ON_TEAM, lighter) >= Palette.READABLE else TEAM_BAR.lerp(Palette.ink_on(ON_TEAM), 0.12)


static func _button_kind(theme: Theme, type: String, base: String, color: Color, ink: Color, side := 11.0, top := 5.0) -> void:
	if base != "":
		theme.set_type_variation(type, base)
	var clear := color.a == 0.0
	theme.set_stylebox("normal", type, box(color, side, top))
	theme.set_stylebox("hover", type, box(color if clear else _shifted(color, ink, 0.14), side, top))
	theme.set_stylebox("pressed", type, box(color if clear else _shifted(color, ink, -0.2), side, top))
	theme.set_stylebox("hover_pressed", type, box(color if clear else _shifted(color, ink, -0.2), side, top))
	theme.set_stylebox("disabled", type, box(color if clear else PANEL.lerp(RAISED, 0.35), side, top))
	theme.set_stylebox("focus", type, _outline(TEAM_FOCUS if type != "MainButton" else TEXT, 2, side, top))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		theme.set_color(state, type, ink)
	if is_light and type == "OptionButton":
		# The icons are crests, which keep their own colors. (White ones would vanish, but there are none.)
		for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			theme.set_color("icon_%s_color" % state, type, Color.WHITE)
	theme.set_color("font_disabled_color", type, MUTED.lerp(PANEL, 0.35 if look.id == MenuLook.DEFAULT else 0.15))
	theme.set_color("icon_disabled_color", type, MUTED.lerp(PANEL, 0.5))
	theme.set_constant("h_separation", type, 6)


## Lighter for hover, darker for pressed, but never so much that the writing gets hard to read.
static func _shifted(color: Color, ink: Color, amount: float) -> Color:
	var shifted := color.lightened(amount) if amount > 0.0 else color.darkened(-amount)
	return shifted if Palette.contrast(ink, shifted) >= Palette.READABLE else color


## The strip of screens under the team's bar. "NavTight" is the same with less room, for when they don't all fit.
static func _style_nav(theme: Theme) -> void:
	for kind: Array in [["NavButton", 11, BODY + 1], ["NavTight", 4, BODY]]:
		var type: String = kind[0]
		_button_kind(theme, type, "Button", Color.TRANSPARENT, MUTED, kind[1], 2)
		theme.set_stylebox("hover", type, slab(Color(TEXT, 0.08), kind[1], 2))
		# The open screen is a plate in the team's first color with a lip in its second.
		var chosen := slab(TEAM_PLATE, kind[1], 2)
		chosen.border_color = TEAM_SECOND
		chosen.border_width_bottom = 3
		theme.set_stylebox("pressed", type, chosen)
		theme.set_stylebox("hover_pressed", type, chosen)
		# Heavy capitals, like the names in the tables.
		theme.set_font("font", type, head_font)
		theme.set_font_size("font_size", type, kind[2])
		for state: String in ["font_hover_color", "font_focus_color", "icon_hover_color"]:
			theme.set_color(state, type, TEXT)
		for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
			theme.set_color(state, type, Palette.ink_on(TEAM_PLATE))


## Gives the buttons of a strip less room while they don't all fit in `area`, so that the last one isn't cut off.
## The screens are written in capitals, like the headings of the tables.
static func fit_nav(area: Control, list: Control) -> void:
	for button in list.get_children():
		if button is Button:
			(button as Button).text = (button as Button).text.to_upper()
	var known := {}
	var fit := func() -> void:
		if not known.has("wide"):
			known["wide"] = list.get_combined_minimum_size().x
		var kind := "NavTight" if float(known["wide"]) > area.size.x else "NavButton"
		for button in list.get_children():
			if button is Button and (button as Button).theme_type_variation != kind:
				(button as Button).theme_type_variation = kind
	area.resized.connect(fit)
	fit.call_deferred()


## A few choices side by side, of which one is chosen.
static func _style_segments(theme: Theme) -> void:
	_button_kind(theme, "Segment", "Button", RAISED, MUTED, 13, 4)
	for state: String in ["normal", "hover", "disabled"]:
		theme.set_stylebox(state, "Segment", slab(Color(RAISED if state == "normal" else RAISED.lightened(0.14), 0.75), 13, 4))
	# The chosen one stays white, because these also lie on pictures in the team's color; its lip is the second color.
	for state: String in ["pressed", "hover_pressed"]:
		var chosen := slab(TEXT, 13, 4)
		chosen.border_color = _seen_on(TEAM_SECOND, TEXT, TEXT, 1.9)
		chosen.border_width_bottom = 3
		theme.set_stylebox(state, "Segment", chosen)
	(theme.get_stylebox("focus", "Segment") as StyleBoxFlat).skew = Vector2(SLANT, 0)
	theme.set_font("font", "Segment", head_font)
	theme.set_font_size("font_size", "Segment", BODY)
	theme.set_color("font_hover_color", "Segment", TEXT)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Segment", Palette.ink_on(TEXT))


static func _style_boxes(theme: Theme) -> void:
	theme.set_stylebox("panel", "PanelContainer", sheet())
	theme.set_stylebox("panel", "TabContainer", box(BACKGROUND, 0, 8))
	for side: String in ["scroll", "scroll_focus"]:
		# Thin and quiet: a mark of where you are, not a control to look at.
		theme.set_stylebox(side, "VScrollBar", box(Color(BACKGROUND, 0.25), 2, 0, 0))
		theme.set_stylebox(side, "HScrollBar", box(Color(BACKGROUND, 0.25), 0, 2, 0))
	for bar: String in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("grabber", bar, box(RAISED.lightened(0.12), 0, 0, 0))
		theme.set_stylebox("grabber_highlight", bar, box(RAISED.lightened(0.3), 0, 0, 0))
		theme.set_stylebox("grabber_pressed", bar, box(TEAM_MARK, 0, 0, 0))
	theme.set_stylebox("focus", "ScrollContainer", StyleBoxEmpty.new())
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_constant("paragraph_separation", "RichTextLabel", 5)
	theme.set_constant("line_separation", "RichTextLabel", 1)
	theme.set_stylebox("focus", "RichTextLabel", _outline(Color(ACCENT, 0.6), 1))


## Trees made with table() and item lists. Most screens use StatTable, which draws itself.
static func _style_lists(theme: Theme) -> void:
	theme.set_stylebox("panel", "Tree", box(PANEL, 4, 4))
	theme.set_stylebox("focus", "Tree", _outline(Color(ACCENT, 0.6), 1))
	for state: String in ["title_button_normal", "title_button_hover", "title_button_pressed"]:
		theme.set_stylebox(state, "Tree", box(PANEL if state == "title_button_normal" else RAISED, 6, 4, 0))
	theme.set_color("title_button_color", "Tree", MUTED)
	theme.set_font_size("title_button_font_size", "Tree", TINY)
	theme.set_font_size("font_size", "Tree", SMALL)
	theme.set_constant("draw_guides", "Tree", 0)
	theme.set_constant("draw_relationship_lines", "Tree", 0)
	theme.set_constant("v_separation", "Tree", 5)
	theme.set_constant("item_margin", "Tree", 6)
	theme.set_constant("inner_item_margin_left", "Tree", 6)
	theme.set_constant("inner_item_margin_right", "Tree", 6)
	theme.set_stylebox("panel", "ItemList", box(PANEL, 6, 6))
	theme.set_constant("v_separation", "ItemList", 6)
	theme.set_color("guide_color", "ItemList", Color.TRANSPARENT)
	for type: String in ["Tree", "ItemList"]:
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_selected_color", type, TEXT)
		theme.set_color("font_hovered_color", type, TEXT)
		theme.set_stylebox("hovered", type, box(Color(RAISED, 0.7), 0, 0, 0))
		for state: String in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
			theme.set_stylebox(state, type, box(PANEL.lerp(ACCENT, 0.25), 0, 0, 0))
		theme.set_stylebox("cursor", type, StyleBoxEmpty.new())
		theme.set_stylebox("cursor_unfocused", type, StyleBoxEmpty.new())


static func _style_windows(theme: Theme) -> void:
	theme.set_stylebox("panel", "PopupMenu", _bordered(RAISED.darkened(0.15), LINE.lightened(0.15), 6, 6))
	theme.set_stylebox("hover", "PopupMenu", box(PANEL.lerp(ACCENT, 0.3), 4, 2))
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", TEXT)
	theme.set_color("font_disabled_color", "PopupMenu", MUTED)
	theme.set_color("font_separator_color", "PopupMenu", MUTED)
	theme.set_constant("v_separation", "PopupMenu", 7)
	theme.set_constant("item_start_padding", "PopupMenu", 8)
	theme.set_constant("item_end_padding", "PopupMenu", 12)
	theme.set_stylebox("panel", "PopupPanel", _bordered(PANEL, LINE.lightened(0.15), 10, 10))
	theme.set_stylebox("panel", "AcceptDialog", box(PANEL, 16, 14, 0))
	for state: String in ["embedded_border", "embedded_unfocused_border"]:
		var frame := _bordered(PANEL, LINE.lightened(0.15), 8, 8)
		frame.border_width_top = 40
		frame.border_color = BACKGROUND.lerp(RAISED, 0.6)
		frame.expand_margin_top = 38
		frame.expand_margin_left = 1
		frame.expand_margin_right = 1
		frame.expand_margin_bottom = 1
		frame.shadow_color = Color(0, 0, 0, 0.55)
		frame.shadow_size = 24
		theme.set_stylebox(state, "Window", frame)
	theme.set_constant("title_height", "Window", 38)
	theme.set_color("title_color", "Window", TEXT)
	for type: String in ["Window", "AcceptDialog", "ConfirmationDialog"]:
		theme.set_font("title_font", type, head_font)
		theme.set_font_size("title_font_size", type, HEADING - 3)
	theme.set_constant("buttons_separation", "AcceptDialog", 14)
	theme.set_constant("buttons_min_height", "AcceptDialog", 32)
	theme.set_constant("buttons_min_width", "AcceptDialog", 96)


## Fits the menus to the window: small windows show less, big ones show more and larger.
static func fit_window(window: Window) -> void:
	var size := Vector2(window.size)
	var room := minf(size.x / SMALLEST.x, size.y / SMALLEST.y)
	var zoom := room if room < 1.0 else minf((1.0 + (room - 1.0) * 0.5) * float(TEXT_SIZES[text_size]), room)
	var fitted := Vector2i((size / zoom).round())
	if window.content_scale_size != fitted:
		window.content_scale_size = fitted


## Another theme, which is remembered. The screen has to be made again to show it.
static func choose_look(id: String) -> void:
	look_id = id
	save_options()


static func load_options() -> void:
	var file := ConfigFile.new()
	if file.load(OPTIONS_PATH) == OK and TEXT_SIZES.has(file.get_value("interface", "text_size", "")):
		text_size = file.get_value("interface", "text_size")
	motion = not bool(file.get_value("interface", "reduce_motion", false))
	var chosen := str(file.get_value("interface", "theme", MenuLook.DEFAULT))
	look_id = chosen if chosen in MenuLook.ids() else MenuLook.DEFAULT


static func save_options() -> void:
	var file := ConfigFile.new()
	file.set_value("interface", "text_size", text_size)
	file.set_value("interface", "reduce_motion", not motion)
	file.set_value("interface", "theme", look_id)
	file.save(OPTIONS_PATH)


## The team's logo, or a crest in its colors. TeamArt reads the logos, if this version of the game has it.
static func team_picture(team: Team, size := 18) -> Texture2D:
	var key := "%s/%s/%s/%d" % [team.id, team.primary.to_html(), team.secondary.to_html(), size]
	if not _pictures.has(key):
		var art: Variant = team_art()
		# Twice the size, so logos stay sharp on big screens.
		if art and art.logo(team):
			_pictures[key] = art.icon(team, size * 2) if size < 128 else art.logo(team)
		else:
			_pictures[key] = Icons.crest(team.primary, team.secondary, size, team.name.left(1).to_upper(), absi(hash(team.id)))
	return _pictures[key]


## The TeamArt class, or null in versions without team graphics.
static func team_art() -> Variant:
	var art: GDScript = load("res://match/team_art.gd") if ResourceLoader.exists("res://match/team_art.gd") else null
	return art if art and art.can_instantiate() else null


## A picture that keeps its size.
static func picture(parent: Node, texture: Texture2D, size: int) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture
	result.custom_minimum_size = Vector2(size, size)
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result


## A full-screen page with a background and margins. Returns the column to fill.
static func page(screen: Control) -> VBoxContainer:
	screen.add_child(Backdrop.new())
	var margins := margin(screen, 20)
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	return column(margins, 12)


static func margin(parent: Node, sides: int, top := sides) -> MarginContainer:
	var result := MarginContainer.new()
	for side: String in ["left", "right"]:
		result.add_theme_constant_override("margin_" + side, sides)
	for side: String in ["top", "bottom"]:
		result.add_theme_constant_override("margin_" + side, top)
	parent.add_child(result)
	return result


static func label(parent: Node, text: String, size := BODY, color := TEXT) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	parent.add_child(result)
	return result


## Narrow, heavy writing for names, scores and big numbers.
static func headline(parent: Node, text: String, size := HEADING, color := TEXT) -> Label:
	var result := label(parent, text, size, color)
	result.add_theme_font_override("font", head_font)
	if is_figure(text):
		as_figure(result, size)
	return result


## Whether words are a figure, such as "92", "15-1-0", "2nd of 32", "$4.52M" or "25:37", and not a sentence.
static func is_figure(text: String) -> bool:
	var digits := 0
	var letters := 0
	for i in text.length():
		var code := text.unicode_at(i)
		digits += 1 if code >= 48 and code <= 57 else 0
		letters += 1 if (code >= 65 and code <= 90) or code >= 97 else 0
	return digits > 0 and letters <= 6 and text.length() <= 12


## The type for a figure, in the size that suits its face. A big light figure gets the thin dark edge.
static func as_figure(words: Control, size := HEADING) -> void:
	var letters := figure_size(size)
	words.add_theme_font_override("font", figure_font)
	words.add_theme_font_size_override("font_size", letters)
	var ink: Color = words.get_theme_color("font_color")
	if letters >= FIGURE_EDGE_FROM and ink.get_luminance() >= 0.3:
		words.add_theme_constant_override("outline_size", figure_outline(letters) * 2)
		words.add_theme_color_override("font_outline_color", FIGURE_EDGE)


## The size the figures' face is set in where `size` is asked for.
static func figure_size(size: int) -> int:
	return maxi(roundi(size * FIGURE_SCALE), 10)


## The same for a size that was chosen for the face before this one, which was set at 0.88.
static func figure_fit(size: float) -> int:
	return figure_size(roundi(size / 0.88))


## How thick the dark edge of a figure is, in pixels, for letters of this size.
static func figure_outline(letters: int) -> int:
	return 2 if letters >= FIGURE_EDGE_BIG else 1


## Writes a figure on something that draws itself: once. `at` is the left end of the baseline. A light figure
## that is `lifted`, because it sits on a colour or a picture, gets the dark edge first.
static func draw_figure(on: CanvasItem, at: Vector2, text: String, letters: int, color: Color, lifted := false) -> void:
	if lifted and color.get_luminance() >= 0.3:
		on.draw_string_outline(figure_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, figure_outline(letters) * 2, Color(FIGURE_EDGE, FIGURE_EDGE.a * color.a))
	on.draw_string(figure_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, color)


## The name of a page, large and leaning forward.
static func page_title(parent: Node, text: String) -> Label:
	var both := row(parent, 10)
	both.add_child(Slashes.new(24.0))
	var result := headline(both, text.to_upper(), BIG - 4)
	result.add_theme_font_override("font", title_font)
	return result


## The type for a player's or a team's name in a list or on a card: heavy, narrow capitals, as in the tables.
## A name that ends in dots without room gets smaller letters first.
static func as_name(words: Control, size := TITLE) -> void:
	words.add_theme_font_override("font", head_font)
	words.add_theme_font_size_override("font_size", size)
	if words is Label:
		(words as Label).uppercase = true
	elif words is Button:
		(words as Button).text = (words as Button).text.to_upper()
	if words.get("clip_text") == true and not words.has_meta("fitted"):
		words.set_meta("fitted", true)
		fit_text(words, TINY if look.id == MenuLook.DEFAULT else TINY - 1)


## A player's name that opens something, written like the names in the tables.
static func name_link(parent: Node, text: String, action: Callable, size := TITLE) -> Button:
	var result := link(parent, text, action, size)
	as_name(result, size)
	return result


## Small capitals in the narrow type, for a line of facts that belongs to a heading: a record, a date, a hint.
static func as_tag(words: Label, size := SMALL) -> void:
	as_detail(words, size)
	words.uppercase = true


## The type for the small lines of facts under a name and for quiet hints: the narrow figures, a size up,
## which is calmer and heavier than small body type.
static func as_detail(words: Control, size := BODY) -> void:
	words.add_theme_font_override("font", number_font)
	words.add_theme_font_size_override("font_size", size)


## Small quiet writing is set as detail wherever it is made.
static func _quiet(words: Label, size: int, color: Color) -> Label:
	if size <= SMALL and color == MUTED:
		as_detail(words)
	return words


## A label that ends in dots when there isn't room. The whole text is in its tooltip.
static func short_label(parent: Node, text: String, size := BODY, color := TEXT) -> Label:
	var result := _quiet(label(parent, text, size, color), size, color)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	result.clip_text = true
	result.tooltip_text = text
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	return result


## A label that breaks long text into lines instead of growing wider.
static func paragraph(parent: Node, text: String, size := BODY, color := TEXT) -> Label:
	var result := _quiet(label(parent, text, size, color), size, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result


## A small heading above a value, side by side with others.
static func fact(parent: Node, title: String, value: String, color := TEXT, size := HEADING) -> Label:
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", -3)
	parent.add_child(both)
	caption(both, title)
	var result := headline(both, value, size, color)
	# Words among the figures are capitals, like the names beside the figures of a table.
	result.uppercase = not is_figure(value)
	return result


## The small quiet words above or beside a value.
static func caption(parent: Node, text: String, color := MUTED) -> Label:
	var result := label(parent, text.to_upper(), TINY, color)
	result.add_theme_font_override("font", caption_font)
	return result


static func button(parent: Node, text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.pressed.connect(action)
	parent.add_child(result)
	return result


## The button for the thing the GM most likely wants to do next.
static func main_button(parent: Node, text: String, action: Callable) -> Button:
	var result := button(parent, text, action)
	result.theme_type_variation = "MainButton"
	return result


static func icon_button(parent: Node, icon: String, tip: String, action: Callable, kind := "Button") -> Button:
	var result := button(parent, "", action)
	result.icon = Icons.of(icon)
	result.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.tooltip_text = tip
	result.accessibility_name = tip
	result.theme_type_variation = kind
	return result


## Words that open something. They end in dots when there isn't room.
static func link(parent: Node, text: String, action: Callable, size := BODY) -> Button:
	var result := button(parent, text, action)
	result.theme_type_variation = "Link"
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.add_theme_font_size_override("font_size", size)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.clip_text = true
	result.tooltip_text = text
	return result


## A name in the biggest letters that fit, for the pictures at the top of pages.
static func big_name(parent: Node, text: String, action: Callable, size: int, color := Color.WHITE) -> Button:
	var result := link(parent, text.to_upper(), action, size)
	result.tooltip_text = text
	result.add_theme_font_override("font", title_font)
	for state: String in ["font_color", "font_focus_color"]:
		result.add_theme_color_override(state, color)
	result.resized.connect(func() -> void:
		var letters := size
		while letters > TITLE and title_font.get_string_size(result.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > result.size.x:
			letters -= 1
		result.add_theme_font_size_override("font_size", letters))
	return result


## Shows a shorter text on a link while its own doesn't fit.
static func shorten_to(words: Button, short: String) -> Button:
	var long := words.text
	words.resized.connect(func() -> void:
		var wide := words.get_theme_font("font").get_string_size(long, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
		words.text = long if wide <= words.size.x else short)
	return words


## Shows a shorter text on a label while its own doesn't fit, such as "RD" for "RIGHT DEFENSE". With `measured`,
## that text has to fit instead, so that labels that belong together change together.
static func shorten_label(words: Label, short: String, measured := "") -> Label:
	var long := words.text
	var needed := measured if measured != "" else long
	words.resized.connect(func() -> void:
		var wide := words.get_theme_font("font").get_string_size(needed, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x
		words.text = long if wide <= words.size.x else short)
	return words


## Makes the letters of a label or a link smaller while its text doesn't fit, down to `least`. After that it
## ends in dots, if it is made to.
static func fit_text(words: Control, least := SMALL) -> Control:
	var most := words.get_theme_font_size("font_size")
	words.resized.connect(func() -> void:
		var letters := most
		var text := str(words.get("text")).to_upper() if words.get("uppercase") == true else str(words.get("text"))
		while letters > least and words.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > words.size.x:
			letters -= 1
		if letters != words.get_theme_font_size("font_size"):
			words.add_theme_font_size_override("font_size", letters))
	return words


static func option(parent: Node, items: Array, on_selected: Callable) -> OptionButton:
	var result := OptionButton.new()
	for item: String in items:
		result.add_item(item)
	result.item_selected.connect(on_selected)
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(result)
	return result


## A few choices side by side, of which one is on. `on_chosen` gets its place in the list.
static func segments(parent: Node, items: Array, chosen: int, on_chosen: Callable) -> HBoxContainer:
	var bar := row(parent, 2)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var group := ButtonGroup.new()
	for i in items.size():
		# In capitals, like the strip of screens.
		var part := button(bar, str(items[i]).to_upper(), on_chosen.bind(i))
		part.theme_type_variation = "Segment"
		part.tooltip_text = str(items[i])
		part.toggle_mode = true
		part.button_group = group
		part.set_pressed_no_signal(i == chosen)
	return bar


static func row(parent: Node, separation := 12) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	parent.add_child(result)
	return result


static func column(parent: Node, separation := 8) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(result)
	return result


static func spacer(parent: Node) -> Control:
	var result := Control.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result


static func line(parent: Node) -> ColorRect:
	var result := ColorRect.new()
	result.color = LINE
	result.custom_minimum_size = Vector2(1, 1)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result


## A raised box with its own column inside.
static func panel(parent: Node, title := "") -> VBoxContainer:
	var outside := PanelContainer.new()
	outside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(outside)
	var inside := column(outside, 6)
	if title != "":
		panel_title(inside, title)
	return inside


## The heading of a panel. Things added to the row it returns end up on the right.
static func panel_title(parent: Node, title: String) -> HBoxContainer:
	var bar := row(parent, 8)
	bar.add_child(Slashes.new())
	var text := short_label(bar, title.to_upper(), TITLE + 1, TEXT)
	text.add_theme_font_override("font", head_font)
	look.title(bar, text)
	return bar


## A small button at the end of a panel's heading, for the page with more about it.
static func more_button(heading: Node, text: String, action: Callable) -> Button:
	var result := button(heading, text, action)
	result.theme_type_variation = "QuietButton"
	result.icon = Icons.of("open", 14)
	result.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	result.add_theme_font_size_override("font_size", SMALL)
	return result


## Fades something in and slides it into place, unless the player wants less motion.
static func enter(control: Control, from := Vector2(0, 8)) -> void:
	if not motion:
		return
	control.modulate.a = 0.0
	var tween := control.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(control, "modulate:a", 1.0, QUICK)
	if not control.get_parent() is Container:
		var place := control.position
		control.position += from
		tween.tween_property(control, "position", place, QUICK)


## A column that scrolls up and down when it doesn't fit.
static func scroll(parent: Node) -> VBoxContainer:
	var area := ScrollContainer.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.follow_focus = true
	parent.add_child(area)
	return column(area)


static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


## A simple table whose first column is wide. Fill it with fill_table(). StatTable does much more:
## sorting, links, ratings and logos.
static func table(parent: Node, columns: Array[String], first_width := 4) -> Tree:
	var tree := Tree.new()
	tree.columns = columns.size()
	tree.column_titles_visible = true
	tree.hide_root = true
	tree.select_mode = Tree.SELECT_ROW
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in columns.size():
		tree.set_column_title(i, columns[i])
		tree.set_column_expand_ratio(i, first_width if i == 0 else 1)
		tree.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
	parent.add_child(tree)
	return tree


## highlight is the index of a row to pick out, or -1. A row with a single text is a heading.
## `data` can hold something for each row, which on_row_clicked() hands back.
static func fill_table(tree: Tree, rows: Array, highlight := -1, data := []) -> void:
	tree.clear()
	var root := tree.create_item()
	for i in rows.size():
		var item := tree.create_item(root)
		var row_data: Array = rows[i]
		var is_heading := row_data.size() == 1 and tree.columns > 1
		for column_index in row_data.size():
			item.set_text(column_index, str(row_data[column_index]))
			if column_index > 0:
				item.set_text_alignment(column_index, HORIZONTAL_ALIGNMENT_RIGHT)
			if i == highlight:
				item.set_custom_color(column_index, TEAM_MARK)
		for column_index in tree.columns:
			if i % 2 == 1:
				item.set_custom_bg_color(column_index, STRIPE)
			if is_heading:
				item.set_selectable(column_index, false)
		if is_heading:
			item.set_custom_color(0, MUTED)
		if i < data.size():
			item.set_metadata(0, data[i])


## Calls action with the row's data when it is clicked, or chosen with the Enter key.
static func on_row_clicked(tree: Tree, action: Callable) -> void:
	var run := func() -> void:
		var item := tree.get_selected()
		if item and item.get_metadata(0) != null:
			action.call(item.get_metadata(0))
	tree.item_mouse_selected.connect(func(_at: Vector2, mouse_button: int) -> void:
		if mouse_button == MOUSE_BUTTON_LEFT:
			run.call())
	tree.item_activated.connect(run)


## Asks before doing something that can't be undone.
static func confirm(parent: Node, title: String, text: String, yes: String, action: Callable) -> ConfirmationDialog:
	var dialog := ConfirmationDialog.new()
	dialog.confirmed.connect(action)
	dialog.get_cancel_button().text = "Cancel"
	open_dialog(parent, dialog, title, text, yes)
	return dialog


static func tell(parent: Node, title: String, text: String) -> AcceptDialog:
	var dialog := AcceptDialog.new()
	open_dialog(parent, dialog, title, text, "OK")
	return dialog


static func open_dialog(parent: Node, dialog: AcceptDialog, title: String, text: String, yes: String) -> void:
	dialog.title = title
	dialog.dialog_text = text
	dialog.dialog_autowrap = true
	# Without a width, the window would be as tall as the text is with one word per line.
	dialog.get_label().custom_minimum_size.x = 528
	dialog.ok_button_text = yes
	dialog.get_ok_button().theme_type_variation = "MainButton"
	parent.add_child(dialog)
	dim_behind(dialog)
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free())
	dialog.popup_centered(Vector2i(560, 0))


## Darkens the page while a dialog is open.
static func dim_behind(dialog: Window) -> void:
	var shade := ColorRect.new()
	shade.color = Color(BACKGROUND, 0.6)
	shade.top_level = true
	shade.z_index = 40
	dialog.get_parent().add_child(shade)
	shade.size = shade.get_viewport_rect().size
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			shade.queue_free())
	dialog.tree_exiting.connect(shade.queue_free)


static func rating_color(value: int) -> Color:
	return palette.rating_color(value)


static func money(amount: int) -> String:
	return Contracts.money(amount) if amount >= 0 else "-" + Contracts.money(-amount)


static func plural(count: int, word: String) -> String:
	return "%d %s%s" % [count, word, "" if count == 1 else "s"]


## Such as "Wed, Oct 7".
static func date(league: League, day: int, with_year := false) -> String:
	var parts := Time.get_datetime_dict_from_datetime_string(league.date_text(day), true)
	var text := "%s, %s %d" % [
		["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][parts["weekday"]],
		["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][int(parts["month"]) - 1], parts["day"]]
	return text + (", %d" % parts["year"] if with_year else "")