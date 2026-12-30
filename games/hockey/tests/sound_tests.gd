extends SceneTree
## What a watched game sounds like: every sound is there, what happens on the ice is heard, and listening changes nothing.

const NAMES: Array[String] = ["tap", "pass", "wrist", "slap", "clash", "boards", "glass", "post", "pads", "glove", "ice", "net", "hit", "crunch", "fall", "stride", "stop", "whistle", "cheer", "ooh", "groan", "boo", "applause"]
const REAL := "BOS BUF DET FLA MTL OTT TBL TOR CAR CBJ NJD NYI NYR PHI PIT WSH CHI COL DAL MIN NSH STL UTA WPG ANA CGY EDM LAK SJS SEA VAN VGK"
const SINGLE: Array[String] = ["glide", "horn", "buzzer", "crowd"]

var _failed := 0
var _took := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var missing: Array[String] = []
	for sound in NAMES:
		if RinkSound.versions(sound) < 2:
			missing.append(sound)
	for sound in SINGLE:
		if RinkSound._sound(sound) == null:
			missing.append(sound)
	_check(missing.is_empty(), "every sound is there%s" % ["" if missing.is_empty() else ": " + ", ".join(missing)])
	_check(FileAccess.get_file_as_string(Credits.FILE).replace("\r", "") == Credits.text(), "the credits next to the sounds say the same as the ones in the game")
	for sound: String in ["glide", "crowd"]:
		var loop := RinkSound._looping(sound) as AudioStreamWAV
		_check(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and loop.loop_end > loop.mix_rate, "%s goes on for ever" % sound)
	var silent_horns: Array[String] = []
	for horn in GoalHorn.ALL:
		if not ResourceLoader.exists(GoalHorn.FOLDER + horn + ".ogg"):
			silent_horns.append(horn)
	_check(silent_horns.is_empty(), "all %d goal horns are there%s" % [GoalHorn.ALL.size(), "" if silent_horns.is_empty() else ", but not " + ", ".join(silent_horns)])
	var own := {}
	var teams := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9).teams
	for team in teams:
		if GoalHorn.OF.has(team.id) and GoalHorn.sound(team):
			own[GoalHorn.of(team)] = team.id
	_check(own.size() == teams.size(), "each of the %d teams has a goal horn of its own (%d horns)" % [teams.size(), own.size()])
	var real := {}
	for id: String in REAL.split(" "):
		real[GoalHorn.OF.get(id, "")] = id
	_check(real.size() == 32 and not real.has(""), "and so has every team of the real league (%d horns)" % real.size())
	var ears := RinkSound.new()
	var twice := 0
	for sound in NAMES:
		var last: AudioStream = null
		for i in 40:
			var next := ears._pick(sound)
			twice += int(next == null or next == last)
			last = next
	ears.free()
	_check(twice == 0, "no sound is played the same way twice in a row")
	var with := _play(true, 1)
	var without := _play(false, 1)
	_check(with["events"] == without["events"], "a game goes the same way with and without sound (%d things happened)" % with["events"])
	_check(with["puck"] == without["puck"], "and the puck ends up in the same place")
	var heard: Dictionary = with["heard"]
	print("      ", heard)
	var silent: Array[String] = []
	for sound: String in ["tap", "pass", "wrist", "clash", "boards", "hit", "stride", "stop", "whistle"]:
		if int(heard.get(sound, 0)) == 0:
			silent.append(sound)
	_check(silent.is_empty(), "ten minutes of play are heard%s" % ["" if silent.is_empty() else ", but not " + ", ".join(silent)])
	print("      %.3f ms for a step of the game" % (_took / 12000.0 / 1000.0))
	var fast: Dictionary = _play(true, 16)["heard"]
	print("      ", fast)
	_check(not fast.has("stride") and not fast.has("pass") and not fast.has("whistle"), "at 16x only the crowd and the horn are left")
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(mini(_failed, 1))


func _play(listens: bool, speed: int) -> Dictionary:
	var league := LeagueLoader.new().load_pack(LeagueLoader.DEFAULT_PACK, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var sim := LiveDirector.create(league.teams[2], league.teams[9], league.rules, rng)
	var ears := RinkSound.new()
	root.add_child(ears)
	var heard := {}
	for i in 12000:
		sim.step()
		if not listens:
			continue
		# As if every step took as long as it does at 1x.
		for what: String in ears._last_of:
			ears._last_of[what] -= 50
		var before := {}
		for voice in ears._voices + [ears._stripes, ears._horn]:
			before[voice] = voice.stream
			voice.stream = null
		var hits: int = sim.live.stats["hits"][0] + sim.live.stats["hits"][1]
		var start := Time.get_ticks_usec()
		ears.notice(sim, speed)
		_took += Time.get_ticks_usec() - start
		heard["hits in the game"] = hits
		ears.draw(sim, 0.05, float(speed))
		for voice in before:
			if voice.stream:
				var what: String = voice.stream.resource_path.get_file().get_basename().rstrip("_123456789")
				heard[what] = int(heard.get(what, 0)) + 1
	var result := {"events": sim.live.events.size(), "puck": sim.live.puck.pos, "heard": heard}
	ears.free()
	return result


func _check(is_right: bool, what: String) -> void:
	print("PASS  " if is_right else "FAIL  ", what)
	if not is_right:
		_failed += 1
