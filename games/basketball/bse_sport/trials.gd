class_name BasketballTrials
extends RefCounted
## Who takes part in the basketball trials, and what they are asked to do. Everybody is a real player of the league, as a copy.

var players: Array[Player] = []
var trials: Array[BseTrial] = []
## Of the changed copies: id -> {rating: what it really is}.
var _really := {}
var _next := 900001


func _init(league: League) -> void:
	var all: Array[Player] = []
	for team in league.teams:
		all.append_array(team.roster)
	var by := func(key: String) -> Player:
		var best := all[0]
		for player in all:
			if player.rating(key) > best.rating(key):
				best = player
		return best
	# Three who are good at different things: the fastest, the strongest, and the best shooter among the slower half.
	var fast: Player = by.call("speed")
	var strong: Player = by.call("strength")
	var shooter: Player
	for player in all:
		if player.rating("speed") < 60 and (shooter == null or player.rating("three_point") > shooter.rating("three_point")):
			shooter = player
	_add("Three real players, one sprint", "Every rating is the player's own", BseTrial.Kind.SPRINT, [_copy(fast), _copy(strong), _copy(shooter)], ["speed", "agility", "strength", "three_point", "weight"], 24.0, 7.0)
	_add("The same player twice: only his speed differs", "* changed on a copy, everything else is his own", BseTrial.Kind.SPRINT, [_copy(shooter), _copy(shooter, {"speed": 95})], ["speed", "agility", "weight"], 24.0, 7.0)
	_add("The same player twice: only his agility differs", "* changed on a copy, everything else is his own", BseTrial.Kind.SHUTTLE, [_copy(shooter, {"agility": 40}), _copy(shooter, {"agility": 95})], ["agility", "speed", "weight"], 10.0, 24.0)
	_add("The same two players: only one's strength differs", "* changed on a copy, everything else is his own", BseTrial.Kind.MEET, [_copy(shooter, {"strength": 35}), _copy(shooter, {"strength": 35}), _copy(shooter, {"strength": 35}), _copy(shooter, {"strength": 95})], ["strength", "weight", "speed"], 12.0, 5.0)

	# The same thing again and again: a shot, a pass, a jump. Every try has the same dice for everybody.
	var passer: Player = by.call("pass_accuracy")
	_series("A three from the same spot, nobody near him", "* changed on a copy, everything else is his own", "shot", [_copy(shooter, {"three_point": 40}), _copy(shooter, {"three_point": 65}), _copy(shooter, {"three_point": 95}), _copy(strong)], ["three_point", "mid_range", "vertical"], [
		["speed", "%.1f m/s", 1.0, "mean"], ["release", "away after %.2f s", 1.0, "mean"], ["long", "+-%.0f cm long or short", 100.0, "spread"], ["aside", "+-%.0f cm aside", 100.0, "spread"], ["goal", "%.0f%% in", 1.0, "share"]])
	_series("A pass to the same man on the move", "* changed on a copy, everything else is his own", "pass", [_copy(shooter, {"pass_accuracy": 30}), _copy(shooter, {"pass_accuracy": 60}), _copy(shooter, {"pass_accuracy": 95}), _copy(passer)], ["pass_accuracy", "strength"], [
		["speed", "%.1f m/s", 1.0, "mean"], ["takes", "%.2f s on its way", 1.0, "mean"], ["off", "%.1f cm off", 100.0, "mean"], ["there", "%.0f%% caught", 1.0, "share"]], [_copy(fast)])
	_series("A jump straight up", "* changed on a copy, everything else is his own", "jump", [_copy(shooter, {"vertical": 40}), _copy(shooter, {"vertical": 65}), _copy(shooter, {"vertical": 95}), _copy(by.call("vertical"))], ["vertical", "height", "wingspan"], [
		["high", "%.0f cm off the floor", 100.0, "mean"], ["top", "palms at %.2f m", 1.0, "mean"], ["air", "%.2f s in the air", 1.0, "mean"], ["over", "%.0f%% over the rim", 1.0, "share"]], [], 2)


func _copy(player: Player, changes := {}) -> Player:
	var made := BasketballAttributes.copy_of(player, _next, changes)
	_next += 1
	for key: String in changes:
		_really[made.id] = _really.get(made.id, {})
		_really[made.id][key] = player.ratings[key]
	players.append(made)
	return made


func _series(title: String, about: String, task: String, who: Array, shows: Array, reads: Array, helpers: Array = [], tries := 8) -> void:
	var trial := BseSeries.new()
	trial.task = task
	trial.tries = tries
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
		var one := BasketballAttributes.of(player)
		one.changed = _really.get(player.id, {})
		trial.athletes.append(one)
	trials.append(trial)
