class_name PlayPanel
extends Canvas
## After a play: both plays that were called, drawn small side by side, the offense's and the defense's, and what came of it below.

const BIG := Vector2(500, 212)
const DARK := Color(0.035, 0.045, 0.065, 0.96)
## How long after the whistle it comes up, and how fast.
const WAITS := 0.7
const COMES := 5.0

var _left := 0.0
var _up := false


static func make(on: Control, its_look: Look) -> PlayPanel:
	var made := PlayPanel.new()
	made.look = its_look
	made.size = BIG
	made.position = Vector2(1280 - 24 - BIG.x, 720 - 20 - BIG.y)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.modulate.a = 0.0
	made.visible = false
	on.add_child(made)
	return made


## ours and theirs: { club, play, formation } and { club, call }. result: what came of it. good: for the offense.
func put(ours: Dictionary, theirs: Dictionary, result: String, good: bool) -> void:
	wipe()
	_left = WAITS
	_up = true
	var half := (BIG.x - 30.0) / 2.0
	paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(Vector2.ZERO, BIG), DARK)
		for k in 2:
			var its: Dictionary = ours if k == 0 else theirs
			var x := 10.0 + k * (half + 10.0)
			var color: Color = (its["club"] as Club).primary
			to.draw_rect(Rect2(x, 8, half, 22), Look.dark_enough(color, 4.5))
			to.draw_rect(Rect2(x, 8, 5, 22), (its["club"] as Club).secondary)
			look.say(to, Rect2(x + 12, 8, half - 18, 22), (its["club"] as Club).city.to_upper(), look.strong, 14, Color.WHITE)
			look.say(to, Rect2(x + 12, 8, half - 18, 22), "OFFENSE" if k == 0 else "DEFENSE", look.label, 13, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
			var place := Rect2(x, 32, half, 112)
			if k == 0:
				BookPages.diagram(to, place, its["play"], its["formation"])
			else:
				DefensePages.diagram(to, place, its["call"], true)
			look.say(to, Rect2(x + 2, 146, half - 4, 24), its["play"] if k == 0 else its["call"], look.strong, 17, Color.WHITE)
		to.draw_rect(Rect2(0, 174, BIG.x, 38), Color(1, 1, 1, 0.07))
		to.draw_rect(Rect2(0, 174, 5, 38), Look.GOOD if good else Look.BAD)
		look.say(to, Rect2(16, 174, BIG.x - 30, 38), result, look.strong, 19, Color.WHITE))


func take_off() -> void:
	_up = false
	_left = 0.0


func advance(delta: float, rate: float) -> void:
	_left -= delta * rate
	modulate.a = move_toward(modulate.a, 1.0 if _up and _left <= 0.0 else 0.0, delta * COMES)
	visible = modulate.a > 0.01
