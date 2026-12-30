extends SceneTree
## How often a shot falls for how clean the release is, from several distances. It isn't a test.


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for far: float in [2.0, 4.19, 5.5, 7.0]:
		for angle: float in [50.0, 53.0]:
			var line := "%.1f m %d°: " % [far, angle]
			for error: float in [0.004, 0.008, 0.012, 0.016, 0.02, 0.025, 0.03, 0.04]:
				var made := 0
				for i in 300:
					var ball := BallFlight.new()
					var hoop := BallFlight.hoop(1)
					var way := rng.randf_range(-1.3, 1.3)
					ball.at = hoop + Vector3(-cos(way) * far, -0.65, sin(way) * far)
					var go := BallFlight.throw(ball.at, hoop, deg_to_rad(angle))
					go = go.rotated(Vector3.UP, rng.randfn(0, error)) * (1.0 + rng.randfn(0.004, error * 0.8))
					ball.speed = go
					ball.spin = Vector3(go.x, 0, go.z).normalized().cross(Vector3.UP) * TAU * 2.0
					for k in 100:
						ball.move(1.0 / 30.0)
						if ball.through == 1:
							made += 1
							break
						if ball.at.y < 1.5 and ball.speed.y < 0:
							break
				line += "%.3f:%3d%%  " % [error, made / 3]
			print(line)
	var drop := BallFlight.new()
	drop.at = Vector3(0, 6 * Build.FOOT + BallFlight.R, 0)
	var top := 0.0
	var bounced := false
	for i in 60:
		drop.move(1.0 / 30.0)
		bounced = bounced or "floor" in drop.touched
		if bounced:
			top = maxf(top, drop.at.y + BallFlight.R)
	print("dropped from 6 feet it comes back to %.1f in" % (top / Build.INCH))
	quit()
