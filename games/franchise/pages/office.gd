class_name Office
extends RefCounted
## Everything that moves a franchise on: starting and loading one, playing ahead, box scores, the playoffs and the summer.

const STAGES := {"playoffs": "Playoffs", "awards": "Awards", "arbitration": "Arbitration", "contracts": "Contracts", "market": "Free agents", "draft": "Draft", "rule5": "Rule 5", "signing": "Signing day", "portal": "Transfer portal", "camp": "Camp"}


static func stages(w: World) -> Array:
	return ["playoffs", "awards", "signing", "portal", "camp"] if w.college else (["playoffs", "awards", "arbitration", "contracts", "market", "rule5", "camp"] if Farm.on(w) and w.phase != "draft" else ["playoffs", "awards", "contracts", "market", "draft", "camp"])


static func _title_font(on: Canvas) -> Font:
	return on.look.head if on.world.sport == Sport.BASEBALL else on.look.strong


# Starting

static func title(on: Canvas) -> void:
	on.app.wear(on.app.only if on.app.only != "" else "baseball_pro")
	on.look = on.app.look
	MainMenu.page(on)


static func _edition(one: Array) -> String:
	return "%s_%s" % [one[0], "college" if one[1] else "pro"]


## The saved franchises, of one game when only that one was opened.
static func _saves(on: Canvas) -> Array:
	return Keeper.list().filter(func(save: Dictionary) -> bool: return on.app.only == "" or _edition([save["sport"], save["college"]]) == on.app.only)


## Which team to run.
static func choose(on: Canvas, sport: String, college: bool, pack := "", rosters := {}) -> void:
	var edition := "%s_%s" % [sport, "college" if college else "pro"]
	on.app.wear(edition)
	on.look = on.app.look
	var look := on.look
	var data: Dictionary = Mods.read(edition, pack)["data"]
	on.paint(func(to: Canvas) -> void:
		look.top(to, "Choose your %s" % ("school" if college else "team"))
		if college:
			look.say(to, Rect2(700, 18, 540, 48), "Stars show how famous the program is", look.label, 16, Color(1, 1, 1, 0.72), HORIZONTAL_ALIGNMENT_RIGHT))
	Press.make(on, Rect2(40, 24, 110, 38), "Back", on.app.back)
	SandboxPage.offer(on, Rect2(640, 24, 220, 38))
	var list: Array = data["clubs"]
	if college:
		var schools: Array = data["groups"].map(func(_name: String) -> Array: return [])
		for i in list.size():
			var one: Dictionary = list[i]
			var club := Club.new()
			club.id = one["id"]
			club.city = one["city"]
			club.name = one["name"]
			club.primary = Color(str(one["primary"]))
			club.secondary = Color(str(one["secondary"]))
			club.level = one["level"]
			club.badge = i % 6
			club.pack = pack
			club.home = edition
			schools[int(one["group"])].append(club)
		var sheet := on.sheet(Rect2(300, 118, 940, 582))
		var at := [0]
		var show := func(group: int) -> void:
			at[0] = group
			on.queue_redraw()
			sheet.wipe()
			Shared._school_grid(sheet, schools[group], func(club: Club) -> void: on.app.begin(sport, college, club.id, pack, rosters))
		on.paint(func(to: Canvas) -> void:
			look.say(to, Rect2(300, 82, 400, 32), data["groups"][at[0]], look.head, 24, Color.WHITE)
			look.say(to, Rect2(700, 82, 534, 32), "\"%s\"" % data["slogans"][at[0]], look.body, 16, Color(1, 1, 1, 0.72), HORIZONTAL_ALIGNMENT_RIGHT))
		var series: Array = data.get("series", []).map(func(one: float) -> int: return int(one))
		Shared.conferences(on, Rect2(40, 82, 248, 612), data["groups"], series, data.get("series_names", []), 0, show)
		show.call(0)
		return
	var across := 8
	var down := ceili(list.size() / float(across))
	var cell := Vector2(1200.0 / across, 612.0 / down)
	for i in list.size():
		var one: Dictionary = list[i]
		var club := Club.new()
		club.id = one["id"]
		club.city = one["city"]
		club.name = one["name"]
		club.primary = Color(str(one["primary"]))
		club.secondary = Color(str(one["secondary"]))
		club.badge = i % 6
		club.pack = pack
		club.home = edition
		var place := Rect2(Vector2(40, 82) + Vector2(i % across, i / across) * cell, cell - Vector2(6, 6))
		on.paint(func(to: Canvas) -> void:
			look.team_tile(to, place, club, true))
		Press.make(on, place, club.full(), func() -> void: on.app.begin(sport, college, club.id, pack, rosters), "bare")


static func files(on: Canvas) -> void:
	var look := on.look
	on.paint(func(to: Canvas) -> void:
		look.top(to, "Saved franchises")
		look.box_strip(to, Rect2(40, 82, 1200, 560)))
	Press.make(on, Rect2(40, 24, 110, 38), "Back", on.app.back)
	var saves := _saves(on)
	if saves.is_empty():
		on.paint(func(to: Canvas) -> void: look.say(to, Rect2(40, 82, 1200, 560), "Nothing saved yet. Start a new franchise.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var table := DataTable.make(on, Rect2(48, 90, 1184, 544), [["Team", 3, "strong", func(one: Dictionary) -> String: return one["team"]], ["Game", 2, "text", func(one: Dictionary) -> String: return "%s %s" % ["College" if one["college"] else "Pro", one["sport"]]], ["Season", 1, "num", func(one: Dictionary) -> int: return one["year"]], ["Record", 1, "num", func(one: Dictionary) -> String: return one["record"]], ["Titles", 1, "num", func(one: Dictionary) -> int: return one["titles"]], ["Saved", 2, "text", func(one: Dictionary) -> String: return Time.get_datetime_string_from_unix_time(int(one["time"]) + Time.get_time_zone_from_system()["bias"] * 60, true).left(16)]], saves, 40)
	table.opened.connect(func(one: Dictionary) -> void: on.app.open_file(one["path"]))
	var sure := [""]
	Press.make(on, Rect2(40, 654, 260, 46), "Open", func() -> void: on.app.open_file(table.things[table.at]["path"]), "main")
	Press.make(on, Rect2(312, 654, 200, 46), "Delete", func() -> void:
		var path: String = table.things[table.at]["path"]
		if sure[0] != path:
			sure[0] = path
			on.app.say("Press Delete again to delete this franchise for good.")
			return
		DirAccess.remove_absolute(path)
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		on.app.again(), "plain")


# Playing ahead

static func ahead(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var choices: Array = [["game", Season.button(w), "Stops at your box score."], ["week", "Sim one week", "Seven days, everybody's games."]]
	if w.phase == "season":
		if w.sport != Sport.FOOTBALL:
			choices.append(["month", "Sim one month", "Four weeks. Check for injuries after."])
		else:
			choices.append(["month", "Sim four weeks", "Your game plan and depth chart stay as they are."])
		if Farm.on(w) and w.drafted != w.year:
			choices.append(["draft", "Sim to the draft", "It is on %s." % w.date_text(w.draft_day)])
		choices.append(["end", "Sim to the playoffs", "Stops for the draft in July." if Farm.on(w) and w.drafted != w.year else "The rest of the season. You can stop it at any time."])
	else:
		choices.append(["end", "Sim to the champion", "All of the playoffs. You can stop it at any time."])
	on.paint(func(to: Canvas) -> void: look.say(to, Rect2(300, 116, 680, 46), "How far?", look.head, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var coming := w.club_games(w.user).filter(func(game: Dictionary) -> bool: return not game["played"])
	for i in choices.size():
		var y := 176 + i * (100 if choices.size() < 5 else 86)
		# Who is on the way.
		var until: int = {"week": w.today + 7, "month": w.today + 28, "draft": w.draft_day}.get(choices[i][0], 100000)
		var foes := coming.filter(func(game: Dictionary) -> bool: return int(game["day"]) < until).slice(0, 1 if choices[i][0] == "game" else 10)
		Press.make(on, Rect2(300, y, 300, 78), choices[i][1], func() -> void: on.app.play(choices[i][0]), "main")
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(600, y, 380, 78), look.box)
			look.say(to, Rect2(622, y + (4 if not foes.is_empty() else 0), 350, 32 if not foes.is_empty() else 78), choices[i][2], look.body, 16, look.ink)
			for k in foes.size():
				Emblem.draw(to, foes[k]["away"] if foes[k]["home"] == w.user else foes[k]["home"], Rect2(620 + k * 35, y + 38, 32, 32)))


# Box scores

static func box(on: Canvas, game: Dictionary) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var ball := w.sport == Sport.BASEBALL
	var away: Club = game["away"]
	var home: Club = game["home"]
	var card: Dictionary = game["box"]
	var line: Array = card["line"]
	var mine_won: bool = (game["home_score"] > game["away_score"]) == (home == w.user)
	var shown := Networks.plan(w, game)
	var title := Networks.title(shown)
	var top := Rect2(all.position, Vector2(all.size.x, 128))
	on.paint(func(to: Canvas) -> void:
		to.draw_rect(top, look.box)
		var heads: Array = []
		var many: int = (line[0] as Array).size()
		if ball:
			for i in many:
				heads.append(str(i + 1))
			heads.append_array(["R", "H"])
		else:
			heads = ["1", "2", "3", "4"]
			if w.sport == Sport.BASKETBALL:
				for i in int(card["extra"]):
					heads.append("OT" if card["extra"] == 1 else "OT%d" % (i + 1))
			elif card["extra"]:
				heads.append("OT")
			heads.append("Total")
		# The score by innings or quarters, right of the network's score graphic.
		var left := top.position.x + 640
		var wide := minf(56.0, (top.end.x - left - 100) / heads.size())
		var from := top.end.x - 12 - wide * heads.size()
		for i in heads.size():
			look.say(to, Rect2(from + i * wide, top.position.y + 4, wide, 20), heads[i], look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		for side in 2:
			var club: Club = [away, home][side]
			var y := top.position.y + 25 + side * 32
			to.draw_rect(Rect2(left, y, top.end.x - left - 8, 30), look.stripe)
			Emblem.draw(to, club, Rect2(left + 5, y + 1, 28, 28))
			look.say(to, Rect2(left + 38, y, from - left - 42, 30), club.id, look.strong, 16, look.ink)
			var values: Array = []
			if ball:
				for i in many:
					values.append(str(line[side][i]) if i < line[side].size() else "x")
				values.append_array([str(game["away_score" if side == 0 else "home_score"]), str(card["hits"][side])])
			else:
				for i in heads.size() - 1:
					values.append(str(line[side][i]))
				values.append(str(game["away_score" if side == 0 else "home_score"]))
			for i in values.size():
				var total := i == values.size() - (2 if ball else 1)
				look.say(to, Rect2(from + i * wide, y, wide, 30), values[i], look.head if total else look.label, 23 if total else 18, look.ink, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(left + 4, top.position.y + 92, 140, 32), "YOU WIN" if mine_won else "YOU LOSE", look.head_tilted, 28, Look.GOOD if mine_won else Look.BAD)
		look.say(to, Rect2(left + 150, top.position.y + 92, 90, 32), w.user.record(), look.strong, 18, look.ink)
		look.say(to, Rect2(left + 236, top.position.y + 92, top.end.x - left - 248, 32), w.date_text(game["day"]) if title == "" else title, look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))
	var bug := FranchiseBug.bug(w.sport, shown, game)
	FranchiseBug.put(on, bug, Rect2(top.position + Vector2(14, 8), Vector2(612, 112)))
	bug.jump(FranchiseBug.final(w.sport, game))
	var under := Rect2(all.position + Vector2(0, 138), all.size - Vector2(0, 138))
	if ball:
		_ball_box(on, card, [away, home], under)
	elif w.sport == Sport.BASKETBALL:
		Basketball.box(on, card, [away, home], under)
	else:
		_grid_box(on, card, [away, home], under)


static func _men(card: Dictionary, club: Club, has: Callable, worth: Callable) -> Array:
	var found: Array = []
	for man: Man in card["men"]:
		if (man.club == club or card.get("sides", {}).get(man) == club) and has.call(card["men"][man]):
			found.append(man)
	found.sort_custom(func(a: Man, b: Man) -> bool: return worth.call(card["men"][a]) > worth.call(card["men"][b]))
	return found


static func _ball_box(on: Canvas, card: Dictionary, clubs: Array, under: Rect2) -> void:
	var look := on.look
	var n := func(did: Dictionary, key: String) -> int: return int(did.get(key, 0))
	on.paint(func(to: Canvas) -> void:
		for side in 2:
			var club: Club = clubs[side]
			var place := Rect2(under.position + Vector2(side * (under.size.x / 2 + 5), 0), Vector2(under.size.x / 2 - 5, under.size.y))
			to.draw_rect(place, look.box)
			var bats := _men(card, club, func(did: Dictionary) -> bool: return did.has("pa"), func(did: Dictionary) -> float: return did["pa"])
			var arms := _men(card, club, func(did: Dictionary) -> bool: return not did.has("pa") and did.has("g"), func(did: Dictionary) -> float: return float(did.get("gs", 0)) * 100 + did.get("outs", 0))
			var tall := minf(24.0, (place.size.y - 60) / (bats.size() + arms.size()))
			var y := place.position.y + 4
			for part in 2:
				var men: Array = bats if part == 0 else arms
				var heads: Array = ["AB", "R", "H", "HR", "RBI", "BB", "K"] if part == 0 else ["Inn.", "H", "R", "BB", "K"]
				look.say(to, Rect2(place.position.x + 12, y, 240, 22), "Batting" if part == 0 else "Pitching", look.head, 18, look.mark)
				var wide := 48.0
				var from := place.end.x - 8 - wide * heads.size()
				for i in heads.size():
					look.say(to, Rect2(from + i * wide, y, wide, 22), heads[i], look.label, 16, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
				y += 23
				for k in men.size():
					var man: Man = men[k]
					var did: Dictionary = card["men"][man]
					if k % 2 == 0:
						to.draw_rect(Rect2(place.position.x + 4, y, place.size.x - 8, tall), look.stripe)
					var mark := ""
					if part == 1:
						mark = "  W" if man == card["winner"] else ("  L" if man == card["loser"] else ("  S" if did.has("sv") else ""))
					look.say(to, Rect2(place.position.x + 12, y, 36, tall), man.place, look.label, 15, look.quiet)
					look.say(to, Rect2(place.position.x + 48, y, 220, tall), man.full() + mark, look.strong, 15, look.ink)
					var outs: int = n.call(did, "outs")
					var values: Array = [n.call(did, "ab"), n.call(did, "r"), n.call(did, "h"), n.call(did, "hr"), n.call(did, "rbi"), n.call(did, "bb"), n.call(did, "so")] if part == 0 else ["%d.%d" % [outs / 3, outs % 3], n.call(did, "h"), n.call(did, "er"), n.call(did, "bb"), n.call(did, "k")]
					for i in values.size():
						look.say(to, Rect2(from + i * wide, y, wide, tall), str(values[i]), look.label, 17, look.ink if str(values[i]) != "0" else look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
					y += tall
				y += 8)


static func _grid_box(on: Canvas, card: Dictionary, clubs: Array, under: Rect2) -> void:
	var look := on.look
	on.paint(func(to: Canvas) -> void:
		var room := look.panel(to, Rect2(under.position, Vector2(372, under.size.y)), "Team numbers")
		var rows: Array = [["Total yards", func(t: Dictionary) -> int: return t["pass"] + t["run"]], ["Passing", func(t: Dictionary) -> int: return t["pass"]], ["Running", func(t: Dictionary) -> int: return t["run"]], ["First downs", func(t: Dictionary) -> int: return t["first"]], ["Plays", func(t: Dictionary) -> int: return t["plays"]], ["Lost the ball", func(t: Dictionary) -> int: return t["lost"]], ["Times sacked", func(t: Dictionary) -> int: return t["sacks"]]]
		# Games from before there were flags don't have them.
		if (card["total"][0] as Dictionary).has("flags"):
			rows.append(["Penalties and yards", func(t: Dictionary) -> String: return "%d - %d" % [t["flags"], t["flag_yards"]]])
		var tall := room.size.y / rows.size()
		for i in rows.size():
			var spot := Rect2(room.position + Vector2(0, i * tall), Vector2(room.size.x, tall - 4))
			to.draw_rect(spot, look.stripe)
			look.say(to, spot, rows[i][0], look.label, 15, look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
			look.say(to, spot.grow_individual(-16, 0, -16, 0), str(rows[i][1].call(card["total"][0])), look.head, 22, look.ink)
			look.say(to, spot.grow_individual(-16, 0, -16, 0), str(rows[i][1].call(card["total"][1])), look.head, 22, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		var costly: Array = card.get("flags", [])
		var low := 0.0 if costly.is_empty() else 46.0 + costly.size() * 30.0
		if low > 0.0:
			var room_low := look.panel(to, Rect2(under.position + Vector2(382, under.size.y - low), Vector2(452, low)), "Costliest flags")
			for i in costly.size():
				var at := Rect2(room_low.position + Vector2(0, i * 30 - 4), Vector2(room_low.size.x, 27))
				var by: Club = clubs[costly[i][1]]
				to.draw_rect(at, look.stripe)
				to.draw_rect(Rect2(at.position, Vector2(4, 27)), Look.light_enough(by.primary if by.primary.get_luminance() > 0.12 else by.secondary, 2.0))
				look.say(to, Rect2(at.position + Vector2(14, 0), Vector2(256, 27)), ("OT  " if costly[i][0] == 4 else "Q%d  " % (costly[i][0] + 1)) + costly[i][2], look.strong, 14, look.ink)
				look.say(to, at.grow_individual(-250, 0, -10, 0), costly[i][3], look.label, 13, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
			low += 10.0
		var middle := look.panel(to, Rect2(under.position + Vector2(382, 0), Vector2(452, under.size.y - low)), "Best players")
		var kinds: Array = [["yds", func(d: Dictionary) -> String: return "%d of %d, %d yards, %d TD, %d picked" % [d.get("cmp", 0), d.get("att", 0), d.get("yds", 0), d.get("td", 0), d.get("int", 0)]], ["ryds", func(d: Dictionary) -> String: return "%d runs, %d yards, %d TD" % [d.get("car", 0), d.get("ryds", 0), d.get("rtd", 0)]], ["cyds", func(d: Dictionary) -> String: return "%d catches, %d yards, %d TD" % [d.get("rec", 0), d.get("cyds", 0), d.get("ctd", 0)]], ["tkl", func(d: Dictionary) -> String: return "%d tackles, %d sacks, %d picks" % [d.get("tkl", 0), d.get("sack", 0), d.get("dint", 0)]]]
		var high := middle.size.y / 8.0
		for side in 2:
			for i in 4:
				var men := _men(card, clubs[side], func(did: Dictionary) -> bool: return did.has(kinds[i][0]), func(did: Dictionary) -> float: return float(did[kinds[i][0]]) + did.get("sack", 0) * 3.0 + did.get("dint", 0) * 4.0)
				if men.is_empty():
					continue
				var man: Man = men[0]
				var spot := Rect2(middle.position + Vector2(0, (side * 4 + i) * high), Vector2(middle.size.x, high - 3))
				to.draw_rect(spot, look.stripe)
				to.draw_rect(Rect2(spot.position, Vector2(4, spot.size.y)), Look.light_enough(clubs[side].primary if clubs[side].primary.get_luminance() > 0.12 else clubs[side].secondary, 2.0))
				look.say(to, Rect2(spot.position + Vector2(14, 0), Vector2(180, spot.size.y)), "%s  %s" % [man.place, man.short()], look.strong, 15, look.ink)
				look.say(to, spot.grow_individual(-190, 0, -10, 0), kinds[i][1].call(card["men"][man]), look.label, 14, look.ink, HORIZONTAL_ALIGNMENT_RIGHT)
		# Who had learned something by then, and whom it cost: the ones that mattered the most.
		var heads: Dictionary = card.get("heads", {})
		var minds: Array = heads.keys()
		minds.sort_custom(func(a: Man, b: Man) -> bool: return heads[a][3] > heads[b][3])
		minds = minds.slice(0, 3)
		var below := 0.0 if minds.is_empty() else 46.0 + minds.size() * 42.0
		if below > 0.0:
			var spots := look.panel(to, Rect2(under.position + Vector2(844, under.size.y - below), Vector2(under.size.x - 844, below)), "What they remembered")
			for i in minds.size():
				var at := Rect2(spots.position + Vector2(0, i * 42 - 4), Vector2(spots.size.x, 40))
				var of := 0 if minds[i] in clubs[0].men else 1
				to.draw_rect(at, look.stripe)
				to.draw_rect(Rect2(at.position, Vector2(4, 40)), Look.light_enough(clubs[of].primary if clubs[of].primary.get_luminance() > 0.12 else clubs[of].secondary, 2.0))
				look.say(to, Rect2(at.position + Vector2(12, 1), Vector2(at.size.x - 16, 20)), "%s  %s" % [heads[minds[i]][5], minds[i].short()], look.strong, 14, look.ink)
				look.say(to, Rect2(at.position + Vector2(12, 19), Vector2(at.size.x - 16, 20)), heads[minds[i]][2], look.label, 13, look.quiet)
			below += 10.0
		var right := look.panel(to, Rect2(under.position + Vector2(844, 0), Vector2(under.size.x - 844, under.size.y - below)), "How they scored")
		var big: Array = card["big"]
		var line := minf(38.0, right.size.y / maxf(big.size(), 1))
		for i in big.size():
			var one: Array = big[i]
			var y := right.position.y + i * line
			Emblem.draw(to, clubs[one[1]], Rect2(right.position.x, y + 2, minf(line - 4, 30), minf(line - 4, 30)))
			look.say(to, Rect2(right.position.x + 38, y, right.size.x - 104, line), ("OT  " if one[0] == 4 else "Q%d  " % (one[0] + 1)) + one[2], look.label, 13, look.ink)
			look.say(to, Rect2(right.end.x - 64, y, 64, line), "%d-%d" % [one[3], one[4]], look.strong, 14, look.quiet, HORIZONTAL_ALIGNMENT_RIGHT))


# The playoffs and the summer

## Where the year is: a line of stages with this one lit.
static func _strip(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var list := stages(w)
	var ball := w.sport == Sport.BASEBALL
	var y := 72.0 if ball else look.steps_at
	var room := 1232.0 if ball else 900.0
	var wide := room / list.size()
	on.paint(func(to: Canvas) -> void:
		for i in list.size():
			var place := Rect2(24 + i * wide, y, wide - 4, 32)
			var now: bool = list[i] == w.phase
			var past: bool = list.find(w.phase) > i
			to.draw_rect(place, look.deep if now else look.box)
			if now:
				to.draw_rect(Rect2(place.position + Vector2(0, 29), Vector2(place.size.x, 3)), look.mark)
			look.say(to, place, STAGES[list[i]], _title_font(on), 18 if ball else 15, Color.WHITE if now else (look.quiet if past else look.ink), HORIZONTAL_ALIGNMENT_CENTER))


static func summer(on: Canvas) -> void:
	var w := on.world
	if w.drafting:
		on.paint(func(to: Canvas) -> void:
			to.draw_rect(Rect2(24, 72, 1232, 32), on.look.deep)
			on.look.say(to, Rect2(40, 72, 600, 32), "Draft day", on.look.head, 24, Color.WHITE)
			on.look.say(to, Rect2(640, 72, 600, 32), "%s  ·  %d rounds" % [w.date_text(w.today, true), Season.DRAFT_ROUNDS[w.sport]], on.look.label, 19, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT))
		_draft_room(on)
		return
	if w.phase == "season":
		on.paint(func(to: Canvas) -> void: on.look.say(to, Shared._space(on), "Your games are done. Play on to finish everybody else's.", on.look.strong, 20, on.look.ink, HORIZONTAL_ALIGNMENT_CENTER))
		return
	_strip(on)
	match w.phase:
		"playoffs": bracket(on)
		"awards": _awards(on)
		"arbitration": PayPages.page(on)
		"contracts": _contracts(on)
		"market": Shared.free_agents(on)
		"draft": _draft_room(on)
		"rule5": FarmPages.five(on)
		"signing": _class(on)
		"portal": RecruitPages.find(on)
		_: Shared.roster(on)


static func bracket(on: Canvas) -> void:
	var w := on.world
	var all := Shared._space(on)
	if w.college:
		_college_bracket(on, all)
		return
	on.paint(func(to: Canvas) -> void:
		var room := on.look.panel(to, all, "The %d playoffs" % w.year, "%s, %s" % [w.user.full(), _state(w)])
		FranchiseBug.sign_on(to, w.sport, Networks.read(w.edition(), w.pack)["playoffs"][0], Vector2(all.get_center().x, all.position.y + 17), 26)
		_tree(to, room, w.bracket, {Sport.BASEBALL: [4, 4, 2, 1], Sport.FOOTBALL: [6, 4, 2, 1]}.get(w.sport, [8, 4, 2, 1]), Season.round_names(w), 0, w.seeding))


static func _state(w: World) -> String:
	return "still in it" if w.alive(w.user) else ("champions!" if w.phase != "playoffs" and w.history[0]["finish"] == "Champion" else ("out" if w.user in w.seeding else "missed it"))


## The big college tournaments, also as they would look if the season ended today.
static func _college_bracket(on: Canvas, all: Rect2) -> void:
	var look := on.look
	var w := on.world
	var early := w.bracket.is_empty()
	var mine := Campus.series_of(w, w.user)
	var trees: Array = []
	var fields: Array = []
	var inside: Array = []
	for series in Campus.many_series(w):
		var top := Campus.field(w, series) if early else (w.seeding if series == mine else w.other_seeding)
		inside.append_array(top)
		fields.append(top)
		trees.append([Campus.opening(top)] if early else (w.bracket if series == mine else w.other_bracket))
	var names: Array = []
	var big: bool = fields[0].size() == 64
	if big:
		names = ["Regionals", "Super regionals and Bonmaha"]
	elif w.sport == Sport.FOOTBALL:
		names = (w.series_names if trees.size() > 1 else ["Playoff"] as Array) + ["Bowls"]
	var room := Rect2(all.position + Vector2(0, 40 if not names.is_empty() else 0), all.size - Vector2(0, 40 if not names.is_empty() else 0))
	var sheet := on.sheet(room)
	var show := func(at: int) -> void:
		sheet.wipe()
		var place := Rect2(Vector2.ZERO, room.size)
		if big and at == 0:
			sheet.paint(func(to: Canvas) -> void: _regionals(to, place, trees[0]))
			return
		if w.sport == Sport.FOOTBALL and at == trees.size():
			sheet.paint(func(to: Canvas) -> void: look.box_strip(to, place))
			var rows: Array = Campus.bowls(w, inside) if early else w.bowls
			var table := DataTable.make(sheet, place.grow(-8), [["Bowl", 2.8, "strong", func(tie: Dictionary) -> String: return tie["name"]], ["School", 2.4, "club", func(tie: Dictionary) -> Club: return tie["a"]], ["Record", 0.8, "num", func(tie: Dictionary) -> String: return tie["a"].record()], ["Score", 1.0, "bold", func(tie: Dictionary) -> String:
				if tie["games"].is_empty():
					return "-"
				var game: Array = tie["games"][0]
				return "%d-%d" % ([game[1], game[3]] if game[0] == tie["a"] else [game[3], game[1]])], ["School", 2.4, "club", func(tie: Dictionary) -> Club: return tie["b"]], ["Record", 0.8, "num", func(tie: Dictionary) -> String: return tie["b"].record()]], rows, 36)
			table.lit = func(tie: Dictionary) -> bool: return w.user in [tie["a"], tie["b"]]
			table.at = -1
			return
		var series := 0 if big else at
		var many: int = fields[series].size()
		var sizes: Array = {64: [32, 16, 8, 4, 2, 1], 32: [16, 8, 4, 2, 1], 12: [4, 4, 2, 1]}.get(many, [4, 2, 1])
		sheet.paint(func(to: Canvas) -> void:
			var under := look.panel(to, place, "If the season ended today" if early else "The %d playoffs" % w.year, "" if early or series != mine else "%s, %s" % [w.user.full(), _state(w)])
			FranchiseBug.sign_on(to, w.sport, Networks.read(w.edition(), w.pack)["playoffs"][0], Vector2(place.get_center().x, place.position.y + 17), 26)
			_tree(to, under, trees[series], sizes, Campus.round_names(w, series, many), 2 if big else (1 if many == 32 and trees[series].size() > 1 else 0), fields[series]))
	var first := 0 if not big or w.bracket.size() < 3 else 1
	if w.sport == Sport.FOOTBALL and trees.size() > 1:
		first = mine
	if not names.is_empty():
		on.tabs(Rect2(all.position, Vector2(all.size.x, 34)), names, first, show)
	show.call(first)


## Sixteen boxes of four schools.
static func _regionals(to: Canvas, place: Rect2, tree: Array) -> void:
	var look := to.look
	var cell := Vector2(place.size.x / 4.0, place.size.y / 4.0)
	for i in 16:
		var spot := Rect2(place.position + Vector2(i % 4, i / 4) * cell, cell - Vector2(6, 5))
		var one: Dictionary = tree[0][i * 2]
		var two: Dictionary = tree[0][i * 2 + 1]
		var last: Variant = tree[1][i] if tree.size() > 1 else null
		var men: Array = [[one["a"], 1], [two["a"], 2], [two["b"], 3], [one["b"], 4]]
		to.draw_rect(spot, look.mine if men.any(func(row: Array) -> bool: return row[0] == to.club) else look.box)
		look.say(to, Rect2(spot.position + Vector2(10, 1), Vector2(spot.size.x - 20, 20)), one["a"].city, look.head, 16, look.mark)
		var high := (spot.size.y - 24) / 4.0
		for k in 4:
			var club: Club = men[k][0]
			var out: bool = [one, two].any(func(tie: Dictionary) -> bool: return tie["winner"] != null and club in [tie["a"], tie["b"]] and tie["winner"] != club) or last != null and last["winner"] != null and last["winner"] != club
			var through: bool = last != null and last["winner"] == club
			Shared._slot(to, Rect2(spot.position + Vector2(6, 21 + k * high), Vector2(spot.size.x - 12, high - 2)), club, str(men[k][1]), out, 64.0)
			look.say(to, Rect2(spot.position + Vector2(6, 21 + k * high), Vector2(spot.size.x - 20, high - 2)), "Winner" if through else club.record(), look.strong if through else look.label, 13, Look.GOOD if through else look.quiet, HORIZONTAL_ALIGNMENT_RIGHT)


## Rounds from left to right.
static func _tree(to: Canvas, room: Rect2, tree: Array, sizes: Array, names: Array, from: int, seeding: Array) -> void:
	var look := to.look
	var ball := look.sport == Sport.BASEBALL
	var wide := room.size.x / (sizes.size() - from)
	for r in range(from, sizes.size()):
		var x := room.position.x + (r - from) * wide
		look.say(to, Rect2(x, room.position.y - 2, wide - 14, 24), names[r], look.head if ball else look.strong, 19 if ball else 15, look.mark if r == tree.size() - 1 else look.quiet, HORIZONTAL_ALIGNMENT_CENTER)
		var two: bool = sizes[r] == 16
		var rows: int = 8 if two else sizes[r]
		var step := (room.size.y - 28) / rows
		var high := minf(32.0, step / 2.0 - 4)
		for i in int(sizes[r]):
			var place := Rect2(x + ((i % 2) * (wide - 10) / 2.0 if two else 0.0), room.position.y + 28 + (i / 2 if two else i) * step + step / 2 - high - 1, (wide - 14) / (2.0 if two else 1.0), high)
			if r < tree.size():
				_pair(to, tree[r][i], place)
			else:
				for k in 2:
					# The top four wait in the second round.
					var rests: bool = seeding.size() == 12 and r == 1 and k == 0
					var top: int = [0, 3, 1, 2][i % 4]
					Shared._slot(to, Rect2(place.position + Vector2(0, k * (high + 2)), place.size), seeding[top] if rests else null, str(top + 1) if rests else "")


static func _pair(to: Canvas, tie: Dictionary, place: Rect2) -> void:
	var look := to.look
	var games: Array = tie["games"]
	for k in 2:
		var club: Club = tie["a" if k == 0 else "b"]
		var spot := Rect2(place.position + Vector2(0, k * (place.size.y + 2)), place.size)
		var seed_number: int = tie["seed_a" if k == 0 else "seed_b"]
		var out: bool = tie["winner"] != null and tie["winner"] != club
		Shared._slot(to, spot, club, str(seed_number) if seed_number else "", out, 0.0 if games.is_empty() else (34.0 if look.sport == Sport.FOOTBALL else 26.0))
		var score := ""
		if tie["need"] > 1:
			score = str(tie["won_a" if k == 0 else "won_b"])
		elif not games.is_empty():
			score = str(games[0][1] if games[0][0] == club else games[0][3])
		look.say(to, spot.grow_individual(0, 0, -8, 0), score, look.head, mini(20, int(place.size.y * 0.8)), Color(look.ink, 0.5 if out else 1.0), HORIZONTAL_ALIGNMENT_RIGHT)


static func _awards(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var year: Dictionary = w.history[0]
	var champion := w.by_id(year["champion_id"])
	var ball := w.sport == Sport.BASEBALL
	on.paint(func(to: Canvas) -> void:
		var left := Rect2(all.position, Vector2(400, all.size.y))
		to.draw_rect(left, Look.dark_enough(champion.primary, 5.0))
		look.say(to, Rect2(left.position + Vector2(0, 14), Vector2(400, 30)), "%d champion" % w.year, look.label, 22 if ball else 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		Emblem.draw(to, champion, Rect2(left.position + Vector2(90, 54), Vector2(220, 220)))
		look.say(to, Rect2(left.position + Vector2(10, 284), Vector2(380, 40)), champion.city, look.head, 34 if ball else 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.say(to, Rect2(left.position + Vector2(10, 324), Vector2(380, 30)), "%s   %s" % [champion.name, champion.record()], look.label, 20 if ball else 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		var you := Rect2(left.position + Vector2(20, all.size.y - 124), Vector2(360, 108))
		to.draw_rect(you, Color(0, 0, 0, 0.45))
		look.say(to, Rect2(you.position + Vector2(14, 6), Vector2(332, 26)), "Your season", look.label, 17 if ball else 14, Color(1, 1, 1, 0.8))
		look.say(to, Rect2(you.position + Vector2(14, 32), Vector2(332, 34)), year["record"], look.head, 30 if ball else 24, Color.WHITE)
		look.say(to, Rect2(you.position + Vector2(14, 70), Vector2(332, 26)), year["finish"], look.strong, 17 if ball else 15, Color.WHITE)
		var room := look.panel(to, Rect2(all.position + Vector2(412, 0), Vector2(all.size.x - 412, all.size.y)), "Awards")
		var two := 2 if w.awards.size() > 5 else 1
		var tall := room.size.y / ceilf(maxf(w.awards.size(), 1) / two)
		var wide := room.size.x / two
		for i in w.awards.size():
			var one: Array = w.awards[i]
			var club := w.by_id(one[2])
			var spot := Rect2(room.position + Vector2(i % two * wide, i / two * tall), Vector2(wide - (8 if two > 1 else 0), tall - 8))
			to.draw_rect(spot, look.mine if club == w.user else look.stripe)
			Look.icon(to, "trophy", Rect2(spot.position + Vector2(14 if two > 1 else 20, spot.size.y / 2 - 22), Vector2(44, 44)), Color("ffcf4a"))
			look.say(to, Rect2(spot.position + Vector2(72 if two > 1 else 86, spot.size.y / 2 - 40), Vector2(wide - 166, 24)), one[0], look.label, 18 if ball else 15, look.quiet)
			look.say(to, Rect2(spot.position + Vector2(72 if two > 1 else 86, spot.size.y / 2 - 18), Vector2(wide - 166, 34)), one[1], look.head, 27 if ball else 22, look.ink)
			look.say(to, Rect2(spot.position + Vector2(72 if two > 1 else 86, spot.size.y / 2 + 15), Vector2(wide - (92 if two > 1 else 166), 24)), one[3] if two > 1 else "%s   %s" % [club.full(), one[3]], look.body, 16, look.ink)
			var size := 56.0 if two > 1 else 80.0
			Emblem.draw(to, club, Rect2(spot.end - Vector2(size + 14, spot.size.y / 2 + (size / 2 if two == 1 else 40.0)), Vector2(size, size))))


static func _contracts(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var men := w.user.men.filter(func(man: Man) -> bool: return man.years <= 0)
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	var room_left := w.user.budget - w.user.men.reduce(func(sum: float, man: Man) -> float: return sum + (man.pay if man.years > 0 else 0.0), 0.0) as float
	on.paint(func(to: Canvas) -> void:
		look.panel(to, left, "Contracts that end", "$%.1f M free. Whoever you don't sign becomes a free agent." % room_left)
		if men.is_empty():
			look.say(to, left, "Everybody is under contract. Go on to the free agents.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	if men.is_empty():
		return
	var side := on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y - 100))
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 42), left.size - Vector2(16, 50)), [["Player", 3.2, "man", func(man: Man) -> Man: return man], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place], ["Age", 0.8, "num", func(man: Man) -> int: return man.age, func(man: Man) -> int: return man.age], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["Asks for", 1.3, "num", func(man: Man) -> String: return Shared.money_text(man, false), func(man: Man) -> float: return man.pay], ["Morale", 1.3, "text", func(man: Man) -> String: return "Has your offer" if man.tag != "" else ("Won't stay" if man.mood < 35 else Shared._mood(man.mood))]], men, Shared._row(on))
	table.chosen.connect(func(man: Man) -> void: Shared.side_card(side, man))
	table.opened.connect(on.app.card)
	var years := [2]
	on.tabs(Rect2(all.end.x - 370, all.end.y - 92, 370, 40), ["1 year", "2", "3", "4", "5"], 1, func(i: int) -> void: years[0] = i + 1)
	var full := 370.0
	if Farm.on(w):
		full = 126.0
		Press.make(on, Rect2(all.end.x - 238, all.end.y - 46, 238, 46), "Qualifying offer, $%.1f M" % PayRules.offer_size(w), func() -> void:
			var answer := PayRules.offer(w, table.things[table.at])
			on.app.again()
			on.app.say(answer), "plain")
	Press.make(on, Rect2(all.end.x - 370, all.end.y - 46, full, 46), "Keep him", func() -> void:
		var man: Man = table.things[table.at]
		if man.pay > room_left:
			on.app.say("He asks for %s and you have $%.1f M." % [Shared.money_text(man, false), room_left])
			return
		man.years = 1
		var answer := Season.resign(w, man, years[0])
		if not "signs" in answer:
			man.years = 0
		on.app.again()
		on.app.say(answer), "main")
	table.pick(0)


static func _draft_room(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var clock := Season.on_clock(w)
	var mine := clock == w.user
	var left := Rect2(all.position, Vector2(all.size.x - 432, all.size.y))
	on.paint(func(to: Canvas) -> void: look.box_strip(to, left))
	var side := on.sheet(Rect2(all.end.x - 420, all.position.y, 420, all.size.y))
	side.paint(func(to: Canvas) -> void:
		var top := Rect2(0, 0, 420, 128)
		var ball := w.sport == Sport.BASEBALL
		if clock:
			to.draw_rect(top, Look.dark_enough(clock.primary, 5.0))
			Emblem.draw(to, clock, Rect2(12, 14, 100, 100))
			look.say(to, Rect2(126, 12, 290, 24), PayRules.round_text(w), look.label, 19 if ball else 15, Color.WHITE)
			look.say(to, Rect2(126, 38, 290, 40), "Your pick!" if mine else clock.full(), look.head, 30 if ball else 23, Color.WHITE)
			look.say(to, Rect2(126, 82, 290, 24), "Choose somebody from the list." if mine else "On the clock", look.label, 18 if ball else 15, Color(1, 1, 1, 0.85))
		else:
			to.draw_rect(top, look.deep)
			look.say(to, top, "The draft is over", look.head, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		look.panel(to, Rect2(0, 138, 420, side.size.y - 138 - (148 if clock else 0)), "Latest picks"))
	var recent := w.picked.slice(0, 60)
	var picks := DataTable.make(side, Rect2(6, 176, 408, side.size.y - 184 - (148 if clock else 0)), [["Pick", 0.8, "num", func(one: Array) -> int: return one[0]], ["Team", 1.35, "club", func(one: Array) -> Club: return w.by_id(one[1])], ["Player", 3.0, "strong", func(one: Array) -> String: return one[3]], ["Plays", 0.9, "num", func(one: Array) -> String: return one[4]]], recent, 30)
	picks.at = -1
	picks.lit = func(one: Array) -> bool: return one[1] == w.user.id
	if w.prospects.is_empty() or clock == null:
		on.paint(func(to: Canvas) -> void: look.say(to, left, "That's everybody.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var first := w.pick == 0
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 66 if first else 16)), Shared.prospect_columns(w), w.prospects, Shared._row(on))
	if first:
		Press.make(on, Rect2(left.position + Vector2(8, left.size.y - 50), Vector2(300, 42)), "Import draft class", func() -> void: on.app.dive(ClassPages.bring, "Import draft class"), "plain")
	table.opened.connect(on.app.card)
	var y := side.size.y - 142.0
	var stage := DraftStage.is_on()
	# The 3D draft is a choice: with it off, nothing opens the stage.
	Press.make(side, Rect2(213 if stage and not mine else 0, y + 100, 207 if stage and not mine else 420, 42), "3D draft: " + ("On" if stage else "Off"), func() -> void:
		DraftStage.set_on(not stage)
		on.app.again(), "plain")
	if mine:
		Press.make(side, Rect2(0, y, 420, 46), "Draft him", func() -> void:
			var man: Man = table.things[table.at]
			Season.take(w, man)
			if stage:
				_on_stage(on, [[w.pick, w.user, man]])
				return
			on.app.again()
			on.app.say("Welcome, %s!" % man.full()), "main")
	elif stage:
		Press.make(side, Rect2(0, y + 100, 207, 42), "Watch in 3D", func() -> void: _on_stage(on, []), "plain")
	if not mine:
		Press.make(side, Rect2(0, y, 207, 46), "Next pick", func() -> void:
			Season.pick_on(w, 1)
			on.app.again()
			if not w.picked.is_empty():
				on.app.say("%s take %s." % [w.by_id(w.picked[0][1]).name, w.picked[0][3]]), "main")
		Press.make(side, Rect2(213, y, 207, 46), "My next pick" if Season.has_pick_left(w) else "Sim the rest", func() -> void: on.app.play(), "main")
	Press.make(side, Rect2(0, y + 52, 207, 42), "My scouts pick", func() -> void:
		while not Season.draft_over(w) and Season.on_clock(w) != w.user:
			Season.take(w, Season._choice(w, Season.on_clock(w)))
		if Season.draft_over(w):
			on.app.again()
			return
		var man := Season.advice(w)
		Season.take(w, man)
		on.app.again()
		on.app.say("Your scouts take %s." % man.full()), "plain")
	Press.make(side, Rect2(213, y + 52, 207, 42), "Finish the draft", func() -> void:
		while not Season.draft_over(w):
			Season.take(w, Season.advice(w) if Season.on_clock(w) == w.user else Season._choice(w, Season.on_clock(w)))
		on.app.again(), "plain")
	table.pick(0)


## Shows these picks on the stage, or without any the next ones until it's the user's turn.
static func _on_stage(on: Canvas, picks: Array) -> void:
	var w := on.world
	var waits := picks.duplicate()
	on.app.show_stage(func() -> Array:
		if not waits.is_empty():
			return waits.pop_front()
		if Season.draft_over(w) or Season.on_clock(w) == w.user:
			return []
		var club := Season.on_clock(w)
		var man := Season._choice(w, club)
		Season.take(w, man)
		return [w.pick, club, man], true, func() -> Array:
		if Season.draft_over(w):
			return ["Continue", ""]
		if Season.on_clock(w) == w.user:
			return ["Make your pick", ""]
		return ["Next pick", "My next pick" if Season.has_pick_left(w) else "Sim the rest"], func() -> void: Season.pick_on(w))


## Signing day: who comes to you, and whose class is best.
static func _class(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	var points := {}
	for row: Array in w.signed:
		points[row[1]] = float(points.get(row[1], 0.0)) + pow(row[2], 2.2)
	var order: Array = w.clubs.duplicate()
	order.sort_custom(func(a: Club, b: Club) -> bool: return float(points.get(a.id, 0)) > float(points.get(b.id, 0)))
	var spot := order.find(w.user) + 1
	var mine := w.signed.filter(func(row: Array) -> bool: return row[1] == w.user.id)
	mine.sort_custom(func(a: Array, b: Array) -> bool: return a[0].overall > b[0].overall)
	var left := Rect2(all.position, Vector2(all.size.x - 432, all.size.y))
	if w.phase == "signing" and w.leavers_year == w.year:
		var low := 272.0
		_keep(on, Rect2(left.position.x, left.end.y - low, left.size.x, low))
		left.size.y -= low + 8
	Press.make(on, Rect2(all.end.x - 420, all.end.y - 44, 420, 44), "Export draft class", func() -> void: on.app.dive(ClassPages.leaving, "Draft class"), "main")
	on.paint(func(to: Canvas) -> void:
		look.panel(to, left, "Your new players", "%d player%s, the number %d class in the country" % [mine.size(), "" if mine.size() == 1 else "s", spot])
		look.panel(to, Rect2(all.end.x - 420, all.position.y, 420, all.size.y - 52), "Best classes")
		if mine.is_empty():
			look.say(to, left, "Nobody chose you this year. Work fewer players harder, and offer early.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	var best := DataTable.make(on, Rect2(all.end.x - 414, all.position.y + 42, 408, all.size.y - 102), [["", 0.6, "num", func(club: Club) -> int: return order.find(club) + 1], ["School", 3, "club", func(club: Club) -> Club: return club], ["Players", 1.1, "num", func(club: Club) -> int: return w.signed.filter(func(row: Array) -> bool: return row[1] == club.id).size()]], order.slice(0, 25), 36)
	best.lit = func(club: Club) -> bool: return club == w.user
	best.at = -1
	if mine.is_empty():
		return
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 42), left.size - Vector2(16, 50)), [["Player", 3, "man", func(row: Array) -> Man: return row[0]], ["Plays", 0.9, "num", func(row: Array) -> String: return row[0].place], ["Stars", 1.4, "stars", func(row: Array) -> int: return row[2]], ["Overall", 1, "overall", func(row: Array) -> int: return row[0].overall], ["Development", 1.3, "text", func(row: Array) -> String: return row[0].tier_text()], ["From", 2.2, "text", func(row: Array) -> String: return row[3]]], mine, Shared._row(on))
	table.opened.connect(func(row: Array) -> void: on.app.card(row[0]))


## Your players who want to leave, and the button to talk to one of them before the portal opens.
static func _keep(on: Canvas, place: Rect2) -> void:
	var look := on.look
	var w := on.world
	var men := w.unhappy()
	var open := men.filter(func(man: Man) -> bool: return not man.id in w.said_no)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, place, "Keep your players", "Nobody wants to leave" if men.is_empty() else "%d want%s to leave. You have %s left" % [men.size(), "s" if men.size() == 1 else "", "no talks" if w.talks_left == 0 else BsePress.count(w.talks_left, "talk")])
		if men.is_empty():
			look.say(to, place.grow_individual(0, -36, 0, 0), "Everybody is happy here. Open the portal when you are ready.", look.strong, 17, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	if men.is_empty():
		return
	var table := DataTable.make(on, Rect2(place.position + Vector2(8, 42), place.size - Vector2(16, 100)), [["Player", 2.6, "man", func(man: Man) -> Man: return man], ["Plays", 0.8, "num", func(man: Man) -> String: return man.place], ["Overall", 0.9, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["Why", 2.0, "text", func(man: Man) -> String: return man.note], ["Would he listen", 1.6, "text", func(man: Man) -> String: return _listens(w, man)]], men, 34)
	table.opened.connect(func(man: Man) -> void: on.app.card(man))
	if open.is_empty() or w.talks_left <= 0:
		on.paint(func(to: Canvas) -> void: look.say(to, Rect2(place.position.x + 16, place.end.y - 52, place.size.x - 32, 44), "You have done what you could. The others enter the portal.", look.strong, 17, look.quiet))
		return
	Press.make(on, Rect2(place.position.x + 8, place.end.y - 52, 300, 44), "Talk to him", func() -> void:
		var man: Man = table.things[clampi(table.at, 0, table.things.size() - 1)]
		var words := w.talk(man)
		on.app.keep()
		on.app.again()
		on.app.say(words), "main")
	on.paint(func(to: Canvas) -> void: look.say(to, Rect2(place.position.x + 324, place.end.y - 52, place.size.x - 340, 44), "Pick a player, then talk. Happy players and new starters listen best.", look.body, 15, look.quiet))


static func _listens(w: World, man: Man) -> String:
	if man.id in w.said_no:
		return "He said no"
	var chance := w.would_stay(man)
	return "He listens" if chance >= 0.55 else ("Could go either way" if chance >= 0.35 else "Nearly gone")


static func history(on: Canvas) -> void:
	var look := on.look
	var w := on.world
	var all := Shared._space(on)
	on.paint(func(to: Canvas) -> void:
		look.panel(to, all, "Seasons gone by", "%d title%s" % [w.user.titles, "" if w.user.titles == 1 else "s"])
		if w.history.is_empty():
			look.say(to, all.grow_individual(-440, 0, 0, 0), "Finish a season and it shows up here.", look.strong, 18, look.quiet, HORIZONTAL_ALIGNMENT_CENTER))
	if w.history.is_empty():
		SectionFront.picture(on, Rect2(all.position + Vector2(14, 46), Vector2(420, all.size.y - 60)), {"words": "Win it all and the first banner hangs here.", "club": w.user, "pose": 0}, "Room for a title")
	if not w.history.is_empty():
		DataTable.make(on, Rect2(all.position + Vector2(8, 42), all.size - Vector2(16, 50)), [["Year", 0.7, "num", func(one: Dictionary) -> int: return one["year"]], ["Champion", 2.6, "club", func(one: Dictionary) -> Club: return w.by_id(one["champion_id"])], ["Your record", 1.1, "num", func(one: Dictionary) -> String: return one["record"]], ["How it ended", 2.4, "text", func(one: Dictionary) -> String: return one["finish"]], ["Your best player", 3.4, "text", func(one: Dictionary) -> String: return one["best"]]], w.history, Shared._row(on))


static func news(on: Canvas, all: Rect2) -> void:
	var w := on.world
	# The big story with a picture, the rest as a list.
	if not w.news.is_empty():
		SectionFront.picture(on, Rect2(all.position, Vector2(420, all.size.y)), {"words": str(w.news[0][1]), "club": w.user, "pose": 2}, "Top story")
		all = all.grow_individual(-430, 0, 0, 0)
	on.paint(func(to: Canvas) -> void: on.look.panel(to, all, "News"))
	var table := DataTable.make(on, Rect2(all.position + Vector2(8, 42), all.size - Vector2(16, 50)), [["When", 1.0, "text", func(one: Array) -> String: return w.date_text(one[0])], ["What happened", 7, "strong", func(one: Array) -> String: return one[1]]], w.news, Shared._row(on) - 4)
	table.at = -1


## Another club: its card and its players.
static func club_page(on: Canvas, club: Club) -> void:
	var w := on.world
	var all := Shared._space(on)
	var left := Rect2(all.position, Vector2(all.size.x - 382, all.size.y))
	Shared.club_card(on.sheet(Rect2(all.end.x - 370, all.position.y, 370, all.size.y)), club)
	on.paint(func(to: Canvas) -> void: on.look.box_strip(to, left))
	var men := club.men.duplicate()
	men.sort_custom(func(a: Man, b: Man) -> bool: return a.overall > b.overall)
	var table := DataTable.make(on, Rect2(left.position + Vector2(8, 8), left.size - Vector2(16, 16)), [["Player", 3.4, "man", func(man: Man) -> Man: return man], ["Plays", 0.9, "num", func(man: Man) -> String: return man.place, func(man: Man) -> String: return man.place], ["Age", 0.8, "num", func(man: Man) -> int: return man.age, func(man: Man) -> int: return man.age], ["Overall", 1.1, "overall", func(man: Man) -> int: return man.overall, func(man: Man) -> int: return man.overall], ["This season", 3, "text", func(man: Man) -> String: return Season.line_of(w, man)]], men, Shared._row(on))
	table.opened.connect(on.app.card)
