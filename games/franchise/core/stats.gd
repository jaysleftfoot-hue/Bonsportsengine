class_name Stats
extends RefCounted
## Turns what was counted in games into the numbers on the back of the card.


## Baseball, from any row of counted things.
static func ball(r: Dictionary, place: String) -> Dictionary:
	var n := func(key: String) -> int: return int(r.get(key, 0))
	if place in ["SP", "RP"]:
		var innings: float = n.call("outs") / 3.0
		return {"W-L": "%d-%d" % [n.call("w"), n.call("l")], "ERA": snappedf(n.call("er") * 9.0 / innings, 0.01) if innings > 0 else 0.0, "IP": snappedf(innings, 0.1), "K": n.call("k"), "BB": n.call("bb"), "WHIP": snappedf((n.call("h") + n.call("bb")) / innings, 0.01) if innings > 0 else 0.0, "SV": n.call("sv")}
	var at_bats := maxf(n.call("ab"), 1)
	var average: float = n.call("h") / at_bats
	var bases: float = (n.call("h") + n.call("bb")) / maxf(n.call("pa"), 1)
	var power: float = (n.call("h") + n.call("d") + 2 * n.call("t") + 3 * n.call("hr")) / at_bats
	return {"AVG": snappedf(average, 0.001), "HR": n.call("hr"), "RBI": n.call("rbi"), "OPS": snappedf(bases + power, 0.001), "R": n.call("r"), "SB": n.call("sb")}


static func of(man: Man) -> Dictionary:
	var r := man.raw
	if man.club == null:
		return {}
	var n := func(key: String) -> int: return int(r.get(key, 0))
	if man.club.sport == Sport.BASEBALL:
		return ball(r, man.place)
	if man.club.sport == Sport.BASKETBALL:
		var games := maxf(n.call("g"), 1)
		var each := func(what: float) -> float: return snappedf(what / games, 0.1)
		var part := func(good: String, all: String) -> float: return snappedf(n.call(good) * 100.0 / maxf(n.call(all), 1), 0.1)
		return {"PTS": each.call(n.call("pts")), "REB": each.call(n.call("orb") + n.call("drb")), "AST": each.call(n.call("ast")), "STL": each.call(n.call("stl")), "BLK": each.call(n.call("blk")), "TO": each.call(n.call("tov")), "FG%": part.call("fgm", "fga"), "3P%": part.call("tpm", "tpa"), "FT%": part.call("ftm", "fta"), "3PM": each.call(n.call("tpm")), "MIN": each.call(n.call("sec") / 60.0), "PM": each.call(n.call("pm")), "GP": n.call("g")}
	var made := _gridder(r, Sport.kind(Sport.FOOTBALL, man.place))
	made["PEN"] = n.call("pen")
	return made


static func _gridder(r: Dictionary, kind: String) -> Dictionary:
	var n := func(key: String) -> int: return int(r.get(key, 0))
	match kind:
		"passer":
			var tries := maxf(n.call("att"), 1)
			var parts: Array = [(n.call("cmp") / tries - 0.3) * 5.0, (n.call("yds") / tries - 3.0) * 0.25, n.call("td") / tries * 20.0, 2.375 - n.call("int") / tries * 25.0]
			var sum := 0.0
			for part: float in parts:
				sum += clampf(part, 0.0, 2.375)
			return {"YDS": n.call("yds"), "TD": n.call("td"), "INT": n.call("int"), "PCT": snappedf(n.call("cmp") / tries * 100.0, 0.1), "RTG": snappedf(sum / 6.0 * 100.0, 0.1) if n.call("att") > 0 else 0.0}
		"runner":
			return {"YDS": n.call("ryds"), "ATT": n.call("car"), "AVG": snappedf(n.call("ryds") / maxf(n.call("car"), 1), 0.1), "TD": n.call("rtd") + n.call("ctd"), "REC": n.call("rec")}
		"catcher":
			return {"REC": n.call("rec"), "YDS": n.call("cyds"), "AVG": snappedf(n.call("cyds") / maxf(n.call("rec"), 1), 0.1), "TD": n.call("ctd") + n.call("rtd"), "DROP": n.call("drop")}
		"blocker":
			return {"GS": n.call("g")}
		"kicker":
			return {"FGM": n.call("fgm"), "PCT": snappedf(n.call("fgm") * 100.0 / maxf(n.call("fga"), 1), 0.1), "LONG": n.call("long"), "PTS": n.call("fgm") * 3 + n.call("xpm")}
	return {"TKL": n.call("tkl"), "SACK": n.call("sack"), "TFL": n.call("tfl"), "INT": n.call("dint"), "PD": n.call("pd")}
