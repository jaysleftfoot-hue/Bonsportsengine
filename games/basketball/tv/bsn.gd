extends Scorebug
## What the four graphics for the national playoffs of BonSportsNetwork have in common: midnight blue, cut corners, thin metal lines that go
## from silver to gold as the playoffs go on, the Golden Ladder, and the round.

const SILVER := Color("d6dfec")
## How far a tab hangs below the graphic.
const TAB := 22.0


## The frame: dark blue glass with a line of metal around it.
func frame(area: Rect2, corner: float, metal: Color, thick := 1.5) -> void:
	shadow(area.grow(-3.0), corner, 0.42)
	plate(cut(area, corner, corner, corner, corner), metal.lightened(0.25), metal.darkened(0.35))
	plate(cut(area.grow(-thick), corner - thick * 0.4, corner - thick * 0.4, corner - thick * 0.4, corner - thick * 0.4), main.lightened(0.06), dark)


## A line of metal that fades out at both ends.
func thread(from: Vector2, to: Vector2, metal: Color, thick := 1.0) -> void:
	var middle := from.lerp(to, 0.5)
	stripe(PackedVector2Array([from, middle, to]), PackedColorArray([Color(metal, 0.0), metal, Color(metal, 0.0)]), thick)


## Light that runs over the graphic after a big basket.
func gleam(shape: PackedVector2Array, metal: Color) -> void:
	if not UiKit.motion or not is_goal():
		return
	var bounds := bounds_of(shape)
	var x := lerpf(bounds.position.x - 60.0, bounds.end.x + 60.0, goal_beat(1.3))
	for i in 3:
		var wide := 34.0 - i * 10.0
		var band := slab(Rect2(x - wide / 2.0, bounds.position.y, wide, bounds.size.y), 16, 16)
		for part in Geometry2D.intersect_polygons(shape, band):
			plate(part, Color(metal.lightened(0.5), 0.16), Color(metal.lightened(0.5), 0.05))


func _joined(parts: Array) -> String:
	return "  •  ".join(parts.filter(func(part: String) -> bool: return part != ""))


func _paint_news(text: String, shown: float) -> void:
	_news_strip(text, shown, Rect2(0, news_top(), 0, 26), dark, ink, accent, "narrow", 17)


## Where the news goes, below everything else.
func news_top() -> float:
	return box.y + GAP + TAB * maxf(tabs_out(), tabs_out(true))
