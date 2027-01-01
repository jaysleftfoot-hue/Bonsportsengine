class_name Football
extends RefCounted
## The football pages, and the frame around them: a silver strip of tabs on top, scores running along the bottom.

## Where everybody stands on the depth chart: column and row. The pictures of the players were taken with the same places, by
## prototypes/football/field/depth_pictures.gd, so change both together.
const FORMATIONS := {
	"Offense": {"HB 1": Vector2(3, 2), "FB 1": Vector2(2, 2), "WR 3": Vector2(1, 1), "QB 1": Vector2(3, 1), "WR 2": Vector2(6, 1), "WR 1": Vector2(0, 0), "LT 1": Vector2(1, 0), "LG 1": Vector2(2, 0), "C 1": Vector2(3, 0), "RG 1": Vector2(4, 0), "RT 1": Vector2(5, 0), "TE 1": Vector2(6, 0)},
	"Defense": {"FS 1": Vector2(2, 2), "SS 1": Vector2(4, 2), "LOLB 1": Vector2(1, 1), "MLB 1": Vector2(3, 1), "ROLB 1": Vector2(5, 1), "CB 1": Vector2(0, 0), "LE 1": Vector2(1.5, 0), "DT 1": Vector2(2.5, 0), "DT 2": Vector2(3.5, 0), "RE 1": Vector2(4.5, 0), "CB 2": Vector2(6, 0)},
}
## For each row: where its players' feet are, how high above them the picture starts, and how far below them his name is.
const ROWS: Array = [[500, 130, 22], [336, 112, 19], [177, 84, 13]]
## Which of the four skin tones in the pictures goes with each portrait.
const TONES: Array[int] = [2, 3, 2, 1, 2, 3, 0, 0, 0, 2, 0, 0, 3, 0, 2, 0, 1, 0, 2, 3, 1, 0, 0, 0, 3, 3]


static func frame(on: Canvas) -> void:
	var look: Look = on.look
	var club := on.club
	var app := on.app
	var world := on.world
	var when: String = "Week %d" % world.week if world.phase == "season" else ("Playoffs" if world.phase == "playoffs" else "Summer")
	on.paint(func(to: Canvas) -> void:
		# The black glass bar on top.
		look.shade(to, Rect2(0, 0, 1280, 26), Color("2d3138"), Color("0b0d11"))
		look.shade(to, Rect2(0, 26, 1280, 26), Color("020304"), Color("101318"))
		to.draw_rect(Rect2(0, 51, 1280, 1), Color(1, 1, 1, 0.55))
		look.say(to, Rect2(88, 3, 200, 26), "FRANCHISE MODE", look.head, 18, Color.WHITE)
		look.say(to, Rect2(88, 26, 200, 20), "Season %d – %s" % [world.year, when], look.label, 14, look.quiet)
		look.say(to, Rect2(920, 3, 240, 26), club.full(), look.strong, 16, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(900, 26, 260, 20), "%s – %s" % [club.record(), world.place_text(club).replace(" Conference", "").replace("in the ", "")], look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		# The black glass bar at the bottom.
		look.shade(to, Rect2(0, 690, 1280, 14), Color("3a3f47"), Color("14171c"))
		to.draw_rect(Rect2(0, 704, 1280, 16), Color("07080b"))
		to.draw_rect(Rect2(0, 689, 1280, 1), Color(1, 1, 1, 0.45))
		var x := 24.0
		for one: Array in [["Enter", "Select"], ["Esc", "Back"], ["1–%d" % app.sections.size(), "Menu"], ["Q", ""], ["E", "Page"]]:
			x += look.key_cap(to, Vector2(x, 696), one[0], one[1]) - (12.0 if one[1] == "" else 0.0)
		look.leaning(to, Rect2(436, 690, 700, 30), Color("0a0c10"), Color("0a0c10"), -0.5)
		to.draw_line(Vector2(451, 690), Vector2(436, 720), Color(1, 1, 1, 0.5), 1.5, true)
		to.draw_line(Vector2(1136, 690), Vector2(1121, 720), Color(1, 1, 1, 0.5), 1.5, true)
		look.say(to, Rect2(1144, 690, 116, 30), "BON SPORTS", look.head_tilted, 17, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT))
	var top := world.games.slice(maxi(world.cursor - 16, 0), world.cursor)
	var words: Array = []
	for game: Dictionary in top:
		words.append("%s %d, %s %d" % [game["away"].city, game["away_score"], game["home"].city, game["home_score"]])
	if words.is_empty():
		words = ["The season starts soon", "%s is the first name on every ticket" % club.best().full(), "All 32 teams start even"]
	Ticker.make(on, Rect2(458, 691, 664, 28), words)
	Press.make(on, Rect2(1172, 9, 34, 34), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1216, 9, 34, 34), "Save and leave", app.title, "round", "settings")
	var step := minf(121.0, 640.0 / app.sections.size())
	for i in app.sections.size():
		var tab := Press.make(on, Rect2(292 + i * step, 9, step + 10, 35), app.sections[i][0], func() -> void: app.enter(i), "section")
		tab.lit = i == app.section
	on.sheet(Rect2(0, 0, 90, 70)).paint(func(to: Canvas) -> void: look.badge(to, Rect2(21, 1, 54, 58), club))
	Press.make(on, Rect2(18, 2, 60, 62), "All teams", app.choose_team, "bare").quiet_box = true
	if app.trail.is_empty() and app.names().size() > 1 and app.page >= 0:
		on.tabs(Rect2(88, 60, minf(app.names().size() * 166.0, 812), 34), app.names(), app.page, func(i: int) -> void: app.go(app.section, i))
	elif not app.trail.is_empty():
		Press.make(on, Rect2(88, 60, 110, 34), "Back", app.back)
	if app.section != 0 or not app.trail.is_empty() or world.phase != "season":
		var seen := world.alive_now()
		Press.make(on, Rect2(1032, 60, 148 if seen else 224, 34), Season.button(world), app.play, "main")
		if seen:
			Press.make(on, Rect2(1184, 60, 72, 34), "Watch", app.watch, "main")
		if world.phase in ["season", "playoffs"]:
			Press.make(on, Rect2(912, 60, 114, 34), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")


## Which bar of the menu on the home page stands open. It stays that way until the game is closed.
static var open := 0


static func home(on: Canvas) -> void:
	var look: Look = on.look
	var world := on.world
	var club := on.club
	var app := on.app
	var game := world.next_game(club)
	if world.phase != "season" or game.is_empty():
		Office.summer(on)
		return
	var sides: Array[Club] = [game["away"], game["home"]]
	var shown := Networks.plan(world, game)
	# The big window: the stadium, and two shields.
	var bar := Rect2(88, 62, 736, 38)
	var scene := Rect2(24, 104, 800, 442)
	on.paint(func(to: Canvas) -> void:
		look.shade(to, bar, Color("20242b"), Color("050608"))
		to.draw_rect(Rect2(bar.position, Vector2(bar.size.x, 3)), Look.light_enough(club.primary, 2.0))
		to.draw_rect(Rect2(bar.position + Vector2(0, 4), Vector2(bar.size.x, 1.5)), Look.light_enough(club.secondary, 3.0))
		look.say(to, Rect2(bar.position + Vector2(10, 5), Vector2(500, 32)), "%s – Franchise Year %d" % [club.name.to_upper(), world.history.size() + 1], look.strong, 22, Color.WHITE)
		look.say(to, Rect2(bar.position + Vector2(480, 5), Vector2(246, 32)), world.date_text(game["day"]), look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	var glass := on.sheet(scene)
	glass.clip_contents = true
	var photo := Canvas.new()
	photo.look = look
	photo.size = scene.size
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.add_child(photo)
	photo.paint(func(to: Canvas) -> void:
		to.draw_texture_rect(Person.picture("stands"), Rect2(Vector2.ZERO, scene.size), false))
	Motion.breathe(photo, 1.06, 14.0)
	var front := glass.sheet(Rect2(Vector2.ZERO, scene.size))
	front.paint(func(to: Canvas) -> void:
		var home_color := Look.dark_enough(sides[1].primary, 4.0)
		look.shade(to, Rect2(0, 0, 800, 442), Color(home_color, 0.10), Color(home_color, 0.42))
		look.shade(to, Rect2(0, 230, 800, 212), Color(0, 0, 0, 0), Color(0, 0, 0, 0.94))
		look.shade(to, Rect2(0, 0, 800, 90), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0)))
	for i in 2:
		var one := sides[i]
		var spot := Rect2(72 + i * 356, 22 + i * 62, 292, 272)
		var plate := front.sheet(spot)
		plate.paint(func(to: Canvas) -> void: look.shield(to, Rect2(Vector2.ZERO, spot.size), one))
		Motion.deal(plate, i * 3, Vector2(-70 if i == 0 else 70, 0))
		front.paint(func(to: Canvas) -> void:
			var at := spot.position + Vector2(-14 if i == 0 else 212, 206)
			to.draw_string_outline(look.strong, at + Vector2(0, 24), "(%s)" % one.record(), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 6, Color.BLACK)
			to.draw_string(look.strong, at + Vector2(0, 24), "(%s)" % one.record(), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("ffd21f")))
	front.paint(func(to: Canvas) -> void:
		for step: Array in [[8, Color.BLACK], [0, Color.WHITE]]:
			if step[0] > 0:
				to.draw_string_outline(look.head, Vector2(368, 268), "AT", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, step[0], step[1])
			else:
				to.draw_string(look.head, Vector2(368, 268), "AT", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, step[1])
		FranchiseBug.sign_on(to, world.sport, shown["network"], Vector2(400, 306), 32)
		look.say(to, Rect2(24, 366, 300, 30), "WEEK %d" % (game["day"] / 7 + 1), look.head, 25, Color.WHITE)
		look.say(to, Rect2(24, 394, 300, 28), "REGULAR SEASON", look.strong, 21, Color.WHITE)
		# How good the two are.
		for k in 3:
			var x := 500.0 + k * 92
			look.say(to, Rect2(x, 362, 84, 18), ["Overall", "Offense", "Defense"][k], look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		for i in 2:
			var one := sides[i]
			var y := 380.0 + i * 27
			look.say(to, Rect2(380, y, 116, 25), one.name, look.strong, 15, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
			for k in 3:
				look.overall(to, Rect2(520 + k * 92, y + 2, 44, 22), [one.overall, one.offense, one.defense][k], 16))
	on.sheet(scene).paint(func(to: Canvas) -> void: look.window(to, Rect2(Vector2.ZERO, scene.size)))
	Press.make(on, Rect2(24, 556, 404, 52), Season.button(world), app.play, "main")
	Press.make(on, Rect2(438, 556, 146, 52), "Watch", app.watch, "main")
	Press.make(on, Rect2(594, 556, 230, 52), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "main")
	_season_strip(on, game)
	_bars(on.sheet(Rect2(840, 62, 416, 614)), true)


## Eight weeks of the season, this one lit.
static func _season_strip(on: Canvas, game: Dictionary) -> void:
	var look := on.look
	var world := on.world
	var mine := world.club_games(on.club)
	var next := mine.find(game)
	var from := clampi(next - 2, 0, maxi(mine.size() - 6, 0))
	on.paint(func(to: Canvas) -> void:
		for i in mini(6, mine.size() - from):
			var one := mine[from + i]
			var at_home: bool = one["home"] == on.club
			var other: Club = one["away"] if at_home else one["home"]
			var place := Rect2(24 + i * 134, 618, 130, 58)
			var now := from + i == next
			look.box_strip(to, place)
			if now:
				to.draw_rect(place.grow(-1), look.mark, false, 2.5)
			Emblem.draw(to, other, Rect2(place.position + Vector2(84, 10), Vector2(38, 38)))
			look.say(to, Rect2(place.position + Vector2(10, 5), Vector2(74, 18)), "Week %d" % (one["day"] / 7 + 1), look.label, 13, look.quiet)
			look.say(to, Rect2(place.position + Vector2(10, 21), Vector2(74, 18)), ("vs " if at_home else "at ") + other.id, look.strong, 14, Color.WHITE)
			if one["played"]:
				var won: bool = (one["home_score"] > one["away_score"]) == at_home
				look.say(to, Rect2(place.position + Vector2(10, 38), Vector2(74, 17)), "%s %d-%d" % ["W" if won else "L", maxi(one["home_score"], one["away_score"]), mini(one["home_score"], one["away_score"])], look.strong, 13, Look.GOOD if won else Look.BAD)
			else:
				look.say(to, Rect2(place.position + Vector2(10, 38), Vector2(74, 17)), world.date_text(one["day"]).get_slice(", ", 1), look.label, 13, look.quiet))


## The menu of silver bars. One of them is open and shows its pages, or the stories of the week.
static func _bars(on: Canvas, new := false) -> void:
	var look: Look = on.look
	var app := on.app
	on.wipe()
	var names: Array = ["Top stories", "Team management", "Trades and signings", "League", "Schedule"]
	var tall := 40.0
	var y := 0.0
	var room := on.size.y - tall * names.size() - 6
	on.paint(func(to: Canvas) -> void: to.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.015, 0.018, 0.024, 0.93)))
	for i in names.size():
		var head := Press.make(on, Rect2(0, y, on.size.x, tall - 2), names[i], func() -> void:
			if open != i:
				open = i
				_bars(on), "head")
		head.lit = i == open
		y += tall
		if i != open:
			continue
		var inside := on.sheet(Rect2(0, y, on.size.x, room))
		if i == 0:
			_stories(inside)
		else:
			var pages: Array = app.sections[i][2]
			var high := minf(room / pages.size(), 48.0)
			for k in pages.size():
				Press.make(inside, Rect2(6, 4 + k * high, on.size.x - 12, high - 3), pages[k][0], func() -> void: app.go(i, k), "line")
			# Under a short list, the man of the section.
			var left := Rect2(6, pages.size() * high + 10, on.size.x - 12, room - pages.size() * high - 18)
			if left.size.y > 120:
				SectionFront.picture(inside, left, SectionFront.fact(on.world, pages[0][0]), "")
		if not new:
			Motion.enter(inside, Vector2(0, -16), 0.16)
		y += room
	on.sheet(Rect2(Vector2.ZERO, on.size)).paint(func(to: Canvas) -> void: look.window(to, Rect2(Vector2.ZERO, on.size)))


## The league's best player this week with his picture, and what waits on your desk.
static func _stories(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var app := on.app
	var found := world.leaders("YDS", ["HB"], 1)
	var hero: Man = on.club.best()
	for one in world.clubs:
		if one.best().overall > hero.overall:
			hero = one.best()
	if not found.is_empty():
		hero = found[0]
	var line := "%s is the man to beat this year" % hero.full()
	if not found.is_empty():
		line = "%s can't be tackled, and %s keeps winning" % [hero.last, hero.club.city] if hero.club.share() > 0.5 else "%s runs wild, but %s can't buy a win" % [hero.last, hero.club.city]
	var notes := Shared.desk(world, on.club).slice(0, 4)
	var step := 48.0
	var top := Rect2(6, 6, on.size.x - 12, on.size.y - notes.size() * step - 12)
	var picture := on.sheet(top)
	picture.clip_contents = true
	picture.paint(func(to: Canvas) -> void:
		look.poster(to, top.size, Look.dark_enough(hero.club.primary, 4.5), false)
		Emblem.draw(to, hero.club, Rect2(14, 12, 84, 84)))
	var side := top.size.y * 1.06
	Person.face(picture, hero, Rect2(top.size.x - side - 4, top.size.y - 48 - side, side, side))
	picture.sheet(Rect2(Vector2.ZERO, top.size)).paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(0, top.size.y - 58, top.size.x, 58), Color(0.02, 0.023, 0.03, 0.92))
		look.say(to, Rect2(12, top.size.y - 55, 380, 26), hero.full(), look.strong, 19, look.mark)
		look.say(to, Rect2(12, top.size.y - 29, top.size.x - 24, 24), line, look.strong, 16, Color.WHITE))
	Press.make(on, top, hero.full(), func() -> void: app.card(hero), "bare")
	var y := top.end.y + 4
	for note: Array in notes:
		var place := Rect2(6, y, on.size.x - 12, step - 3)
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(place, look.stripe)
			Look.icon(to, note[2], Rect2(place.position + Vector2(10, 11), Vector2(22, 22)), look.mark)
			look.say(to, Rect2(place.position + Vector2(42, 4), Vector2(place.size.x - 52, 20)), note[0], look.strong, 15, look.ink)
			look.say(to, Rect2(place.position + Vector2(42, 23), Vector2(place.size.x - 52, 18)), note[1], look.label, 13, look.quiet))
		Press.make(on, place, note[0], func() -> void: note[3].call(app), "bare")
		y += step


static func weeks(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var mine := world.club_games(club)
	var first: int = int(world.games[-1]["day"]) / 7 + 1
	var shown := {}
	for row: Array in Networks.season(world, club):
		shown[row[0]["day"]] = row[1]
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(24, 104, 1232, 572), "%s schedule" % club.full(), "%s   %s" % [club.record(), world.place_text(club)])
		var half := ceili(first / 2.0)
		var tall := room.size.y / half
		for number in first:
			var place := Rect2(room.position + Vector2((number / half) * (room.size.x / 2 + 6), (number % half) * tall), Vector2(room.size.x / 2 - 6, tall - 5))
			var found := mine.filter(func(game: Dictionary) -> bool: return game["day"] / 7 == number)
			var now := number + 1 == world.week
			to.draw_rect(place, (Color("eef1f4") if world.college else look.chosen) if now else look.stripe)
			var color := Color("0a0d12") if now else look.ink
			look.say(to, Rect2(place.position + Vector2(14, 0), Vector2(80, place.size.y if found.is_empty() else place.size.y / 2.0 + 2)), "Week %d" % (number + 1), look.label, 15, color.lerp(Color.GRAY, 0.4))
			if found.is_empty():
				look.say(to, Rect2(place.position + Vector2(112, 0), Vector2(200, place.size.y)), "Week off", look.strong, 16, color.lerp(Color.GRAY, 0.4))
				continue
			var game: Dictionary = found[0]
			var home: bool = game["home"] == club
			var other: Club = game["away"] if home else game["home"]
			FranchiseBug.sign_on(to, world.sport, shown[game["day"]], place.position + Vector2(40, place.size.y / 2.0 + 11), 19)
			look.say(to, Rect2(place.position + Vector2(104, 0), Vector2(28, place.size.y)), "vs" if home else "at", look.label, 15, color.lerp(Color.GRAY, 0.4))
			Emblem.draw(to, other, Rect2(place.position + Vector2(134, 3), Vector2.ONE * (place.size.y - 6)))
			look.say(to, Rect2(place.position + Vector2(140 + place.size.y, 0), Vector2(252, place.size.y)), ("#%d " % other.rank if other.rank else "") + other.full() + ("  ·  Title game" if game.has("title") else ""), look.strong, 16, color)
			if game["played"]:
				var won: bool = (game["home_score"] > game["away_score"]) == home
				look.say(to, Rect2(place.position, place.size - Vector2(16, 0)), "%s  %d-%d" % ["W" if won else "L", maxi(game["home_score"], game["away_score"]), mini(game["home_score"], game["away_score"])], look.head, 19, Look.GOOD if won else Look.BAD, HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				look.say(to, Rect2(place.position, place.size - Vector2(16, 0)), "%s   %s" % [world.date_text(game["day"]), other.record()], look.label, 15, color.lerp(Color.GRAY, 0.3), HORIZONTAL_ALIGNMENT_RIGHT))


## The field with everybody where he lines up. Click a man to see who is behind him and to change the order.
static func depth(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var side_name := ["Offense"]
	var spot := ["QB 1"]
	var field := Rect2(24, 104, 838, 572)
	var plates := on.sheet(field)
	var side := on.sheet(Rect2(874, 104, 382, 572))
	var build := [Callable()]
	on.paint(func(to: Canvas) -> void:
		to.draw_texture_rect(Person.picture("depth_%s_field" % side_name[0].to_lower()), field, false, Color(0.72, 0.74, 0.78))
		to.draw_rect(Rect2(field.position, Vector2(field.size.x, 44)), Color(0.02, 0.03, 0.045, 0.82))
		look.say(to, Rect2(field.position + Vector2(300, 6), Vector2(field.size.x - 314, 32)), "Pick a player to see who's behind him", look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	var columns: Array = [["", 0.5, "num", func(man: Man) -> int: return club.depth(spot[0].get_slice(" ", 0)).find(man) + 1], ["Player", 3, "man", func(man: Man) -> Man: return man], ["Overall", 1, "overall", func(man: Man) -> int: return man.overall]]
	build[0] = func() -> void:
		plates.wipe()
		side.wipe()
		var spots: Dictionary = FORMATIONS[side_name[0]]
		for key: String in spots:
			var men := club.depth(key.get_slice(" ", 0))
			if men.size() < int(key.get_slice(" ", 1)):
				continue
			var man: Man = men[int(key.get_slice(" ", 1)) - 1]
			var place: Vector2 = spots[key]
			var row: Array = ROWS[int(place.y)]
			var feet := Vector2(65 + place.x * 118, row[0])
			var plate := Rect2(feet + Vector2(-55, row[2]), Vector2(110, 41))
			var lit: bool = key == spot[0]
			plates.paint(func(to: Canvas) -> void:
				if lit:
					to.draw_set_transform(feet - Vector2(0, 14), 0.0, Vector2(1.0, 0.42))
					to.draw_circle(Vector2.ZERO, 52 - place.y * 7, Color(look.mark, 0.35), true, -1, true)
					to.draw_arc(Vector2.ZERO, 52 - place.y * 7, 0, TAU, 64, look.mark, 4, true)
					to.draw_set_transform(Vector2.ZERO)
				to.draw_rect(plate, Color("eef1f4") if lit else Color(0.03, 0.04, 0.06, 0.88))
				look.say(to, Rect2(plate.position + Vector2(6, 1), Vector2(98, 21)), man.last, look.strong, 15, Color("0a0d12") if lit else look.ink, HORIZONTAL_ALIGNMENT_CENTER)
				look.say(to, Rect2(plate.position + Vector2(8, 21), Vector2(46, 18)), man.place, look.label, 13, Color("394150") if lit else look.quiet)
				if man.weeks_out > 0:
					Look.icon(to, "hurt", Rect2(plate.position + Vector2(54, 23), Vector2(14, 14)), Look.BAD if not lit else Color("d3302a"))
				look.overall(to, Rect2(plate.position + Vector2(73, 22), Vector2(29, 16)), man.overall, 13))
			# His part of the big picture, twice as fine as the page.
			var seen := Rect2(feet - Vector2(59, row[1]), Vector2(118, float(row[1]) + 22)).intersection(Rect2(Vector2.ZERO, field.size))
			var body := Person.make(plates, "depth_%s_%d" % [side_name[0].to_lower(), TONES[man.face % TONES.size()]], club, seen)
			var part := AtlasTexture.new()
			part.atlas = body.texture
			part.region = Rect2(seen.position * 2.0, seen.size * 2.0)
			body.texture = part
			body.show_behind_parent = false
			Press.make(plates, Rect2(seen.position + Vector2(4, 0), Vector2(110, plate.end.y - seen.position.y)), man.full(), func() -> void:
				spot[0] = key
				build[0].call(), "bare")
		plates.tabs(Rect2(8, 6, 260, 32), ["Offense", "Defense"], 0 if side_name[0] == "Offense" else 1, func(i: int) -> void:
			side_name[0] = ["Offense", "Defense"][i]
			spot[0] = ["QB 1", "MLB 1"][i]
			on.queue_redraw()
			build[0].call())
		var place: String = spot[0].get_slice(" ", 0)
		var men := club.depth(place)
		side.paint(func(to: Canvas) -> void: look.panel(to, Rect2(Vector2.ZERO, side.size), Sport.long_name(on.world.sport, place)))
		var table := DataTable.make(side, Rect2(8, 40, 366, 270), columns, men, 48)
		var card := side.sheet(Rect2(0, 366, 382, 206))
		var tell := func(man: Man) -> void:
			card.wipe()
			card.paint(func(to: Canvas) -> void:
				var names := Gridder.main(man.place).filter(func(name: String) -> bool: return man.ratings.has(name))
				look.say(to, Rect2(14, 0, 350, 26), man.full(), look.strong, 16, look.mark)
				for i in names.size():
					var at := Vector2(14 + (i % 2) * 184, 32 + (i / 2) * 42)
					look.say(to, Rect2(at, Vector2(130, 24)), names[i], look.label, 14, look.quiet)
					look.say(to, Rect2(at, Vector2(168, 24)), str(man.ratings[names[i]]), look.strong, 16, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
					Look.bar(to, Rect2(at + Vector2(0, 26), Vector2(168, 6)), man.ratings[names[i]] / 99.0, look.mark))
		table.chosen.connect(tell)
		table.opened.connect(on.app.card)
		var move := func(by: int) -> void:
			var from := table.at
			var to := from + by
			if to < 0 or to >= men.size():
				return
			var kept: Man = men[from]
			men[from] = men[to]
			men[to] = kept
			build[0].call()
		Press.make(side, Rect2(8, 318, 116, 36), "Move up", move.bind(-1))
		Press.make(side, Rect2(130, 318, 122, 36), "Move down", move.bind(1))
		Press.make(side, Rect2(258, 318, 116, 36), "Card", func() -> void: on.app.card(men[table.at]))
		if not men.is_empty():
			table.pick(clampi(int(spot[0].get_slice(" ", 1)) - 1, 0, men.size() - 1))
	build[0].call()


## Choices for the coming game, next to what the other team is good and bad at.
static func plan(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var game := world.next_game(club)
	if world.phase == "playoffs" and world.alive(club):
		for tie: Dictionary in world.bracket[-1] + world.bowls:
			if tie["winner"] == null and club in [tie["a"], tie["b"]]:
				game = {"home": tie["a"], "away": tie["b"], "day": world.today}
	if game.is_empty():
		on.paint(func(to: Canvas) -> void: look.say(to, Shared._space(on), "No game to plan for right now.", look.strong, 20, look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var other: Club = game["away"] if game["home"] == club else game["home"]
	var choices: Array = [["Offense leans on", ["Running", "By the book", "Passing"]], ["Passes go", ["Short", "Middle", "Deep"]], ["Pace", ["Slow", "Normal", "Hurry up"]], ["Defense watches", ["The run", "Both", "The pass"]], ["Coverage", ["More man", "His way", "More zone"]], ["Blitz", ["Less", "His way", "More"]], ["Show run, then fake it", ["Hardly", "Now and then", "Bait them"]]]
	var now := world.plan
	while now.size() < choices.size():
		now.append(1)
	var tips: Array = _reads(other)
	var their := Playbook.of(other)
	var habit := Playbook.habits(other)
	var middle: Man = other.fit("MLB")[0]
	var manner := GridMinds.manner_of(middle, world.college)
	tips[-1] = ["%s in the middle: %s" % [middle.short(), BseRecall.MANNERS[manner]], BseRecall.ABOUT[manner], tips[-1][2]]
	tips.push_front(["They run the %s" % their["style"], "%s playbook, runs %d%% of the time" % [their["name"], roundi(their["run"] * 100)], ""])
	tips.push_front(["Their defense plays %s" % ["man coverage", "man and zone", "zone coverage"][habit.x], "Blitzes %s. Your coordinator picks plays that beat it." % ["rarely", "sometimes", "often"][habit.y], ""])
	on.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(24, 104, 700, 572), "Game plan for %s" % other.full(), world.date_text(game["day"]))
		for i in choices.size():
			look.say(to, Rect2(44, 158 + i * 73, 200, 48), choices[i][0], look.strong, 17, look.ink)
		var room := look.panel(to, Rect2(736, 104, 520, 572), "What your scouts saw")
		to.draw_rect(Rect2(room.position, Vector2(room.size.x, 110)), Look.dark_enough(other.primary, 4.5))
		Emblem.draw(to, other, Rect2(room.position + Vector2(12, 8), Vector2(94, 94)))
		look.say(to, Rect2(room.position + Vector2(122, 14), Vector2(350, 38)), other.name.to_upper(), look.head_tilted, 30, Color.WHITE)
		look.say(to, Rect2(room.position + Vector2(122, 54), Vector2(350, 24)), "%s    Offense %d    Defense %d" % [other.record(), other.offense, other.defense], look.label, 16, Color.WHITE)
		look.say(to, Rect2(room.position + Vector2(122, 76), Vector2(350, 24)), world.place_text(other), look.label, 14, Color(1, 1, 1, 0.85))
		for i in tips.size():
			var y := room.position.y + 114 + i * 47
			to.draw_rect(Rect2(room.position.x, y, room.size.x, 44), look.stripe)
			look.say(to, Rect2(room.position.x + 14, y + 2, 400, 24), tips[i][0], look.strong, 16, look.ink)
			look.say(to, Rect2(room.position.x + 14, y + 22, 470, 20), tips[i][1], look.label, 14, look.quiet)
			if tips[i][2] is String:
				continue
			look.say(to, Rect2(room.end.x - 70, y, 56, 48), str(tips[i][2]), look.head, 25, Look.GOOD if tips[i][2] < 70 else (Look.BAD if tips[i][2] >= 82 else look.ink), HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(room.position + Vector2(0, room.size.y - 20), Vector2(room.size.x, 22)), "Green is a soft spot to attack, red is where they hurt you.", look.label, 14, look.quiet))
	for i in choices.size():
		on.tabs(Rect2(250, 160 + i * 73, 454, 44), choices[i][1], now[i], func(pick: int) -> void: now[i] = pick)


static func _reads(club: Club) -> Array:
	var mean := func(places: Array, rating: String) -> int:
		var sum := 0.0
		for place: String in places:
			sum += float((club.fit(place)[0] as Man).ratings.get(rating, 50))
		return roundi(sum / places.size())
	return [["Pass rush", "How fast their front gets to your quarterback", mean.call(["LE", "DT", "RE"], "Finesse moves")], ["Run defense", "How hard they are to run on", mean.call(["LE", "DT", "RE"], "Block shedding")], ["Coverage", "How well the corners stay with receivers", mean.call(["CB", "FS", "SS"], "Man coverage")], ["Quarterback", "How well he reads what you show him", mean.call(["QB"], "Awareness")], ["Run blocking", "How well their line opens holes", mean.call(["LT", "LG", "C", "RG", "RT"], "Run block")], ["Football IQ", "How rarely their defense gets fooled", mean.call(["LOLB", "MLB", "ROLB"], "Play recognition")]]
