extends SceneTree
## Looks for how the fingers lie round a ball that is thrown and prints the rows for watch/play/ball_fingers.gd. Nothing may be in the
## ball, the pads of two fingers and the thumb touch it. Run: godot --headless -s res://tests/bake_ball.gd


func _initialize() -> void:
	await process_frame
	var man := Man.new()
	man.id = 5
	man.height = 74
	man.weight = 200
	man.age = 27
	var club := Team.new()
	club.id = "TST"
	club.uniform = {"home": {"design": "classic", "base": "#f4f4f2", "word": "TAMPA", "lines": 1}}
	var actor := BallActor.make(man, club, "home", "field")
	root.add_child(actor)
	actor.dress()
	actor.wear("field")
	var m := actor.mover
	var all: Array = m._fingers._fingers[1]
	var frame: Basis = m._hand_frame[1]
	var toward := signf(((all[1]["from"] as Vector3) - (all[4]["from"] as Vector3)).dot(frame.x))
	print("toward ", toward, " knuckles ", all.map(func(f: Dictionary) -> Array: return [(f["from"] as Vector3) * frame, f["long"]]))
	var over := BallFlight.ROUND + BseFingers.FINGER
	for spot: Vector2 in [Vector2(BallFingers.ALONG, BallFingers.OUT)]:
		var ball := frame * Vector3(toward * BallFingers.ASIDE, spot.x, spot.y)
		var rows: Array = []
		var total := 0.0
		var misses: Array = []
		for finger: Dictionary in all:
			var at: int = finger["at"]
			var thumb := at == 0
			var least := BseFingers.THUMB_LEAST if thumb else BseFingers.FINGER_LEAST
			var most := BseFingers.THUMB_MOST if thumb else BseFingers.FINGER_MOST
			var best: Array = []
			var cost := INF
			var miss := 0.0
			for a in 17 if thumb else 1:
				var side: float = lerpf(-0.4, 1.3, a / 16.0) if thumb else [0.0, 0.05, 0.0, -0.10, -0.12][at]
				var turn := Quaternion(finger["aside"], side)
				var way: Vector3 = turn * (finger["way"] as Vector3)
				var folds: Vector3 = turn * (finger["folds"] as Vector3)
				for b in 24:
					var one := lerpf(least[0], most[0], b / 23.0)
					for c in 18:
						var two := lerpf(least[1], most[1], c / 17.0)
						for d in 12:
							var three := lerpf(least[2], most[2], d / 11.0)
							var from: Vector3 = finger["from"]
							var sum := 0.0
							var now := 0.0
							var deep := 0.0
							var mid := Vector3.ZERO
							for part in 3:
								sum += [one, two, three][part]
								var next := from + (way * cos(sum) + folds * sin(sum)) * float(finger["long"][part])
								for share: float in [0.33, 0.66, 1.0]:
									var gap := from.lerp(next, share).distance_to(ball) - over
									deep = minf(deep, gap)
									if gap < 0.0:
										now += gap * gap * 400.0
								if part == 2:
									mid = from.lerp(next, 0.6)
								from = next
							var pad := mid.distance_to(ball) - over
							var tip := from.distance_to(ball) - over
							var off := frame.inverse() * (mid - ball).normalized()
							if thumb:
								# Across from the two fingers.
								now += pad * pad * 20.0 + tip * tip * 5.0 + off.distance_squared_to(Vector3(toward * 0.25, -0.30, 0.92).normalized()) * 0.0012
							elif at < 3:
								now += pad * pad * 20.0 + tip * tip * 8.0 + absf(three - two * 0.6) * 0.00005 + off.distance_squared_to(Vector3(toward * (0.2 if at == 1 else -0.2), 0.75, -0.55).normalized()) * 0.0006
							else:
								now += pow(one - (0.75 if at == 3 else 1.0), 2.0) * 0.0002 + pow(two - 1.35, 2.0) * 0.0002 + pow(three - 0.75, 2.0) * 0.0001
							if now < cost:
								cost = now
								miss = deep
								best = [snappedf(side, 0.001), snappedf(one, 0.001), snappedf(two, 0.001), snappedf(three, 0.001)]
								if at < 3:
									miss = deep if deep < 0.0 else pad
			rows.append(best)
			misses.append("%.1f" % (miss * 1000.0))
			total += cost
		print(spot, " mm off ", misses, " cost ", snappedf(total, 0.00001), "\n\t", rows)
	quit()
