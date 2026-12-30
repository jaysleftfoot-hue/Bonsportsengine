extends SceneTree
## Whether HockeyFrame alone is enough to put everything back where it was, and leaves the game alone.
## Run: godot --headless --path . -s res://bse_sport/tests/frames.gd -- [seeds] [seconds]
##
## Three things: what was noted straight from the game step by step is what the kept frames say long afterwards, when the game
## is gone and they have been through bytes; a game that frames are taken of goes exactly like one that is left alone; and
## between two frames nobody and nothing jumps.

## Faster than anybody skates or shoots, in metres a second, for what may lie between two frames.
const SKATES := 14.0

var bad := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := args[0].split(",") if args.size() > 0 else PackedStringArray(["1", "2"])
	var seconds := float(args[1]) if args.size() > 1 else 300.0
	for number in seeds:
		_check(int(number), seconds)
	print("FRAMES ", "OK" if bad == 0 else "FAILED")
	quit(int(bad > 0))


func _new_game(number: int) -> LiveGame:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, number)
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	return LiveGame.new(league.teams[number], league.teams[number + 9], league.rules, dice)


## What has to come out again, read from the game without the frames.
func _note(game: LiveGame) -> PackedFloat64Array:
	var all := PackedFloat64Array([game.clock, game.puck.pos.x, game.puck.pos.y, game.puck.pos.z, game.owner.player.id if game.owner else 0])
	for man in game.men:
		all.append_array([man.player.id, man.pos.x, man.pos.y, man.facing.x, man.facing.y, man.stick.x, man.stick.y, man.down, float(man.bare), float(man.low)])
	for piece in game.sticks.pieces:
		all.append_array([piece.number, piece.pos.x, piece.pos.y, piece.turn, piece.up])
	return all


func _told(frame: HockeyFrame) -> PackedFloat64Array:
	var all := PackedFloat64Array([frame.time, frame.puck.x, frame.puck.y, frame.puck.z, frame.owner])
	for id: int in frame.men:
		var pose: Dictionary = frame.men[id]
		all.append_array([id, pose[&"pos"].x, pose[&"pos"].y, pose[&"facing"].x, pose[&"facing"].y, pose[&"stick"].x, pose[&"stick"].y, pose[&"down"], float(pose[&"bare"]), float(pose[&"low"])])
	for lies: Dictionary in frame.pieces:
		all.append_array([lies[&"number"], lies[&"pos"].x, lies[&"pos"].y, lies[&"turn"], lies[&"up"]])
	return all


func _check(number: int, seconds: float) -> void:
	var noted: Array[PackedFloat64Array] = []
	var kept: Array[PackedByteArray] = []
	var ends := 0
	var took := 0
	var steps := roundi(seconds / LiveGame.STEP)
	var game := _new_game(number)
	for i in steps:
		game.step()
		noted.append(_note(game))
		var from := Time.get_ticks_usec()
		var frame := HockeyFrame.take(game)
		took += Time.get_ticks_usec() - from
		# Without leave for objects, so anything that isn't plain data would be missing afterwards.
		kept.append(var_to_bytes(frame.to_data()))
	ends = game._rng.state
	game = null
	var bytes := 0
	var men := 0
	var wrong := 0
	var jumps := 0
	var before: HockeyFrame
	for i in steps:
		bytes += kept[i].size()
		var frame := HockeyFrame.from_data(bytes_to_var(kept[i]))
		if _told(frame) != noted[i]:
			wrong += 1
			if wrong == 1:
				print("seed %d: step %d doesn't come out again" % [number, i])
		men += frame.men.size()
		if before:
			for id: int in frame.men:
				var ago: Dictionary = before.between(frame, id, 0.0)
				var half: Dictionary = before.between(frame, id, 0.5)
				var now: Dictionary = before.between(frame, id, 1.0)
				if not (now["pos"] as Vector2).is_equal_approx(frame.men[id][&"pos"]) or not (now["stick"] as Vector2).is_equal_approx(frame.men[id][&"stick"]):
					wrong += 1
				var played_on := frame.phase == LiveGame.Phase.PLAY and before.phase == LiveGame.Phase.PLAY
				if played_on and (half["pos"] as Vector2).distance_to(ago["pos"]) > SKATES * LiveGame.STEP * 0.5:
					jumps += 1
			if not before.puck_between(frame, 1.0).is_equal_approx(frame.puck):
				wrong += 1
				print("seed %d: at step %d the puck is drawn somewhere else" % [number, i])
			if frame.phase == LiveGame.Phase.PLAY and before.phase == LiveGame.Phase.PLAY and frame.trail.size() > 1 and not frame.trail[-1].is_equal_approx(frame.puck):
				print("  step %d: the puck's way ends %.2f m from where it is, owner %d after %d" % [i, frame.trail[-1].distance_to(frame.puck), frame.owner, before.owner])
		before = frame
	var alone := _new_game(number)
	for i in steps:
		alone.step()
	var same := alone._rng.state == ends and _note(alone) == noted[-1]
	bad += int(wrong > 0) + int(jumps > 0) + int(not same)
	print("seed %d: %d frames, %.1f men each, %d wrong, %d jumps, the game goes %s, %.1f kB and %.3f ms a frame" % [number, steps, men / float(steps), wrong, jumps, "the same" if same else "DIFFERENTLY", bytes / 1024.0 / steps, took / 1000.0 / steps])
