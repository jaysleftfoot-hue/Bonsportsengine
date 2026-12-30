extends SceneTree
## What the usual starting goalie's ratings are against each kind of shot, beside the two they stand in for.
func _init() -> void:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 1)
	var sum := {}
	var add := func(what: String, value: float) -> void: sum[what] = float(sum.get(what, 0.0)) + value / league.teams.size()
	for team in league.teams:
		var best: Player = null
		for player: Player in team.roster:
			if player.position == "G" and (best == null or player.overall() > best.overall()):
				best = player
		for key in ["positioning", "reflexes", "goalie_iq", "butterfly", "stand_up"]:
			add.call(key, best.rating(key))
		add.call("far", Goaltending.skill(best, Goaltending.FAR))
		add.call("close", Goaltending.skill(best, Goaltending.CLOSE))
		add.call("around", Goaltending.skill(best, Goaltending.AROUND))
		for key in ["reads", "posts", "judgment", "nerve"]:
			add.call("edge " + key, Sense.edge(best, key))
	print("PARTS ", sum)
	var tough := 0.0
	var count := 0
	for team in league.teams:
		for player: Player in team.roster:
			if player.position != "G":
				tough += BodyPlay.of(player).shrugs
				count += 1
	print("SHRUGS ", tough / count)
	quit()
