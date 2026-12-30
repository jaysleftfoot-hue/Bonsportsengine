class_name PaperBracket
extends Control
## The playoff bracket as a small drawing for the weekly: one column a round, each series as two lines with the
## games won, the winner in heavy type, and rules that lead on to the next round.

const ROW := 15.0
const GAP := 7.0

var _bracket := {}
var _own := ""


static func make(bracket: Dictionary, width: float, own_team := "") -> PaperBracket:
	var drawing := PaperBracket.new()
	drawing._bracket = bracket
	drawing._own = own_team
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawing.custom_minimum_size = Vector2(width, 18.0 + maxi(int(bracket.get("first", 1)), 1) * (ROW * 2.0 + GAP))
	return drawing


func _draw() -> void:
	var rounds: Array = _bracket.get("rounds", [])
	if rounds.is_empty():
		return
	var plain := PaperLook.font("agate")
	var heavy := PaperLook.font("bold")
	var wide := size.x / rounds.size()
	var first := maxi(int(_bracket.get("first", 1)), 1)
	var slot := ROW * 2.0 + GAP
	for index in rounds.size():
		var left := index * wide
		var title := str(rounds[index]["name"])
		draw_string(plain, Vector2(left, 11), {"Conference finals": "Conf. finals", "Quarterfinals": "Quarters", "Semifinals": "Semis"}.get(title, title).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, wide - 4, 10, PaperLook.SOFT)
		var count := maxi(first >> index, 1)
		var list: Array = rounds[index]["series"]
		for place in count:
			# Each series sits halfway between the two that feed it.
			var middle := 18.0 + (place + 0.5) * slot * (float(first) / count)
			var top := middle - ROW
			draw_rect(Rect2(left, top, wide - 10, ROW * 2.0), PaperLook.INK, false, 1.0)
			draw_line(Vector2(left, middle), Vector2(left + wide - 10, middle), Color(PaperLook.INK, 0.35), 1.0)
			if index + 1 < rounds.size():
				draw_line(Vector2(left + wide - 10, middle), Vector2(left + wide, middle), PaperLook.INK, 1.0)
			if index > 0:
				var reach := slot * (float(first) / count) / 4.0
				draw_line(Vector2(left, middle - reach), Vector2(left, middle + reach), PaperLook.INK, 1.0)
			if place >= list.size():
				continue
			var series: Dictionary = list[place]
			for side in 2:
				var id := str(series["high" if side == 0 else "low"])
				if id == "":
					draw_string(plain, Vector2(left + 4, top + ROW * side + 11.5), "bye", HORIZONTAL_ALIGNMENT_LEFT, wide - 30, 10, PaperLook.SOFT)
					continue
				var won := bool(series["over"]) and str(series["winner"]) == id
				var font := heavy if won or id == _own else plain
				var color := PaperLook.INK if won or not bool(series["over"]) else PaperLook.SOFT
				draw_string(font, Vector2(left + 4, top + ROW * side + 11.5), id, HORIZONTAL_ALIGNMENT_LEFT, wide - 30, 11, color)
				if not bool(series["bye"]):
					draw_string(font, Vector2(left + wide - 24, top + ROW * side + 11.5), str(int(series["wins"][side])), HORIZONTAL_ALIGNMENT_LEFT, 12, 11, color)
