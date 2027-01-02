class_name LiveSound
extends Node
## What a watched game sounds like: the ball on the floor, the rim and the net, shoes, whistles, the horn and the crowd.
## The crowd and the whistle are recordings, see CREDITS.md. The ball is worked out here, from how things ring.

const FOLDER := "res://assets/shared/sounds/"
const RATE := 22050

var is_on := true

var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var _crowd: AudioStreamPlayer
var _people: AudioStreamPlayer
var _made := {}
var _luck := RandomNumberGenerator.new()


func _ready() -> void:
	for i in 12:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 14.0
		voice.max_distance = 80.0
		add_child(voice)
		_voices.append(voice)
	# A ball on wood: a low thump with a little slap. An iron ring, a board, and a net that rushes.
	_made["dribble"] = _ring([[92.0, 1.0, 26.0], [181.0, 0.45, 38.0], [410.0, 0.12, 60.0]], 0.18, 0.16, 90.0)
	_made["rim"] = _ring([[318.0, 0.55, 9.0], [742.0, 0.4, 12.0], [1190.0, 0.25, 16.0], [95.0, 0.6, 30.0]], 0.45, 0.10, 70.0)
	_made["glass"] = _ring([[128.0, 1.0, 20.0], [262.0, 0.5, 26.0], [530.0, 0.2, 34.0]], 0.28, 0.18, 60.0)
	_made["made"] = _ring([], 0.34, 0.9, 11.0)
	_made["squeak"] = _squeak()
	_crowd = AudioStreamPlayer.new()
	add_child(_crowd)
	var murmur := _file("crowd")
	if murmur:
		_crowd.stream = murmur
		_crowd.volume_db = -20.0
		_crowd.finished.connect(_crowd.play)
		_crowd.play()
	_people = AudioStreamPlayer.new()
	add_child(_people)


static func _file(name: String) -> AudioStream:
	return load(FOLDER + name + ".wav") if ResourceLoader.exists(FOLDER + name + ".wav") else null


## A sound out of tones that die away ([pitch, loudness, how fast]) and noise.
func _ring(tones: Array, long: float, noise: float, noise_fades: float) -> AudioStreamWAV:
	var count := int(long * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var soft := 0.0
	for i in count:
		var t := float(i) / RATE
		var value := 0.0
		for tone: Array in tones:
			value += sin(TAU * tone[0] * t) * tone[1] * exp(-t * tone[2])
		soft = lerpf(soft, _luck.randf_range(-1, 1), 0.45)
		var rises := minf(t * 90.0, 1.0) if tones.is_empty() else 1.0
		value += soft * noise * exp(-t * noise_fades) * rises
		data.encode_s16(i * 2, int(clampf(value * 0.55, -1.0, 1.0) * 32000.0))
	return _wave(data)


func _squeak() -> AudioStreamWAV:
	var count := int(0.11 * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var turn := 0.0
	for i in count:
		var t := float(i) / count
		turn += TAU * (2350.0 + 700.0 * t + 90.0 * sin(t * 60.0)) / RATE
		data.encode_s16(i * 2, int((sin(turn) + 0.4 * sin(turn * 2.0)) * sin(PI * t) * 7000.0))
	return _wave(data)


static func _wave(data: PackedByteArray) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = data
	return wave


func at(what: String, where: Vector3, loud := 0.0) -> void:
	if not is_on:
		return
	var sound: AudioStream = _made.get(what)
	if sound == null:
		sound = _file(what)
	if sound == null:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = sound
	voice.position = where
	voice.volume_db = loud
	voice.pitch_scale = _luck.randf_range(0.94, 1.06)
	voice.play()


func people(what: String, loud := -8.0) -> void:
	if not is_on:
		return
	var sound := _file(what + "_%d" % _luck.randi_range(1, 3))
	if sound:
		_people.stream = sound
		_people.volume_db = loud
		_people.play()


func turn(on: bool) -> void:
	is_on = on
	_crowd.stream_paused = not on
	if not on:
		_people.stop()
