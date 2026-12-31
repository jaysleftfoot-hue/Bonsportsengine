class_name BallSim
extends RefCounted
## One baseball game, batter by batter. Rates come from real averages, moved by how far a man is from an ordinary starter.
## IQ counts on every pitch: hitting IQ for walks, strikeouts and hits, pitching IQ for all of a pitcher's work, fielding IQ for outs.

const STRIKEOUT := 0.222
const WALK := 0.071
const HOMER := 0.0258
const ON_GRASS := 0.288
## How far ratings move the rates. Lower means closer races.
const REACH := 0.66


static func _less(rates: Array) -> Array:
	return rates.map(func(rate: float) -> float: return rate * REACH)


static func _bat(w: World, man: Man, home: float) -> Array:
	var iq := w.z(man, "Hitting IQ") + home
	var contact := w.z(man, "Contact")
	return _less([-0.17 * contact - 0.11 * iq, 0.21 * w.z(man, "Discipline") + 0.10 * iq, 0.41 * w.z(man, "Power") + 0.09 * iq, 0.055 * contact + 0.055 * iq + 0.02 * w.z(man, "Speed"), w.z(man, "Speed") / REACH])


static func _arm(w: World, man: Man, home: float) -> Array:
	var iq := w.z(man, "Pitching IQ") + home
	iq *= 0.92
	return _less([0.11 * w.z(man, "Movement") + 0.075 * w.z(man, "Velocity") + 0.12 * iq, -0.20 * w.z(man, "Control") - 0.12 * iq, -0.11 * w.z(man, "Movement") - 0.06 * w.z(man, "Control") - 0.14 * iq, -0.03 * w.z(man, "Movement") - 0.05 * iq])


static func play(w: World, game: Dictionary, close := false) -> void:
	var rng := w.rng
	var clubs: Array[Club] = [game["away"], game["home"]]
	var orders: Array = []
	var bats: Array = []
	var gloves: Array[float] = [0.0, 0.0]
	var arms: Array = [[], []]
	var effects: Array = [[], []]
	var left: Array[float] = [0.0, 0.0]
	for side in 2:
		var edge := 0.17 if side == 1 else -0.17
		var order := clubs[side].ready_lineup()
		orders.append(order)
		var mine: Array = []
		for row: Array in order:
			var man: Man = row[0]
			mine.append(_bat(w, man, edge))
			gloves[side] += (w.z(man, "Fielding") + 1.4 * w.z(man, "Fielding IQ") + 0.4 * w.z(man, "Arm")) * (0.0 if row[1] == "DH" else 0.125)
			# A man out of his own position costs outs.
			if row[1] != "DH" and row[1] != man.place:
				gloves[side] -= 0.25
			man.add("g", 1)
		bats.append(mine)
		var starter := clubs[side].next_starter(game["day"])
		arms[side].append(starter)
		starter.add("g", 1)
		starter.add("gs", 1)
		starter.last_day = game["day"]
		effects[side] = _arm(w, starter, edge)
		left[side] = rng.randfn(21.6 + clampf(w.z(starter, "Stamina") * 0.7, -1.8, 1.4), 2.4)
	# College games have more walks and more balls that find grass.
	var free := WALK * (1.22 if w.college else 1.0)
	var deep := HOMER * (1.12 if w.college else 1.0)
	var grass := ON_GRASS + (0.032 if w.college else 0.0)
	var score: Array[int] = [0, 0]
	var hits: Array[int] = [0, 0]
	var line: Array = [[], []]
	var up: Array[int] = [0, 0]
	var allowed: Array[int] = [0, 0]
	var holder: Array = [null, null]
	var lead := -1
	var inning := 1
	while true:
		for side in 2:
			if side == 1 and inning >= 9 and score[1] > score[0]:
				break
			var field := 1 - side
			var outs := 0
			var on: Array = [null, null, null]
			var before := score[side]
			while outs < 3:
				# A new pitcher when this one is tired, hit hard, or the closer's moment has come.
				var ahead := score[field] - score[side]
				var now: Man = arms[field][-1]
				var last := inning >= 9 and ahead > 0 and ahead <= 3 and outs == 0 and on == [null, null, null]
				if left[field] <= 0 or allowed[field] >= 6 or last and now != clubs[field].closer():
					var next := clubs[field].next_reliever(game["day"], arms[field], last)
					if next != null and next != now:
						arms[field].append(next)
						next.add("g", 1)
						next.last_day = game["day"]
						effects[field] = _arm(w, next, 0.17 if field == 1 else -0.17)
						left[field] = rng.randf_range(3.5, 7.5)
						allowed[field] = 0
						now = next
					else:
						left[field] = 4
						allowed[field] = 0
				left[field] -= 1.0
				var tired := 0.0 if left[field] > 4 or arms[field].size() > 1 else 0.05
				var bat: Array = bats[side][up[side]]
				var man: Man = orders[side][up[side]][0]
				up[side] = (up[side] + 1) % 9
				var arm: Array = effects[field]
				man.add("pa", 1)
				var strike := STRIKEOUT * exp(bat[0] + arm[0] - tired)
				var walk := free * exp(bat[1] + arm[1] + tired)
				var homer := deep * exp(bat[2] + arm[2] + tired)
				# Men in scoring position: who keeps his head?
				var nerves := 0.0 if on[1] == null and on[2] == null else 0.05 * w.z(now, "Composure")
				var roll := rng.randf()
				var runs := 0
				if roll < strike:
					man.add("ab", 1)
					man.add("so", 1)
					now.add("k", 1)
					now.add("outs", 1)
					outs += 1
					continue
				roll -= strike
				if roll < walk:
					man.add("bb", 1)
					now.add("bb", 1)
					if on[0] != null:
						if on[1] != null:
							if on[2] != null:
								(on[2] as Man).add("r", 1)
								runs += 1
							on[2] = on[1]
						on[1] = on[0]
					on[0] = man
				elif roll < walk + homer:
					man.add("ab", 1)
					man.add("h", 1)
					man.add("hr", 1)
					now.add("h", 1)
					hits[side] += 1
					for k in 3:
						if on[k] != null:
							(on[k] as Man).add("r", 1)
							runs += 1
							on[k] = null
					man.add("r", 1)
					runs += 1
				else:
					var falls := grass * exp(bat[3] + arm[3] + tired - nerves - 0.042 * gloves[field])
					man.add("ab", 1)
					if rng.randf() < falls:
						man.add("h", 1)
						now.add("h", 1)
						hits[side] += 1
						var kind := rng.randf()
						if kind < 0.215:
							man.add("d", 1)
							for k: int in [2, 1]:
								if on[k] != null:
									(on[k] as Man).add("r", 1)
									runs += 1
									on[k] = null
							if on[0] != null:
								if rng.randf() < 0.45 + 0.05 * w.z(on[0], "Speed"):
									(on[0] as Man).add("r", 1)
									runs += 1
								else:
									on[2] = on[0]
							on[0] = null
							on[1] = man
						elif kind < 0.215 + 0.020 * exp(0.5 * float(bat[4])):
							man.add("t", 1)
							for k in 3:
								if on[k] != null:
									(on[k] as Man).add("r", 1)
									runs += 1
									on[k] = null
							on[2] = man
						else:
							if on[2] != null:
								(on[2] as Man).add("r", 1)
								runs += 1
								on[2] = null
							if on[1] != null:
								if rng.randf() < 0.60 + 0.05 * w.z(on[1], "Speed"):
									(on[1] as Man).add("r", 1)
									runs += 1
								else:
									on[2] = on[1]
								on[1] = null
							if on[0] != null:
								if on[2] == null and rng.randf() < 0.28:
									on[2] = on[0]
								else:
									on[1] = on[0]
							on[0] = man
							# He may run for second.
							if on[1] == null and rng.randf() < 0.085 * exp(0.75 * float(bat[4]) - 0.25 * w.z(now, "Holding runners")):
								if rng.randf() < 0.77 + 0.03 * float(bat[4]):
									man.add("sb", 1)
									on[1] = man
									on[0] = null
								else:
									on[0] = null
									outs += 1
									now.add("outs", 1)
					elif rng.randf() < 0.020 * exp(-0.25 * gloves[field]):
						# An error puts him on first.
						if on[2] != null:
							(on[2] as Man).add("r", 1)
							score[side] += 1
							on[2] = null
						if on[1] != null:
							on[2] = on[1]
							on[1] = null
						if on[0] != null:
							on[1] = on[0]
						on[0] = man
					else:
						outs += 1
						now.add("outs", 1)
						if on[0] != null and outs < 3 and rng.randf() < 0.13:
							on[0] = null
							outs += 1
							now.add("outs", 1)
						elif outs < 3 and on[2] != null and rng.randf() < 0.40:
							(on[2] as Man).add("r", 1)
							on[2] = null
							runs += 1
							man.add("ab", -1)
						elif outs < 3 and on[1] != null and on[2] == null and rng.randf() < 0.25:
							on[2] = on[1]
							on[1] = null
				if runs > 0:
					man.add("rbi", runs)
					now.add("er", runs)
					allowed[field] += runs
					score[side] += runs
				var front := 0 if score[0] > score[1] else (1 if score[1] > score[0] else -1)
				if front != lead:
					lead = front
					if front >= 0:
						holder = [arms[front][-1], arms[1 - front][-1]]
				if side == 1 and inning >= 9 and score[1] > score[0]:
					break
			line[side].append(score[side] - before)
		if inning >= 9 and score[0] != score[1]:
			break
		inning += 1
	game["away_score"] = score[0]
	game["home_score"] = score[1]
	var best := 0 if score[0] > score[1] else 1
	var winner: Man = holder[0]
	if winner == arms[best][0] and arms[best].size() > 1 and (inning * 3 - _pen_outs(arms[best])) < 15:
		winner = arms[best][1]
	winner.add("w", 1)
	(holder[1] as Man).add("l", 1)
	var ends: Man = arms[best][-1]
	if ends != winner and absi(score[0] - score[1]) <= 3:
		ends.add("sv", 1)
	if close:
		game["box"] = {"line": line, "hits": hits, "winner": winner, "loser": holder[1]}


static func _pen_outs(arms: Array) -> int:
	return (arms.size() - 1) * 3
