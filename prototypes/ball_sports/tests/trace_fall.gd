extends SceneTree
## Who falls in a baseball play and what he was doing. Seed.
func _init() -> void:
	var game := AtBat.new(int(OS.get_cmdline_user_args()[0]))
	var down := {}
	var past := {}
	while game.time < 9.0:
		game.step()
		if OS.get_cmdline_user_args().has("goes"):
			_watch(game)
			continue
		for man in game.crowd.men:
			var said := "%.2f at %.1v want %.1v speed %.1v lean %.2f low %.2f face %.1f yaw %.1f tilt %.0f %s goes %s" % [game.time, man.middle, man.want, man.speed, man._lean, man._low, man.face, man._yaw, rad_to_deg(man.tilt), man.pose, game._goes == man]
			if not past.has(man.id): past[man.id] = []
			past[man.id].append(said)
			if man.limp and not down.has(man.id):
				down[man.id] = true
				print(man.place, " falls")
				for i in [40, 30, 22, 16, 12, 8, 4, 1]:
					print("   ", past[man.id][-i])
	quit()


## The fielder who goes for it, every 6 ticks.
func _watch(game: AtBat) -> void:
	var man := game._goes
	if man == null or game.over > 0.0 or man.middle.distance_to(game.ball.at) > 3.5 or game.holder:
		return
	var glove: Glove = game.gloves[man.id]
	print("%.2f %s at %.2v speed %.1v | ball %.2v %.1v | meets %.2v in %.2f | glove %.2v faces %.1v hand goal %.2v r %.3f | lean %.2f low %.2f yaw %.1f %s" % [game.time, man.place, man.middle, man.speed, game.ball.at, game.ball.speed, game._meet_at, game._meet_time - game.time, glove.at, glove.way, man.hand_to[0], (game.ball.at - glove.at - glove.way * (game.ball.at - glove.at).dot(glove.way)).length(), man._lean, man._low, man._yaw, "HAS" if game.holder == man else "DOWN" if man.limp else ""])
