class_name BseRecorder
extends RefCounted
## Keeps what a game looked like after each step: a fingerprint of every step, the numbers behind the last ones, and what
## happened with the step it happened in. Two recordings of the same game can be compared to find the first step at which
## they part. That is only promised for the same build on the same kind of computer.

var reader: BseReader
## A fingerprint of each step. The first is the one before anything happened.
var prints: Array[int] = []
var log: Array[Dictionary] = []
## Whether nothing is thrown away, for finding out what differs. Otherwise only the last ones stay.
var keeps_all := false
var keeps := 200
var _kept := {}
var _events := 0


func _init(its_reader: BseReader, all := false) -> void:
	reader = its_reader
	keeps_all = all


func note(game: Object) -> void:
	var tick := prints.size()
	var now := reader.read(game)
	prints.append(print_of(now))
	_kept[tick] = now
	if not keeps_all:
		_kept.erase(tick - keeps)
	if reader.event_count(game) != _events:
		for event in reader.events(game, _events):
			event["tick"] = tick
			log.append(event)
		_events = reader.event_count(game)


func at(tick: int) -> PackedFloat64Array:
	return _kept.get(tick, PackedFloat64Array())


func latest() -> PackedFloat64Array:
	return at(prints.size() - 1)


## One number for the whole recording.
func total() -> int:
	return hash(prints)


static func print_of(snapshot: PackedFloat64Array) -> int:
	return hash(snapshot.to_byte_array())


## The first step in which two recordings differ, or an empty dictionary: { tick, what, one, two }.
static func parting(one: BseRecorder, two: BseRecorder) -> Dictionary:
	for tick in mini(one.prints.size(), two.prints.size()):
		if one.prints[tick] == two.prints[tick]:
			continue
		var a := one.at(tick)
		var b := two.at(tick)
		for i in mini(a.size(), b.size()):
			if a[i] != b[i]:
				return {"tick": tick, "what": one.reader.name_of(a, i), "one": a[i], "two": b[i]}
		return {"tick": tick, "what": "how many there are" if a.size() != b.size() else "unknown", "one": a.size(), "two": b.size()}
	if one.prints.size() != two.prints.size():
		return {"tick": mini(one.prints.size(), two.prints.size()), "what": "length", "one": one.prints.size(), "two": two.prints.size()}
	return {}
