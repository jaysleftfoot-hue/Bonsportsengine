class_name SectionFront
extends RefCounted
## The first page of a section: a wall of pictures, one for every page behind it, each with the latest news about it.
## The look of the game draws the tiles (Look.poster), so every game keeps its own style.


static func page(on: Canvas) -> void:
	var look := on.look
	var app := on.app
	var pages: Array = app.sections[app.section][2]
	var all := Shared._space(on)
	on.paint(func(to: Canvas) -> void: look.section_title(to, Rect2(all.position.x, all.position.y - 44, 860, 38), app.sections[app.section][0]))
	var places := _wall(all, pages.size())
	for i in pages.size():
		_tile(on, places[i], pages[i][0], i, func() -> void: app.go(app.section, i))


## The first tile is the big one, the others stand in rows beside it.
static func _wall(all: Rect2, many: int) -> Array[Rect2]:
	var gap := 10.0
	var big := all.size.x * (0.40 if many > 3 else 0.52)
	var made: Array[Rect2] = [Rect2(all.position, Vector2(big, all.size.y))]
	var rest := many - 1
	var across := 1 if rest < 3 else (2 if rest < 7 else 3)
	var rows := ceili(rest / float(across))
	var tall := (all.size.y - gap * (rows - 1)) / rows
	var from := all.position.x + big + gap
	for row in rows:
		var here := mini(across, rest - row * across)
		var wide := (all.end.x - from - gap * (here - 1)) / here
		for i in here:
			made.append(Rect2(from + i * (wide + gap), all.position.y + row * (tall + gap), wide, tall))
	return made


static func _tile(on: Canvas, place: Rect2, name: String, i: int, does: Callable) -> void:
	var look := on.look
	var w := on.world
	var fact := SectionFront.fact(w, name)
	var man: Man = fact.get("man")
	var club: Club = fact.get("club", man.club if man else null)
	var whole := on.sheet(place)
	whole.pivot_offset = place.size / 2.0
	var hot := [false]
	var size := place.size
	var color := look.deep
	if look.idle.a > 0.0 and man == null and club == null and not fact.has("coach"):
		color = look.idle
	if club and club != w.user:
		color = Look.dark_enough(club.primary if Look.shine(club.primary) > 0.012 else club.primary.lerp(Color("39424f"), 0.5), 5.0)
	var ground := whole.sheet(Rect2(Vector2.ZERO, size))
	ground.clip_contents = true
	ground.paint(func(to: Canvas) -> void:
		look.poster(to, size, color, hot[0])
		if i > 0 and man == null and not fact.has("coach"):
			# In the room above the words.
			var side := minf(size.y - look.foot - 14.0, size.x * 0.5)
			var at := Rect2(size.x - side - 14, 7, side, side)
			if club:
				Emblem.draw(to, club, at)
			else:
				Look.icon(to, fact.get("icon", "star"), at.grow(-side * 0.10), Color(1, 1, 1, 0.30 if not hot[0] else 0.55)))
	if i == 0:
		if club:
			ground.paint(func(to: Canvas) -> void: Emblem.draw(to, club, Rect2(16, 16, 74, 74)))
		_hero(ground, man, club if club else w.user, fact, size)
	elif fact.has("coach"):
		var side := minf(size.y - 20.0, size.x * 0.62)
		Person.coach(ground, fact["coach"], w.user, Rect2(size.x - side - 8, size.y - look.foot + 6 - side, side, side))
	elif man:
		# He stands behind the words, so his shoulders end where they begin.
		var side := minf(size.y - 20.0, size.x * 0.62)
		Person.face(ground, man, Rect2(size.x - side - 8, size.y - look.foot + 6 - side, side, side), man.club)
	var words := whole.sheet(Rect2(Vector2.ZERO, size))
	words.paint(func(to: Canvas) -> void: look.poster_words(to, size, name, fact["words"], i == 0, hot[0]))
	var press := Press.make(whole, Rect2(Vector2.ZERO, size), name, does, "bare")
	press.quiet_box = true
	var turn := func(on_it: bool) -> void:
		hot[0] = on_it
		Motion.lift(whole, on_it, 1.012 if i == 0 else 1.03)
		ground.queue_redraw()
		words.queue_redraw()
	press.mouse_entered.connect(turn.bind(true))
	press.focus_entered.connect(turn.bind(true))
	press.mouse_exited.connect(turn.bind(false))
	press.focus_exited.connect(turn.bind(false))
	Motion.deal(whole, i)


## One picture that stands on a page of its own accord and leads nowhere.
static func picture(on: Canvas, place: Rect2, fact: Dictionary, title: String) -> void:
	var look := on.look
	var ground := on.sheet(place)
	ground.clip_contents = true
	ground.paint(func(to: Canvas) -> void: look.poster(to, place.size, look.deep, false))
	# In a low one he stands closer, so that his face is above the words.
	var low := place.size.y < 240.0
	_hero(ground.sheet(Rect2(0, -place.size.y * 0.42 if low else 0.0, place.size.x, place.size.y)), fact.get("man"), fact.get("club", on.club), fact, place.size * Vector2(1.0, 1.8 if low else 1.0))
	ground.sheet(Rect2(Vector2.ZERO, place.size)).paint(func(to: Canvas) -> void:
		look.poster_words(to, place.size, title, fact["words"] if low else "", not low, false)
		if not low:
			look.say(to, Rect2(22, place.size.y - 46, place.size.x - 40, 28), fact["words"], look.strong, 17 if look.narrow else 14, Color(1, 1, 1, 0.92)))


## The big picture: a player from his feet up, in his team's colors.
static func _hero(on: Canvas, man: Man, club: Club, fact: Dictionary, size: Vector2) -> void:
	var tall := size.y * 1.12
	var wide := tall * 0.733
	var place := Rect2(size.x - wide * 0.86, size.y * 0.05, wide, tall)
	if on.world.sport == Sport.BASKETBALL:
		var hero := man if man else club.best()
		var sheet := on.sheet(Rect2(size.x * 0.24, size.y * 0.03, size.y * 0.80, size.y * 1.09))
		Basketball.star(sheet, hero, Rect2(Vector2.ZERO, sheet.size), club)
		Motion.breathe(sheet)
		return
	var picture := Person.make(on, "star_%d" % int(fact.get("pose", 1)), club, place)
	Motion.breathe(picture)


## What a page has to say today: words, and whose picture goes with them (man, club, coach or icon).
static func fact(w: World, name: String) -> Dictionary:
	var club := w.user
	var ball := w.sport == Sport.BASEBALL
	var started := w.cursor > 0
	match name:
		"Roster":
			var best := club.best()
			return {"words": "%d players, led by %s" % [club.men.size(), best.full()], "man": best, "pose": 3 if ball else 0}
		"Lineup":
			var first: Man = club.lineup()[0][0]
			return {"words": "%s bats first" % first.full(), "man": first}
		"Pitchers":
			var arm := club.next_starter(w.today)
			return {"words": "%s starts next" % arm.full(), "man": arm} if arm else {"words": "Starters and bullpen", "icon": "diamond"}
		"Farm clubs", "Farm leagues", "Prospects", "40-man list", "Waivers", "Signings abroad", "Rule 5":
			return FarmPages.fact(w, name)
		"Coaches":
			var coach: Dictionary = club.staff[0]
			var free := Coaches.tree(w).points(coach)
			return {"words": "%d points to spend" % free if free > 0 else "Level %d %s" % [BseCoachTree.level(coach), Coaches.title(w, 0).to_lower()], "coach": coach}
		"Rotation", "Depth chart":
			var second := _by_overall(club.men)[1]
			return {"words": "Who plays, and who is behind them", "man": second}
		"Playbook":
			var one := Playbook.of(club)
			return {"words": "%s, %s" % [one["name"], one["style"]] if one.has("style") else str(one["name"]), "icon": "book"}
		"Game plan":
			var game := w.next_game(club)
			if game.is_empty():
				return {"words": "How you want to play", "icon": "plays"}
			var foe: Club = game["away"] if game["home"] == club else game["home"]
			return {"words": "Next up: %s, %s" % [foe.full(), foe.record()], "club": foe}
		"Trades":
			var sad := club.men.duplicate()
			sad.sort_custom(func(a: Man, b: Man) -> bool: return a.mood < b.mood)
			return {"words": "%s isn't happy here" % (sad[0] as Man).full(), "man": sad[0], "pose": 2 if ball else 1}
		"Free agents":
			if w.free_agents.is_empty():
				return {"words": "Nobody is left", "icon": "recruit"}
			return {"words": "%s still has no team" % w.free_agents[0].full(), "man": w.free_agents[0]}
		"Draft board", "Scouting":
			if w.prospects.is_empty():
				return {"words": "The next class comes soon", "icon": "eye"}
			return {"words": "%s is the big name" % w.prospects[0].full(), "man": w.prospects[0]}
		"The draft":
			if w.drafted == w.year and not w.picked.is_empty():
				return {"words": "%s went first" % w.picked[-1][3], "icon": "star"}
			return {"words": "%s. You pick %s" % [w.date_text(w.draft_day), World.ordinal(w.slots.find(club) + 1)] if w.phase == "season" else "In July", "icon": "star"}
		"Contracts":
			var due := club.men.filter(func(man: Man) -> bool: return PayRules.standing(w, man) == "Arbitration next").size()
			return {"words": "%d in arbitration %s" % [due, "this fall" if PayRules.playing(w) else "now"] if due else "Who stays, and for how long", "icon": "money"}
		"Budget", "Salary cap", "Sponsor money":
			var left := (club.budget - club.payroll()) * (0.001 if w.college else 1.0)
			return {"words": "$%.1f M %s" % [absf(left), "left" if left >= 0.0 else "over"], "icon": "money"}
		"Standings", "Conferences":
			# Basketball counts by conference, the others by division.
			var top := w.table(club.group, "" if w.sport == Sport.BASKETBALL else club.division)[0]
			return {"words": "%s %s first" % [top.city if w.college else "The " + top.name, "is" if w.college else "are"], "club": top, "pose": 0 if ball else 2}
		"Top 25":
			var top := w.ranked()
			return {"words": "The first ranking comes soon", "icon": "star"} if top.is_empty() else {"words": "%s is number one" % top[0].city, "club": top[0]}
		"Playoff picture", "Postseason", "Playoff":
			return {"words": "The road to the title", "icon": "trophy"}
		"Bon Cup":
			return {"words": "The cup in the middle of the season", "icon": "trophy"}
		"Leaders":
			var stat: Array = {Sport.BASEBALL: ["HR", "homers", ["C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH"]], Sport.FOOTBALL: ["YDS", "rushing yards", ["HB"]]}.get(w.sport, ["PTS", "points a game", Hoops.PLACES])
			var found := w.leaders(stat[0], stat[2], 1) if started else []
			return {"words": "%s, %s %s" % [found[0].full(), Shared.show(found[0], stat[0]), stat[1]], "man": found[0]} if not found.is_empty() else {"words": "The race starts with the first game", "icon": "league"}
		"Advanced stats":
			return {"words": "WAR, wRC+ and the rest", "icon": "league"}
		"Awards":
			var race := Season.race(w, 1) if started and w.phase == "season" else []
			return {"words": "%s leads the race" % (race[0][1][0][0] as Man).full(), "man": race[0][1][0][0]} if not race.is_empty() and not (race[0][1] as Array).is_empty() else {"words": "Who was the best?", "icon": "trophy"}
		"Newspaper":
			return {"words": str(w.news[0][1]) if not w.news.is_empty() else "All quiet", "icon": "news"}
		"History":
			return {"words": "%s won the last title" % w.by_id(w.history[0]["champion_id"]).city, "club": w.by_id(w.history[0]["champion_id"])} if not w.history.is_empty() else {"words": "No title yet. Change that.", "icon": "trophy"}
		"Rosters and mods":
			return {"words": "Your own names, faces and logos", "icon": "settings"}
		"My board":
			var mine := w.trail.board() if w.trail else []
			return {"words": "%d recruits on it" % mine.size(), "man": (w.trail.host as RecruitDesk).who(mine[0]), "club": club, "pose": 1} if not mine.is_empty() else {"words": "Nobody is on it yet", "icon": "recruit", "pose": 1}
		"Find recruits":
			return {"words": "%d players to look through" % w.recruits.size(), "icon": "eye"}
		"Battles":
			return {"words": "Who you are fighting for", "icon": "flame"}
		"Pipelines":
			return {"words": "How well every state knows you", "icon": "home"}
		"Classes":
			return {"words": "Every school's class, ranked", "icon": "league"}
		"Draft class":
			return {"words": "Who may turn pro", "man": club.best()}
	return {"words": "", "icon": "star"}


static func _by_overall(men: Array[Man]) -> Array[Man]:
	var sorted := men.duplicate()
	sorted.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	return sorted
