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


func _copy(player: Player, changes := {}) -> Player:
	var made := BasketballAttributes.copy_of(player, _next, changes)
	_next += 1
	for key: String in changes:
		_really[made.id] = _really.get(made.id, {})
		_really[made.id][key] = player.ratings[key]
	players.append(made)
	return made


func _add(title: String, about: String, kind: BseTrial.Kind, who: Array, shows: Array, length: float, seconds: float) -> void:
	var trial := BseTrial.new()
	trial.title = title
	trial.about = about
	trial.kind = kind
	trial.shows.assign(shows)
	trial.length = length
	trial.seconds = seconds
	for player: Player in who:
		var one := BasketballAttributes.of(player)
		one.changed = _really.get(player.id, {})
		trial.athletes.append(one)
	trials.append(trial)
