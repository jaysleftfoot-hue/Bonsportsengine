extends SceneTree
## Run with: godot --headless --path . --script res://tests/goalie_room_tests.gd
## Skaters with a good defensive IQ keep out of their own goalie's way. The same games are played with everybody at the
## bottom of that scale and with everybody at the top of it.

const GAMES := 2
const STEPS := 14000
var failed := 0


func _initialize() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	var poor := [0.0, 0.0]
	var good := [0.0, 0.0]
	for i in GAMES:
		_play(league, i, 0.0, poor)
		_play(league, i, 1.0, good)
	var before: float = poor[0] / poor[1]
	var after: float = good[0] / good[1]
	_check(after < before * 0.75, "the ones who mind him crowd him less: %.2f%% of the time, %.2f%% for the others" % [after * 100.0, before * 100.0])
	# It comes from his defensive IQ, and from nothing else.
	var game := LiveGame.new(league.teams[0], league.teams[1], league.rules, RandomNumberGenerator.new())
	var skaters: Array = game.men.filter(func(man: LiveGame.Man) -> bool: return man.role != "G")
	var right := true
	for one: LiveGame.Man in skaters:
		for two: LiveGame.Man in skaters:
			if one.player.group() == two.player.group() and one.player.rating("defensive_iq") > two.player.rating("defensive_iq") and one.minds_goalie < two.minds_goalie:
				right = false
	_check(right and not skaters.is_empty(), "a better defensive IQ never minds him less")
	_test_stuck(league)
	quit(1 if failed else 0)


## A puck lying dead where nobody can get at it doesn't stop the game: at the goalie's post, or against the boards under a man
## whose stick can't reach it.
func _test_stuck(league: League) -> void:
	for at_post: bool in [true, false]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		var game := LiveGame.new(league.teams[3], league.teams[8], league.rules, rng)
		while game.phase != LiveGame.Phase.PLAY or game.owner == null or game.owner.role == "G":
			game.step()
		var spot := Vector2(game.net_of(0).x, 0.845) if at_post else Vector2(-28.52, 9.74)
		var holder := game.owner
		if at_post:
			game.owner = null
			game.sides[0].goalie.pos = Vector2(spot.x, 0.3)
		var still := 0.0
		for i in 160:
			# Held there: whatever he tries with his stick doesn't get to it.
			if still < 1.6:
				game.puck.launch(Vector3(spot.x, 0, spot.y), Vector3.ZERO)
				if not at_post:
					game.owner = holder
					holder.pos = Vector2(-28.49, 9.25)
					holder.vel = Vector2.ZERO
					holder.stick = Vector2(-27.61, 8.77)
			game.step()
			still += LiveGame.STEP
			if game.phase != LiveGame.Phase.PLAY or still > 1.7 and game.puck_at().distance_to(spot) > 1.0:
				break
		_check(still < 5.0, "a puck stuck %s is played or blown dead: after %.1f s" % ["at the post" if at_post else "on the boards", still])


## How long skaters were on top of their own goalie, away from the puck, and how long they could have been.
func _play(league: League, seed_value: int, minds: float, sums: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed_value
	var game := LiveGame.new(league.teams[seed_value * 5], league.teams[seed_value * 5 + 2], league.rules, rng)
	for step in STEPS:
		for man in game.men:
			man.minds_goalie = minds
		game.step()
		if game.phase != LiveGame.Phase.PLAY:
			continue
		for side in 2:
			var goalie: LiveGame.Man = game.sides[side].goalie
			if (game.puck_at().x - game.net_of(side).x) * game.dir(side) > 20.0:
				continue
			for man in game.sides[side].on:
				if man != goalie and man != game.owner and man.pos.distance_to(game.puck_at()) > 2.0:
					sums[1] += 1.0
					sums[0] += 1.0 if man.pos.distance_to(goalie.pos) < 1.3 else 0.0


func _check(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	if not good:
		failed += 1
