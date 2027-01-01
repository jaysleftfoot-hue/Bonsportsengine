class_name PaperPages
extends RefCounted
## The newspaper of this game: its front page, the big board of the next draft, a mock draft of the first round, and all the news as a list.

const PARTS: Array[String] = ["Front page", "Big board", "Mock draft", "All news"]


static func open(on: Canvas) -> void:
	var all := Shared._space(on)
	var at: int = clampi(on.app.get_meta("paper", 0), 0, 3)
	on.tabs(Rect2(all.position, Vector2(680, 32)), PARTS, at, func(i: int) -> void:
		on.app.set_meta("paper", i)
		on.app.again())
	all = all.grow_side(SIDE_TOP, -40)
	if at == 0:
		FrontPage.open(on, all)
	elif at == 3:
		Office.news(on, all)
	else:
		draft(on, all, at == 2)


static func draft(on: Canvas, all: Rect2, is_mock: bool) -> void:
	var look := on.look
	var w := on.world
	var ranked := PaperBoard.board(w)
	if ranked.is_empty():
		SectionFront.picture(on, Rect2(all.position, Vector2(420, all.size.y)), {"words": "See you next year.", "club": w.user, "pose": 2}, "The draft is over")
		on.paint(func(to: Canvas) -> void:
			var room := look.panel(to, all.grow_individual(-430, 0, 0, 0), "%d draft" % w.year)
			look.tell(to, room, "Every pick has been made. Next year's players are on the board once the new season starts.", 18, look.ink))
		return
	var space := Shared._space(on)
	var side := on.sheet(Rect2(all.end.x - 370, space.position.y, 370, space.size.y))
	FrontPage.draft(on, Rect2(all.position, Vector2(all.size.x - 382, all.size.y)), is_mock, ranked, side)
