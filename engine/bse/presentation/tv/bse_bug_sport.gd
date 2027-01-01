class_name BseBugSport
extends RefCounted
## What a sport brings to the TV graphics that all of them share: its words, its trophy, its alerts and, if it needs one,
## a small panel of its own that hangs on every design. A game makes one class that extends this.

# --- Words and numbers ---

## The number next to the score: its name, how the square tiles write it (with the number), and the longest form.
## Empty if the sport shows nothing but the points.
var stat_name := "FOULS"
var stat_tile := "FOULS %d"
var stat_long := "TEAM FOULS"
## The word for a score that is celebrated, and for how many seconds.
var word := "SCORE"
var goal_time := 2.4
## Whether the word marches out from the clock three times on the leaning wings. Only for words of four letters.
var is_marching := false
## How many timeouts a team can have, for the bars. 0 draws the wins of the series in their place where there is room.
var most_timeouts := 0
## Whether the playoff graphics only ever speak of the series, and never of the round in its place.
var is_all_series := false

# --- Tabs ---

## Whether the alerts need long tabs, how much lighter the upper edge of a tab is, and whether the one for both teams
## takes the place of the others where there is only one.
var has_long_tabs := false
var tab_light := 0.12
var is_middle_alone := false
## Whether a long word over the scoring team, with its letters moving apart, stops where its plate ends.
var keeps_words_in := false
## Shorter words for when both teams have an alert and there is one tab.
var shorter := {}

# --- The panel ---

## Its size, or nothing if the sport has none. A sport with a panel has no tabs, as both hang in the same place.
var panel := Vector2.ZERO


func new_state() -> BseBugState:
	return BseBugState.new()


## What to celebrate when a side's score has gone up, or "" for nothing.
func cheer(now: BseBugState, _before: BseBugState, _side: int) -> String:
	return now.big


## The alert for a side, or "". Side -1 is for both teams.
func alert(_bug: BseScorebug, _side: int, _short := false) -> String:
	return ""


## How the tab for both teams looks: "alert" (amber), "calm" (dark) or "hurry" (red).
func mood(_state: BseBugState) -> String:
	return "alert"


## Whether the line around a round clock turns amber.
func is_tense(_state: BseBugState) -> bool:
	return false


## The celebrated word as a design writes it: "pill", "ribbon", "stack" or any other.
func shout(said: String, design: String, _team: Object) -> String:
	return said.to_lower() + "!" if design == "pill" else said


## The small number in front of a team's short name, or "".
func rank(_bug: BseScorebug, _side: int) -> String:
	return ""


func has_panel(state: BseBugState) -> bool:
	return panel.x > 0.0 and not state.finished


## Paints the panel into an area of its size. `behind` is the color it lies on, `ink` is for writing on it.
func paint_panel(_bug: BseScorebug, _area: Rect2, _behind: Color, _ink: Color, _accent: Color) -> void:
	pass


## Whether any of the teams has played yet.
func has_records(_teams: Array) -> bool:
	return true


# --- Pictures and letters ---

## Whether things may slide and sweep.
func motion() -> bool:
	return true


## A team's crest, about 128 pixels wide.
func crest(_team: Object) -> Texture2D:
	return null


## The font the letters of the networks' logos come from.
func logo_font() -> Font:
	return BseScorebug.face("tall")


## The trophy of the playoffs in one color, as SVG in a square of 32.
func trophy(color: String) -> String:
	return "<path d='M9 3h14v3h5v4c0 4-2.500 6.500-6 7-1 1.800-2.300 3-4 3.500V25h4v4H10v-4h4v-4.500c-1.700-.5-3-1.700-4-3.500-3.500-.5-6-3-6-7V6h5zM6.500 8.500V10c0 2 .9 3.400 2.500 4V8.500zM25.500 8.500H23V14c1.600-.6 2.500-2 2.500-4z' fill='%s' fill-rule='evenodd'/>" % color


## A network's own picture from a file, or null.
func load_picture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func picture_types() -> Array[String]:
	return ["png", "svg", "webp", "jpg"]
