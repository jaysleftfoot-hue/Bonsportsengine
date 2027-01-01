extends SceneTree
## A batting stance belongs to a man for good: saves, draft classes, rosters, old files. And what they look like as a crowd.
## Start: --script res://tests/stance_tests.gd

var bad := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func key(man: Man) -> String:
	# Two men can share a name and a position, so their home and the way they look count too.
	return "%s %s %s %s %d" % [man.first, man.last, man.place, man.town, man.face]


func _initialize() -> void:
	var w := World.make(Sport.BASEBALL, true, "", 77)
	var all := w.everybody()
	check(all.all(func(man: Man) -> bool: return BatStance.good(man.stance)), "All %d players and recruits of a college league have a stance" % all.size())
	var ratings := hash(all.map(func(man: Man) -> Dictionary: return man.ratings))
	var luck := w.rng.state
	for man in all:
		BatStance.of(man)
	check(luck == w.rng.state and ratings == hash(all.map(func(man: Man) -> Dictionary: return man.ratings)), "Making one takes nothing from the league's luck and changes no rating")
	check(all.all(func(man: Man) -> bool: return BatStance.word(_again(man.stance)) == man.stance), "Reading and writing gives the same word")
	# Saved and loaded.
	var path := "user://franchises/stance_test.bon"
	Keeper.save(w, path)
	var back := Keeper.load(path).everybody()
	check(range(all.size()).all(func(i: int) -> bool: return back[i].stance == all[i].stance), "The same after saving and loading")
	# A franchise from before stances.
	for man in all:
		man.set_meta("was", man.stance)
		man.stance = ""
	Keeper.save(w, path)
	var one := Keeper.load(path).everybody()
	var two := Keeper.load(path).everybody()
	check(one.all(func(man: Man) -> bool: return BatStance.good(man.stance)) and range(one.size()).all(func(i: int) -> bool: return one[i].stance == two[i].stance), "An old franchise gives everybody a stance, the same one at each loading")
	check(range(one.size()).all(func(i: int) -> bool: return one[i].stance == all[i].get_meta("was")), "And the one he would have had")
	for man in all:
		man.stance = man.get_meta("was")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	# He grows in a season and stays who he is.
	var before := {}
	for man in all:
		before[man] = man.stance
	while w.phase in ["season", "playoffs"]:
		Season.step(w)
	Season.next(w)
	check(w.everybody().all(func(man: Man) -> bool: return not before.has(man) or before[man] == man.stance), "The same after a season")
	# College to the pros.
	var left := {}
	for row: Dictionary in w.left:
		left["%s %s %s %s %d" % [row["first"], row["last"], row["position"], row["town"], row["face"]]] = row["stance"]
	var file := DraftClass.write(w, w.left, true)
	var pro := World.make(Sport.BASEBALL, false, "", 78)
	DraftClass.bring(pro, DraftClass.read(file))
	var came := pro.prospects.filter(func(man: Man) -> bool: return left.has(key(man)))
	check(came.size() >= 150 and came.all(func(man: Man) -> bool: return man.stance == left[key(man)]), "%d drafted players stand as they did in college" % came.size())
	# They are drafted, signed, sent down and saved.
	# Pro baseball drafts in July, in the middle of its season.
	while pro.phase != "draft" and not pro.drafting:
		if pro.phase in ["season", "playoffs"]:
			Season.step(pro)
		else:
			Season.next(pro)
	while not Season.draft_over(pro):
		Season.take(pro, Season.advice(pro) if Season.on_clock(pro) == pro.user else Season._choice(pro, Season.on_clock(pro)))
	Season.next(pro)
	Keeper.save(pro, path)
	var kept := Keeper.load(path)
	var found := kept.everybody().filter(func(man: Man) -> bool: return left.has(key(man)))
	check(found.size() > 20 and found.all(func(man: Man) -> bool: return man.stance == left[key(man)]), "%d of them in the pros, and after a save" % found.size())
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	# A class from before stances.
	var old := DraftClass.read(file)
	for row: Dictionary in old["players"]:
		row.erase("stance")
	var late := World.make(Sport.BASEBALL, false, "", 79)
	DraftClass.bring(late, old)
	check(late.prospects.all(func(man: Man) -> bool: return BatStance.good(man.stance)), "An old draft class gives its players one")
	DirAccess.remove_absolute(file)
	# A roster file.
	var sheet := "user://stance_test.csv"
	Mods.export(late, sheet)
	var words := FileAccess.get_file_as_string(sheet)
	check(late.user.men.all(func(man: Man) -> bool: return man.stance in words), "They are in an exported roster")
	var read := BseRosterFile.read(sheet, Mods.form("baseball_pro"))
	check(str(read.squads).contains(late.user.men[0].stance), "And read from one")
	DirAccess.remove_absolute(sheet)
	# What is broken or missing.
	check(not BatStance.good("") and not BatStance.good("S1") and not BatStance.good("S1" + "x".repeat(32)) and not BatStance.good("S1-" + "1".repeat(15)), "Nonsense isn't taken for a stance")
	# The crowd.
	var many := {}
	for title: String in ["Feet", "Knees", "Hands", "Bat", "Waggle", "Timing", "Two strikes"]:
		many[title] = {}
	var words_of := {}
	var bats := all.filter(func(man: Man) -> bool: return not Ballplayer.pitches(man.place))
	for man: Man in bats:
		var about := BatStance.about(man.stance)
		words_of[BatStance.words(man.stance)] = true
		for title: String in many:
			many[title][about[title]] = many[title].get(about[title], 0) + 1
	for title: String in many:
		print("        %s: %s" % [title, ", ".join((many[title] as Dictionary).keys().map(func(one: String) -> String: return "%s %d%%" % [one, roundi(100.0 * many[title][one] / bats.size())]))])
	var most := 0.0
	for title: String in ["Knees", "Hands", "Timing", "Two strikes"]:
		most = maxf(most, float((many[title] as Dictionary).values().max()) / bats.size())
	check(most < 0.68 and words_of.size() > 100, "Nothing is everybody's: %d different descriptions for %d hitters" % [words_of.size(), bats.size()])
	var twins := {}
	for man: Man in bats:
		twins[man.stance] = true
	check(twins.size() > bats.size() * 0.999, "No two alike: %d stances" % twins.size())
	var kicks := func(power: float) -> float:
		return range(2000).filter(func(i: int) -> bool: return BatStance.read(BatStance.make(i, 73, 205, power, -power, 0.0))["timing"] == 2).size() / 2000.0
	check(kicks.call(1.0) > kicks.call(-1.0) + 0.08, "Sluggers kick more often: %.0f%% against %.0f%%" % [kicks.call(1.0) * 100, kicks.call(-1.0) * 100])
	# Every pose of every kind begins in time and lands at the plant.
	var wrong := 0
	for i in 3000:
		var made := BattingStances.build(BatStance.read(BatStance.make(i * 31, 68 + i % 11, 165 + i % 90, float(i % 3 - 1), float(i % 5 - 2) / 2.0, 0.0)))
		var at := -1.45
		for step: Array in made["load"]:
			wrong += int(step[0] <= at or step[0] > BattingStances.PLANT - 0.15)
			at = step[0]
		var still: Dictionary = made["still"]
		wrong += int((made["land"] as Vector3).x < 0.2 or (made["land"] as Vector3).x > 0.48 or (made["land"] as Vector3).y != 0.0)
		wrong += int((still["fl"] as Vector3).distance_to(still["fr"]) < 0.42)
	check(wrong == 0, "3000 stances load after the pitcher has begun and land before the swing")
	print("ALL GOOD" if bad == 0 else "%d WRONG" % bad)
	quit(bad)


func _again(word: String) -> Dictionary:
	var says := BatStance.read(word)
	says["timing"] = BatStance.SIGNS.find(word[2 + 11]) / 61.0 * 99.0
	says["strikes"] = BatStance.SIGNS.find(word[2 + 15]) / 61.0 * 99.0
	return says
