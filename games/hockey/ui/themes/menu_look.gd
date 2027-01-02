class_name MenuLook
extends RefCounted
## What a menu theme can change besides colors: fonts, the shapes of panels, buttons and bars, the backdrop
## and small movements. This class itself is the game's usual look, in which every function leaves the
## drawing to whoever asks. A theme is a folder in assets/hockey/pro/themes with
##   theme.json    its colors, as in ui/theme.json, and "_look": its name, fonts and what kind of theme it is
##   look.gd       a script that extends MenuLook, for the shapes
##   backdrop.webp the picture behind the pages, made by tools/make_theme_art.gd
##   fonts/        its fonts, each with its licence
## To leave a theme out of a version of the game, delete its folder. Themes with "roblox": false are for fans of
## one real club and must not go into the Roblox version: `for_roblox()` lists the ones that may.

const FOLDER := "res://assets/hockey/pro/themes/"
const DEFAULT := "default"
## In the order Settings shows them.
const ORDER: Array[String] = [DEFAULT, "future", "vintage", "cartoon", "tampa", "chicago"]

var id := DEFAULT
## What the theme file says in "_look".
var info := {}
## How far bars and plates lean forward, sideways per unit of height.
var slant := 0.24
var figure_scale := 0.84
## The corners of plain boxes.
var corner := 2


## The themes that are in this version of the game.
static func ids() -> Array[String]:
	return ORDER.filter(func(name: String) -> bool: return name == DEFAULT or ResourceLoader.exists(FOLDER + name + "/look.gd"))


static func for_roblox() -> Array[String]:
	return ids().filter(func(name: String) -> bool: return bool(about(name).get("roblox", true)))


## What a theme's file says about it: { title, about, roblox, primary, secondary, fonts }.
static func about(name: String) -> Dictionary:
	if name == DEFAULT:
		return {"id": DEFAULT, "title": "Bon Sports", "about": "The game's own look: a dark arena in your team's colors.", "roblox": true}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(colors_path(name)))
	return data.get("_look", {}) if data is Dictionary else {}


## The colors of a theme. The usual look has them in ui/theme.json.
static func colors_path(name: String) -> String:
	return Palette.DEFAULT_PATH if name == DEFAULT else FOLDER + name + "/theme.json"


static func of(name: String) -> MenuLook:
	var look: MenuLook = null
	if name != DEFAULT and name in ids():
		look = (load(FOLDER + name + "/look.gd") as GDScript).new()
	else:
		look = MenuLook.new()
		name = DEFAULT
	look.id = name
	look.info = about(name)
	return look


## A theme for the fans of one club has that club's colors, whoever the user manages.
func fan_colors() -> Array[Color]:
	var colors: Array[Color] = []
	if info.has("primary"):
		colors.assign([Color(str(info["primary"])), Color(str(info["secondary"]))])
	return colors


## { file, axes, air } for a use such as "heading", or an empty one for the game's own font.
func font(use: String) -> Dictionary:
	return (info.get("fonts", {}) as Dictionary).get(use, {})


func file(name: String) -> String:
	return FOLDER + id + "/" + name


# What follows returns false where the usual drawing is wanted.

## Changes the finished theme. `reshape` helps.
func dress(_theme: Theme) -> void:
	pass


## The sheet that panels lie on.
func sheet(_canvas: RID, _area: Rect2, _sheet: Sheet) -> bool:
	return false


## A solid rectangle of something that draws itself: "row", "lit", "header", "arrow", "track", "knob", "tag", "strip" or "game".
func plate(_on: CanvasItem, _area: Rect2, _color: Color, _kind: String) -> bool:
	return false


## Something round the edge of a finished picture: "hero", "tile", "card" or "table".
func frame(_on: CanvasItem, _area: Rect2, _kind: String) -> void:
	pass


## The small mark in front of a heading, in a square of this height.
func mark(_on: CanvasItem, _tall: float) -> bool:
	return false


## Called when a panel's heading is made, to draw behind it or to change the words.
func title(_bar: HBoxContainer, _words: Label) -> void:
	pass


## A bar that is filled for `share`, from 0 to 1.
func bar(_on: CanvasItem, _area: Rect2, _share: float, _tint: Color) -> bool:
	return false


## The gauge round a rating.
func dial(_on: CanvasItem, _middle: Vector2, _radius: float, _share: float, _color: Color) -> bool:
	return false


## The office's top bar. The team's name ends at `end`.
func top_bar(_on: Control, _end: float) -> bool:
	return false


## What the strip of screens lies on, or null.
func nav_strip() -> StyleBox:
	return null


## Shader code for the backdrop, which shows backdrop.webp: "vec3 color" is the picture so far, `TIME` runs and
## `lively` is 0 when the player wants less motion.
func backdrop_code() -> String:
	return ""


## Shader code that goes over the picture at the top of a page. See TeamHero.
func hero_code() -> String:
	return ""


## How a page comes in: { from, time, ease }.
func entrance() -> Dictionary:
	return {"from": Vector2(0, 12), "time": UiKit.QUICK, "trans": Tween.TRANS_CUBIC}


# Helpers for the themes.

const BUTTONS: Array[String] = ["Button", "OptionButton", "MenuButton", "MainButton", "GoButton", "DangerButton", "BarButton", "QuietButton", "Segment", "NavButton", "NavTight"]
const STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]


## Gives every button a new shape and keeps its color and its room. `make` takes the kind, the state and the color,
## and returns a StyleBox or null.
func reshape(theme: Theme, make: Callable) -> void:
	for type in BUTTONS:
		for state in STATES:
			var old := theme.get_stylebox(state, type) as StyleBoxFlat
			if old == null:
				continue
			var fresh: StyleBox = make.call(type, state, old.border_color if state == "focus" else old.bg_color)
			if fresh:
				swap(theme, state, type, fresh)


## Makes the words on every button readable on the box it has now.
func ink_buttons(theme: Theme) -> void:
	for type in BUTTONS:
		for pair: Array in [["normal", "font_color"], ["normal", "font_focus_color"], ["hover", "font_hover_color"], ["pressed", "font_pressed_color"], ["hover_pressed", "font_hover_pressed_color"]]:
			var box := theme.get_stylebox(pair[0], type)
			if box is LookBox or box is StyleBoxFlat:
				var fill: Color = (box as LookBox).fill if box is LookBox else (box as StyleBoxFlat).bg_color
				var behind := (UiKit.TEAM_BAR if type == "BarButton" else UiKit.PANEL).lerp(Color(fill, 1.0), fill.a)
				theme.set_color(pair[1], type, Palette.readable(theme.get_color(pair[1], type), behind))


func swap(theme: Theme, state: String, type: String, fresh: StyleBox) -> void:
	var old := theme.get_stylebox(state, type)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		fresh.set_content_margin(side, old.get_margin(side))
	theme.set_stylebox(state, type, fresh)


## Draws behind a heading, again whenever the words get their room.
static func behind(bar: Control, words: Label, paint: Callable) -> void:
	bar.draw.connect(paint)
	words.resized.connect(bar.queue_redraw)


## The part of a panel behind its heading, out to the panel's edges, as wide as the words and `more`.
static func band(bar: Control, words: Label, more := 0.0) -> Rect2:
	var wide := words.position.x + minf(words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x, words.size.x)
	var out := Vector2.ZERO
	var panel := bar.get_parent().get_parent() as PanelContainer if bar.get_parent() else null
	if panel and bar.get_index() == 0:
		var box := panel.get_theme_stylebox("panel")
		if box is Sheet:
			out = Vector2(box.content_margin_left, box.content_margin_top)
	return Rect2(-out, Vector2(wide + more, bar.size.y) + out)


## A bar that leans, with the lean on one or both ends.
static func leaning(area: Rect2, lean: float, left := true) -> PackedVector2Array:
	return PackedVector2Array([area.position + Vector2(lean if left else 0.0, 0), Vector2(area.end.x, area.position.y), Vector2(area.end.x - lean, area.end.y), Vector2(area.position.x, area.end.y)])


static func rounded(color: Color, corners: int, line := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(corners)
	box.border_color = line
	box.set_border_width_all(width)
	return box
