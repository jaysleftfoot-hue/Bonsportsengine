extends SceneTree
## Plays the first minutes of a few games without a picture and keeps a fingerprint of every step, or compares with those
## kept before:  -- <workspace> keep|check|twice [seeds, such as 1,2,3] [seconds]

var game_name := ""
var place := ""


func reader() -> BseReader:
	return null


func new_game(_number: int) -> Object:
	return null


func one_step(_game: Object) -> bool:
	return false


func step_length() -> float:
	return 0.05


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	place = args[0]
	var seeds := (args[2] if args.size() > 2 else "1,2,3").split(",")
	var seconds := float(args[3]) if args.size() > 3 else 600.0
	var bad := 0
	for text in seeds:
		var file := place.path_join("recordings/%s_%s.txt" % [game_name, text])
		var first := play(int(text), seconds, args[1] == "twice")
		match args[1]:
			"keep":
				if FileAccess.file_exists(file):
					print("There is a recording already: ", file)
					bad += 1
				else:
					FileAccess.open(file, FileAccess.WRITE).store_string("\n".join(first.prints))
					print("%s seed %s: %d steps kept, %d" % [game_name, text, first.prints.size(), first.total()])
			"check":
				var was := FileAccess.get_file_as_string(file).split("\n")
				var at := -1
				for i in mini(was.size(), first.prints.size()):
					if int(was[i]) != first.prints[i]:
						at = i
						break
				var fine := at < 0 and was.size() == first.prints.size()
				bad += int(not fine)
				print("%s seed %s: %s" % [game_name, text, "the same for all %d steps" % was.size() if fine else "parts at step %d of %d" % [at, was.size()]])
			"twice":
				var second := play(int(text), seconds, true)
				var parts := BseRecorder.parting(first, second)
				bad += int(not parts.is_empty())
				print("%s seed %s, played twice: %s" % [game_name, text, "the same for all %d steps" % first.prints.size() if parts.is_empty() else str(parts)])
	print("SAME" if bad == 0 else "NOT THE SAME")
	quit(int(bad > 0))


func play(number: int, seconds: float, all: bool) -> BseRecorder:
	var game := new_game(number)
	var recorder := BseRecorder.new(reader(), all)
	var guard := BseGuard.new(recorder.reader)
	recorder.note(game)
	for i in roundi(seconds / step_length()):
		if not one_step(game):
			break
		recorder.note(game)
		guard.look(recorder.latest(), recorder.prints.size() - 1)
	if not guard.is_fine():
		print("  seed %d out of bounds: %s" % [number, guard.found])
	return recorder
