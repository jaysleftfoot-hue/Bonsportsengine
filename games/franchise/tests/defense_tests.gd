extends SceneTree
## The defense's playbook: every call is a sound one, stands legally, and the game calls what the plan asks for.
## Start: --headless --script res://tests/defense_tests.gd
var bad := 0


func _init() -> void:
	_says(GridCalls.CALLS.size() >= 150, "%d calls" % GridCalls.CALLS.size())
	var twins := {}
	var wrong := {"jobs": [], "stands": [], "deep": [], "free": [], "twins": []}
	for name: String in GridCalls.CALLS:
		var its := GridCalls.idea(name)
		var its_men := {}
		var zones := 0
		var deep := 0
		var key := str(GridCalls.front(name)["line"])
		for k in 11:
			var job := GridCalls.job(name, k)
			key += "|" + job
			if job.begins_with("man "):
				var his := int(job.substr(4))
				if his < 5 or his > 10 or his == 6: wrong["jobs"].append(name)
				its_men[his] = true
			elif not job.begins_with("rush"):
				zones += 1
				deep += int(GridCalls.zone(job)[3] and not job.begins_with("pole"))
		if twins.has(key): wrong["twins"].append(name)
		twins[key] = true
		if deep != its["cover"]: wrong["deep"].append("%s (%d)" % [name, deep])
		if its["plays"] == "man" and not (its_men.has(8) and its_men.has(9) and its_men.has(10)) or its["plays"] != "man" and zones + its_men.size() < 5: wrong["free"].append(name)
		if GridCalls.rushers(name) < 3: wrong["jobs"].append(name)
		var rows := DefensePages.stands(name)
		for a in 11:
			if rows[a][1] < 0.9 or absf(rows[a][2]) > 26.0: wrong["stands"].append(name)
			for b in a:
				if absf(rows[a][1] - rows[b][1]) < 0.6 and absf(rows[a][2] - rows[b][2]) < 0.8: wrong["stands"].append("%s %d-%d" % [name, b, a])
	_says(wrong["twins"].is_empty(), "no two calls are the same " + str(wrong["twins"]))
	_says(wrong["jobs"].is_empty(), "everybody has a job that exists, and at least three come " + str(wrong["jobs"]))
	_says(wrong["deep"].is_empty(), "as many are deep as the name says " + str(wrong["deep"]))
	_says(wrong["free"].is_empty(), "every receiver has his man, or at least five cover the zones " + str(wrong["free"]))
	_says(wrong["stands"].is_empty(), "nobody is offside, out of bounds or inside a teammate " + str(wrong["stands"]))
	_plan()
	_books()
	print("defense_tests: ", "ALL GOOD" if bad == 0 else "%d FAILURES" % bad)
	quit(bad)


## Man or zone and blitz or not come from the plan; down and distance decide the rest.
func _plan() -> void:
	var seen := {}
	var off := 0
	var same := true
	var goal := 0
	var goals := 0
	var nickels := Vector2.ZERO
	for n in 4000:
		var now := {"clock": (n * 37) % 3600, "spot": 5 + n % 94, "down": 1 + n % 3, "need": 1 + n % 12, "side": n % 2, "score": [n % 5 * 7, n % 3 * 3], "behind": 0, "alone": n % 3 == 0, "comes": n % 4 == 0}
		var wide: bool = n % 2 == 0
		var call := GridPlay.defends(now, "spread" if wide else "back behind")
		same = same and call == GridPlay.defends(now.duplicate(true), "spread" if wide else "back behind")
		seen[call] = true
		var its := GridCalls.idea(call)
		off += int(its.get("blitz", false) != now["comes"] or (its["plays"] != "zone") != now["alone"])
		if 100 - now["spot"] <= 3:
			goals += 1
			goal += int(GridCalls.CALLS[call]["front"] in ["Goal Line", "Bear"])
		if GridCalls.CALLS[call]["front"] in ["Nickel", "Dime", "Dollar"]:
			nickels[int(wide)] += 1.0
	_says(same, "the same play gets the same call")
	_says(off < 120, "man, zone and blitz are as the plan wants them (%d of 4000 are not)" % off)
	_says(seen.size() >= 140, "%d different calls in 4000 plays" % seen.size())
	_says(goal > goals * 0.9, "big bodies at the goal line (%d of %d)" % [goal, goals])
	_says(nickels.y > nickels.x * 1.3, "more defensive backs against wide receivers (%d to %d)" % [nickels.y, nickels.x])


## Every coordinator has a book of his own that leaves him an answer everywhere.
func _books() -> void:
	var holes := []
	var small := 1000
	var large := 0
	var same := []
	var outside := 0
	var ids := DefenseBook.ids()
	for id: String in ids:
		var calls: Dictionary = DefenseBook.book(id)["calls"]
		small = mini(small, calls.size())
		large = maxi(large, calls.size())
		for where in 4:
			for alone in 2:
				for comes in 2:
					if not calls.keys().any(func(call: String) -> bool: return (GridCalls.idea(call)["plays"] != "zone") == (alone == 1) and GridCalls.idea(call).get("blitz", false) == (comes == 1) and GridCalls.often(call, where) > 0.0):
						holes.append("%s %d%d%d" % [id, where, alone, comes])
					for n in 20:
						outside += int(not calls.has(GridCalls.pick((n + 0.5) / 20.0, where, alone, comes, n % 5 == 0, n % 2 == 0, calls)))
		for other: String in ids:
			if other < id and DefenseBook.book(other)["calls"].keys() == calls.keys():
				same.append(id)
	_says(ids.size() == 32, "%d books, one for every pro team" % ids.size())
	_says(small >= 40 and large < GridCalls.CALLS.size(), "between %d and %d calls in a book" % [small, large])
	_says(holes.is_empty(), "every book has man and zone, with and without a blitz, for every down " + str(holes))
	_says(same.is_empty(), "no two books are the same " + str(same))
	_says(outside == 0, "a coordinator never calls what is not in his book (%d)" % outside)


func _says(good: bool, words: String) -> void:
	if not good:
		bad += 1
	print("  ", "ok    " if good else "FAIL  ", words)
