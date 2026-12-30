extends "res://tests/test_base.gd"
## Ratings that used to count only in simmed games count in watched ones too: a goalie's butterfly, stand-up, post play, decisions and nerve,
## and a skater's toughness and durability. No luck in it: the same shots on the same goalie with one thing changed.
##   godot --headless --path . --script res://tests/live_ratings_tests.gd

const ONE_BY_ONE: Array[String] = ["craft", "posts", "judgment", "nerve"]
var _game: LiveGame


func _initialize() -> void:
	var league := _new_league(3)
	_game = LiveGame.new(league.teams[0], league.teams[1], league.rules, RandomNumberGenerator.new())
	while _game.phase != LiveGame.Phase.PLAY or _game.owner == null:
		_game.step()
	var goalie: Player = _game.sides[0].goalie.player
	_test_craft(goalie)
	_test_mind(goalie)
	_test_tough(league.teams[0].roster.filter(func(one: Player) -> bool: return one.position != "G"))
	_finish()


## The share of shots from here that beat him, with `changes` to his ratings and `mind` to what he makes of them.
func _let_in(like: Player, from: Vector2, changes := {}, mind := {}, since := 999.0) -> float:
	var player := Player.from_dict(like.to_dict())
	for key: String in changes:
		player.ratings[key] = changes[key]
	var man: LiveGame.Man = _game._man(player, "G", 0)
	man.luck = 0.0
	for key: String in mind:
		man.set(key, mind[key])
	man.beaten_at = _game.clock - since
	var was: LiveGame.Man = _game.sides[0].goalie
	for list: Array in [_game.men, _game.sides[0].on]:
		if was in list:
			list[list.find(was)] = man
	_game.sides[0].goalie = man
	var net := _game.net_of(0)
	var out := _game.dir(0)
	var at := net + Vector2(from.x * out, from.y)
	man.pos = net + net.direction_to(at) * 0.8
	var before := float(_game.stats.get("likely", 0.0))
	var count := 0
	for hard: float in [22.0, 30.0]:
		for across in 5:
			for high: float in [0.1, 0.5, 1.0]:
				var way := at.direction_to(net + Vector2(0, lerpf(-0.8, 0.8, across / 4.0)))
				var here := man.pos + Vector2(0.3 * out, 0)
				here.y = at.y + way.y / way.x * (here.x - at.x)
				_game.puck.pos = Vector3(here.x, high, here.y)
				_game.puck.vel = Vector3(way.x * hard, 0.0, way.y * hard)
				_game._shot = {"by": _game.sides[1].on[0], "settled": false, "from": at, "time": _game.clock, "kind": "wrist"}
				_game._follow_shot(here, way * hard)
				count += 1
	return (float(_game.stats["likely"]) - before) / count


func _test_craft(goalie: Player) -> void:
	var point := Vector2(16, 3)
	var slot := Vector2(6, 1)
	var usual := {"reflexes": 80, "positioning": 80, "goalie_iq": 80, "butterfly": 80, "stand_up": 80}
	var worth := {}
	for key: String in ["butterfly", "stand_up"]:
		for spot: Array in [["point", point], ["slot", slot]]:
			var low := usual.duplicate()
			low[key] = 65
			var high := usual.duplicate()
			high[key] = 95
			var poor := _let_in(goalie, spot[1], low)
			var good := _let_in(goalie, spot[1], high)
			worth[key + " " + spot[0]] = 1.0 - good / poor
			print("%s, from the %s: %.1f%% go in at 65, %.1f%% at 95" % [key, spot[0], poor * 100.0, good * 100.0])
	_check(worth["butterfly slot"] > 0.03, "a better butterfly stops more in close")
	_check(worth["stand_up point"] > 0.03, "a better stand-up game stops more from the point")
	_check(worth["butterfly slot"] > worth["stand_up slot"] and worth["stand_up point"] > worth["butterfly point"], "each is worth most against its own kind of shot")


func _test_mind(goalie: Player) -> void:
	var beside := Vector2(0.9, 3.0)
	var front := Vector2(6, 0)
	var ratio := func(from: Vector2, key: String, since: float) -> float:
		return _let_in(goalie, from, {}, {key: 1.0}, since) / _let_in(goalie, from, {}, {key: -1.0}, since)
	var short: float = ratio.call(beside, "at_post", 999.0)
	var middle: float = ratio.call(front, "at_post", 999.0)
	print("post play, a good one against a poor one: %.3f beside the net, %.3f in front" % [short, middle])
	_check(short < 0.93 and absf(middle - 1.0) < 0.001, "post play closes the short side and does nothing in front")
	var after: float = ratio.call(front, "nerve", 5.0)
	var long_after: float = ratio.call(front, "nerve", 400.0)
	print("nerve: %.3f right after a goal, %.3f long after it" % [after, long_after])
	_check(after < 0.93 and absf(long_after - 1.0) < 0.001, "nerve counts right after a goal against, and wears off")
	var man: LiveGame.Man = _game.sides[0].goalie
	man.judges = 1.0
	var good := [GoalieMind.holds_on(man), GoalieMind.covers_at(man, 2.0)]
	man.judges = -1.0
	_check(good[0] > GoalieMind.holds_on(man) and good[1] > GoalieMind.covers_at(man, 2.0), "good decisions hold on to more shots and cover the puck sooner")
	for what in ONE_BY_ONE:
		LiveGame.FIX.erase(what)
	_check(is_equal_approx(ratio.call(beside, "at_post", 1.0), 1.0) and is_equal_approx(ratio.call(front, "nerve", 1.0), 1.0), "switched off, none of it does anything")
	for what in ONE_BY_ONE:
		LiveGame.FIX[what] = 1.0


func _test_tough(skaters: Array) -> void:
	var like: Player
	for one: Player in skaters:
		if Skills.is_split(one):
			like = one
			break
	var made := func(key: String, value: int) -> Player:
		var player := Player.from_dict(like.to_dict())
		player.ratings[key] = value
		return player
	var soft: Player = made.call("toughness", 45)
	var hard: Player = made.call("toughness", 95)
	print("toughness 95 against 45: rattled for %.2f of the time" % (BodyPlay.of(hard).shrugs / BodyPlay.of(soft).shrugs))
	_check(BodyPlay.of(hard).shrugs < BodyPlay.of(soft).shrugs * 0.85, "a tough skater shakes a check off sooner")
	_check(SkillEffects.days_out(hard, 9) < SkillEffects.days_out(soft, 9), "and misses less time with a small injury")
	var weak: Player = made.call("durability", 45)
	var solid: Player = made.call("durability", 95)
	print("durability 95 against 45: hurt %.2f times as often" % (SkillEffects.hurts(solid) / SkillEffects.hurts(weak)))
	_check(SkillEffects.hurts(solid) < SkillEffects.hurts(weak) * 0.6, "a durable one gets hurt less often")
