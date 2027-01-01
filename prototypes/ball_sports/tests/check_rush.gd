extends SceneTree
## Rushers try what they are good at: check_rush.gd
func _init() -> void:
	var wrong := 0
	var s := Snap.new(1, "pass")
	s.checks = false
	var by: Man = s.crowd.men[4]
	var shares := {}
	for one: Array in [["power", 92, 66, 90, 74, 290], ["finesse", 66, 92, 68, 90, 250]]:
		var man := Man.new("RE", 76, one[5], {"Power moves": float(one[1]), "Finesse moves": float(one[2]), "Strength": float(one[3]), "First step": float(one[4]), "Speed": float(one[4]), "Shed blocks": 76.0, "Defensive IQ": 75.0})
		var power := 0
		var counts := {}
		var last := ""
		for n in 600:
			last = s.rush._picks(s, man, by, "" if n % 3 == 0 else last, true)
			counts[last] = counts.get(last, 0) + 1
			power += int(last in ["bull", "long arm", "push pull"])
		shares[one[0]] = power / 600.0
		print("%s rusher: %s" % [one[0], counts])
		# The same man against a good and a bad blocker, and once the blocker has seen the move twice.
		var fresh: float = s.rush.edge_of(s, man, by, "swim", "")
		s.rush.seen["%d swim" % by.id] = 2
		if s.rush.edge_of(s, man, by, "swim", "") >= fresh:
			wrong += 1; print("FAIL: a move he has seen before surprises him as much as the first time")
		s.rush.seen.clear()
	if shares["power"] < 0.70:
		wrong += 1; print("FAIL: a power rusher uses power only %.0f%% of the time" % (shares["power"] * 100))
	if shares["finesse"] > 0.15:
		wrong += 1; print("FAIL: a finesse rusher uses power %.0f%% of the time" % (shares["finesse"] * 100))
	# In plays: how often a move works for good and for bad rushers.
	var rate := []
	for better: float in [-15.0, 15.0]:
		var won := 0
		var all := 0
		for n in range(1, 5):
			var play := Snap.new(n, "pass")
			play.checks = false
			for m: Man in play.crowd.men:
				if m.id >= 11 and m.id <= 14:
					for k in ["Power moves", "Finesse moves", "Strength", "First step", "Shed blocks"]:
						m.ratings[k] = clampf(m.rating(k, 70.0) + better, 10, 99)
			while play.time < 3.5 and play.over < 0.0 and not play.thrown:
				play.step()
			for one in play.rush.tried:
				all += 1
				won += int(one["won"])
		rate.append(float(won) / maxf(all, 1))
		print("rushers %+d: %d of %d moves work" % [better, won, all])
	if rate[1] < rate[0] + 0.15:
		wrong += 1; print("FAIL: better rushers win hardly more often")
	print("RUSH: %s" % ("ALL GOOD" if wrong == 0 else "%d WRONG" % wrong))
	quit(mini(wrong, 1))
