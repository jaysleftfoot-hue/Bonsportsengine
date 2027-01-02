class_name CoachRoom
extends RefCounted
## College football's own pages: the start screen and the dynasty's home as big tiles, a menu for each section with a list on
## the left and a picture on the right, and the bars around every page.

## What each page is for: [picture, words].
const ABOUT := {
	"Roster": ["people", "Everybody on your team, with ratings, class year and development."],
	"Depth chart": ["clipboard", "Set your starters at every position. You can change this at any time."],
	"Playbook": ["book", "The plays your offensive coordinator brought. He calls them, and his book comes and goes with him."],
	"Defense": ["shield", "The calls your defensive coordinator brought. He picks them, and his book comes and goes with him."],
	"Sandbox": ["people", "Edit any player, contract, team or coach in the league."],
	"Game plan": ["plays", "Decide how to attack the next opponent, next to what your scouts saw."],
	"Coaches": ["people", "Spend your coach points on a web of skills, and see what your assistants bring."],
	"My board": ["clipboard", "The recruits you are after. Spend your weekly points on them here."],
	"Find recruits": ["scout", "Search the whole class by position, stars, state and need."],
	"Battles": ["swords", "Recruits who are close to choosing, and the schools you have to beat."],
	"Pipelines": ["map", "How well your school is known in each state. A big name makes recruiting there easier."],
	"Classes": ["medal", "How every school's recruiting class ranks in the country."],
	"Sponsor money": ["money", "Offer sponsor deals to recruits and keep your own stars happy."],
	"Conferences": ["shield", "The standings in every conference."],
	"Top 25": ["trophy", "The best teams in the country, voted on every week."],
	"Playoff": ["trophy", "The road to the title, and every bowl game."],
	"Leaders": ["bars", "The players with the best numbers this season."],
	"Draft class": ["medal", "Your players who could turn pro. Export the class for the pro game."],
	"Awards": ["medal", "Who is ahead for the big trophies, and who won them before."],
	"Newspaper": ["news", "The front page, the big board and a mock draft."],
	"History": ["book", "Past seasons, champions and your own record."],
	"Rosters and mods": ["people", "Import and export rosters, logos and more."],
	"Schedule": ["calendar", "Your whole season, week by week."],
	"Last game": ["bars", "The box score of the last game you played."],
}


static func _is_home(on: Canvas) -> bool:
	var app := on.app
	return app.section == 0 and app.trail.is_empty() and on.world.phase == "season" and not on.world.next_game(on.club).is_empty()


## Two black bars along the bottom, with our badge and what the keys do.
static func _foot(on: Canvas, hints: String) -> void:
	var look := on.look
	on.paint(func(to: Canvas) -> void:
		look.fade(to, Rect2(0, 684, 1280, 36), Color("1c1d1f"), Color("050506"))
		to.draw_texture_rect(look.mesh(), Rect2(0, 706, 1280, 14), true)
		to.draw_rect(Rect2(0, 684, 1280, 1), Color(1, 1, 1, 0.20))
		to.draw_rect(Rect2(0, 706, 1280, 1), Color(0.35, 0.5, 0.8, 0.35))
		to.draw_circle(Vector2(52, 696), 23, Color("8f9396"), true, -1, true)
		to.draw_circle(Vector2(52, 696), 21.5, Color("fafafa"), true, -1, true)
		look.say(to, Rect2(30, 681, 44, 18), "BON", look.head_tilted, 16, look.RED, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(30, 695, 44, 13), "SPORTS", look.head, 9, look.NAVY, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(90, 684, 640, 23), hints, look.strong, 14, look.ink))


static func frame(on: Canvas) -> void:
	var look := on.look
	var club := on.club
	var app := on.app
	var world := on.world
	_foot(on, "ENTER  Select      ESC  Back      1-%d  Sections      Q / E  Pages      SPACE  Play" % on.app.sections.size())
	on.paint(func(to: Canvas) -> void:
		if world.trail:
			look.say(to, Rect2(900, 684, 240, 23), "SCOUTING POINTS" if world.trail.before_season() else "RECRUITING POINTS", look.strong, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
			to.draw_rect(Rect2(1150, 687, 106, 18), Color("35373a"))
			look.say(to, Rect2(1158, 684, 96, 23), "%d / %d" % ([world.trail.looks_left(), world.trail.host.looks()] if world.trail.before_season() else [world.trail.points_left(), world.trail.host.points()]), look.strong, 14, look.YELLOW))
	if _is_home(on):
		return
	var steps: bool = world.phase != "season" and app.section == 0 and app.trail.is_empty()
	var title: String = app.sections[app.section][0]
	if not app.trail.is_empty():
		title = app.top_name()
	elif steps:
		title = "Off-season" if world.phase != "playoffs" else "Playoffs"
	# One black page behind everything, so words are easy to read. The menus of the sections stand on the board itself.
	var plain: bool = app.page >= 0 or not app.trail.is_empty()
	var under := on.app.here as Canvas
	if plain:
		under.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(12, 62, 1256, 622), Color("121314"))
			look.fade(to, Rect2(12, 62, 1256, 622), Color(1, 1, 1, 0.07), Color(0, 0, 0, 0.3)))
	on.paint(func(to: Canvas) -> void:
		look.fade(to, Rect2(24, 4, 400, 22), Color("2f3134"), Color("1a1b1d"))
		look.say(to, Rect2(30, 4, 388, 22), "%s%s (%s)" % ["#%d " % club.rank if club.rank else "", club.full(), club.record()], look.label, 14, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.plate(to, Rect2(24, 26, 400, 36))
		look.say(to, Rect2(60, 26, 328, 36), title.to_upper(), look.head, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.fade(to, Rect2(932, 4, 236, 22), Color("2f3134"), Color("1a1b1d"))
		look.say(to, Rect2(938, 4, 224, 22), world.date_text(world.today, true) if world.phase in ["season", "playoffs"] else "Summer of %d" % world.year, look.label, 14, look.ink, HORIZONTAL_ALIGNMENT_CENTER))
	var many: int = app.sections.size()
	Press.make(on, Rect2(26, 26, 34, 36), "Previous section", func() -> void: app.enter(posmod(app.section - 1, many)), "arrow")
	Press.make(on, Rect2(388, 26, 34, 36), "Next section", func() -> void: app.enter(posmod(app.section + 1, many)), "arrow")
	var x := 428.0
	for i in range(1, many):
		var at: int = posmod(app.section + i, many)
		var wide: float = look.width_of((app.sections[at][0] as String).to_upper(), look.head, 14) + 26
		Press.make(on, Rect2(x, 30, wide, 32), app.sections[at][0], func() -> void: app.enter(at), "side")
		x += wide + 4
	Press.make(on, Rect2(1174, 2, 26, 26), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1208, 2, 26, 26), "Save and leave", app.title, "round", "settings")
	var seen := world.alive_now()
	Press.make(on, Rect2(1036, 29, 144 if seen else 220, 33), Season.button(world), app.play, "main")
	if seen:
		Press.make(on, Rect2(1184, 29, 72, 33), "Watch", app.watch, "main")
	if world.phase in ["season", "playoffs"]:
		Press.make(on, Rect2(932, 29, 98, 33), "Sim ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"))
	if not app.trail.is_empty():
		Press.make(on, Rect2(24, 67, 110, 31), "Back", app.back)
	elif app.page >= 0 and app.names().size() > 1:
		on.tabs(Rect2(24, 67, 1232, 31), app.names(), app.page, func(i: int) -> void: app.go(app.section, i))


static func _tile(on: Canvas, place: Rect2, small: String, big: String, color: String, picture: String, does: Callable, ribbon := "") -> Press:
	var one := Press.make(on, place, big, does, "tile", picture)
	one.under = small
	one.shade = color
	one.ribbon = ribbon
	return one


static func _focus(on: Press) -> void:
	(func() -> void:
		if is_instance_valid(on) and on.is_inside_tree():
			on.grab_focus()).call_deferred()


## The dynasty's home.
static func home(on: Canvas) -> void:
	if not _is_home(on):
		Office.summer(on)
		return
	var look := on.look
	var world := on.world
	var club := on.club
	var app := on.app
	var game := world.next_game(club)
	var foe: Club = game["away"] if game["home"] == club else game["home"]
	var shown := Networks.plan(world, game)
	on.paint(func(to: Canvas) -> void:
		look.fade(to, Rect2(64, 14, 1152, 34), Color("2f3134"), Color("111213"))
		to.draw_rect(Rect2(64, 14, 1152, 1), Color(1, 1, 1, 0.25))
		Emblem.draw(to, club, Rect2(72, 9, 44, 44))
		look.say(to, Rect2(126, 14, 520, 34), "%s%s (%s)" % ["#%d " % club.rank if club.rank else "", club.full(), club.record()], look.head, 19, Color.WHITE)
		look.say(to, Rect2(640, 14, 480, 34), "%s   ·   %s" % [world.place_text(club), world.date_text(world.today)], look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	Press.make(on, Rect2(1138, 17, 28, 28), "All teams", app.choose_team, "round", "team")
	Press.make(on, Rect2(1176, 17, 28, 28), "Save and leave", app.title, "round", "settings")
	# The first row: the game, recruiting and the team.
	var play := _tile(on, Rect2(64, 60, 570, 208), "%s %s%s" % ["vs" if game["home"] == club else "at", "#%d " % foe.rank if foe.rank else "", foe.full()], Season.button(world), "", "", app.play)
	play.crest = club
	(func() -> void:
		if is_instance_valid(play):
			Press.make(on, Rect2(508, 72, 114, 40), "Watch", app.watch, "main")).call_deferred()
	_focus(play)
	on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void:
		Emblem.draw(to, foe, Rect2(84, 76, 92, 92))
		look.say(to, Rect2(188, 84, 230, 26), world.date_text(game["day"]), look.strong, 17, Color.WHITE)
		look.say(to, Rect2(188, 108, 230, 24), foe.record(), look.head, 19, Color.WHITE)
		FranchiseBug.sign_on(to, world.sport, shown["network"], Vector2(130, 189), 26)
		look.say(to, Rect2(188, 131, 260, 22), "You %d   Them %d" % [club.overall, foe.overall], look.strong, 15, look.YELLOW))
	var left := 0
	if world.trail:
		left = world.trail.looks_left() if world.trail.before_season() else world.trail.points_left()
	_tile(on, Rect2(646, 60, 279, 208), "Work on your", "Recruiting", "leather", "shield", func() -> void: app.enter(2), "%d points" % left if left > 0 and not world.trail.by_staff() else "")
	_tile(on, Rect2(937, 60, 279, 208), "Depth chart, playbook", "Team", "navy", "clipboard", func() -> void: app.enter(1))
	# The second row: the plan, the league and the week's big story.
	_tile(on, Rect2(64, 280, 279, 190), "This week's", "Game plan", "red", "plays", func() -> void: app.visit("Game plan"), "Not set" if world.plan == [1, 1, 1, 1, 1, 1] else "")
	_tile(on, Rect2(355, 280, 279, 190), "Top 25 and standings", "League", "navy", "trophy", func() -> void: app.enter(3))
	_story(on, Rect2(646, 280, 570, 190))
	# The third row: two short ones, your best player and the inbox.
	_tile(on, Rect2(64, 482, 279, 90), "", "Schedule", "leather", "calendar", func() -> void: app.enter(4))
	_tile(on, Rect2(64, 584, 279, 90), "", "Sim ahead", "red", "ahead", func() -> void: app.dive(Office.ahead, "Sim ahead"))
	var star := club.best()
	_man(on, Rect2(355, 482, 279, 192), star, "%s  #%d  ·  %d overall" % [star.place, star.number, star.overall], star.full(), "", "Your star")
	var notes := Shared.desk(world, club)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, Rect2(646, 482, 570, 192), "Inbox", "%d messages" % notes.size()))
	for i in mini(notes.size(), 4):
		var note: Array = notes[i]
		var place := Rect2(650, 518 + i * 38.5, 562, 37)
		on.paint(func(to: Canvas) -> void:
			if i > 0:
				to.draw_rect(Rect2(place.position, Vector2(562, 1)), Color(1, 1, 1, 0.13))
			Look.icon(to, note[2], Rect2(place.position + Vector2(9, 9), Vector2(20, 20)), look.YELLOW)
			look.say(to, Rect2(place.position + Vector2(38, 1), Vector2(516, 19)), note[0], look.strong, 14, look.ink)
			look.say(to, Rect2(place.position + Vector2(38, 18), Vector2(516, 17)), note[1], look.label, 13, look.quiet))
		Press.make(on, place, note[0], func() -> void: note[3].call(app), "bare")


## A tile with a player in it.
static func _man(on: Canvas, place: Rect2, man: Man, small: String, big: String, color: String, ribbon := "") -> void:
	var look := on.look
	var one := _tile(on, place, small, big, color, "", func() -> void: on.app.card(man), ribbon)
	one.own = man.club
	var side := place.size.y * 0.90
	var face := Person.face(one.cut, man, Rect2(place.size.x - side - 14, place.size.y - side, side, side))
	face.show_behind_parent = false
	# The words go over his shoulders.
	var words := on.sheet(place)
	words.paint(func(to: Canvas) -> void:
		look.fade(to, Rect2(place.size.x * 0.3, place.size.y * 0.62, place.size.x * 0.7, place.size.y * 0.38), Color(0, 0, 0, 0), Color(0, 0, 0, 0.8))
		look.tile_words(to, one, place.size))


static func _story(on: Canvas, place: Rect2) -> void:
	var world := on.world
	var hero: Man = on.club.best()
	for one in world.clubs:
		if one.best().overall > hero.overall:
			hero = one.best()
	var found := world.leaders("YDS", ["HB"], 1)
	var small := "%s, %s" % [hero.club.city, Sport.long_name(world.sport, hero.place).to_lower()]
	var big := "%s is the man to beat" % hero.last
	if not found.is_empty():
		hero = found[0]
		small = "%d rushing yards for %s" % [int(hero.stats["YDS"]), hero.club.city]
		big = "%s can't be tackled" % hero.last if hero.club.share() > 0.5 else "%s runs wild" % hero.last
	_man(on, place, hero, small, big, "", "Top story")


## The menu of a section.
static func menu(on: Canvas) -> void:
	var look := on.look
	var app := on.app
	var pages: Array = app.sections[app.section][2]
	var tall := minf(596.0 / pages.size(), 62.0)
	var at := [0]
	var right := on.sheet(Rect2(486, 76, 730, 500))
	var show := func(i: int) -> void:
		at[0] = i
		right.queue_redraw()
	right.paint(func(to: Canvas) -> void:
		var name: String = pages[at[0]][0]
		var about: Array = ABOUT.get(name, ["shield", ""])
		to.draw_rect(Rect2(4, 6, 730, 500), Color(0, 0, 0, 0.35))
		look.fade(to, Rect2(0, 0, 730, 380), look.deep.lightened(0.10), look.deep.darkened(0.55))
		to.draw_texture_rect(look.mesh(), Rect2(0, 0, 730, 380), true)
		look.art(to, about[0], Rect2(225, 48, 280, 280), Color("f6f6f4"))
		look.fade(to, Rect2(0, 380, 730, 120), Color("1a1b1d"), Color("060607"))
		look.say(to, Rect2(26, 392, 680, 38), name.to_upper(), look.head, 28, Color.WHITE)
		look.tell(to, Rect2(26, 430, 680, 60), about[1], 18, look.ink))
	for i in pages.size():
		var one := Press.make(on, Rect2(64, 76 + i * tall, 410, tall - 9), pages[i][0], func() -> void: app.go(app.section, i), "line")
		one.mouse_entered.connect(show.bind(i))
		one.focus_entered.connect(show.bind(i))
		if i == 0:
			_focus(one)


## The first screen when this is the only game: go on, begin, load, change.
static func start(on: Canvas) -> void:
	var look := on.look
	var app := on.app
	var saves := Office._saves(on)
	_foot(on, "ENTER  Select")
	on.paint(func(to: Canvas) -> void:
		look.fade(to, Rect2(64, 14, 1152, 34), Color("2f3134"), Color("111213"))
		look.say(to, Rect2(80, 14, 700, 34), "BON SPORTS COLLEGE FOOTBALL", look.head, 19, Color.WHITE)
		look.say(to, Rect2(700, 14, 500, 34), "138 BonsterBowl schools, 20 Champion Series schools", look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	var fresh := func() -> void: app.dive(func(next: Canvas) -> void: Office.choose(next, "football", true), "New dynasty")
	var first: Press
	if saves.is_empty():
		first = _tile(on, Rect2(64, 60, 1152, 290), "Pick a school and", "Begin a dynasty", "", "", fresh, "New")
	else:
		first = _tile(on, Rect2(64, 60, 764, 290), "%s, %d, %s" % [saves[0]["team"], saves[0]["year"], saves[0]["record"]], "Continue dynasty", "", "", func() -> void: app.open_file(saves[0]["path"]))
		_tile(on, Rect2(840, 60, 376, 290), "Pick a school and", "Begin a dynasty", "red", "shield", fresh)
	first.crest = on.club
	_focus(first)
	var small: Array = [["%d saved" % saves.size(), "Load dynasty", "leather", "clipboard", func() -> void: app.dive(func(next: Canvas) -> void: Office.files(next), "Saved franchises")],
		["Rosters, logos and", "Mods", "navy", "people", func() -> void: app.dive(func(next: Canvas) -> void: ModPages.desk(next), "Mods and rosters")],
		["All seven games", "Game gallery", "red", "trophy", func() -> void: app.to_gallery()],
		["Save and", "Quit", "navy", "portal", func() -> void: app.quit()]]
	if app.gallery() == "":
		small.remove_at(2)
	var wide := (1152.0 - 12.0 * (small.size() - 1)) / small.size()
	for i in small.size():
		_tile(on, Rect2(64 + i * (wide + 12), 362, wide, 308), small[i][0], small[i][1], small[i][2], small[i][3], small[i][4])
