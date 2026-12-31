extends SceneTree
## The same play worked out on one core and on all of them has to come out the same: from=1 to=2

func _init() -> void:
	var from := 1
	var to := 2
	for text in OS.get_cmdline_user_args():
		if text.begins_with("from="): from = int(text.trim_prefix("from="))
		elif text.begins_with("to="): to = int(text.trim_prefix("to="))
	for number in range(from, to + 1):
		for kind: String in ["run", "pass"]:
			var prints := []
			for spreads in [false, true]:
				var snap := Snap.new(number, kind)
				snap.crowd.spreads = spreads
				var made := BseRecorder.new(SnapReader.new())
				made.note(snap)
				while snap.time < 5.0 and snap.over < 0.0:
					snap.step()
					made.note(snap)
				prints.append("%08x after %d" % [made.total(), snap.tick])
			print("%s  %s %d: one core %s, all cores %s" % ["PASS" if prints[0] == prints[1] else "FAIL", kind, number, prints[0], prints[1]])
	quit()
