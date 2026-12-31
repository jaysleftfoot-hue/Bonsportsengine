class_name DeepStats
extends RefCounted
## The advanced baseball numbers. Every weight comes from this league's own season, so 100 is always an average player here,
## in the pros and in college. Nothing is guessed: what the sim doesn't count isn't shown.

const ARMS: Array[String] = ["SP", "RP"]
## [how it is written, less is better, what it means]
const ABOUT := {
	"WAR": ["%.1f", false, "Wins he adds over a man anybody could call up. Bat, legs, glove and position together, or his pitching."],
	"wRC+": ["%.0f", false, "Everything he does at the plate. 100 is average, 150 is half again as good."],
	"Batting": ["%+.1f", false, "Runs his bat made above an average hitter."],
	"Running": ["%+.1f", false, "Runs from stealing bases, minus the times he was caught."],
	"Fielding": ["%+.1f", false, "Runs his glove is worth over an average one, from his glove ratings and the balls put in play."],
	"Position": ["%+.1f", false, "A shortstop is harder to find than a first baseman. In runs."],
	"wOBA": ["%.3f", false, "On-base percentage in which a double counts more than a walk, by what each is really worth."],
	"OPS+": ["%.0f", false, "OPS against the league. 100 is average."],
	"ISO": ["%.3f", false, "Pure power: slugging minus batting average."],
	"BABIP": ["%.3f", false, "Average on balls in play. Far off .300 is often luck."],
	"SecA": ["%.3f", false, "Secondary average: bases from power, walks and steals for each at-bat."],
	"RC/27": ["%.1f", false, "Runs a game by a lineup of nine of him."],
	"wRC": ["%.0f", false, "Runs he has created in all."],
	"BB%": ["%.1f", false, "Walks for every 100 times up."],
	"K%": ["%.1f", true, "Strikeouts for every 100 times up."],
	"BB/K": ["%.2f", false, "Walks for each strikeout."],
	"HR%": ["%.1f", false, "Homers for every 100 times up."],
	"TTO%": ["%.0f", false, "Three true outcomes: how often it ends in a homer, a walk or a strikeout."],
	"XBH%": ["%.0f", false, "How many of his hits go for extra bases."],
	"WPA": ["%+.2f", false, "Win probability added: how much he moved his team's chance to win, play by play."],
	"RE24": ["%+.1f", false, "Runs he added, counting who was on base and how many were out."],
	"Clutch": ["%+.2f", false, "Wins from doing better when it matters than he usually does."],
	"LI": ["%.2f", false, "Leverage: how much was at stake when he played. 1 is an ordinary moment."],
	"RISP": ["%.3f", false, "Batting average with men on second or third."],
	"SB%": ["%.0f", false, "How many of his steals work. Under 70 usually costs runs."],
	"PwrSpd": ["%.1f", false, "Power-speed number: high only for men with homers and steals."],
	"GDP": ["%.0f", true, "Double plays he hit into."],
	"vs LHP": ["%.3f", false, "OPS against left-handers."],
	"vs RHP": ["%.3f", false, "OPS against right-handers."],
	"OBP": ["%.3f", false, "How often he reaches base."],
	"SLG": ["%.3f", false, "Bases for each at-bat."],
	"RA9-WAR": ["%.1f", false, "WAR from the runs that really scored, not from FIP."],
	"FIP": ["%.2f", true, "The ERA he deserves from strikeouts, walks and homers alone. Better than ERA at telling next year."],
	"FIP-": ["%.0f", true, "FIP against the league. 100 is average, 80 is a fifth better."],
	"ERA-": ["%.0f", true, "ERA against the league. 100 is average, lower is better."],
	"ERA+": ["%.0f", false, "ERA against the league. 100 is average, higher is better."],
	"ERA": ["%.2f", true, "Earned runs for nine innings."],
	"K-BB%": ["%.1f", false, "Strikeouts minus walks for every 100 batters. The quickest way to spot an ace."],
	"kwERA": ["%.2f", true, "The ERA he deserves from strikeouts and walks only."],
	"K/9": ["%.1f", false, "Strikeouts for nine innings."],
	"BB/9": ["%.1f", true, "Walks for nine innings."],
	"HR/9": ["%.2f", true, "Homers for nine innings."],
	"WHIP": ["%.2f", true, "Walks and hits for each inning."],
	"E-F": ["%+.2f", false, "ERA minus FIP. Far above 0 is bad luck or a bad defense, far below is good luck."],
	"LOB%": ["%.0f", false, "How many of his runners never score. Around 72 is usual, far off it is often luck."],
	"Opp AVG": ["%.3f", true, "What batters hit against him."],
	"Opp wOBA": ["%.3f", true, "What batters do against him, with every hit at its real worth."],
	"Opp RISP": ["%.3f", true, "What batters hit against him with men on second or third."],
	"vs LHB": ["%.3f", true, "OPS by left-handed batters."],
	"vs RHB": ["%.3f", true, "OPS by right-handed batters."],
	"QS": ["%.0f", false, "Quality starts: six innings or more, three earned runs or less."],
	"QS%": ["%.0f", false, "How many of his starts are quality starts."],
	"GmSc": ["%.0f", false, "Average game score. 50 is an ordinary start, 90 a masterpiece."],
	"IP/GS": ["%.1f", false, "Innings in each start."],
	"CG": ["%.0f", false, "Complete games."],
	"SHO": ["%.0f", false, "Shutouts, all nine innings by himself."],
	"SD": ["%.0f", false, "Shutdowns: he made his team clearly more likely to win."],
	"MD": ["%.0f", true, "Meltdowns: he made his team clearly less likely to win."],
	"HLD": ["%.0f", false, "Holds: he kept a small lead and handed it on."],
	"BS": ["%.0f", true, "Blown saves: he came in with a small lead and lost it."],
	"SV": ["%.0f", false, "Saves."],
	"Luck": ["%+.1f", false, "Wins above what its runs say. Lucky teams tend to come back to earth."],
	"DER": ["%.3f", false, "Defensive efficiency: how many balls in play the gloves turn into outs."],
	"Run diff": ["%+.2f", false, "Runs scored minus allowed, for each game."],
	"Team FIP-": ["%.0f", true, "The whole staff's FIP against the league. Lower is better."],
	"Hit WAR": ["%.1f", false, "WAR of all its hitters."],
	"Pitch WAR": ["%.1f", false, "WAR of all its pitchers."],
	"Pen WPA": ["%+.2f", false, "What the relievers did to the team's chances to win."],
}

var world: World
var clubs: Array[Club] = []
## The season began before the small print was counted.
var part := false
var _bat := {}
var _arm := {}
var _worth := {}
var _scale := 1.0
var _woba := 0.32
var _obp := 0.32
var _slg := 0.4
var _run_rate := 0.12
var _era := 4.0
var _ra := 4.2
var _fip := 3.1
var _kw := 5.4
var _win := 10.0
var _level := 0.0
var _glove := {}
var _stake := 100.0
var _re := 0.0
var _found := {}
var _ranks := {}


static func _n(man: Man, key: String) -> float:
	return float(man.raw.get(key, 0))


static func make(w: World) -> DeepStats:
	var made := DeepStats.new()
	made.world = w
	made.clubs = Campus.mates(w)
	made._league()
	return made


func _league() -> void:
	for club in clubs:
		for man in club.men:
			var sum := _arm if man.place in ARMS else _bat
			for key: String in man.raw:
				sum[key] = float(sum.get(key, 0)) + man.raw[key]
	if float(_bat.get("pa", 0)) < 1 or float(_arm.get("outs", 0)) < 1:
		return
	var b := func(key: String) -> float: return float(_bat.get(key, 0))
	var a := func(key: String) -> float: return float(_arm.get(key, 0))
	part = b.call("npa") < b.call("pa") * 0.97
	var odds := BallOdds.of(world.college)
	for kind: String in ["bb", "1b", "2b", "3b", "hr"]:
		_worth[kind] = odds.worth[kind] - odds.worth["out"]
	_obp = (b.call("h") + b.call("bb")) / b.call("pa")
	_slg = _bases(_bat) / b.call("ab")
	_scale = _obp / maxf(_woba_of(_bat, 1.0), 0.01)
	_woba = _obp
	_run_rate = b.call("r") / b.call("pa")
	var innings: float = a.call("outs") / 3.0
	_era = a.call("er") * 9.0 / innings
	_ra = b.call("r") * 9.0 / innings
	_fip = _era - (13.0 * a.call("hra") * _grown(_arm) + 3.0 * a.call("bb") - 2.0 * a.call("k")) / innings
	_kw = _era + 12.0 * (a.call("k") - a.call("bb")) / maxf(_faced(_arm), 1)
	_win = _ra * 1.5 + 3.0
	_stake = b.call("li") / maxf(b.call("npa"), 1)
	_re = b.call("re") / maxf(b.call("npa"), 1)
	# An average hitter of the league, all his parts together, is worth 0.
	var sum := 0.0
	for key: String in ["glove", "pos"]:
		sum += b.call(key) / 1000.0
	_level = -(sum + _legs(_bat)) / b.call("pa")


static func _bases(r: Dictionary) -> float:
	return float(r.get("h", 0)) + float(r.get("d", 0)) + 2.0 * float(r.get("t", 0)) + 3.0 * float(r.get("hr", 0))


func _woba_of(r: Dictionary, scale: float) -> float:
	var one := float(r.get("h", 0)) - float(r.get("d", 0)) - float(r.get("t", 0)) - float(r.get("hr", 0))
	return scale * (_worth["bb"] * float(r.get("bb", 0)) + _worth["1b"] * one + _worth["2b"] * float(r.get("d", 0)) + _worth["3b"] * float(r.get("t", 0)) + _worth["hr"] * float(r.get("hr", 0))) / maxf(float(r.get("pa", 0)), 1)


## Batters a pitcher has faced, also in a season that began before they were counted.
static func _faced(r: Dictionary) -> float:
	return float(r.get("bf", 0)) * _grown(r)


## What to multiply the small print of a pitcher with when it covers only a part of his season.
static func _grown(r: Dictionary) -> float:
	var seen := float(r.get("bf", 0))
	var all := float(r.get("outs", 0)) + float(r.get("h", 0)) + float(r.get("bb", 0))
	return all / seen if seen > 0 and seen < all * 0.88 else 1.0


## Runs from stealing: a base is worth about 0.2, being caught costs more.
static func _legs(r: Dictionary) -> float:
	return 0.2 * float(r.get("sb", 0)) - 0.42 * float(r.get("cs", 0))


static func _split(r: Dictionary, left: bool) -> float:
	var all: Array = [r.get("ab", 0), r.get("h", 0), 0, r.get("bb", 0)]
	all[2] = _bases(r) if not r.has("bf") else float(r.get("h", 0)) + float(r.get("da", 0)) + 2.0 * float(r.get("ta", 0)) + 3.0 * float(r.get("hra", 0))
	if r.has("bf"):
		all[0] = float(r["bf"]) - float(r.get("bb", 0)) - float(r.get("sfa", 0))
	var row: Array = ["lab", "lh", "ltb", "lbb"].map(func(key: String) -> float: return float(r.get(key, 0)))
	if not left:
		for i in 4:
			row[i] = float(all[i]) - row[i]
	if row[0] < 1:
		return NAN
	return (row[1] + row[3]) / maxf(row[0] + row[3], 1) + row[2] / row[0]


## All his advanced numbers. NAN is written as a dash.
func of(man: Man) -> Dictionary:
	if not _found.has(man):
		_found[man] = _pitcher(man) if man.place in ARMS else _hitter(man)
	return _found[man]


func _hitter(man: Man) -> Dictionary:
	var r := man.raw
	var pa := _n(man, "pa")
	if pa < 1 or _worth.is_empty():
		return {}
	var ab := maxf(_n(man, "ab"), 1)
	var hits := _n(man, "h")
	var walks := _n(man, "bb")
	var outs := _n(man, "so")
	var homers := _n(man, "hr")
	var bases := _bases(r)
	var obp := (hits + walks) / pa
	var slg := bases / ab
	var woba := _woba_of(r, _scale)
	var bat := (woba - _woba) / _scale * pa
	var legs := _legs(r)
	var glove := _n(man, "glove") / 1000.0
	var spot := _n(man, "pos") / 1000.0
	var tried := _n(man, "sb") + _n(man, "cs")
	var whole := _n(man, "npa") >= pa * 0.97
	var stake := _n(man, "li") / maxf(_n(man, "npa"), 1) / _stake
	var wpa := _n(man, "wpa") / 10000.0
	return {
		"WAR": (bat + legs + glove + spot + (_level + 20.0 / 600.0) * pa) / _win,
		"wRC+": 100.0 * (bat / pa / _run_rate + 1.0), "wRC": bat + _run_rate * pa, "Batting": bat, "Running": legs, "Fielding": glove, "Position": spot,
		"wOBA": woba, "OPS+": 100.0 * (obp / _obp + slg / _slg - 1.0), "OBP": obp, "SLG": slg, "ISO": slg - hits / ab,
		"BABIP": (hits - homers) / (ab - outs - homers + _n(man, "sf")) if ab - outs - homers >= 1 else NAN,
		"SecA": (bases - hits + walks + _n(man, "sb") - _n(man, "cs")) / ab,
		"RC/27": 27.0 * ((hits + walks - _n(man, "cs")) * (bases + 0.55 * _n(man, "sb")) / (ab + walks)) / maxf(ab - hits + _n(man, "cs") + _n(man, "gdp") + _n(man, "sf") + _n(man, "sh"), 1),
		"BB%": 100.0 * walks / pa, "K%": 100.0 * outs / pa, "BB/K": walks / outs if outs > 0 else NAN, "HR%": 100.0 * homers / pa,
		"TTO%": 100.0 * (walks + outs + homers) / pa, "XBH%": 100.0 * (_n(man, "d") + _n(man, "t") + homers) / hits if hits > 0 else NAN,
		"WPA": wpa, "RE24": (_n(man, "re") - _re * _n(man, "npa")) / 1000.0, "LI": stake if _n(man, "npa") > 0 else NAN,
		"Clutch": wpa / stake - _n(man, "calm") / 10000.0 if stake > 0 else NAN,
		"RISP": _n(man, "ph") / _n(man, "pab") if _n(man, "pab") > 0 else NAN,
		"SB%": 100.0 * _n(man, "sb") / tried if tried > 0 and whole else NAN, "PwrSpd": 2.0 * homers * _n(man, "sb") / maxf(homers + _n(man, "sb"), 1), "GDP": _n(man, "gdp"),
		"vs LHP": _split(r, true) if whole else NAN, "vs RHP": _split(r, false) if whole else NAN}


func _pitcher(man: Man) -> Dictionary:
	var r := man.raw
	var outs := _n(man, "outs")
	var faced := _faced(r)
	if outs < 1 or faced < 1 or _worth.is_empty():
		return {}
	var more := _grown(r)
	var innings := outs / 3.0
	var hits := _n(man, "h")
	var walks := _n(man, "bb")
	var ks := _n(man, "k")
	var homers := _n(man, "hra") * more
	var ra := (_n(man, "er") + _n(man, "ur") * more) * 9.0 / innings
	var era := _n(man, "er") * 9.0 / innings
	var fip := (13.0 * homers + 3.0 * walks - 2.0 * ks) / innings + _fip
	var starts := _n(man, "gs")
	var games := maxf(_n(man, "g"), 1)
	var stake := _n(man, "li") / maxf(_n(man, "bf"), 1) / _stake
	var wins := func(rate: float) -> float:
		# A man below this is easy to find: more so for relievers.
		var easy := 0.03 * (1.0 - starts / games) + 0.12 * starts / games
		var long := innings / games
		var win := (((18.0 - long) * _ra + long * rate) / 18.0 + 2.0) * 1.5
		return ((_ra - rate) / win + easy) * innings / 9.0 * ((1.0 + stake) / 2.0 if starts == 0 else 1.0)
	var at_bats := faced - walks - _n(man, "sfa") * more
	var line := {"pa": faced, "h": hits, "bb": walks, "d": _n(man, "da") * more, "t": _n(man, "ta") * more, "hr": homers}
	var whole := more == 1.0
	return {
		"WAR": wins.call(fip + _ra - _era), "RA9-WAR": wins.call(ra), "FIP": fip, "FIP-": 100.0 * fip / _era, "ERA-": 100.0 * era / _era, "ERA+": 100.0 * _era / era if era > 0 else 999.0, "ERA": era,
		"K%": 100.0 * ks / faced, "BB%": 100.0 * walks / faced, "K-BB%": 100.0 * (ks - walks) / faced, "kwERA": _kw - 12.0 * (ks - walks) / faced,
		"K/9": ks * 9.0 / innings, "BB/9": walks * 9.0 / innings, "HR/9": homers * 9.0 / innings, "WHIP": (hits + walks) / innings,
		"E-F": era - fip, "BABIP": (hits - homers) / (at_bats - ks - homers + _n(man, "sfa") * more) if at_bats - ks - homers >= 1 else NAN,
		"LOB%": clampf(100.0 * (hits + walks - ra * innings / 9.0) / (hits + walks - 1.4 * homers), 0, 100) if hits + walks - 1.4 * homers > 0 else NAN,
		"Opp AVG": hits / maxf(at_bats, 1), "Opp wOBA": _woba_of(line, _scale), "Opp RISP": _n(man, "ph") / _n(man, "pab") if _n(man, "pab") > 0 else NAN,
		"vs LHB": _split(r, true) if whole else NAN, "vs RHB": _split(r, false) if whole else NAN,
		"QS": _n(man, "qs"), "QS%": 100.0 * _n(man, "qs") / starts if starts > 0 and whole else NAN, "GmSc": _n(man, "game") / starts if starts > 0 and whole else NAN, "IP/GS": _n(man, "souts") / 3.0 / starts if starts > 0 and whole else NAN,
		"CG": _n(man, "cg"), "SHO": _n(man, "sho"), "WPA": _n(man, "wpa") / 10000.0, "RE24": (_n(man, "re") + _re * _n(man, "bf")) / 1000.0, "LI": stake if _n(man, "bf") > 0 else NAN,
		"SD": _n(man, "sd"), "MD": _n(man, "md"), "HLD": _n(man, "hld"), "BS": _n(man, "bs"), "SV": _n(man, "sv")}


func team(club: Club) -> Dictionary:
	if _found.has(club):
		return _found[club]
	var games := club.results.size()
	if games == 0 or _worth.is_empty():
		return {}
	var bat := {}
	var arm := {}
	var made := {"Hit WAR": 0.0, "Pitch WAR": 0.0, "Pen WPA": 0.0, "WPA": 0.0}
	for man in club.men:
		var throws := man.place in ARMS
		var sum := arm if throws else bat
		for key: String in man.raw:
			sum[key] = float(sum.get(key, 0)) + man.raw[key]
		made["Pitch WAR" if throws else "Hit WAR"] += float(of(man).get("WAR", 0))
		if man.place == "RP":
			made["Pen WPA"] += _n(man, "wpa") / 10000.0
	var scored := float(club.scored)
	var allowed := float(club.allowed)
	var power := pow(maxf((scored + allowed) / games, 1), 0.287)
	var share := pow(scored, power) / maxf(pow(scored, power) + pow(allowed, power), 0.001)
	var innings := float(arm.get("outs", 0)) / 3.0
	var homers := float(arm.get("hra", 0)) * _grown(arm)
	var played := _faced(arm) - float(arm.get("bb", 0)) - float(arm.get("k", 0)) - homers
	made.merge({"Record": club.record(), "By runs": "%d-%d" % [roundi(share * games), games - roundi(share * games)], "Luck": club.results.count(true) - share * games, "Run diff": (scored - allowed) / games,
		"wOBA": _woba_of(bat, _scale), "wRC+": 100.0 * ((_woba_of(bat, _scale) - _woba) / _scale / _run_rate + 1.0),
		"Team FIP-": 100.0 * ((13.0 * homers + 3.0 * float(arm.get("bb", 0)) - 2.0 * float(arm.get("k", 0))) / maxf(innings, 1) + _fip) / _era,
		"DER": 1.0 - (float(arm.get("h", 0)) - homers) / maxf(played, 1)}, true)
	_found[club] = made
	return made


## Whether he has played enough to be compared: the usual 3.1 times up or 1 inning for each game of his team.
func enough(man: Man) -> bool:
	var games := man.club.results.size() if man.club else 0
	return _n(man, "pa") >= maxf(games * 3.1, 1) if not man.place in ARMS else _n(man, "outs") >= games * (3.0 * 0.6 if man.place == "SP" else 0.6) and _n(man, "outs") > 0


## Everybody who has played enough, by "bat", "SP" or "RP".
func men(group: String, all := false) -> Array:
	var found: Array = []
	for club in clubs:
		for man in club.men:
			if (man.place == group if group in ARMS else not man.place in ARMS) and (_n(man, "pa") + _n(man, "outs") > 0 if all else enough(man)):
				found.append(man)
	return found


## Whether less of it is better. A strikeout is good for the man who throws it and bad for the man who swings.
static func less(name: String, group: String) -> bool:
	return ABOUT[name][1] != (group in ARMS and name in ["K%", "BB%", "BABIP"])


## How many of 100 regulars at his job he beats in something.
func beats(man: Man, name: String) -> int:
	var group := man.place if man.place in ARMS else "bat"
	var key := group + name
	if not _ranks.has(key):
		var row: Array = []
		for other: Man in men(group):
			var much: float = of(other).get(name, NAN)
			if not is_nan(much):
				row.append(much)
		row.sort()
		_ranks[key] = row
	var all: Array = _ranks[key]
	var mine: float = of(man).get(name, NAN)
	if all.size() < 2 or is_nan(mine):
		return -1
	var share := (all.bsearch(mine) + all.bsearch(mine, false)) / 2.0 / all.size()
	return clampi(roundi(100.0 * (1.0 - share if less(name, group) else share)), 1, 99)


static func write(name: String, much: Variant) -> String:
	if much is String:
		return much
	if much == null or is_nan(much):
		return "-"
	var words: String = ABOUT[name][0] % much
	if words in ["-0", "-0.0", "-0.00", "+-0.0"]:
		words = words.substr(1)
	# .305, not 0.305
	return words.trim_prefix("0") if words.begins_with("0.") and (ABOUT[name][0] as String).contains(".3") else words


## What is kept of a season when it is over: [WAR, wRC+ or FIP-, WPA].
func short(man: Man) -> Array:
	var all := of(man)
	return [] if all.is_empty() else [snappedf(all["WAR"], 0.1), roundi(all["FIP-" if man.place in ARMS else "wRC+"]), snappedf(all["WPA"], 0.01)]
