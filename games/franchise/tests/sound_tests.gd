extends SceneTree
## The sounds of watched baseball: every one has its files, nothing is too loud, wood in the pros and metal in college, the
## bat is heard in the moment it meets the ball, everything is in the credits, and nothing comes out when it is switched off.
var wrong := 0


func check(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	wrong += 0 if good else 1


func _initialize() -> void:
	BseSounds.settings = "user://sound_tests.cfg"
	FieldPlan.make()
	await process_frame
	var college := BallSound.make(true, 0.3)
	var pro := BallSound.make(false, 0.5)
	root.add_child(college)
	root.add_child(pro)
	BseSounds.set_level(0.7)

	var missing := BallSound.SET.filter(func(what: String) -> bool: return pro.versions(what).is_empty())
	check(missing.is_empty() and pro.loop("crowd") != null, "every sound has a file %s" % [missing])
	for what: String in ["wood_barrel", "wood_weak", "wood_tip", "metal_barrel", "metal_weak", "metal_tip", "mitt", "catch", "ground", "cheer"]:
		check(pro.versions(what).size() >= 3, "%s has %d takes" % [what, pro.versions(what).size()])
	for call: String in BallSound.CALLS:
		check(BallSound.CALLS[call] == "" or not pro.versions(BallSound.CALLS[call]).is_empty(), "the call %s is %s" % [call, "only seen" if BallSound.CALLS[call] == "" else BallSound.CALLS[call]])

	# Credits, loudness and size of every file in the folder.
	var credits := FileAccess.get_file_as_string("res://sounds/CREDITS.txt")
	var unnamed: Array = []
	var loudest := 0.0
	var loudest_of := ""
	var size := 0
	for file in DirAccess.get_files_at("res://sounds"):
		if not file.ends_with(".ogg"):
			continue
		size += FileAccess.get_file_as_bytes("res://sounds/" + file).size()
		var name := file.trim_suffix(".ogg").rstrip("_0123456789")
		var listed := false
		for line in credits.split("\n"):
			var at := line.rfind("(")
			if at >= 0 and name in Array(line.substr(at + 1).split(")")[0].replace(" ", "").split(",")):
				listed = true
		if not listed and not "(%s)" % name in credits:
			unnamed.append(file)
		var stream: AudioStream = load("res://sounds/" + file)
		var playback := stream.instantiate_playback()
		playback.start()
		for frame: Vector2 in playback.mix_audio(1.0, int(stream.get_length() * AudioServer.get_mix_rate())):
			if maxf(absf(frame.x), absf(frame.y)) > loudest:
				loudest = maxf(absf(frame.x), absf(frame.y))
				loudest_of = file
	check(unnamed.is_empty(), "every file is in the credits %s" % [unnamed])
	check(loudest > 0.3 and linear_to_db(loudest) < -1.0, "the loudest sample is %.1f dB (%s)" % [linear_to_db(loudest), loudest_of])
	check(size < 8000000, "all files together are %.1f MB" % (size / 1000000.0))

	# The murmur goes on all the way round.
	var goes := pro.loop("crowd").instantiate_playback()
	goes.start()
	var quietest := INF
	for half in 120:
		var sum := 0.0
		for frame: Vector2 in goes.mix_audio(1.0, int(AudioServer.get_mix_rate() * 0.5)):
			sum += frame.x * frame.x
		quietest = minf(quietest, sqrt(sum / (AudioServer.get_mix_rate() * 0.5)))
	check(linear_to_db(quietest) > -32.0, "the murmur never stops, its quietest half second in a minute is %.0f dB" % linear_to_db(quietest))

	# What a bat sounds like.
	check(BallSound.struck("wood", 106, 27)[0] == "wood_barrel" and BallSound.struck("wood", 72, 10)[0] == "wood_weak" and BallSound.struck("wood", 96, 68)[0] == "wood_weak", "a barrelled ball, a soft one and a pop-up sound different")
	check(BallSound.struck("metal", 106, 27)[1] > BallSound.struck("metal", 80, 27)[1] + 3.0, "the harder it is hit, the louder")

	# Real games, pros and college.
	for is_college: bool in [false, true]:
		var made_of := "metal" if is_college else "wood"
		var w := World.make(Sport.BASEBALL, is_college)
		var heard := {}
		var late := 0
		var without := 0
		var other := 0
		var strange := {}
		var plays := 0
		var calls := {}
		var miscalled: Array = []
		var watch := BallWatch.make(w, w.games[0])
		for game in w.games.slice(0, 3):
			var sim := BallSim.new(w, game)
			sim.told = true
			while not sim.over:
				var step := sim.step()
				if step["kind"] == "":
					continue
				var fielders := {"P": step["arm"]}
				for row: Array in sim.orders[1 - int(step["side"])]:
					if row[1] != "DH" and row[1] != "P":
						fielders[row[1]] = row[0]
				var play := PlayPlan.new()
				play.set_up(step, fielders, step["man"], step.get("wild_on", step["on"]), plays)
				plays += 1
				var foul := plays % 5 == 0
				if foul:
					play.only_pitch("foul")
				elif step["kind"] in ["k", "bb"]:
					play.only_pitch("ball" if step["kind"] == "bb" else ("miss" if plays % 2 == 0 else "strike"), true)
				else:
					play.in_play()
				# Staged as the watched game does it, so that what the scenes say about themselves is what is read.
				watch._scenes.clear()
				watch._stage({"step": step, "plans": [{"plan": play, "count": [1, 2]}.merged({"small": true} if foul else {"last": true, "seen": 4})]})
				var scene: Dictionary = watch._scenes[0]
				var all := BallSound.plan(scene, made_of, 0.4)
				# What the umpire says is what the sim decided.
				var call := BallSound.called(play, scene)
				var should := ""
				if not foul and step["kind"] in ["k", "bb"]:
					should = "ball four" if step["kind"] == "bb" else ("strike three" if play.does == "take" else "")
				var says: String = "" if call.is_empty() else call[0]
				if foul or step["kind"] in ["k", "bb"]:
					if says != should:
						miscalled.append([step["kind"], says])
				elif says != "" and (not says in ["out", "safe"] or (says == "safe" and step["kind"] in ["out", "dp"]) or (says == "out" and step["kind"] in ["1b", "hr", "err"])):
					miscalled.append([step["kind"], says])
				calls[says] = int(calls.get(says, 0)) + 1
				var voices := all.filter(func(one: Dictionary) -> bool: return one.has("call"))
				if voices.size() > 1 or (voices.size() == 1 and (says == "" or voices[0]["what"] != BallSound.CALLS[says])):
					miscalled.append([step["kind"], voices])
				var bats := all.filter(func(one: Dictionary) -> bool: return (one["what"] as String).begins_with("wood") or (one["what"] as String).begins_with("metal"))
				if play.does in ["contact", "bunt", "foul"]:
					without += 0 if bats.size() == 1 else 1
					late += 0 if bats.size() == 1 and absf(float(bats[0]["at"])) < 0.001 else 1
				elif not bats.is_empty():
					without += 1
				for one in all:
					heard[one["what"]] = int(heard.get(one["what"], 0)) + 1
					if not one["what"] in BallSound.SET or not is_finite(one["at"]) or one["loud"] > 6.0:
						strange[one["what"]] = one["loud"]
					if (one["what"] as String).begins_with("metal" if made_of == "wood" else "wood"):
						other += 1
		check(plays > 150 and without == 0 and late == 0, "%s: %d plays, one sound of the bat for each hit, in that moment (%d without, %d late)" % [made_of, plays, without, late])
		check(heard.has("roar") and heard.has("cheer") and heard.has("groan") and heard.has("applause"), "%s: the people take part" % made_of)
		check(miscalled.is_empty() and calls.has("strike three") and calls.has("ball four") and calls.has("out"), "%s: every call fits its play %s %s" % [made_of, calls, miscalled.slice(0, 5)])
		watch.free()
		check(other == 0 and strange.is_empty(), "%s: only %s bats, nothing strange %s" % [made_of, made_of, strange])
		print("      ", heard)
	check(college.metal and not pro.metal, "metal in college, wood in the pros")

	# Never the same twice in a row, silence when it is off or too fast.
	var before := ""
	var twice := 0
	for i in 200:
		var now := pro.pick("cheer")
		twice += 1 if now == before else 0
		before = now
	check(twice == 0, "never the same cheer twice in a row")
	var camera := Camera3D.new()
	root.add_child(camera)
	var told: Array = []
	pro.heard.connect(func(what: String, _file: String, _loud: float, _pitch: float) -> void: told.append(what))
	pro._scene = {}
	var one: Array[Dictionary] = [{"at": 0.0, "what": "mitt", "loud": 0.0, "pitch": 1.0, "spot": Vector3(0, 1, -5)}]
	pro._todo = one
	pro._done = 0
	pro.run(0.01, 1.0, camera)
	check(told == ["mitt"] and pro._voices.any(func(v: AudioStreamPlayer3D) -> bool: return v.stream != null), "it is played when the clock gets there")
	pro._done = 0
	pro.run(0.01, 4.0, camera)
	check(told.size() == 1, "nothing at four times the speed")
	BseSounds.set_level(0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Sounds")), "switched off, it is silent")
	for v in pro._voices:
		v.stop()
		v.stream = null
	pro.play("mitt", Vector3.ZERO)
	check(pro._voices.all(func(v: AudioStreamPlayer3D) -> bool: return v.stream == null), "and nothing is even started")
	BseSounds._level = -1.0
	check(BseSounds.level() == 0.0, "the choice is kept")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BseSounds.settings))
	print("ALL GOOD" if wrong == 0 else "%d WRONG" % wrong)
	quit(wrong)
