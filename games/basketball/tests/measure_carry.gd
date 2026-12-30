extends SceneTree
## Finds moments of live games where the ball is somewhere nobody would hold it: behind him, or up beside his head without a
## shot, a pass or a finish. It isn't a test.
## godot --headless --path . --script res://tests/measure_carry.gd -- [seconds] [home] [away]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var game := LiveGame.new()
	game.begin(league.teams[int(args[1]) if args.size() > 1 else 3], league.teams[int(args[2]) if args.size() > 2 else 40], false, 5)
	var all := 0
	var kinds := {}
	var shown := {}
	while game.time < (float(args[0]) if args.size() > 0 else 300.0):
		game.step()
		var man := game.holder
		if man == null or game.phase != LiveGame.Phase.LIVE:
			continue
		all += 1
		var gap := Vector2(game.ball.at.x, game.ball.at.z) - man.at
		var ahead := gap.dot(man.face)
		var tall := (game.ball.at.y - man.high) / man.tall
		var kind := "%s %s" % [LiveMan.Do.keys()[man.act], "dribble" if game.dribbling else "held"]
		var bad := ""
		if ahead < -0.05 and not (game.dribbling and game.handle.move == LiveDribble.Move.BEHIND):
			bad = "behind him"
		elif tall > 0.74 and man.act == LiveMan.Do.NOTHING and man != game.inbound:
			bad = "too high"
		if bad != "":
			var key := kind + " " + bad
			kinds[key] = int(kinds.get(key, 0)) + 1
			if int(shown.get(key, 0)) < 8:
				shown[key] = int(shown.get(key, 0)) + 1
				print("%.2f %s: ahead %.2f, side %.2f, height %.2f of him, since %.2f, held for %.2f, bouncing %s, hand %d, job %s" % [game.time, key, ahead, gap.dot(Vector2(-man.face.y, man.face.x)), tall, man.since, game.hand_time, game.bouncing, man.ball_hand, man.job])
	print("moments | %d of the ball in hand, " % all, kinds)
	quit()
