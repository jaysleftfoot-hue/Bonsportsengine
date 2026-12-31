extends SceneTree
## Where the runner is and who holds him, twice a second: seed=2

func _init() -> void:
	var number := 2
	for text in OS.get_cmdline_user_args():
		if text.begins_with("seed="): number = int(text.trim_prefix("seed="))
	var snap := Snap.new(number, "run")
	while snap.time < 9.0 and snap.over < 0.0:
		snap.step()
		if snap.tick % 30 == 0 and snap.ball.holder:
			var man := snap.ball.holder
			var near := []
			for other in snap.crowd.men:
				if other.team == 1 and other.middle.distance_to(man.middle) < 2.5:
					near.append("%s %.1f%s" % [other.place, other.middle.distance_to(man.middle), " down" if other.limp else ""])
			print("LOOK %d %.1f %s x %.1f z %.1f fast %.1f held %d hips %.2f | %s" % [number, snap.time, man.place, man.middle.x, man.middle.z, man.speed.length(), snap.crowd.held(man), man.hips().y, ", ".join(near)])
	print("LOOK %d %s" % [number, snap.result])
	quit()
