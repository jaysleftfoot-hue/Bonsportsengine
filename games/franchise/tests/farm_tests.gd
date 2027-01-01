extends SceneTree
## Checks the minor leagues of pro baseball: teams, games, numbers, the 40-man list, waivers, Rule 5 and signings abroad.
##   --headless --script res://tests/farm_tests.gd -- rules | years <n>

var bad := 0


func check(fine: bool, words: String) -> void:
	print("  %s %s" % ["ok  " if fine else "BAD ", words])
	bad += int(not fine)


func mean(list: Array) -> float:
	return list.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(list.size(), 1)


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var t := Time.get_ticks_msec()
	var w := World.make(Sport.BASEBALL, false, "", 31)
	print("== made in %d ms, %d players" % [Time.get_ticks_msec() - t, w.everybody().size()])
	if words[0] == "rules":
		_teams(w)
		_moves(w)
		_abroad(w)
		_season(w)
		_summer(w)
		_kept(w)
	else:
		_years(w, int(words[1]))
	print("FARM %s: %s" % [words[0], "ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(mini(bad, 1))


func _whole(w: World, when: String) -> void:
	var many := 0
	var wrong := 0
	var short := 0
	var over := 0
	var thin := 0
	var big := 0
	for club in w.clubs:
		over = maxi(over, FarmRules.forty(club))
		big = maxi(big, FarmRules.active(club))
		short += int(FarmRules.active(club) < 26)
		for level in range(1, 7):
			var men := Farm.squad(club, level)
			many += 1
			thin += int(men.size() < 22)
			wrong += int(men.size() > Farm.MOST[level] + 6)
			if men.size() < 22 or men.size() > Farm.MOST[level] + 6:
				print("        %s %s: %d men of %d" % [club.id, Farm.SHORT[level], men.size(), club.pool.size()])
		for man in club.pool:
			wrong += int(man.farm < 1 or man.farm > 6 or man.club != club)
		for man in club.men:
			wrong += int(man.farm != 0 or not man.forty or man.club != club)
	check(wrong == 0 and thin == 0, "%s: %d farm teams, %d thin, %d things wrong" % [when, many, thin, wrong])
	check(over <= 40 and big <= 28 and short == 0, "%s: most on a 40-man list %d, most active %d, teams short %d" % [when, over, big, short])
	var twice := {}
	var doubles := 0
	for man in w.everybody():
		doubles += int(twice.has(man))
		twice[man] = true
	check(doubles == 0, "%s: nobody is in two places (%d)" % [when, doubles])


func _teams(w: World) -> void:
	var names := {}
	for club in w.clubs:
		for level in range(1, 5):
			names[Farm.team(w, club, level).full()] = true
	check(names.size() == 120, "120 farm teams with names of their own")
	var sizes: Array = Farm.data(w)["leagues"].map(func(one: Dictionary) -> int: return Farm.teams_in(w, one["id"]).size())
	check(sizes.all(func(many: int) -> bool: return many >= 6), "Teams in every league: %s" % [sizes])
	_whole(w, "At the start")
	for level in range(1, 7):
		var all: Array = []
		var ages: Array = []
		for club in w.clubs:
			for man in Farm.squad(club, level):
				all.append(man.overall)
				ages.append(man.age)
		print("        %s: %d players, overall %.1f, age %.1f" % [Farm.LEVELS[level], all.size(), mean(all), mean(ages)])


func _moves(w: World) -> void:
	for i in 3:
		Season.step(w)
	var club := w.user
	var down: Man = club.men.filter(func(man: Man) -> bool: return FarmRules.stuck(man) == "")[0]
	var said := Season.send_down(w, down)
	check(down.farm == 1 and down in club.pool and down.forty, said)
	said = Season.call_up(w, down)
	check(down.farm == 1 and "sent down" in said, said)
	var old: Man = club.men.filter(func(man: Man) -> bool: return man.service >= FarmRules.CONSENT)[0]
	said = Season.send_down(w, old)
	check(old in club.men and "waivers" in said, said)
	var new: Man = club.pool.filter(func(man: Man) -> bool: return not man.forty and man.farm == 1)[0]
	said = Season.call_up(w, new)
	check(new in club.men and new.forty and new.farm == 0, said)
	while FarmRules.forty(club) < 40:
		FarmRules.add_forty(w, club.pool.filter(func(man: Man) -> bool: return not man.forty)[0])
	said = FarmRules.add_forty(w, club.pool.filter(func(man: Man) -> bool: return not man.forty)[0])
	check("full" in said, said)
	said = FarmRules.designate(w, old)
	check(not old in club.men and w.waivers.size() > 0 and FarmRules.forty(club) == 39, said)
	for i in 6:
		Season.step(w)
	check(not w.waivers.any(func(row: Array) -> bool: return row[0] == old) and (old.club != club or old.farm == 1), "After five days he is %s" % ("a free agent" if old.club == null else "with " + old.club.full()))
	var hurt: Man = club.men.filter(func(man: Man) -> bool: return man.weeks_out == 0 and man.listed == 0)[0]
	hurt.hurt = "Knee"
	hurt.weeks_out = 12
	var before := FarmRules.forty(club)
	said = FarmRules.to_list(w, hurt)
	check(hurt.listed == 60 and FarmRules.forty(club) == before - 1, said)
	said = FarmRules.activate(w, hurt)
	check(hurt.listed == 60, said)


func _abroad(w: World) -> void:
	var some := w.abroad.slice(0, 4).map(func(man: Man) -> String: return "%s, %d, %s, $%.2f M" % [man.full(), man.age, man.state, man.pay])
	print("        abroad: " + "; ".join(some))
	var man := w.abroad[mini(4, w.abroad.size() - 1)]
	var left := w.user.bonus
	var cost := man.pay
	var said := FarmRules.sign_abroad(w, man)
	check(man.farm == 6 and man in w.user.pool and absf(w.user.bonus - left + cost) < 0.01, said)
	w.user.bonus = 0.0
	check("bonus" in FarmRules.sign_abroad(w, w.abroad[0]), "Nobody signs when the money is gone")


func _season(w: World) -> void:
	var t := Time.get_ticks_msec()
	var longest := 0
	var farm_time := 0
	while w.phase == "season":
		var day := Time.get_ticks_msec()
		Season.step(w)
		longest = maxi(longest, Time.get_ticks_msec() - day)
		if w.today == 100:
			_whole(w, "In July")
			_same(w)
	print("        the season took %d ms, the longest day %d ms %d" % [Time.get_ticks_msec() - t, longest, farm_time])
	_whole(w, "After the season")
	_numbers(w)


## A saved franchise keeps all of it.
func _same(w: World) -> void:
	var path := "user://farm_test.bon"
	var t := Time.get_ticks_msec()
	Keeper.save(w, path)
	var saved := Time.get_ticks_msec() - t
	var size := FileAccess.open(path, FileAccess.READ).get_length() / 1024
	t = Time.get_ticks_msec()
	var again := Keeper.load(path)
	var parts := func(one: World) -> Array:
		return [one.clubs.map(func(club: Club) -> Array: return [club.id, club.farms, FarmRules.forty(club), club.bonus]), one.clubs.map(func(club: Club) -> Array: return club.pool.map(func(man: Man) -> Array: return [man.id, man.farm, man.forty, man.options, man.service])), one.clubs.map(func(club: Club) -> Array: return club.pool.map(func(man: Man) -> Array: return [man.low, man.low_past])), [one.abroad.size(), one.waivers.size()], one.farm_titles, one.helper]
	var was: Array = parts.call(w)
	var now: Array = parts.call(again)
	for i in was.size():
		if var_to_str(was[i]) != var_to_str(now[i]):
			print("        part %d differs: %s | %s" % [i, var_to_str(was[i]).left(300), var_to_str(now[i]).left(300)])
	var print_of := func(one: World) -> int:
		var all: Array = []
		for club in one.clubs:
			all.append([club.id, club.farms, club.bonus, FarmRules.forty(club)])
			for man in club.pool:
				all.append([man.id, man.farm, man.forty, man.options, man.service, man.low, man.low_past])
		all.append([one.abroad.size(), one.waivers.size(), one.farm_titles, one.helper])
		return hash(var_to_str(all))
	check(print_of.call(w) == print_of.call(again), "Saving (%d ms, %d KB) and loading (%d ms) keep the minors" % [saved, size, Time.get_ticks_msec() - t])
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")


func _numbers(w: World) -> void:
	for level in range(1, 7):
		var bat := {}
		var arm := {}
		var games: Array = []
		for club in w.clubs:
			var row := Farm.record(club, level)
			games.append(int(row[0]) + int(row[1]))
			for man in club.men + club.pool:
				if man.low.has(level):
					var sum := arm if Ballplayer.pitches(man.place) else bat
					for key: String in man.low[level]:
						sum[key] = float(sum.get(key, 0)) + man.low[level][key]
		var hit := Stats.ball(bat, "CF")
		var era: float = arm["er"] * 27.0 / arm["outs"]
		print("        %s: %d-%d games, AVG %.3f, OPS %.3f, HR/600 %.1f, K%% %.1f, BB%% %.1f, ERA %.2f, outs a game %.1f" % [Farm.LEVELS[level], games.min(), games.max(), hit["AVG"], hit["OPS"], bat["hr"] / bat["pa"] * 600, bat["k"] / bat["pa"] * 100, bat["bb"] / bat["pa"] * 100, era, arm["outs"] / mean(games) / 30.0])
		check(float(hit["AVG"]) > 0.225 and float(hit["AVG"]) < 0.285 and era > 3.2 and era < 5.6, "%s looks like baseball" % Farm.LEVELS[level])
	for league: String in ["INT", "TEA", "DOM"]:
		var rows := Farm.table(w, league)
		print("        %s: %s" % [Farm.league_name(w, league), ", ".join(rows.slice(0, 3).map(func(row: Array) -> String: return "%s %d-%d" % [Farm.team(w, row[0], row[1]).full(), Farm.record(row[0], row[1])[0], Farm.record(row[0], row[1])[1]]))])
	for man in Farm.leaders(w, "INT", false, 3) + Farm.leaders(w, "INT", true, 3):
		print("        leader: %s %s %d, %s" % [man.place, man.full(), man.overall, Farm.line(man.low[1], man.place)])
	check(w.farm_titles.size() == 14, "%d champions of farm leagues" % w.farm_titles.size())
	var used := 0
	var debut := 0
	for club in w.clubs:
		for man in club.men + club.pool:
			used += int(man.down >= 20)
			debut += int(man.service > 0 and man.service < 172)
	check(used > 30 and debut > 20, "%d men used an option, %d had their first days in the big leagues" % [used, debut])


func _summer(w: World) -> void:
	while w.phase == "playoffs":
		Season.step(w)
	var seen: Array = []
	for i in 120:
		if w.phase == "season":
			break
		if not w.phase in seen:
			seen.append(w.phase)
			if w.phase == "rule5":
				_five(w)
				continue
		if w.phase == "camp":
			Season.tidy(w, w.user)
		if w.phase == "draft" and not Season.draft_over(w) and Season.on_clock(w) == w.user:
			Season.take(w, Season.advice(w))
		Season.next(w)
	check(w.phase == "season", "The summer: %s" % ", ".join(seen))
	_whole(w, "The next spring")


func _five(w: World) -> void:
	check(w.picked.size() == 600, "%d players drafted in 20 rounds" % w.picked.size())
	var high := 0
	for club in w.clubs:
		for man in club.pool:
			high += int(man.school.ends_with(" High") and man.seasons == 1)
	check(high > 120, "%d of them from high schools" % high)
	var mine := w.user.pool.filter(func(man: Man) -> bool: return FarmRules.exposed(man))
	print("        open to others: %d of mine, %d in all" % [mine.size(), FarmRules.open_men(w).size()])
	FarmRules.trim(w, w.user)
	while FarmRules.forty(w.user) >= 39:
		w.user.pool.filter(func(man: Man) -> bool: return man.forty)[0].forty = false
	Season.next(w)
	check(w.phase == "rule5" and FarmRules.five_turn(w) == w.user, "It stops when it's my turn")
	var man := FarmRules.open_men(w)[0]
	var said := FarmRules.take_five(w, man)
	check(man in w.user.men and man.loan != "" and "Rule 5" in FarmRules.stuck(man), said)
	for i in 5:
		if w.phase == "rule5":
			Season.next(w)
	check(w.phase == "camp", "Rule 5 draft over: %s" % ", ".join((w.five["taken"] as Array).map(func(row: Array) -> String: return "%s %s (%s)" % [row[5], row[4], row[1]])))
	check((w.five["taken"] as Array).size() in range(4, 26), "%d taken" % w.five["taken"].size())
	said = Season.release(w, man)
	check(man.club and man.club != w.user and man.farm == 1, said)


func _kept(w: World) -> void:
	var clubs := w.clubs.filter(func(club: Club) -> bool: return club.men.any(func(man: Man) -> bool: return man.loan != ""))
	print("        %d Rule 5 men made a team" % clubs.size())


func _years(w: World, many: int) -> void:
	for year in many + 1:
		var line: Array = []
		for level in 7:
			var all: Array = []
			for club in w.clubs:
				for man in (club.men if level == 0 else Farm.squad(club, level)):
					all.append(man.overall)
			line.append("%.1f" % mean(all))
		var big: Array = []
		var home := 0
		for club in w.clubs:
			for man in club.men:
				big.append(man.overall)
				home += int(not man.low_past.is_empty())
		big.sort()
		var t := Time.get_ticks_msec()
		print("%d: by level %s, top 1%% %d, payroll %.0f, %d of %d big leaguers came up, %d players, top prospects %s" % [w.year, " ".join(line), big[int(big.size() * 0.99)], mean(w.clubs.map(func(club: Club) -> float: return club.payroll())), home, big.size(), w.everybody().size(), " ".join(Farm.top(w, 5).map(func(man: Man) -> String: return "%d/%d" % [man.overall, man.ceiling]))])
		if year == many:
			break
		while w.phase in ["season", "playoffs"]:
			Season.step(w)
		for i in 120:
			if w.phase == "season":
				break
			if w.phase == "camp":
				Season.tidy(w, w.user)
			if w.phase == "draft" and not Season.draft_over(w) and Season.on_clock(w) == w.user:
				Season.take(w, Season.advice(w))
			var said := Season.next(w)
			if said != "":
				check(false, said)
		_whole(w, str(w.year))
		print("        %d s" % ((Time.get_ticks_msec() - t) / 1000))
