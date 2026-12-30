extends SceneTree
## Plays the first minutes of a few games without a picture and keeps a fingerprint of every step, or compares with those
## kept before:  -- <workspace> keep|check|twice|paced|watched [seeds, such as 1,2,3] [seconds] [set=<build>]
##
## twice: the same seed is played two times and every number of every step is compared.
## paced: one step at a time, at normal speed and at 16 times the speed, all through the shared clock and with uneven
## pictures, against the plain game.
## watched: with everything that a view reads of the game after each step, against the plain game.
## set: which recordings, by the name of the build they were made on: recordings/<build>/. Without it they are the first
## ones, from the original games, in recordings/ itself. A recording is never written over.

var game_name := ""
var place := ""
## The build whose recordings are used, or nothing for the first ones.
var build := ""


func reader() -> BseReader:
	return null


func new_game(_number: int) -> Object:
	return null


func one_step(_game: Object) -> bool:
	return false


## Does what a view does with the game after a step, without drawing. Gives back whether the game goes on.
func watched_step(_view: Object) -> bool:
	return false


## What a view holds the same game in, and the game in it.
func new_view(_number: int) -> Object:
	return null


func game_in(_view: Object) -> Object:
	return null


func step_length() -> float:
	return 0.05


func _init() -> void:
	var args: Array[String] = []
	for text in OS.get_cmdline_user_args():
		if text.begins_with("set="):
			build = text.trim_prefix("set=")
		else:
			args.append(text)
	place = args[0]
	var seeds := (args[2] if args.size() > 2 else "1,2,3").split(",")
	var seconds := float(args[3]) if args.size() > 3 else 600.0
	var folder := place.path_join("recordings").path_join(build)
	var bad := 0
	if not args[1] in ["keep", "check", "twice", "paced", "watched"]:
		print("Unknown: ", args[1])
		bad += 1
	if args[1] == "check" and not DirAccess.dir_exists_absolute(folder):
		print("There are no recordings of a build called ", build, ". There are: ", ", ".join(DirAccess.get_directories_at(place.path_join("recordings"))))
		quit(1)
		return
	for text in seeds:
		var file := folder.path_join("%s_%s.txt" % [game_name, text])
		if args[1] == "keep" and FileAccess.file_exists(file):
			print("There is a recording already: ", file)
			bad += 1
			continue
		if args[1] == "check" and not FileAccess.file_exists(file):
			print("There is no recording: ", file)
			bad += 1
			continue
		var first := play(int(text), seconds, args[1] in ["twice", "paced", "watched"])
		match args[1]:
			"keep":
				DirAccess.make_dir_recursive_absolute(folder)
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
				print("%s seed %s: %s" % [game_name, text, "the same for all %d steps" % was.size() if fine else "parts at step %d of %d" % [at if at >= 0 else mini(was.size(), first.prints.size()), was.size()]])
			"twice":
				bad += _compare(first, play(int(text), seconds, true), "%s seed %s, played twice" % [game_name, text])
			"watched":
				bad += _compare(first, play_watched(int(text), first.prints.size() - 1), "%s seed %s, watched" % [game_name, text])
			"paced":
				for how: String in PACES:
					bad += _compare(first, play_paced(int(text), first.prints.size() - 1, how), "%s seed %s, %s" % [game_name, text, how])
	print("SAME" if bad == 0 else "NOT THE SAME")
	quit(int(bad > 0))


func _compare(first: BseRecorder, second: BseRecorder, what: String) -> int:
	var parts := BseRecorder.parting(first, second)
	print("%s: %s" % [what, "the same for all %d steps" % first.prints.size() if parts.is_empty() else str(parts)])
	return int(not parts.is_empty())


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


func play_watched(number: int, steps: int) -> BseRecorder:
	var view := new_view(number)
	var recorder := BseRecorder.new(reader(), true)
	recorder.note(game_in(view))
	for i in steps:
		if not watched_step(view):
			break
		recorder.note(game_in(view))
	return recorder


## How fast each one is watched. 0 is one step at a time while the clock stands.
const PACES := {"one step at a time": 0.0, "at normal speed": 1.0, "at 16 times the speed": 16.0}


## The same game, with a clock and pictures that take unevenly long, for this many steps.
func play_paced(number: int, steps: int, how: String) -> BseRecorder:
	var game := new_game(number)
	var recorder := BseRecorder.new(reader(), true)
	var clock := BseClock.new(step_length())
	var pace: float = PACES[how]
	# These dice are only for how long a picture takes. The game has its own.
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	clock.paused = pace == 0.0
	recorder.note(game)
	var goes := true
	while goes and clock.tick < steps:
		if clock.paused:
			clock.single_step()
		# Now and then a picture hangs.
		clock.add(dice.randf_range(0.004, 0.03) if dice.randf() > 0.02 else 0.3, pace)
		while goes and clock.due() and clock.tick < steps:
			clock.take()
			goes = one_step(game)
			clock.done()
			if goes:
				recorder.note(game)
	return recorder
