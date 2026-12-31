class_name MainMenu
extends RefCounted
## The first screen of each game, in the style of that game's own menus, and the page with all seven games.
## College football has its own in CoachRoom.start. Hockey and college basketball are programs of their own: the page starts them.

## Every game: [edition, name, what it is, picture, colors, folders its program may be in (only for programs of their own)].
const GAMES: Array = [
	["hockey", "Pro hockey", "32 teams, farm clubs and the BonsterCup", "../hockey/star", ["17406e", "e8eef5"], ["../hockey", "../bon-hockey-test", "../bon-hockey"]],
	["baseball_pro", "Pro baseball", "30 clubs, 162 games, farm teams", "../baseball/star_1", ["1b3a6b", "f2a922"], []],
	["football_pro", "Pro football", "32 teams, 17 games, a salary cap", "../football/star_1", ["8f1f22", "e8e8e8"], []],
	["basketball_pro", "Pro basketball", "30 teams, 82 games, the Bon Cup", "../basketball/star_04", ["4b2a7c", "ffb52e"], []],
	["baseball_college", "College baseball", "304 schools and the road to Bonmaha", "../baseball/star_0", ["1c3f94", "ffffff"], []],
	["football_college", "College football", "158 schools, recruiting, the portal and bowls", "../football/star_0", ["1f5a34", "f0c040"], []],
	["basketball_college", "College basketball", "Recruiting, rivals and Bon May Madness", "../basketball/star_00", ["a8481c", "f4efe4"], ["../basketball", "../bonsports-college-basketball"]],
]


static func page(on: Canvas) -> void:
	match on.app.only:
		"":
			_all(on)
		"football_college":
			CoachRoom.start(on)
		"football_pro":
			_football(on)
		"basketball_pro":
			_basketball(on)
		"baseball_college":
			_dynasty(on)
		_:
			_baseball(on)


# What every one of them has

## The rows of a main menu: [name, a few words, icon, what it does].
static func _rows(on: Canvas, saves: Array) -> Array:
	var app := on.app
	var edition: String = app.only
	var college := edition.ends_with("college")
	var called := "dynasty" if college else "franchise"
	var made: Array = []
	if not saves.is_empty():
		made.append(["Continue", "%s, %d" % [saves[0]["team"], saves[0]["year"]], "forward", func() -> void: app.open_file(saves[0]["path"])])
	made.append(["New " + called, "Pick a school" if college else "Pick a team", "team", func() -> void: app.dive(func(next: Canvas) -> void: Office.choose(next, edition.get_slice("_", 0), college), "New " + called)])
	made.append(["Load", "%d saved" % saves.size(), "calendar", func() -> void: app.dive(func(next: Canvas) -> void: Office.files(next), "Saved franchises")])
	made.append(["Mods and rosters", "Your own names and logos", "settings", func() -> void: app.dive(func(next: Canvas) -> void: ModPages.desk(next), "Mods and rosters")])
	made.append(["All games", "Seven of them", "trophy", func() -> void:
		app.only = ""
		app.title()])
	made.append(["Quit", "", "portal", func() -> void: app.quit()])
	return made


## The team in the picture: the one of the last franchise, or another one every time.
static func _team(on: Canvas, saves: Array) -> Club:
	var edition: String = on.app.only
	var list: Array = Mods.read(edition, "")["data"]["clubs"]
	var at := randi() % list.size() if not Motion.still else 7
	if not saves.is_empty():
		for i in list.size():
			if (saves[0]["team"] as String) in [list[i]["city"], list[i]["name"], "%s %s" % [list[i]["city"], list[i]["name"]]]:
				at = i
	var one: Dictionary = list[at]
	var club := Club.new()
	club.id = one["id"]
	club.city = one["city"]
	club.name = one["name"]
	club.primary = Color(str(one["primary"]))
	club.secondary = Color(str(one["secondary"]))
	club.badge = at % 6
	club.home = edition
	return club


static func _first(press: Press) -> void:
	(func() -> void:
		if is_instance_valid(press) and press.is_inside_tree():
			press.grab_focus()).call_deferred()


## A button whose picture is painted here: `draws` gets the sheet, its size and whether it is chosen.
static func _own(on: Canvas, place: Rect2, name: String, does: Callable, draws: Callable, i: int) -> Press:
	var sheet := on.sheet(place)
	sheet.pivot_offset = Vector2(0, place.size.y / 2.0)
	var press := Press.make(sheet, Rect2(Vector2.ZERO, place.size), name, does, "bare")
	press.quiet_box = true
	sheet.paint(func(to: Canvas) -> void: draws.call(to, place.size, press.is_hot()))
	for change: Signal in [press.mouse_entered, press.mouse_exited, press.focus_entered, press.focus_exited]:
		change.connect(sheet.queue_redraw)
	Motion.deal(sheet, i, Vector2(-40, 0))
	return press


static func _record(saves: Array) -> String:
	return "%s, %d, %s" % [saves[0]["team"], saves[0]["year"], saves[0]["record"]]


# Pro baseball: plaster and brush strokes, a big star, tiles along the bottom

static func _baseball(on: Canvas) -> void:
	var look := on.look
	var saves := Office._saves(on)
	var club := _team(on, saves)
	var rows := _rows(on, saves)
	var gold := Look.light_enough(look.second, 4.0)
	on.paint(func(to: Canvas) -> void:
		to.draw_colored_polygon(PackedVector2Array([Vector2(0, 96), Vector2(760, 96), Vector2(590, 560), Vector2(0, 560)]), Color(0.045, 0.052, 0.065, 0.95))
		to.draw_colored_polygon(PackedVector2Array([Vector2(772, 96), Vector2(792, 96), Vector2(622, 560), Vector2(602, 560)]), gold)
		look.say(to, Rect2(56, 128, 600, 44), "BON SPORTS", look.head_tilted, 38, gold)
		look.say(to, Rect2(52, 160, 640, 112), "PRO BASEBALL", look.head_tilted, 108, Color.WHITE)
		look.say(to, Rect2(56, 274, 560, 32), "FRANCHISE", look.head, 30, look.quiet)
		to.draw_rect(Rect2(56, 322, 520, 2), Color(1, 1, 1, 0.16))
		Emblem.draw(to, club, Rect2(56, 344, 120, 120))
		look.say(to, Rect2(196, 348, 400, 24), "YOUR LAST FRANCHISE" if not saves.is_empty() else "IN THE SPOTLIGHT", look.label, 19, gold)
		look.say(to, Rect2(196, 374, 400, 46), club.full().to_upper(), look.head, 38, Color.WHITE)
		look.say(to, Rect2(196, 422, 400, 30), "Season %d, %s" % [saves[0]["year"], saves[0]["record"]] if not saves.is_empty() else "Lead them to a title", look.strong, 17, look.quiet)
		look.say(to, Rect2(56, 496, 520, 28), "Every game of your team can be watched in 3D.", look.body, 17, look.quiet)
		to.draw_rect(Rect2(0, 692, 1280, 28), Color(0.03, 0.035, 0.042, 0.94))
		look.say(to, Rect2(24, 692, 700, 28), "Arrows  Move     Enter  Open     Esc  Back", look.label, 16, look.quiet))
	var photo := on.sheet(Rect2(650, 0, 630, 560))
	photo.clip_contents = true
	Motion.breathe(Person.make(photo, "star_0", club, Rect2(10, 8, 590, 805)), 1.03)
	var wide := 1232.0 / rows.size()
	for i in rows.size():
		var row: Array = rows[i]
		var press := _own(on, Rect2(24 + i * wide, 574, wide - 8, 106), row[0], row[3], func(to: Canvas, size: Vector2, hot: bool) -> void:
			to.draw_rect(Rect2(Vector2.ZERO, size), look.deep if hot else Color("101216"))
			to.draw_rect(Rect2(0, 0, size.x, 4), gold if hot else Color("3a4048"))
			Look.icon(to, row[2], Rect2(size.x / 2 - 15, 14, 30, 30), gold if hot else Color.WHITE)
			look.say(to, Rect2(6, 46, size.x - 12, 30), (row[0] as String).to_upper(), look.head, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, Rect2(6, 74, size.x - 12, 22), row[1], look.label, 16, Color(1, 1, 1, 0.72), HORIZONTAL_ALIGNMENT_CENTER), i)
		if i == 0:
			_first(press)


# Pro football: the studio, a stadium window with a shield, silver bars

static func _football(on: Canvas) -> void:
	var look := on.look
	var saves := Office._saves(on)
	var club := _team(on, saves)
	var rows := _rows(on, saves)
	on.paint(func(to: Canvas) -> void:
		look.shade(to, Rect2(0, 0, 1280, 26), Color("2d3138"), Color("0b0d11"))
		look.shade(to, Rect2(0, 26, 1280, 26), Color("020304"), Color("101318"))
		to.draw_rect(Rect2(0, 51, 1280, 1), Color(1, 1, 1, 0.55))
		look.say(to, Rect2(28, 4, 700, 44), "BON SPORTS PRO FOOTBALL", look.head_tilted, 30, Color.WHITE)
		look.say(to, Rect2(860, 4, 392, 44), "Main menu", look.label, 17, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		look.shade(to, Rect2(0, 690, 1280, 14), Color("3a3f47"), Color("14171c"))
		to.draw_rect(Rect2(0, 704, 1280, 16), Color("07080b"))
		to.draw_rect(Rect2(0, 689, 1280, 1), Color(1, 1, 1, 0.45))
		var x := 24.0
		for one: Array in [["Enter", "Select"], ["Esc", "Back"]]:
			x += look.key_cap(to, Vector2(x, 696), one[0], one[1])
		look.say(to, Rect2(1144, 690, 116, 30), "BON SPORTS", look.head_tilted, 17, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT))
	Ticker.make(on, Rect2(260, 691, 862, 28), ["32 teams start even", "Every team has a playbook of its own", "Your scouts are waiting for the draft board", "Sundays start here"])
	var glass := on.sheet(Rect2(24, 76, 760, 590))
	glass.clip_contents = true
	var photo := glass.sheet(Rect2(-140, 0, 1068, 590))
	photo.paint(func(to: Canvas) -> void: to.draw_texture_rect(Person.picture("stands"), Rect2(Vector2.ZERO, photo.size), false))
	Motion.breathe(photo, 1.06, 14.0)
	var color := Look.dark_enough(club.primary, 4.0)
	glass.sheet(Rect2(0, 0, 760, 590)).paint(func(to: Canvas) -> void:
		look.shade(to, Rect2(0, 0, 760, 590), Color(color, 0.12), Color(color, 0.55))
		look.shade(to, Rect2(0, 0, 760, 120), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0)))
	var plate := glass.sheet(Rect2(36, 60, 350, 326))
	plate.paint(func(to: Canvas) -> void: look.shield(to, Rect2(Vector2.ZERO, plate.size), club))
	Motion.deal(plate, 1, Vector2(-70, 0))
	var star := glass.sheet(Rect2(330, 24, 470, 640))
	Motion.breathe(Person.make(star, "star_1", club, Rect2(Vector2.ZERO, star.size)), 1.025)
	glass.sheet(Rect2(0, 0, 760, 590)).paint(func(to: Canvas) -> void:
		look.shade(to, Rect2(0, 380, 760, 210), Color(0, 0, 0, 0), Color(0, 0, 0, 0.94))
		look.say(to, Rect2(28, 492, 700, 24), "YOUR LAST FRANCHISE" if not saves.is_empty() else "PICK UP THE PHONE, COACH", look.strong, 17, look.mark)
		look.say(to, Rect2(28, 514, 700, 46), _record(saves).to_upper() if not saves.is_empty() else "RUN THE %s" % club.name.to_upper(), look.head, 33, Color.WHITE)
		look.window(to, Rect2(0, 0, 760, 590)))
	# The silver bars. The chosen one turns orange.
	var tall := 590.0 / rows.size()
	for i in rows.size():
		var row: Array = rows[i]
		var press := _own(on, Rect2(804, 76 + i * tall, 452, tall - 8), row[0], row[3], func(to: Canvas, size: Vector2, hot: bool) -> void:
			look.silver(to, Rect2(Vector2.ZERO, size), Color("ffd27d") if hot else look.SILVER, look.ORANGE if hot else look.SILVER_DARK)
			var middle := size.y / 2.0
			Look.icon(to, row[2], Rect2(20, middle - 16, 32, 32), look.DARK_INK)
			look.say(to, Rect2(70, middle - 27, size.x - 130, 32), (row[0] as String).to_upper(), look.head, 25, look.DARK_INK)
			look.say(to, Rect2(70, middle + 4, size.x - 130, 22), row[1], look.strong, 15, Color("3d434c") if not hot else look.DARK_INK)
			to.draw_colored_polygon(PackedVector2Array([Vector2(size.x - 34, middle - 9), Vector2(size.x - 20, middle), Vector2(size.x - 34, middle + 9)]), Color("4a5058")), i)
		if i == 0:
			_first(press)


# Pro basketball: huge leaning words on black, a star in his team's light

static func _basketball(on: Canvas) -> void:
	var look := on.look
	var saves := Office._saves(on)
	var club := _team(on, saves)
	var rows := _rows(on, saves)
	var glow := Look.light_enough(club.primary if club.primary.get_luminance() > 0.12 else club.secondary, 2.4)
	on.paint(func(to: Canvas) -> void:
		look.shade(to, Rect2(520, 0, 760, 720), Color(0, 0, 0, 0), Color(glow, 0.42), true)
		look.band(to, Vector2(1280, 720), 860, 170, Color(glow, 0.20), -0.34)
		look.band(to, Vector2(1280, 720), 1090, 24, Color(glow, 0.55), -0.34)
		look.say(to, Rect2(470, 150, 820, 420), club.id, look.head_tilted, 430, Color(glow, 0.20), HORIZONTAL_ALIGNMENT_CENTER))
	var photo := on.sheet(Rect2(600, 0, 640, 720))
	photo.clip_contents = true
	var star := photo.sheet(Rect2(10, 30, 620, 845))
	var man := Man.new()
	man.face = 4 if Motion.still else randi() % 26
	man.number = 23
	Basketball.star(star, man, Rect2(Vector2.ZERO, star.size), club)
	Motion.breathe(star, 1.025)
	on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void:
		look.shade(to, Rect2(560, 560, 720, 160), Color(0, 0, 0, 0), Color(0, 0, 0, 0.94))
		look.say(to, Rect2(60, 44, 560, 30), "BON SPORTS", look.head_tilted, 24, look.mark)
		look.say(to, Rect2(56, 66, 640, 74), "PRO BASKETBALL", look.head_tilted, 58, Color.WHITE)
		to.draw_rect(Rect2(60, 150, 130, 5), look.mark)
		Emblem.draw(to, club, Rect2(1010, 606, 82, 82))
		look.say(to, Rect2(640, 612, 356, 36), club.full().to_upper(), look.head_tilted, 25, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(640, 648, 356, 28), "Season %d, %s" % [saves[0]["year"], saves[0]["record"]] if not saves.is_empty() else "They need a new boss", look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		look.say(to, Rect2(60, 672, 500, 28), "Arrows Move    Enter Open    Esc Back", look.label, 14, look.quiet))
	for i in rows.size():
		var row: Array = rows[i]
		var press := _own(on, Rect2(40, 182 + i * 80, 540, 72), row[0], row[3], func(to: Canvas, size: Vector2, hot: bool) -> void:
			var x := 20.0
			if hot:
				to.draw_colored_polygon(PackedVector2Array([Vector2(18, 0), size * Vector2(1, 0), Vector2(size.x - 24, size.y), Vector2(-6, size.y)]), look.mark)
				x = 34.0
			var ink: Color = look.ink_on(look.mark) if hot else Color.WHITE
			look.say(to, Rect2(x, 2, size.x - 60, 46), (row[0] as String).to_upper(), look.head_tilted, 36, ink)
			look.say(to, Rect2(x, 44, size.x - 60, 24), row[1], look.strong, 15, Color(ink, 0.75)), i)
		if i == 0:
			_first(press)


# College baseball: blue glass between two arcs, stars, a red strip of news

static func _dynasty(on: Canvas) -> void:
	var look := on.look
	var saves := Office._saves(on)
	var club := _team(on, saves)
	var rows := _rows(on, saves)
	var data: Dictionary = Mods.read("baseball_college", "")["data"]
	var photo := on.sheet(Rect2(690, 46, 590, 607))
	photo.clip_contents = true
	Motion.breathe(Person.make(photo, "star_0", club, Rect2(-8, 8, 590, 805)), 1.025)
	var front := on.sheet(Rect2(0, 0, 1280, 720))
	front.paint(func(to: Canvas) -> void:
		Dynasty._arc(to, 0, 44, 14)
		look.say(to, Rect2(320, 2, 640, 50), "College baseball", look.head, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(24, 0, 260, 44), "Main menu", look.head, 22, Color.WHITE)
		Dynasty._arc(to, 720, 681, -4)
		look.glass(to, Rect2(60, 654, 1130, 24), look.RED, look.RED_DARK, 2.0)
		to.draw_rect(Rect2(60, 653, 1130, 1.5), look.SILVER)
		to.draw_colored_polygon(PackedVector2Array([Vector2(1172, 652), Vector2(1280, 652), Vector2(1280, 680), Vector2(1158, 680)]), Color("eef2f8"))
		look.say(to, Rect2(1174, 652, 96, 28), "BonSports", look.head, 19, look.RED, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(700, 684, 556, 34), "Enter Open   Esc Back", look.label, 17, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)
		# The school on its plate.
		var plate := Rect2(40, 80, 700, 150)
		look.glass(to, plate, look.BLUE, look.BLUE_DARK)
		look.glass(to, Rect2(40, 80, 700, 46), Color("f3f6fa"), Color("a9b4c4"), 7.0, false, "top")
		look.glass(to, Rect2(40, 126, 700, 42), Look.dark_enough(club.primary, 5.0).lightened(0.10), Look.dark_enough(club.primary, 5.0).darkened(0.30), 0.01)
		to.draw_rect(Rect2(40, 168, 700, 1.5), look.SILVER)
		look.rim(to, plate)
		Emblem.draw(to, club, Rect2(52, 74, 162, 162))
		look.say(to, Rect2(226, 80, 500, 46), club.city, look.head, 34, Color("131a28"), HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(226, 126, 500, 42), club.name, look.head, 29, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(226, 172, 500, 54), "Your dynasty: %d, %s" % [saves[0]["year"], saves[0]["record"]] if not saves.is_empty() else "Will this be your school?", look.head, 22, look.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	Ticker.make(on, Rect2(88, 654, 1072, 24), ["%d schools" % (data["clubs"] as Array).size(), "The road to Bonmaha starts in February"] + (data["slogans"] as Array).slice(0, 8))
	on.sheet(Rect2(0, 0, 1280, 720)).paint(func(to: Canvas) -> void:
		to.draw_circle(Vector2(54, 684), 30, Color("04060c"), true, -1, true)
		to.draw_circle(Vector2(54, 684), 28, look.SILVER, true, -1, true)
		to.draw_circle(Vector2(54, 684), 25, look.RED, true, -1, true)
		look.star(to, Vector2(54, 672), 7, Color.WHITE)
		look.say(to, Rect2(28, 678, 52, 22), "Bon", look.head, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	for i in rows.size():
		var press := Press.make(on, Rect2(40, 252 + i * 64, 560, 54), rows[i][0], rows[i][3], "line")
		press.under = rows[i][1]
		Motion.deal(press, i, Vector2(-40, 0))
		if i == 0:
			_first(press)


# All games

const COVER := Vector2(227, 283)


## The covers of all seven: the pro games on top, the college games below. The last place tells about the chosen one.
static func _all(on: Canvas) -> void:
	var look := on.look
	var app := on.app
	var saves := Office._saves(on)
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.025, 0.035, 0.80))
		look.say(to, Rect2(40, 28, 240, 60), "BON", look.head_tilted, 66, Color.WHITE)
		look.say(to, Rect2(40, 90, 240, 60), "SPORTS", look.head_tilted, 66, Color.WHITE)
		look.say(to, Rect2(42, 168, 240, 30), "Pick a game", look.body, 20, look.quiet)
		look.say(to, Rect2(290, 640, 950, 30), "Arrows  Move     Enter  Play", look.label, 16, look.quiet))
	Press.make(on, Rect2(40, 226, 226, 46), "Saved franchises (%d)" % saves.size(), func() -> void: app.dive(func(next: Canvas) -> void: Office.files(next), "Saved franchises"), "plain")
	Press.make(on, Rect2(40, 282, 226, 46), "Mods and rosters", func() -> void: app.dive(func(next: Canvas) -> void: ModPages.desk(next), "Mods and rosters"), "plain")
	Press.make(on, Rect2(40, 338, 226, 46), "Quit", func() -> void: app.quit(), "plain")
	var chosen := [GAMES[0]]
	var about := on.sheet(Rect2(_spot(GAMES.size()), COVER))
	about.paint(func(to: Canvas) -> void:
		var one: Array = chosen[0]
		var mine := saves.filter(func(save: Dictionary) -> bool: return "%s_%s" % [save["sport"], "college" if save["college"] else "pro"] == one[0])
		look.say(to, Rect2(8, 6, COVER.x - 8, 40), (one[1] as String).to_upper(), look.head, 27, Color.WHITE)
		to.draw_rect(Rect2(8, 48, 60, 4), Look.light_enough(Color(one[4][0]), 3.0))
		to.draw_multiline_string(look.body, Vector2(8, 82), one[2], HORIZONTAL_ALIGNMENT_LEFT, COVER.x - 8, 18, 4, look.quiet)
		if not mine.is_empty():
			look.say(to, Rect2(8, 190, COVER.x - 8, 24), "YOUR LAST ONE", look.label, 16, look.quiet)
			to.draw_multiline_string(look.strong, Vector2(8, 234), _record(mine), HORIZONTAL_ALIGNMENT_LEFT, COVER.x - 8, 18, 2, Color.WHITE))
	for i in GAMES.size():
		var press := _tile(on, GAMES[i], Rect2(_spot(i), COVER), i, func() -> void:
			chosen[0] = GAMES[i]
			about.queue_redraw())
		if i == 0:
			_first(press)


static func _spot(i: int) -> Vector2:
	return Vector2(290 + (i % 4) * (COVER.x + 14), 36 + i / 4 * (COVER.y + 14))


## One game as its cover. Under the mouse or the arrow keys it comes nearer and lights up. A click opens its main menu.
static func _tile(on: Canvas, one: Array, place: Rect2, i: int, chooses: Callable) -> Press:
	var edition: String = one[0]
	var size := place.size
	var whole := on.sheet(place)
	whole.pivot_offset = size / 2.0
	var picture: Texture2D = load("res://art/covers/%s.webp" % edition)
	whole.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var hot := [false]
	whole.paint(func(to: Canvas) -> void:
		if hot[0]:
			to.draw_rect(Rect2(Vector2(-5, -5), size + Vector2(10, 10)), Color.WHITE)
		else:
			to.draw_rect(Rect2(Vector2(3, 5), size), Color(0, 0, 0, 0.45))
		to.draw_texture_rect(picture, Rect2(Vector2.ZERO, size), false))
	var folder := program(one)
	var does := func() -> void: _start(on.app, one, folder)
	if (one[5] as Array).is_empty():
		does = func() -> void:
			on.app.only = edition
			on.app.title()
	var press := Press.make(whole, Rect2(Vector2.ZERO, size), one[1], does, "bare")
	press.quiet_box = true
	press.focus_entered.connect(func() -> void:
		hot[0] = true
		chooses.call()
		Motion.lift(whole, true, 1.04)
		whole.queue_redraw())
	press.focus_exited.connect(func() -> void:
		hot[0] = false
		Motion.lift(whole, false)
		whole.queue_redraw())
	press.mouse_entered.connect(press.grab_focus)
	Motion.deal(whole, i)
	return press


## Where the program of a game is on this computer: next to this one. Empty if it isn't there.
static func program(one: Array) -> String:
	for folder: String in one[5]:
		var whole := ProjectSettings.globalize_path("res://").path_join(folder).simplify_path()
		if FileAccess.file_exists(whole.path_join("project.godot")):
			return whole
	return ""


static func _start(app: Control, one: Array, folder: String) -> void:
	if folder == "":
		app.say("%s isn't next to this game. Put its folder beside this one." % one[1])
	elif OS.create_process(OS.get_executable_path(), ["--path", folder]) < 0:
		app.say("%s could not be started." % one[1])
	else:
		app.say("%s is starting..." % one[1])
