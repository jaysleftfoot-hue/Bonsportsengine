class_name Ticker
extends Control
## A line of news that runs from right to left without an end.

const SPEED := 62.0
var _news: Array = []
var _starts: Array[float] = []
var _wide := 0.0
var _at := 0.0


static func make(parent: Node, place: Rect2, news: Array) -> Ticker:
	var ticker := Ticker.new()
	ticker._news = news
	ticker.clip_contents = true
	ticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(ticker)
	ticker.position = place.position
	ticker.size = place.size
	return ticker


# By the clock, so it goes on where it was when another page opens.
func _process(_delta: float) -> void:
	_at = Time.get_ticks_msec() / 1000.0 * SPEED
	queue_redraw()


func _draw() -> void:
	var look := Look.worn()
	if _starts.is_empty():
		for one: String in _news:
			_starts.append(_wide)
			_wide += look.width_of(one, look.head, 18) + 46.0
	if _wide <= 0.0:
		return
	var from := -fmod(_at, _wide)
	while from < size.x:
		for i in _news.size():
			var x := from + _starts[i]
			var next := from + (_starts[i + 1] if i + 1 < _news.size() else _wide)
			if next > 0.0 and x < size.x:
				look.say(self, Rect2(x, 0, 4000, size.y), _news[i], look.head, 18, look.mark)
				draw_circle(Vector2(next - 23, size.y / 2.0), 2.5, look.ink, true, -1, true)
		from += _wide
