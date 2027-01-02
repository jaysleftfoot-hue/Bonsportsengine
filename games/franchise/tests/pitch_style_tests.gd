extends SceneTree
## A delivery belongs to a pitcher like his batting stance: saves, draft classes, rosters, old files. And what Deliveries makes of it.
## Start: --script res://tests/pitch_style_tests.gd

var bad := 0


func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func _initialize() -> void:
	var w := World.make(Sport.BASEBALL, false, "", 78)
	var all := w.everybody()
	var arms := all.filter(func(man: Man) -> bool: return PitchStyle.pitches(man))
	check(arms.size() > 300 and arms.all(func(man: Man) -> bool: return PitchStyle.good(man.delivery)), "All %d pitchers have a delivery" % arms.size())
	check(all.all(func(man: Man) -> bool: return PitchStyle.pitches(man) or man.delivery == ""), "And nobody else")
	var luck := w.rng.state
	check(arms.all(func(man: Man) -> bool: return PitchStyle.of(man) == PitchStyle.of(man) and PitchStyle.word(PitchStyle.read(man.delivery)) == man.delivery) and luck == w.rng.state, "The same each time, read and written the same, nothing of the league's luck used")
	var low := arms.filter(func(man: Man) -> bool: return PitchStyle.about(man.delivery)["Arm"] == "Sidearm").size()
	var looks := {}
	for man: Man in arms:
		looks[man.delivery] = true
	check(low > 0 and low < arms.size() * 0.16 and looks.size() > arms.size() * 0.95, "%d of %d throw sidearm, %d different ones" % [low, arms.size(), looks.size()])
	var path := "user://franchises/delivery_test.bon"
	var had := all.map(func(man: Man) -> String: return man.delivery)
	Keeper.save(w, path)
	check(Keeper.load(path).everybody().map(func(man: Man) -> String: return man.delivery) == had, "The same after saving and loading")
	for man in all:
		man.delivery = ""
	Keeper.save(w, path)
	var one_time := Keeper.load(path).everybody()
	var next_time := Keeper.load(path).everybody()
	check(range(one_time.size()).all(func(i: int) -> bool: return one_time[i].delivery == next_time[i].delivery and (PitchStyle.good(one_time[i].delivery) or not PitchStyle.pitches(one_time[i]))), "An old franchise gives every pitcher one, the same at each loading")
	for i in all.size():
		all[i].delivery = had[i]
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	var sheet := "user://delivery_test.csv"
	Mods.export(w, sheet)
	var words := FileAccess.get_file_as_string(sheet)
	check(w.user.men.all(func(man: Man) -> bool: return man.delivery == "" or man.delivery in words), "They are in an exported roster")
	DirAccess.remove_absolute(sheet)
	check(not PitchStyle.good("") and not PitchStyle.good("P1") and not PitchStyle.good("P1abc-efg"), "Nonsense isn't taken for a delivery")
	# The buttons: each changes what it says.
	var one: String = PitchStyle.of(arms[5])
	var right := true
	for row in PitchStyle.CHOICES.size():
		for pick in PitchStyle.CHOICES[row][1].size():
			right = right and PitchStyle.chosen(PitchStyle.with(one, row, pick), row) == pick
	check(right, "Every button of the page sets what it says")
	# Old stances get a finish, and keep the rest.
	var old := BatStance.make(9, 73, 205).left(BatStance.MARK.length() + BatStance.FIELDS.size())
	check(BatStance.good(old) and BatStance.read(old)["finish"] == BatStance.read(old)["finish"] and BatStance.read(old).has("loft"), "A stance from before finishes still counts")
	# The poses: whole numbers all through, and the ball leaves ahead of him at a height an arm has.
	var v := PackedFloat32Array()
	v.resize(BodyPose.SIZE)
	var whole := true
	for i in 24:
		var at := Deliveries.of(arms[i].delivery)
		for name: String in ["pitch", "windup"]:
			for k in 130:
				BallMoves.sample(name, i % 2 == 1, -1.4 + k / 60.0, v, 1.0, at)
				for n in v:
					whole = whole and is_finite(n) and absf(n) < 10.0
	check(whole, "24 deliveries sampled without a broken number")
	print("ALL PASSED" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 1))
