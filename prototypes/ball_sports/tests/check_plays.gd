extends SceneTree
## Plays from several seeds without a window: what happened, what broke a rule, and what it cost. from=1 to=6 run|pass

func _init() -> void:
	var from := 1
	var to := 6
	var kinds := ["run", "pass"]
	for text in OS.get_cmdline_user_args():
		if text.begins_with("from="): from = int(text.trim_prefix("from="))
		elif text.begins_with("to="): to = int(text.trim_prefix("to="))
		elif text in kinds: kinds = [text]
	for kind: String in kinds:
		for number in range(from, to + 1):
			var snap := Snap.new(number, kind)
			snap.checks = not OS.get_cmdline_user_args().has("quick")
			var made := BseRecorder.new(SnapReader.new())
			made.note(snap)
			var spent := 0
			var most := 0
			while snap.time < 9.0 and (snap.over < 0.0 or snap.time < snap.over + 1.0):
				var t := Time.get_ticks_usec()
				snap.step()
				t = Time.get_ticks_usec() - t
				spent += t
				most = maxi(most, t)
				made.note(snap)
			var fell := 0
			for man in snap.crowd.men:
				fell += int(man.limp)
			print("%s %d: %s | %s" % [kind, number, snap.result if snap.result else "nothing", ", ".join(snap.log.map(func(e: Dictionary) -> String: return "%.1f %s" % [e["time"], e["what"]]))])
			var held := "overlap and joints not measured"
			if snap.checks:
				held = "overlap %.0f mm (%s), bones %.0f%%, knee %.0f, neck %.0f, over 10 mm %.1f%%, over 20 mm %.1f%% of the time" % [snap.worst["overlap"] * 1000, snap.worst["what"], snap.worst["bone"] * 100, snap.worst["knee"], snap.worst["neck"], 100.0 * snap.looks.y / snap.looks.x, 100.0 * snap.looks.z / snap.looks.x]
			print("   %d ticks %.1f ms each, worst %.1f | print %08x | %s | down %d, hardest %.0f Ns, torn %d | ms poses+finding %.1f muscles %.1f bones %.1f contacts %.1f" % ([snap.tick, spent / 1000.0 / snap.tick, most / 1000.0, made.total(), held, fell, snap.crowd.hardest, snap.crowd.torn] + Array(snap.crowd.cost).map(func(c: float) -> float: return c / 1000.0 / snap.tick)))
	quit()
