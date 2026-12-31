class_name Football
extends RefCounted
## The football pages, and the frame around them: wide tabs along the top, a news line along the bottom.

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
	var look := on.look
	var club := on.club
	var app := on.app
	var world := on.world
	on.paint(func(to: Canvas) -> void:
		if not world.college:
			to.draw_rect(Rect2(0, 0, 1280, 52), Color(0.01, 0.014, 0.024, 0.86))
			to.draw_rect(Rect2(0, 51, 1280, 1), Color(1, 1, 1, 0.18))
		Emblem.draw(to, club, Rect2(24, 3, 46, 46))
		look.say(to, Rect2(900, 0, 256, 26), club.full(), look.strong, 15, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(900, 22, 256, 24), "%s%s  ·  %s" % ["#%d  " % club.rank if club.rank else "", club.record(), "Week %d" % world.week if world.phase == "season" else ("Playoffs" if world.phase == "playoffs" else "Summer")], look.label, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		if not world.college:
			to.draw_rect(Rect2(0, 690, 1280, 30), Color(0.01, 0.014, 0.024, 0.90))
		look.say(to, Rect2(24, 692, 700, 26), "1–5 Tabs    Q / E Page    Enter Open    Esc Back", look.label, 13, look.quiet)
		var top := world.games.slice(maxi(world.cursor - 3, 0), world.cursor)
		var words := ""
		for game: Dictionary in top:
			words += "     %s %d, %s %d" % [game["away"].city, game["away_score"], game["home"].city, game["home_score"]]
		look.say(to, Rect2(560, 692, 696, 26), "Final" + words if words else "", look.label, 13, look.ink, HORIZONTAL_ALIGNMENT_RIGHT))
	Press.make(on, Rect2(20, 1, 54, 50), "All teams", app.choose_team, "bare")
	Press.make(on, Rect2(1172, 9, 34, 34), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1216, 9, 34, 34), "Save and leave", app.title, "round", "settings")
	for i in app.sections.size():
		var tab := Press.make(on, Rect2(90 + i * 146, 0, 142, 51), app.sections[i][0].to_upper(), func() -> void: app.go(i), "tab")
		tab.lit = i == app.section
	if app.trail.is_empty() and app.names().size() > 1:
		on.tabs(Rect2(24, 60, minf(app.names().size() * 176.0, 876), 34), app.names(), app.page, func(i: int) -> void: app.go(app.section, i))
	elif not app.trail.is_empty():
		Press.make(on, Rect2(24, 60, 110, 34), "Back", app.back)
	if app.section != 0 or not app.trail.is_empty() or world.phase != "season":
		Press.make(on, Rect2(1032, 60, 224, 34), Season.button(world), app.play, "main")
		if world.phase in ["season", "playoffs"]:
			Press.make(on, Rect2(912, 60, 114, 34), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")


static func home(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var app := on.app
	var game := world.next_game(club)
	if world.phase != "season" or game.is_empty():
		Office.summer(on)
		return
	var sides: Array[Club] = [game["away"], game["home"]]
	# The season in a strip, this week in the middle.
	var mine := world.club_games(club)
	var next := mine.find(game)
	var from := clampi(next - 3, 0, maxi(mine.size() - 8, 0))
	on.paint(func(to: Canvas) -> void:
		for i in 8:
			if from + i >= mine.size():
				break
			var one := mine[from + i]
			var at_home: bool = one["home"] == club
			var other: Club = one["away"] if at_home else one["home"]
			var place := Rect2(24 + i * 154.5, 64, 150.5, 62)
			var now := from + i == next
			to.draw_rect(place, Color("eef1f4") if now else look.box)
			if now:
				to.draw_rect(Rect2(place.position + Vector2(0, 58), Vector2(place.size.x, 4)), look.mark)
			var color := Color("0a0d12") if now else look.ink
			look.say(to, Rect2(place.position + Vector2(10, 5), Vector2(90, 18)), "Week %d" % (one["day"] / 7 + 1), look.label, 13, color.lerp(Color.GRAY, 0.45))
			look.say(to, Rect2(place.position + Vector2(10, 21), Vector2(92, 20)), ("vs " if at_home else "at ") + (other.id if not world.college else other.city), look.strong, 14, color)
			if one["played"]:
				var won: bool = (one["home_score"] > one["away_score"]) == at_home
				look.say(to, Rect2(place.position + Vector2(10, 40), Vector2(92, 18)), "%s %d-%d" % ["W" if won else "L", maxi(one["home_score"], one["away_score"]), mini(one["home_score"], one["away_score"])], look.strong, 14, Look.GOOD if won else Look.BAD)
			else:
				look.say(to, Rect2(place.position + Vector2(10, 40), Vector2(92, 18)), world.date_text(one["day"]).get_slice(", ", 1), look.label, 13, color.lerp(Color.GRAY, 0.4))
			Emblem.draw(to, other, Rect2(place.position + Vector2(102, 10), Vector2(42, 42)))
		# The matchup.
		for i in 2:
			var one := sides[i]
			var x := 350.0 + i * 300
			Emblem.draw(to, one, Rect2(x, 190, 224, 224))
			look.say(to, Rect2(x - 20, 420, 264, 24), ("#%d " % one.rank if one.rank else "") + one.city, look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(x - 20, 442, 264, 40), one.name.to_upper(), look.head_tilted, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(x - 20, 482, 264, 22), "%s    %s" % [one.record(), world.place_text(one)], look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			var numbers: Array = [["OVR", one.overall], ["OFF", one.offense], ["DEF", one.defense]]
			for k in 3:
				var spot := Rect2(x + 10 + k * 70, 516, 64, 60)
				to.draw_rect(spot, look.box)
				to.draw_rect(Rect2(spot.position, Vector2(64, 3)), Look.light_enough(one.primary if one.primary.get_luminance() > 0.12 else one.secondary, 2.0))
				look.say(to, Rect2(spot.position + Vector2(0, 6), Vector2(64, 32)), str(numbers[k][1]), look.head, 25, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
				look.say(to, Rect2(spot.position + Vector2(0, 37), Vector2(64, 18)), numbers[k][0], look.label, 13, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(562, 270, 100, 60), "AT", look.head_tilted, 44, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(330, 146, 564, 34), "WEEK %d  ·  %s" % [game["day"] / 7 + 1, world.date_text(game["day"]).to_upper()], look.head, 20, look.mark, HORIZONTAL_ALIGNMENT_CENTER)
		# The list on the left.
		look.panel(to, Rect2(24, 140, 292, 536), "This week")
		look.panel(to, Rect2(908, 140, 348, 536), "Top stories"))
	var y := 186.0
	var ready: Array = [["Set the game plan", "Not set", "Game plan"], ["Check the depth chart", "", "Depth chart"], ["Work the board" if world.college else "Scout the draft", "", "My board" if world.college else "Scouting"], ["Read the Top 25" if world.college else "Playoff picture", "", "Top 25" if world.college else "Playoff picture"], ["Commitment battles" if world.college else "Trade block", "", "Battles" if world.college else "Trades"]]
	for one: Array in ready:
		var line := Press.make(on, Rect2(30, y, 280, 42), one[0], func() -> void: app.visit(one[2]), "line")
		line.under = one[1] if one[2] != "Game plan" or world.plan == [1, 1, 1, 1, 1, 1] else "Done"
		y += 45
	# Three men to watch, under the list.
	var stars := club.men.duplicate()
	stars.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	on.paint(func(to: Canvas) -> void: look.say(to, Rect2(40, 420, 200, 26), "Your best", look.strong, 16, look.ink))
	for i in 3:
		var man: Man = stars[i]
		var place := Rect2(30, 450 + i * 74, 280, 70)
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(place, look.stripe)
			look.say(to, Rect2(place.position + Vector2(76, 10), Vector2(150, 24)), man.full(), look.strong, 15, look.ink)
			look.say(to, Rect2(place.position + Vector2(76, 34), Vector2(150, 22)), "%s   #%d" % [man.place, man.number], look.label, 14, look.quiet)
			look.overall(to, Rect2(place.position + Vector2(230, 21), Vector2(40, 28)), man.overall, 17))
		Person.face(on, man, Rect2(place.position + Vector2(6, 2), Vector2(62, 68)))
		Press.make(on, place, man.full(), func() -> void: app.card(man), "bare")
	# The big story: the league's best player this week.
	var found := world.leaders("YDS", ["HB"], 1)
	var hero: Man = club.best()
	for one in world.clubs:
		if one.best().overall > hero.overall:
			hero = one.best()
	if not found.is_empty():
		hero = found[0]
	var line := "%s is the man to beat this year" % hero.full()
	if not found.is_empty():
		line = "%s can't be tackled, and %s keeps winning" % [hero.last, hero.club.city] if hero.club.share() > 0.5 else "%s runs wild, but %s can't buy a win" % [hero.last, hero.club.city]
	Person.face(on, hero, Rect2(1046, 182, 200, 212))
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(918, 182, 328, 212), Look.dark_enough(hero.club.primary, 4.5))
		Emblem.draw(to, hero.club, Rect2(926, 188, 92, 92))
		look.say(to, Rect2(930, 296, 130, 30), str(hero.stats["YDS"] if not found.is_empty() else hero.overall), look.head, 34, Color.WHITE)
		look.say(to, Rect2(930, 326, 140, 20), "rushing yards" if not found.is_empty() else "overall", look.label, 14, Color(1, 1, 1, 0.85))
		look.say(to, Rect2(930, 352, 140, 20), hero.short(), look.strong, 15, Color.WHITE)
		look.tell(to, Rect2(922, 402, 320, 46), line, 16, look.ink, look.strong))
	Press.make(on, Rect2(918, 182, 328, 270), hero.full(), func() -> void: app.card(hero), "bare")
	y = 458
	for note: Array in Shared.desk(world, club).slice(0, 4):
		var place := Rect2(914, y, 336, 50)
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(place.position + Vector2(6, 0), Vector2(324, 1)), Color(1, 1, 1, 0.14))
			Look.icon(to, note[2], Rect2(place.position + Vector2(8, 15), Vector2(22, 22)), look.mark)
			look.say(to, Rect2(place.position + Vector2(40, 6), Vector2(290, 20)), note[0], look.strong, 15, look.ink)
			look.say(to, Rect2(place.position + Vector2(40, 26), Vector2(290, 18)), note[1], look.label, 13, look.quiet))
		Press.make(on, place, note[0], func() -> void: note[3].call(app), "bare")
		y += 53
	Press.make(on, Rect2(442, 596, 340, 48), Season.button(world), app.play, "main")
	Press.make(on, Rect2(442, 650, 340, 30), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"), "plain")


static func weeks(on: Canvas) -> void:
	var look := on.look
	var world := on.world
	var club := on.club
	var mine := world.club_games(club)
	var first: int = int(world.games[-1]["day"]) / 7 + 1
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(24, 104, 1232, 572), "%s schedule" % club.full(), "%s   %s" % [club.record(), world.place_text(club)])
		var half := ceili(first / 2.0)
		var tall := room.size.y / half
		for number in first:
			var place := Rect2(room.position + Vector2((number / half) * (room.size.x / 2 + 6), (number % half) * tall), Vector2(room.size.x / 2 - 6, tall - 5))
			var found := mine.filter(func(game: Dictionary) -> bool: return game["day"] / 7 == number)
			var now := number + 1 == world.week
			to.draw_rect(place, Color("eef1f4") if now else look.stripe)
			var color := Color("0a0d12") if now else look.ink
			look.say(to, Rect2(place.position + Vector2(14, 0), Vector2(80, place.size.y)), "Week %d" % (number + 1), look.label, 15, color.lerp(Color.GRAY, 0.4))
			if found.is_empty():
				look.say(to, Rect2(place.position + Vector2(112, 0), Vector2(200, place.size.y)), "Week off", look.strong, 16, color.lerp(Color.GRAY, 0.4))
				continue
			var game: Dictionary = found[0]
			var home: bool = game["home"] == club
			var other: Club = game["away"] if home else game["home"]
			look.say(to, Rect2(place.position + Vector2(104, 0), Vector2(28, place.size.y)), "vs" if home else "at", look.label, 15, color.lerp(Color.GRAY, 0.4))
			Emblem.draw(to, other, Rect2(place.position + Vector2(134, 3), Vector2.ONE * (place.size.y - 6)))
			look.say(to, Rect2(place.position + Vector2(140 + place.size.y, 0), Vector2(240, place.size.y)), ("#%d " % other.rank if other.rank else "") + other.full() + ("  ·  Title game" if game.has("title") else ""), look.strong, 16, color)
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
			if club in [tie["a"], tie["b"]]:
				game = {"home": tie["a"], "away": tie["b"], "day": world.today}
	if game.is_empty():
		on.paint(func(to: Canvas) -> void: look.say(to, Shared._space(on), "No game to plan for right now.", look.strong, 20, look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var other: Club = game["away"] if game["home"] == club else game["home"]
	var choices: Array = [["Offense leans on", ["Running", "By the book", "Passing"]], ["Passes go", ["Short", "Middle", "Deep"]], ["Pace", ["Slow", "Normal", "Hurry up"]], ["Defense watches", ["The run", "Both", "The pass"]], ["Coverage", ["Man", "Mixed", "Zone"]], ["Blitz", ["Rarely", "Sometimes", "Often"]]]
	var now := world.plan
	var tips: Array = _reads(other)
	var their := Playbook.of(other)
	var habit := Playbook.habits(other)
	tips.push_front(["They run the %s" % their["style"], "%s playbook, runs %d%% of the time" % [their["name"], roundi(their["run"] * 100)], ""])
	tips.push_front(["Their defense plays %s" % ["man coverage", "man and zone", "zone coverage"][habit.x], "Blitzes %s. Star plays that beat it in your playbook." % ["rarely", "sometimes", "often"][habit.y], ""])
	on.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(24, 104, 700, 572), "Game plan for %s" % other.full(), world.date_text(game["day"]))
		for i in choices.size():
			look.say(to, Rect2(44, 160 + i * 84, 190, 48), choices[i][0], look.strong, 17, look.ink)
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
		on.tabs(Rect2(250, 162 + i * 84, 454, 44), choices[i][1], now[i], func(pick: int) -> void: now[i] = pick)


static func _reads(club: Club) -> Array:
	var mean := func(places: Array, rating: String) -> int:
		var sum := 0.0
		for place: String in places:
			sum += float((club.fit(place)[0] as Man).ratings.get(rating, 50))
		return roundi(sum / places.size())
	return [["Pass rush", "How fast their front gets to your quarterback", mean.call(["LE", "DT", "RE"], "Finesse moves")], ["Run defense", "How hard they are to run on", mean.call(["LE", "DT", "RE"], "Block shedding")], ["Coverage", "How well the corners stay with receivers", mean.call(["CB", "FS", "SS"], "Man coverage")], ["Quarterback", "How well he reads what you show him", mean.call(["QB"], "Awareness")], ["Run blocking", "How well their line opens holes", mean.call(["LT", "LG", "C", "RG", "RT"], "Run block")], ["Football IQ", "How rarely their defense gets fooled", mean.call(["LOLB", "MLB", "ROLB"], "Play recognition")]]
