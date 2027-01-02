class_name RinkSound
extends Node3D
## What a watched game sounds like. Everything on the ice comes from what the engine did in that step: what the puck hit
## and how hard, whose stick it was on, who ran into whom and who dug his skates in. The crowd follows the game.
##
## The files in res://sounds are cut out of recordings by tools/cut_sounds.js, see Credits. Every home team has its own goal
## horn, see GoalHorn. This only listens: it has its own luck, and a game goes the same way with and without it.

const FOLDER := "res://assets/hockey/pro/sounds/"
## The crowd and the whistle, which other sports use too.
const SHARED := "res://assets/shared/sounds/"
const SETTINGS := "user://settings.cfg"
const CHOICES: Array[String] = ["Off", "Low", "Medium", "High"]
const LOUDNESS := {ICE: [-80.0, -3.0, 5.0, 10.0], CROWD: [-80.0, -10.0, -2.0, 3.0]}
const ICE := "Rink"
const CROWD := "Crowd"
## Sounds at once on the ice, and players whose skates are heard: those nearest to the puck.
const VOICES := 20
const SKATES := 4
## From this speed of the game on there is too much going on to hear the ice, and from the next even the whistle.
const TOO_FAST := 4
const FAR_TOO_FAST := 8
## A hit this hard (m/s that it changes a man's way) is a big one, and one within this of the boards shakes them.
const BIG_HIT := 4.5
const AT_BOARDS := 0.85
## A stop or a tight turn is heard from this speed (m/s) on, when he digs in this much harder (m/s²) than it takes to throw snow.
const STOPS_FROM := 3.5
const STOPS_HARD := 2.0

static var _kept := {}
static var _versions := {}

var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var _glides: Array[AudioStreamPlayer3D] = []
var _murmur: AudioStreamPlayer
var _people: Array[AudioStreamPlayer] = []
var _horn: AudioStreamPlayer
var _stripes: AudioStreamPlayer
var _last_of := {}
var _picked := {}
var _heard: Array[Dictionary] = []
var _seen := -1
var _was_playing := false
var _slaps := false
var _pace_was := 0.0
var _move := ""
var _down := {}
var _pushes := {}
var _near: Array = []
## How worked up they are, from 0 to 1, and how long until they shout again.
var _mood := 0.2
var _hush := 0.0


func _ready() -> void:
	_rng.randomize()
	for bus: String in [ICE, CROWD]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectHardLimiter.new())
	apply()
	for i in VOICES:
		_voices.append(_on_ice())
	for i in SKATES:
		var glide := _on_ice()
		glide.stream = _looping("glide")
		glide.volume_db = -80.0
		_glides.append(glide)
	_murmur = _in_stands(CROWD)
	_murmur.stream = _looping("crowd")
	_murmur.volume_db = -30.0
	_murmur.play()
	for i in 3:
		_people.append(_in_stands(CROWD))
	_horn = _in_stands(ICE)
	_stripes = _in_stands(ICE)


## How loud the ice (ICE) or the crowd (CROWD) is, as a place in CHOICES. For a settings screen.
static func choice(bus: String) -> int:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	return clampi(int(file.get_value("sound", bus.to_lower(), 2)), 0, CHOICES.size() - 1)


static func set_choice(bus: String, index: int) -> void:
	var file := ConfigFile.new()
	# Keeps any other settings stored in the same file.
	file.load(SETTINGS)
	file.set_value("sound", bus.to_lower(), index)
	file.save(SETTINGS)
	apply()


static func is_on() -> bool:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	return bool(file.get_value("sound", "on", true))


static func set_on(on: bool) -> void:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	file.set_value("sound", "on", on)
	file.save(SETTINGS)
	apply()


static func apply() -> void:
	var on := is_on()
	for bus: String in [ICE, CROWD]:
		var at := AudioServer.get_bus_index(bus)
		if at >= 0:
			AudioServer.set_bus_volume_db(at, LOUDNESS[bus][choice(bus)])
			AudioServer.set_bus_mute(at, not on or choice(bus) == 0)


## Listens to the step the engine just made.
func notice(sim: LiveDirector, speed: int) -> void:
	var live := sim.live
	var playing := live.phase == LiveGame.Phase.PLAY
	if _seen < 0:
		_seen = live.events.size()
	var news := live.events.slice(_seen)
	_seen = live.events.size()
	var ice := speed < TOO_FAST
	var stop := ""
	for event: Dictionary in news:
		match event["what"]:
			"goal", "shootout_goal":
				stop = "goal"
				_scored(event["side"], speed, sim._teams[0])
			"period_end", "final":
				if stop != "goal":
					stop = "horn"
			"penalty":
				if event["side"] == 0:
					_crowd("boo", -7.0)
				else:
					_crowd("applause", -9.0)
			"save":
				if ice:
					_play("glove" if _move == "glove" else "pads", _at(sim, event), clampf(-9.0 + _pace_was * 0.25, -9.0, 0.0))
				if event["side"] == 1 and _pace_was > 20.0:
					_crowd("ooh", -9.0)
				elif event["side"] == 0 and _pace_was > 24.0:
					_crowd("applause", -10.0)
			"reaches":
				_move = event.get("move", "")
			"block":
				if ice:
					_play("pads", _at(sim, event), -4.0)
			"shot", "dump":
				if event["side"] == 0:
					_mood = minf(_mood + 0.12, 1.0)
				if ice:
					var pace := live.puck.vel.length()
					_play("slap" if _slaps else "wrist", _at(sim, event), clampf(-16.0 + pace * 0.45, -14.0, 0.0))
			"pass":
				if ice:
					_play("pass", _at(sim, event), clampf(-17.0 + live.puck.vel.length() * 0.5, -15.0, -5.0))
			"has":
				if ice and _pace_was > 3.0:
					_play("tap", _at(sim, event), clampf(-20.0 + _pace_was * 0.6, -18.0, -6.0))
			"poke", "faceoff":
				if ice:
					_play("clash", _at(sim, event), -9.0)
			"hit":
				_mood = minf(_mood + 0.08, 1.0)
				# Along the boards the engine writes the blow down among the strikes, with what the boards gave back.
				if ice and not live.puck.strikes.any(func(strike: Dictionary) -> bool: return strike["what"] == "body" and strike["at"].y == 1.2):
					_ran_into(live, event)
	if ice and live.puck.strikes != _heard:
		for strike: Dictionary in live.puck.strikes:
			_struck(strike, live.owner == null, sim)
	_heard = live.puck.strikes.duplicate()
	if ice:
		_skates(sim)
	if _was_playing and not playing:
		if stop == "horn":
			_horn.stream = _sound("buzzer")
			_horn.pitch_scale = 1.0
			_horn.volume_db = -16.0
			_horn.play()
		elif stop == "" and speed < FAR_TOO_FAST:
			_stripes.stream = _pick("whistle")
			_stripes.volume_db = -17.0
			_stripes.play()
	_was_playing = playing
	_slaps = sim.slaps()
	_pace_was = live.puck.vel.length()
	# They get louder as the home side comes near the other net, and hush a little when it is the other way round.
	var there := live.puck.pos.x * live.dir(0)
	var wants := 0.22 + (0.5 * smoothstep(5.0, 24.0, there) + 0.18 * smoothstep(5.0, 24.0, -there) if playing else 0.0)
	_mood = lerpf(_mood, wants, 0.012)


## Once every frame. `rate` is how fast the game runs, and 0 while it stands still.
func draw(sim: LiveDirector, delta: float, rate: float) -> void:
	_hush = maxf(_hush - delta, 0.0)
	_murmur.volume_db = lerpf(_murmur.volume_db, lerpf(-25.0, -11.0, _mood), 1.0 - exp(-2.0 * delta))
	var heard := rate > 0.0 and rate < TOO_FAST and sim.live.phase != LiveGame.Phase.OVER
	for i in SKATES:
		var glide := _glides[i]
		var skater: MatchDirector.Skater = _near[i] if heard and i < _near.size() else null
		var loud := -80.0
		if skater and skater.down <= 0.0:
			var speed := skater.vel.length()
			glide.position = Vector3(skater.pos.x, 0.2, skater.pos.y)
			glide.pitch_scale = lerpf(glide.pitch_scale, 0.75 + speed * 0.045, 1.0 - exp(-8.0 * delta))
			loud = lerpf(-46.0, -21.0, smoothstep(0.5, 9.0, speed)) - _away(skater.pos, sim) * 0.5
		glide.volume_db = move_toward(glide.volume_db, loud, delta * (60.0 if loud > glide.volume_db else 120.0)) if glide.volume_db > -60.0 or loud > -60.0 else -80.0
		if glide.volume_db > -60.0 and not glide.playing:
			glide.play(_rng.randf() * 2.0)
		elif glide.volume_db <= -60.0 and glide.playing:
			glide.stop()


## Nothing on the ice is heard, only the people: while a replay is shown.
func hush(delta: float) -> void:
	_hush = maxf(_hush - delta, 0.0)
	for glide in _glides:
		if glide.playing:
			glide.stop()
			glide.volume_db = -80.0


## The game has moved on without being watched.
func jump(sim: LiveDirector) -> void:
	_seen = sim.live.events.size()
	_was_playing = false
	_heard = sim.live.puck.strikes.duplicate()
	_down.clear()


func _scored(side: int, speed: int, home: Team) -> void:
	if side == 0:
		_mood = 1.0
		var own := GoalHorn.sound(home)
		_horn.stream = own if own else _sound("horn")
		_horn.volume_db = -14.0
		_horn.play()
		_hush = 0.0
		_crowd("cheer", -3.0, 6.0)
	else:
		_mood = 0.1
		_hush = 0.0
		_crowd("groan", -7.0, 4.0)
		if speed < FAR_TOO_FAST:
			_stripes.stream = _pick("whistle")
			_stripes.volume_db = -19.0
			_stripes.play()


## Something the puck hit, or a body.
func _struck(strike: Dictionary, is_loose: bool, sim: LiveDirector) -> void:
	var at: Vector3 = strike["at"]
	var hard := float(strike["speed"])
	var what: String = strike["what"]
	if what == "body":
		if at.y == 1.2:
			_blow(at, hard)
		else:
			# Only the puck, into his body.
			_play("pads", at, clampf(-16.0 + hard * 0.4, -14.0, -4.0))
		return
	if not is_loose:
		return
	match what:
		"boards", "glass":
			_play(what, at, clampf(-19.0 + hard * 0.8, -17.0, 0.0))
		"post":
			_play("post", at, clampf(-12.0 + hard * 0.4, -12.0, 0.0))
			if hard > 12.0:
				_crowd("ooh", -5.0)
		"ice":
			_play("ice", at, clampf(-22.0 + hard * 2.0, -20.0, -8.0))
		"net", "pads":
			_play(what, at, clampf(-14.0 + hard * 0.4, -14.0, -3.0))


## A hit away from the boards, as hard as it moved the man who took it.
func _ran_into(live: LiveGame, event: Dictionary) -> void:
	for man in live.men:
		if man.player.id == event.get("on", 0):
			_blow(Vector3(man.pos.x, 1.2, man.pos.y), maxf(man.knock.length(), 1.0))
			return


func _blow(at: Vector3, hard: float) -> void:
	var spot := Vector2(at.x, at.z)
	var by_boards := MatchDirector.inside_rink(spot, AT_BOARDS).distance_to(spot) > 0.01
	_play("crunch" if by_boards else "hit", at, clampf(-13.0 + hard * 2.2, -11.0, 1.0))
	if hard > BIG_HIT:
		_mood = minf(_mood + 0.25, 1.0)
		_crowd("ooh", -8.0)


## Pushes, stops and falls. The skates nearest to the puck are the ones that are heard.
func _skates(sim: LiveDirector) -> void:
	_near = sim.skaters.duplicate()
	_near.sort_custom(func(one: MatchDirector.Skater, two: MatchDirector.Skater) -> bool: return one.pos.distance_squared_to(sim.puck) < two.pos.distance_squared_to(sim.puck))
	for i in _near.size():
		var skater: MatchDirector.Skater = _near[i]
		var id := skater.player.id
		var is_down := skater.down > 0.0
		var spot := Vector3(skater.pos.x, 0.2, skater.pos.y)
		if is_down and not _down.get(id, false):
			_play("fall", spot, -4.0 - _away(skater.pos, sim) * 0.3)
		_down[id] = is_down
		if is_down or i >= SKATES:
			continue
		var speed := skater.was_vel.length()
		if speed < 1.0:
			continue
		var way := skater.was_vel / speed
		var change := (skater.vel - skater.was_vel) / MatchDirector.STEP
		var digs := maxf(-change.dot(way) - IceSpray.STOP_FROM, absf(change.dot(way.orthogonal())) - IceSpray.TURN_FROM)
		if speed > STOPS_FROM and digs > STOPS_HARD and change.length() < 14.0:
			if _rested("stop%d" % id, 1.2) and _rested("any stop", 0.25):
				_play("stop", spot, clampf(-20.0 + speed * 1.2 + digs, -18.0, -7.0) - _away(skater.pos, sim) * 0.5)
			continue
		# He pushes when he is getting going or keeping up his speed, quicker and harder the more he wants.
		var drives := change.dot(way)
		if drives < 0.3 and speed < 4.5:
			continue
		_pushes[id] = float(_pushes.get(id, 0.0)) + MatchDirector.STEP * (1.5 + clampf(drives, 0.0, 4.0) * 0.35 + speed * 0.08)
		if _pushes[id] >= 1.0:
			_pushes[id] = _rng.randf_range(-0.08, 0.08)
			_play("stride", spot, clampf(-25.0 + speed * 0.7 + clampf(drives, 0.0, 4.0) * 1.5, -24.0, -13.0) - _away(skater.pos, sim) * 0.6)


func _at(sim: LiveDirector, event: Dictionary) -> Vector3:
	for skater in sim.skaters:
		if skater.player.id == event["player"]:
			return Vector3(skater.pos.x, 0.3, skater.pos.y)
	return Vector3(sim.puck.x, 0.1, sim.puck.y)


func _away(spot: Vector2, sim: LiveDirector) -> float:
	return spot.distance_to(sim.puck)


## Whether it is long enough ago, in seconds as they pass for whoever is watching.
func _rested(what: String, seconds: float) -> bool:
	var now := Time.get_ticks_msec()
	if now - int(_last_of.get(what, -100000)) < seconds * 1000.0:
		return false
	_last_of[what] = now
	return true


func _play(what: String, at: Vector3, loud: float) -> void:
	if not _rested(what, 0.06):
		return
	# The one that has been free for longest, or else the oldest.
	var voice := _voices[_next]
	for i in VOICES:
		var other := _voices[(_next + i) % VOICES]
		if not other.playing:
			voice = other
			_next = (_next + i) % VOICES
			break
	_next = (_next + 1) % VOICES
	voice.stream = _pick(what)
	voice.position = at
	voice.volume_db = loud
	voice.pitch_scale = _rng.randf_range(0.94, 1.06)
	voice.play()


## They all shout, but not over each other all the time.
func _crowd(what: String, loud: float, quiet_for := 3.5) -> void:
	if _hush > 0.0:
		return
	_hush = quiet_for
	for voice in _people:
		if voice.playing:
			continue
		voice.stream = _pick(what)
		voice.volume_db = loud
		voice.pitch_scale = _rng.randf_range(0.96, 1.04)
		voice.play()
		return


func _on_ice() -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.bus = ICE
	# There are microphones all round the rink: how far the camera is makes no difference, only which side it comes from.
	voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	voice.attenuation_filter_cutoff_hz = 20500.0
	voice.panning_strength = 0.7
	add_child(voice)
	return voice


func _in_stands(bus: String) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = bus
	add_child(voice)
	return voice


## One of the versions there are of it (what_1, what_2 and so on), and never the same one twice in a row.
func _pick(what: String) -> AudioStream:
	var there := versions(what)
	if there < 2:
		return _sound(what + "_1")
	var last := int(_picked.get(what, 0))
	var pick := _rng.randi_range(1, there - 1 if last > 0 else there)
	if last > 0 and pick >= last:
		pick += 1
	_picked[what] = pick
	return _sound("%s_%d" % [what, pick])


static func versions(what: String) -> int:
	if not _versions.has(what):
		var there := 0
		while _sound("%s_%d" % [what, there + 1]) != null:
			there += 1
		_versions[what] = there
	return _versions[what]


static func _sound(file: String) -> AudioStream:
	if not _kept.has(file):
		var path := FOLDER + file + ".wav"
		if not ResourceLoader.exists(path):
			path = SHARED + file + ".wav"
		_kept[file] = load(path) if ResourceLoader.exists(path) else null
	return _kept[file]


static func _looping(file: String) -> AudioStream:
	var sound := _sound(file) as AudioStreamWAV
	if sound == null:
		return null
	sound = sound.duplicate()
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_begin = 0
	sound.loop_end = int(sound.get_length() * sound.mix_rate)
	return sound
