class_name BseSounds
extends Node3D
## The sounds of a watched game, for any sport: what happens on the field comes out of a few voices that stand where it
## happened, the people in the stands out of their own, and a murmur goes on below all of it. The sport says what is heard
## and when; the files, <name>_1 and so on, are its own. This only listens and has its own luck: a game goes the same way
## with and without it.

## Whoever wants to know what is heard: the name, the file, how loud (dB) and how high. Also told when it is switched off.
signal heard(what: String, file: String, loud: float, pitch: float)

const FIELD := "Field"
const STANDS := "Stands"
const ALL := "Sounds"
const VOICES := 16
const PEOPLE := 4
## Nothing that comes out is louder than this.
const CEILING := -1.5

## Where the choice is kept: one file of settings for all franchises.
static var settings := "user://options.cfg"
static var _kept := {}
static var _versions := {}
static var _level := -1.0

var folder := "res://sounds/"
## How worked up they are, from 0 to 1, and what they come back to.
var mood := 0.2
var calm := 0.2
## How loud the murmur is at a mood of 0 and of 1.
var murmurs := Vector2(-30.0, -12.0)

var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var _people: Array[AudioStreamPlayer] = []
var _turn := 0
var _murmur: AudioStreamPlayer
var _last_of := {}
var _until := {}
var _time := 0.0


func _ready() -> void:
	_rng.randomize()
	for row: Array in [[ALL, "Master"], [FIELD, ALL], [STANDS, ALL]]:
		if AudioServer.get_bus_index(row[0]) < 0:
			AudioServer.add_bus()
			var at := AudioServer.bus_count - 1
			AudioServer.set_bus_name(at, row[0])
			AudioServer.set_bus_send(at, row[1])
			var limit := AudioEffectHardLimiter.new()
			limit.ceiling_db = CEILING if row[0] == ALL else CEILING - 1.5
			AudioServer.add_bus_effect(at, limit)
	apply()
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = FIELD
		# How far away something is, is said by whoever plays it: with a long lens the camera stands far off and is close.
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.attenuation_filter_cutoff_hz = 20500.0
		voice.panning_strength = 0.6
		add_child(voice)
		_voices.append(voice)
	for i in PEOPLE:
		_people.append(_stand())
	_murmur = _stand()
	_murmur.stream = loop("crowd")
	_murmur.volume_db = -60.0
	if _murmur.stream:
		_murmur.play(_rng.randf() * _murmur.stream.get_length())


func _stand() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = STANDS
	add_child(voice)
	return voice


## How loud everything is, from 0 (off) to 1. For a settings screen.
static func level() -> float:
	if _level < 0.0:
		var file := ConfigFile.new()
		file.load(settings)
		_level = clampf(float(file.get_value("sound", "level", 0.7)), 0.0, 1.0)
	return _level


static func set_level(wanted: float) -> void:
	_level = clampf(wanted, 0.0, 1.0)
	var file := ConfigFile.new()
	# Keeps the other settings in that file.
	file.load(settings)
	file.set_value("sound", "level", _level)
	file.save(settings)
	apply()


static func apply() -> void:
	var at := AudioServer.get_bus_index(ALL)
	if at >= 0:
		AudioServer.set_bus_volume_db(at, linear_to_db(maxf(level() * level() * 2.0, 0.0001)))
		AudioServer.set_bus_mute(at, level() <= 0.0)


## Everything there is of one sound.
func versions(what: String) -> Array:
	var key := folder + what
	if not _versions.has(key):
		var all: Array = []
		while ResourceLoader.exists("%s_%d.ogg" % [key, all.size() + 1]):
			all.append("%s_%d.ogg" % [key, all.size() + 1])
		if all.is_empty() and ResourceLoader.exists(key + ".ogg"):
			all.append(key + ".ogg")
		_versions[key] = all
	return _versions[key]


## One of them, never the same twice in a row.
func pick(what: String) -> String:
	var all := versions(what)
	if all.is_empty():
		return ""
	var i := _rng.randi() % all.size()
	if all.size() > 1 and i == int(_last_of.get(what, -1)):
		i = (i + 1 + _rng.randi() % (all.size() - 1)) % all.size()
	_last_of[what] = i
	return all[i]


func loop(what: String) -> AudioStream:
	var all := versions(what)
	if all.is_empty():
		return null
	var made: AudioStreamOggVorbis = (load(all[0]) as AudioStream).duplicate()
	made.loop = true
	return made


static func _sound(file: String) -> AudioStream:
	if not _kept.has(file):
		_kept[file] = load(file)
	return _kept[file]


## Reads all files of these, so that nothing stutters at the first of them.
func prepare(all: Array) -> void:
	for what: String in all:
		for file: String in versions(what):
			_sound(file)


## Something happens there. loud in dB, varies: how much higher or lower it may come out.
func play(what: String, at: Vector3, loud := 0.0, pitch := 1.0, varies := 0.04) -> void:
	var file := pick(what)
	if file == "":
		return
	pitch *= _rng.randf_range(1.0 - varies, 1.0 + varies)
	loud += _rng.randf_range(-0.8, 0.8)
	heard.emit(what, file, loud, pitch)
	if level() <= 0.0 or loud < -45.0:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _sound(file)
	voice.global_position = at
	voice.volume_db = loud
	voice.pitch_scale = pitch
	voice.play()


## The people do something together. They don't do the same again within `quiet` seconds.
func shout(what: String, loud := -6.0, quiet := 1.5, pitch := 1.0) -> void:
	if float(_until.get(what, -INF)) > _time:
		return
	var file := pick(what)
	if file == "":
		return
	_until[what] = _time + quiet
	pitch *= _rng.randf_range(0.95, 1.05)
	loud += _rng.randf_range(-1.5, 1.0)
	heard.emit(what, file, loud, pitch)
	if level() <= 0.0:
		return
	var voice := _people[_turn]
	_turn = (_turn + 1) % PEOPLE
	voice.stream = _sound(file)
	voice.volume_db = loud
	voice.pitch_scale = pitch
	voice.play()


## Gets them going at once, or takes the wind out of them.
func stir(more: float) -> void:
	mood = clampf(mood + more, 0.0, 1.0)


## Once every frame. hush: how much quieter the murmur is, dB.
func breathe(delta: float, hush := 0.0) -> void:
	_time += delta
	mood = lerpf(mood, calm, 1.0 - exp(-delta * 0.35))
	_murmur.volume_db = move_toward(_murmur.volume_db, lerpf(murmurs.x, murmurs.y, mood) - hush, delta * 24.0)


## The game stands still: what was going on stops, and goes on later.
func hold(still: bool) -> void:
	for voice in _voices:
		voice.stream_paused = still
	for voice in _people:
		voice.stream_paused = still


## How much quieter something is in this picture (dB): as far away as it looks, not as far as the camera stands.
static func lost(camera: Camera3D, at: Vector3, near := 4.0) -> float:
	var half := camera.global_position.distance_to(at) * tan(deg_to_rad(camera.fov) * 0.5)
	return clampf(-4.5 * log(maxf(half, 0.1) / near) / log(2.0), -13.0, 2.0)
