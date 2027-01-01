class_name BseFrontPage
extends RefCounted
## Lays out the front page of a newspaper. A game gives the words and the numbers, and the style says which of the six plans
## the page follows, so that no two papers look alike. What is on the page:
## strip [left, middle, right], headline, subhead, paragraphs, caption, photo (a Callable that gets the parent and a size),
## score { columns, rows }, boxes [{ title, columns, rows }], briefs [[when, words]], briefs_title.

var press: BseNewsprint
var page := {}
## Gets what belongs to a line that is clicked.
var chosen := Callable()
var wide := 1120.0


static func make(parent: Node, new_press: BseNewsprint, new_page: Dictionary, width: float, on_chosen := Callable()) -> BseFrontPage:
	var front := BseFrontPage.new()
	front.press = new_press
	front.page = new_page
	front.chosen = on_chosen
	front.wide = width - 56.0
	var sheet := new_press.sheet(parent)
	sheet.get_parent().custom_minimum_size.x = width
	front.masthead(sheet)
	match str(new_press.style.get("plan", "broadsheet")):
		"tabloid": front._tabloid(sheet)
		"campus": front._campus(sheet)
		"letter": front._letter(sheet)
		"poster": front._poster(sheet)
		"evening": front._evening(sheet)
		_: front._broadsheet(sheet)
	return front


## The name of the paper. `part` is the name of another page than the front page.
func masthead(sheet: VBoxContainer, part := "") -> void:
	var style := press.style
	var name := str(style.get("name", "")) + (": " + part if part != "" else "")
	var size := roundi(float(style.get("mast_size", 60)) * (0.62 if part != "" else 1.0))
	var strip: Array = page.get("strip", ["", "", ""])
	match str(style.get("plan", "")):
		"tabloid", "campus", "poster":
			var band := PanelContainer.new()
			band.mouse_filter = Control.MOUSE_FILTER_IGNORE
			band.add_theme_stylebox_override("panel", press.filled(press.ink if style["plan"] == "poster" else press.spot, 18, 4 if part == "" else 2))
			sheet.add_child(band)
			var row := press.row(band, 20)
			press.words(row, name.to_upper() if style.get("caps", false) else name, "mast", size, press.paper.lerp(Color.WHITE, 0.6))
			var side := press.column(row, 0)
			side.alignment = BoxContainer.ALIGNMENT_CENTER
			for i in 3 if part == "" else 1:
				press.words(side, str([style.get("motto", ""), strip[1], "%s   %s" % [strip[0], strip[2]]][i]), "small", 15, Color(1, 1, 1, 0.9)).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			if style["plan"] == "poster":
				press.rule(sheet, 4, press.spot)
		"letter":
			press.words(sheet, name, "mast", size, press.spot).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			press.rule(sheet, 2, press.spot)
			_strip(sheet, [style.get("motto", ""), strip[1], strip[2]])
			press.rule(sheet, 1)
		_:
			if part == "":
				_strip(sheet, [strip[0], style.get("motto", ""), strip[2]])
			press.rule(sheet, 1)
			press.words(sheet, name, "mast", size).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			press.rule(sheet, 2)
			_strip(sheet, ["", strip[1], ""])
			press.rule(sheet, 1)


func _strip(parent: Node, texts: Array) -> void:
	var row := press.row(parent)
	for i in 3:
		var label := press.words(row, str(texts[i]), "small", 14, press.soft)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]


# The parts of a page

func _photo(parent: Node, width: float, tall: float) -> void:
	if page.has("photo"):
		(page["photo"] as Callable).call(parent, Vector2(width, tall), press)
		if str(page.get("caption", "")) != "":
			press.wrapped(parent, page["caption"], "small", 14, press.soft)


func _subhead(parent: Node, size := 19) -> Label:
	return press.wrapped(parent, str(page.get("subhead", "")), "text", size, press.soft)


func _text(parent: Node, from := 0.0, to := 1.0, size := 16) -> void:
	var all: Array = page.get("paragraphs", [])
	var whole := 0.0
	for one: String in all:
		whole += one.length()
	var so_far := 0.0
	for one: String in all:
		var middle := (so_far + one.length() * 0.5) / maxf(whole, 1.0)
		so_far += one.length()
		if middle >= from and middle < to:
			press.paragraph(parent, one, size)


func _score(parent: Node) -> void:
	if page.has("score"):
		_box(parent, page["score"])


func _box(parent: Node, box: Dictionary) -> void:
	if str(box.get("title", "")) != "":
		press.section(parent, box["title"])
	var table := press.table(parent, box["columns"], box["rows"])
	if chosen.is_valid():
		table.chosen.connect(chosen)


func _boxes(parent: Node, from := 0, many := 9) -> void:
	for box: Dictionary in (page.get("boxes", []) as Array).slice(from, from + many):
		_box(parent, box)


func _briefs(parent: Node, many := 7) -> void:
	var briefs: Array = page.get("briefs", [])
	if briefs.is_empty():
		return
	press.section(parent, str(page.get("briefs_title", "In brief")))
	for brief: Array in briefs.slice(0, many):
		press.wrapped(parent, str(brief[1]), "text", 15)
		press.words(parent, str(brief[0]), "small", 13, press.soft)


# The six plans

## An old morning paper: short news left, the story under its picture in the middle, tables right.
func _broadsheet(sheet: VBoxContainer) -> void:
	press.headline(sheet, page["headline"]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subhead(sheet).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	press.rule(sheet)
	var body := press.row(sheet, 15)
	_briefs(press.column(body, 5, wide * 0.20))
	press.divider(body)
	var middle := press.column(body, 7)
	_photo(middle, wide * 0.5, 300)
	var two := press.row(middle, 15)
	_text(press.column(two), 0.0, 0.5)
	press.divider(two)
	_text(press.column(two), 0.5, 1.1)
	var below := press.row(middle, 18)
	_boxes(press.column(below), 1, 1)
	_boxes(press.column(below), 3, 1)
	press.divider(body)
	var right := press.column(body, 6, wide * 0.25)
	_score(right)
	_boxes(right, 0, 1)
	_boxes(right, 2, 1)


## Loud: a big picture with the headline under it, everything else beside and below.
func _tabloid(sheet: VBoxContainer) -> void:
	press.headline(sheet, page["headline"], 1.0)
	var top := press.row(sheet, 20)
	var left := press.column(top, 6, wide * 0.56)
	_photo(left, wide * 0.56, 340)
	var right := press.column(top, 9)
	_score(right)
	_subhead(right, 21)
	_text(right)
	press.rule(sheet, 2)
	var below := press.row(sheet, 20)
	for box: Dictionary in page.get("boxes", []):
		_box(press.column(below, 5), box)
	_briefs(press.column(below, 4), 5)


## A school paper: the story left with its picture beside it, tables in a column on the right.
func _campus(sheet: VBoxContainer) -> void:
	var body := press.row(sheet, 18)
	var left := press.column(body, 8, wide * 0.70)
	press.headline(left, page["headline"])
	_subhead(left)
	press.rule(left, 3, press.spot)
	var story := press.row(left, 16)
	_text(press.column(story, 8))
	var beside := press.column(story, 6, wide * 0.36)
	_photo(beside, wide * 0.36, 300)
	_score(beside)
	_briefs(left, 4)
	press.divider(body)
	_boxes(press.column(body, 7))


## A friendly weekly: picture and tables left, the story in two columns under a quiet headline.
func _letter(sheet: VBoxContainer) -> void:
	var body := press.row(sheet, 20)
	var left := press.column(body, 7, wide * 0.33)
	_photo(left, wide * 0.33, 320)
	_score(left)
	_boxes(left, 0, 1)
	var right := press.column(body, 8)
	press.headline(right, page["headline"])
	_subhead(right)
	var two := press.row(right, 18)
	_text(press.column(two, 8), 0.0, 0.5)
	_text(press.column(two, 8), 0.5, 1.1)
	var below := press.row(right, 18)
	var news := press.column(below, 4)
	_boxes(news, 1, 1)
	_briefs(news, 4)
	_boxes(press.column(below, 7), 2)


## A tall picture in the middle, the story on one side and the numbers on the other.
func _poster(sheet: VBoxContainer) -> void:
	var body := press.row(sheet, 20)
	var left := press.column(body, 9, wide * 0.29)
	press.headline(left, page["headline"])
	press.rule(left, 4, press.spot)
	_subhead(left, 18)
	_text(left)
	var middle := press.column(body, 6)
	_photo(middle, wide * 0.39, 470)
	_score(middle)
	var right := press.column(body, 7, wide * 0.27)
	_boxes(right, 0, 2)
	press.rule(sheet, 2)
	var below := press.row(sheet, 20)
	_briefs(press.column(below, 4), 4)
	for box: Dictionary in (page.get("boxes", []) as Array).slice(2):
		_box(press.column(below, 5), box)


## An evening paper: a headline across, the picture far left, the story in the middle and the news at the end.
func _evening(sheet: VBoxContainer) -> void:
	press.headline(sheet, page["headline"])
	press.rule(sheet)
	var body := press.row(sheet, 16)
	var left := press.column(body, 7, wide * 0.38)
	_photo(left, wide * 0.38, 310)
	_score(left)
	_boxes(left, 0, 1)
	press.divider(body)
	var middle := press.column(body, 9)
	_subhead(middle, 21)
	_text(middle, 0.0, 1.1, 17)
	_boxes(middle, 1, 1)
	press.divider(body)
	var right := press.column(body, 5, wide * 0.25)
	_boxes(right, 2)
	_briefs(right, 5)
