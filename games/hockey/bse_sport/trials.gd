class_name HockeyTrials
extends RefCounted
## Who takes part in the hockey trials, and what they are asked to do. Everybody is a real player of the league, as a copy.

var players: Array[Player] = []
var trials: Array[BseTrial] = []
## Of the changed copies: id -> {rating: what it really is}.
var _really := {}
var _next := 900001


func _init(league: League) -> void:
	var all: Array[Player] = []
	for team in league.teams:
		for player in team.roster:
			if player.position != "G":
				all.append(player)
	var by := func(key: String) -> Player:
		var best := all[0]
		for player in all:
			if player.rating(key) > best.rating(key):
				best = player
		return best
	# Three who are good at different things: the fastest, the strongest, and the best passer among the slower half.
	var fast: Player = by.call("skating")
	var strong: Player = by.call("strength")
	var mind: Player
	for player in all:
		if player.rating("skating") < 62 and (mind == null or player.rating("pass_vision") > mind.rating("pass_vision")):
			mind = player
	var shows: Array[String] = ["skating", "acceleration", "strength", "pass_vision", "weight"]
	_add("Three real players, one sprint", "Every rating is the player's own", BseTrial.Kind.SPRINT, [_copy(fast), _copy(strong), _copy(mind)], shows, 36.0, 8.0)
	_add("The same player twice: only his speed differs", "* changed on a copy, everything else is his own", BseTrial.Kind.SPRINT, [_copy(mind), _copy(mind, {"skating": 95})], ["skating", "acceleration", "weight"], 36.0, 8.0)
	_add("The same player twice: only his acceleration differs", "* changed on a copy, everything else is his own", BseTrial.Kind.SHUTTLE, [_copy(mind, {"acceleration": 45}), _copy(mind, {"acceleration": 95})], ["acceleration", "skating", "weight"], 12.0, 26.0)
	_add("The same player twice: only his edge work differs", "* changed on a copy, everything else is his own", BseTrial.Kind.CIRCLE, [_copy(mind, {"edge_work": 45}), _copy(mind, {"edge_work": 95})], ["edge_work", "skating", "acceleration"], 4.6, 25.0)
	var light := strong
	var heavy := strong
	for player in all:
		if float(player.looks["weight"]) < float(light.looks["weight"]):
			light = player
		if float(player.looks["weight"]) > float(heavy.looks["weight"]):
			heavy = player
	_add("Light into heavy, and heavy into heavy", "Weight and speed decide who is thrown off his line", BseTrial.Kind.MEET, [_copy(light), _copy(heavy), _copy(heavy), _copy(heavy)], ["weight", "skating", "strength"], 14.0, 5.0)

	# The same thing again and again: a shot, a pass, a check. Every try has the same dice for everybody.
	var sniper: Player = by.call("wrist_accuracy")
	_series("A wrist shot from the same spot, ten metres out", "Nobody is in goal. * changed on a copy", "shot", [_copy(mind), _copy(mind, {"wrist_power": 45}), _copy(mind, {"wrist_accuracy": 45}), _copy(mind, {"quick_release": 99}), _copy(sniper)], ["wrist_power", "wrist_accuracy", "quick_release"], [
		["speed", "%.1f m/s", 1.0, "mean"], ["release", "away after %.2f s", 1.0, "mean"], ["across", "+-%.0f cm across", 100.0, "spread"], ["height", "+-%.0f cm high", 100.0, "spread"], ["goal", "%.0f%% in the net", 1.0, "share"]])
	_series("A pass to the same man skating by", "* changed on a copy, everything else is his own", "pass", [_copy(strong, {"pass_accuracy": 45, "pass_power": 45}), _copy(strong, {"pass_accuracy": 95, "pass_power": 45}), _copy(strong, {"pass_accuracy": 95, "pass_power": 95}), _copy(mind)], ["pass_accuracy", "pass_power"], [
		["speed", "%.1f m/s", 1.0, "mean"], ["takes", "%.2f s on its way", 1.0, "mean"], ["off", "%.0f cm off his blade", 100.0, "mean"], ["there", "%.0f%% taken", 1.0, "share"]], [_copy(fast)])
	_series("The same check on the man with the puck", "He doesn't see it coming. * changed on a copy", "check", [_visitor(mind, {"balance": 45, "strength": 45}), _visitor(mind, {"balance": 95, "strength": 45}), _visitor(mind, {"balance": 45, "strength": 95}), _visitor(mind, {"balance": 95, "strength": 95})], ["balance", "strength", "weight"], [
		["force", "force %.1f", 1.0, "mean"], ["thrown", "thrown off by %.1f m/s", 1.0, "mean"], ["falls", "%.0f%% fall", 1.0, "share"], ["down", "down for %.2f s", 1.0, "mean"], ["slides", "slides %.1f m", 1.0, "mean"]], [_copy(strong)])


func _copy(player: Player, changes := {}) -> Player:
	var made := HockeyAttributes.copy_of(player, _next, changes)
	_next += 1
	for key: String in changes:
		_really[made.id] = _really.get(made.id, {})
		_really[made.id][key] = player.ratings[key]
	players.append(made)
	return made


## Somebody for the other side, who can be checked.
func _visitor(player: Player, changes := {}) -> Player:
	var made := _copy(player, changes)
	made.set_meta("visitor", true)
	return made


func _series(title: String, about: String, task: String, who: Array, shows: Array, reads: Array, helpers: Array = []) -> void:
	var trial := BseSeries.new()
	trial.task = task
	trial.reads.assign(reads)
	for helper: Player in helpers:
		trial.helpers.append(helper.id)
	_enter(trial, title, about, who, shows)


func _add(title: String, about: String, kind: BseTrial.Kind, who: Array, shows: Array, length: float, seconds: float) -> void:
	var trial := BseTrial.new()
	trial.kind = kind
	trial.length = length
	trial.seconds = seconds
	_enter(trial, title, about, who, shows)


func _enter(trial: BseTrial, title: String, about: String, who: Array, shows: Array) -> void:
	trial.title = title
	trial.about = about
	trial.shows.assign(shows)
	for player: Player in who:
		var one := HockeyAttributes.of(player)
		one.changed = _really.get(player.id, {})
		trial.athletes.append(one)
	trials.append(trial)
