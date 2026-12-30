extends SceneTree
## How many passes get to a teammate in watched games, by how well the passer passes and how far it goes. It changes nothing.
## Run: godot --headless --path . -s res://bse_sport/tests/passes.gd -- <first> <games>


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var all: Array = []
	for number in range(int(args[0]), int(args[0]) + int(args[1])):
		var dice := RandomNumberGenerator.new()
		dice.seed = 5000 + number
		var game := LiveGame.new(league.teams[number % 32], league.teams[(number + 1 + number / 32 * 5) % 32], league.rules, dice)
		var open: Array = []
		var seen := 0
		while not game.is_over():
			var made: int = game.stats["passes_made"][0] + game.stats["passes_made"][1]
			game.step()
			if game.stats["passes_made"][0] + game.stats["passes_made"][1] > made and not open.is_empty():
				open[3] = 1
			for i in range(seen, game.events.size()):
				var event := game.events[i]
				if event["what"] == "pass" and game._passer and game._target:
					open = [game._passer.passing, game._passer.pos.distance_to(game._target.pos), game.puck_speed().length(), 0]
					all.append(open)
			seen = game.events.size()
	for far in [0.0, 9.0, 18.0]:
		for good in [0.0, 60.0, 68.0, 76.0, 84.0]:
			var some := all.filter(func(one: Array) -> bool: return one[1] >= far and one[1] < far + (9.0 if far < 18.0 else 99.0) and one[0] >= good and one[0] < (good + 8.0 if good > 0.0 else 60.0) + (99.0 if good == 84.0 else 0.0))
			if some.size() > 0:
				print("PASSES from %2d m, passing from %2d: %4d tried, %3.0f%% made, %.1f m/s" % [far, good, some.size(), 100.0 * some.reduce(func(sum: int, one: Array) -> int: return sum + one[3], 0) / some.size(), some.reduce(func(sum: float, one: Array) -> float: return sum + one[2], 0.0) / some.size()])
	quit()
