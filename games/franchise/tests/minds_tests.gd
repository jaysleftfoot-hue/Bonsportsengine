extends SceneTree
## Football players who remember: the averages stay, sharp defenses learn more, repeats get punished, the fake pays off after them, and nobody knows a play before it is run.
var bad := 0

func check(good: bool, words: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", words])
	bad += int(not good)


func _card(play: String, formation: String) -> Dictionary:
	var about: Dictionary = Playbook.data["plays"][play]
	return {"play": play, "formation": formation, "kind": about["kind"], "about": about, "cue": Playbook.data["formations"].keys().find(formation),
		"group": Playbook.GROUPS.find(Playbook.data["formations"][formation]["group"]), "sort": (Playbook.RUNS + Playbook.PASSES).find(about["kind"]), "fake": Playbook.fakes(play)}


func _initialize() -> void:
	for college: bool in [false, true]:
		var w := World.make(Sport.FOOTBALL, college)
		w.rng.seed = 11
		var sum := [0.0, 0.0, 0.0, 0.0, 0.0]
		var began := Time.get_ticks_msec()
		var n := 0
		var men_told := 0
		for game: Dictionary in w.games.slice(0, 260):
			w.play(game)
			n += 1
		var t := {}
		for man in w.everybody():
			for what: String in ["att", "cmp", "yds", "runs", "ryds", "int", "sack", "td", "rtd", "car"]:
				t[what] = t.get(what, 0) + int(man.raw.get(what, 0))
		print("%s: %d games in %.1f s, %s" % ["college" if college else "pro", n, (Time.get_ticks_msec() - began) / 1000.0, t])
		# Put one defense in front of the same run, then the fake.
		var sharp: Array[Dictionary] = []
		for clever: float in [95.0, 60.0]:
			var clubs: Array[Club] = [w.clubs[0], w.clubs[1]]
			var men: Array[Dictionary] = [_places(clubs[0]), _places(clubs[1])]
			for place: String in GridMinds.STARTS:
				for man: Man in men[1][place]:
					man.ratings["Awareness"] = clever
					man.ratings["Play recognition"] = clever
			clubs[0].shown.clear()
			clubs[1].shown.clear()
			var got := {}
			for many in 600:
				var minds := GridMinds.new(w, clubs, men, many + 1)
				var run := _card("Inside Zone", "I Form Pro" if "I Form Pro" in Playbook.data["formations"] else "Gun Ace")
				for k in 7:
					minds.meet(0, run, 0)
					_sum(got, "run%d" % k, minds)
					minds.learn(0, run, 0)
				minds.meet(0, _card("Bootleg", run["formation"]), 0)
				_sum(got, "fake", minds)
				minds.meet(0, _card("Counter", run["formation"]), 0)
				_sum(got, "counter", minds)
				var cold := GridMinds.new(w, clubs, men, many + 5000)
				cold.meet(0, _card("Bootleg", run["formation"]), 0)
				_sum(got, "cold fake", cold)
			print("  heads %d: %s" % [clever, got.keys().map(func(k: String) -> String: return "%s %+.2f" % [k, got[k] / 600])])
			sharp.append(got)
		check(sharp[0]["run6"] < sharp[1]["run6"] - 30 and sharp[0]["run6"] < sharp[0]["run1"], "The same run gets worse every time, more against sharp heads")
		check(sharp[0]["fake"] > sharp[0]["cold fake"] + 60, "The fake pays off once they have seen the run")
		check(sharp[0]["counter"] > 30, "So does the counter")
		# The same game up to the snap, with another play behind it: everybody has to have made up his mind the same way.
		var same := true
		for many in 200:
			var ones := []
			for play: String in ["Inside Zone", "Bootleg"]:
				var clubs: Array[Club] = [w.clubs[2], w.clubs[3]]
				var minds := GridMinds.new(w, clubs, [_places(clubs[0]), _places(clubs[1])] as Array[Dictionary], many + 1)
				for k in 5:
					minds.meet(0, _card("Inside Zone", "I Form Pro"), 0)
					minds.learn(0, _card("Inside Zone", "I Form Pro"), 0)
				minds.meet(0, _card(play, "I Form Pro"), 0)
				ones.append(minds.guards[1].map(func(h: GridMinds.Head) -> Array: return [h.recall.what, h.recall.sure, h.went]))
			same = same and ones[0] == ones[1]
		check(same, "Changing the hidden play changes nothing before the snap")
		var manners := {}
		for man in w.everybody():
			if man.place in ["MLB", "FS", "QB"]:
				var m: String = BseRecall.MANNERS[GridMinds.manner_of(man, college)]
				manners[m] = manners.get(m, 0) + 1
		print("  heads in the league: ", manners)
	print("minds: %s" % ["ALL GOOD" if bad == 0 else "%d BAD" % bad])
	quit(bad)


func _sum(got: Dictionary, what: String, minds: GridMinds) -> void:
	got[what] = got.get(what, 0.0) + minds.wrong - minds.right


func _places(club: Club) -> Dictionary:
	var men := {}
	for place: String in ["QB", "HB", "WR", "TE", "LT", "RT", "C", "LE", "DT", "RE", "LOLB", "MLB", "ROLB", "CB", "FS", "SS"]:
		men[place] = club.fit(place)
	return men
