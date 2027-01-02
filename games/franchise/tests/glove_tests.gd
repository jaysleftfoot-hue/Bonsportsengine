extends SceneTree
## A glove belongs to a man like his batting stance: saves, draft classes, rosters, old files. In the draft he may change it, once.
## Start: --script res://tests/glove_tests.gd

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
	check(all.all(func(man: Man) -> bool: return GloveStyle.good(man.glove)), "All %d players and recruits of a college league have a glove" % all.size())
	var ratings := hash(all.map(func(man: Man) -> Dictionary: return man.ratings))
	var luck := w.rng.state
	for man in all:
		GloveStyle.of(man)
	check(luck == w.rng.state and ratings == hash(all.map(func(man: Man) -> Dictionary: return man.ratings)), "Making one takes nothing from the league's luck and changes no rating")
	check(all.all(func(man: Man) -> bool: return GloveStyle.word(GloveStyle.read(man.glove)) == man.glove), "Reading and writing gives the same word")
	# Saved and loaded.
	var path := "user://franchises/glove_test.bon"
	Keeper.save(w, path)
	var back := Keeper.load(path).everybody()
	check(range(all.size()).all(func(i: int) -> bool: return back[i].glove == all[i].glove), "The same after saving and loading")
	# A franchise from before stances.
	for man in all:
		man.set_meta("was", man.glove)
		man.glove = ""
	Keeper.save(w, path)
	var one := Keeper.load(path).everybody()
	var two := Keeper.load(path).everybody()
	check(one.all(func(man: Man) -> bool: return GloveStyle.good(man.glove)) and range(one.size()).all(func(i: int) -> bool: return one[i].glove == two[i].glove), "An old franchise gives everybody a glove, the same one at each loading")
	check(range(one.size()).all(func(i: int) -> bool: return one[i].glove == all[i].get_meta("was")), "And the one he would have had")
	for man in all:
		man.glove = man.get_meta("was")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	# He grows in a season and stays who he is.
	var before := {}
	for man in all:
		before[man] = man.glove
	while w.phase in ["season", "playoffs"]:
		Season.step(w)
	Season.next(w)
	check(w.everybody().all(func(man: Man) -> bool: return not before.has(man) or before[man] == man.glove), "The same after a season")
	# College to the pros.
	var left := {}
	for row: Dictionary in w.left:
		left["%s %s %s %s %d" % [row["first"], row["last"], row["position"], row["town"], row["face"]]] = row["glove"]
	var file := DraftClass.write(w, w.left, true)
	var pro := World.make(Sport.BASEBALL, false, "", 78)
	DraftClass.bring(pro, DraftClass.read(file))
	var came := pro.prospects.filter(func(man: Man) -> bool: return left.has(key(man)))
	check(came.size() >= 150 and came.all(func(man: Man) -> bool: return man.glove == left[key(man)]), "%d drafted players come with their college glove" % came.size())
	# They are drafted, signed, sent down and saved.
	# Pro baseball drafts in July, in the middle of its season.
	while pro.phase != "draft" and not pro.drafting:
		if pro.phase in ["season", "playoffs"]:
			Season.step(pro)
		else:
			Season.next(pro)
	var drafted := {}
	while not Season.draft_over(pro):
		var next: Man = Season.advice(pro) if Season.on_clock(pro) == pro.user else Season._choice(pro, Season.on_clock(pro))
		Season.take(pro, next)
		drafted[key(next)] = next.glove
	Season.next(pro)
	Keeper.save(pro, path)
	var kept := Keeper.load(path)
	var found := kept.everybody().filter(func(man: Man) -> bool: return left.has(key(man)))
	check(found.size() > 20 and found.all(func(man: Man) -> bool: return GloveStyle.good(man.glove)), "%d of them in the pros, and after a save" % found.size())
	var chosen := found.filter(func(man: Man) -> bool: return drafted.has(key(man)))
	check(chosen.all(func(man: Man) -> bool: return man.glove == drafted[key(man)]), "After that day it stays as it is")
	var new := chosen.filter(func(man: Man) -> bool: return man.glove != left[key(man)]).size()
	check(chosen.size() > 100 and new > chosen.size() * 0.28 and new < chosen.size() * 0.56, "%d of %d changed it on draft day" % [new, chosen.size()])
	check(found.filter(func(man: Man) -> bool: return not drafted.has(key(man))).all(func(man: Man) -> bool: return man.glove == left[key(man)]), "Who wasn't drafted keeps his")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	# A class from before stances.
	var old := DraftClass.read(file)
	for row: Dictionary in old["players"]:
		row.erase("glove")
	var late := World.make(Sport.BASEBALL, false, "", 79)
	DraftClass.bring(late, old)
	check(late.prospects.all(func(man: Man) -> bool: return GloveStyle.good(man.glove)), "An old draft class gives its players one")
	DirAccess.remove_absolute(file)
	# A roster file.
	var sheet := "user://glove_test.csv"
	Mods.export(late, sheet)
	var words := FileAccess.get_file_as_string(sheet)
	check(late.user.men.all(func(man: Man) -> bool: return man.glove in words), "They are in an exported roster")
	var read := BseRosterFile.read(sheet, Mods.form("baseball_pro"))
	check(str(read.squads).contains(late.user.men[0].glove), "And read from one")
	DirAccess.remove_absolute(sheet)
	# What is broken or missing.
	check(not GloveStyle.good("") and not GloveStyle.good("G1") and not GloveStyle.good("G1zzzzzz") and not GloveStyle.good("G1000009"), "Nonsense isn't taken for a glove")
	# The crowd.
	var looks := {}
	var makers := {}
	var plain := 0
	for man in all:
		looks[man.glove] = true
		var said := GloveStyle.read(man.glove)
		makers[GloveStyle.MAKERS[said[5]][0]] = makers.get(GloveStyle.MAKERS[said[5]][0], 0) + 1
		plain += int(said[1] == 0)
	check(looks.size() > 1200 and makers.size() == GloveStyle.MAKERS.size(), "%d players, %d different gloves, %s" % [all.size(), looks.size(), makers])
	check(all.all(func(man: Man) -> bool: return Leather.POCKETS.has(Leather.kind("field", man.glove)) and Leather.POCKETS.has(Leather.kind("first", man.glove)) and Leather.POCKETS.has(Leather.kind("outfield", man.glove)) and Leather.POCKETS.has(Leather.kind("pitcher", man.glove))), "There is a model for each")
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 1))
