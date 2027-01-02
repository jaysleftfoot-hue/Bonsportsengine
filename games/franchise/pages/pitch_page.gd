class_name PitchPage
extends RefCounted
## How a pitcher throws, moving, with the choices of a creator for those of the user's own team.

static func show(on: Canvas, man: Man) -> void:
	PitchStyle.settle(man)
	var look := on.look
	var club := man.club
	var mine := club != null and club == on.world.user
	var given := man.delivery
	var stage := StancePage.Stage.new()
	on.add_child(stage)
	stage.position = Vector2(24, 112)
	stage.size = Vector2(560, 492)
	stage.set_up(man, club if club else on.world.user, on.world.college, true)
	Press.make(on, Rect2(40, 556, 168, 36), "Turn him", func() -> void: stage.turn()).tooltip_text = "From the plate, from the side, from behind"
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(596, 112, 660, 492), "Delivery", man.full())
		look.say(to, Rect2(room.position + Vector2(0, -2), Vector2(room.size.x, 28)), PitchStyle.words(man.delivery), look.strong, 19, look.ink)
		var all := PitchStyle.about(man.delivery)
		for row in PitchStyle.CHOICES.size():
			var title: String = PitchStyle.CHOICES[row][0]
			look.say(to, Rect2(612, 196.0 + row * 48.0, 110, 34), title, look.label, 19, look.quiet)
			if not mine:
				look.say(to, Rect2(772, 196.0 + row * 48.0, 460, 34), all[title], look.strong, 19, look.ink))
	if not mine:
		return
	var rows: Array = []
	var change := func(word: String) -> void:
		man.delivery = word
		stage.wears(word)
		for row in rows.size():
			for i in (rows[row] as Array).size():
				var one: Press = rows[row][i]
				one.lit = i == PitchStyle.chosen(word, row)
				one.queue_redraw()
		on.queue_redraw()
	for row in PitchStyle.CHOICES.size():
		rows.append(on.tabs(Rect2(726, 196.0 + row * 48.0, 514, 34), PitchStyle.CHOICES[row][1].map(func(one: Array) -> String: return one[0]), PitchStyle.chosen(man.delivery, row), func(i: int) -> void:
			change.call(PitchStyle.with(man.delivery, row, i))))
	Press.make(on, Rect2(612, 548, 300, 44), "Random delivery", func() -> void:
		change.call(PitchStyle.make(randi(), man.height, man.place == "RP")), "main")
	Press.make(on, Rect2(924, 548, 316, 44), "Back to how he was", func() -> void: change.call(given))
