extends SceneTree
## How often layups fall by where the ball leaves the hand and how clean it is. It isn't a test.


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	for error: float in [0.0, 0.04, 0.07]:
		for high: float in [2.5, 2.8, 3.05, 3.2]:
			var row := "error %.2f height %.2f: " % [error, high]
			for far: float in [0.3, 0.6, 1.0, 1.5]:
				for turn: float in [0.0, 35.0, 60.0, 85.0, 120.0]:
					var good := 0
					for i in (40 if error > 0.0 else 1):
						var ball := BallFlight.new()
						var side := deg_to_rad(turn)
						ball.at = Vector3(BallFlight.HOOP_X - cos(side) * far, high, sin(side) * far)
						ball.speed = ShotTouch.lay_up(ball.at, 1.0, error, rng)
						var flat := Vector3(ball.speed.x, 0, ball.speed.z)
						ball.spin = Vector3.ZERO if flat.length() < 0.01 else flat.normalized().cross(Vector3.UP) * TAU * 0.6
						for step in 75:
							ball.move(1.0 / 30.0)
							if ball.through >= 0:
								good += 1
								break
					row += "%3d " % roundi(good * 100.0 / (40.0 if error > 0.0 else 1.0))
				row += " | "
			print(row)
	quit()
