class_name BseReader
extends RefCounted
## What the engine may know about a game that is being played. Each sport has a reader of its own that only looks: it never
## changes the game and never rolls its dice.

## What the first numbers of a snapshot are, and what follows for each body, in this order. The first of a body is its id.
func head() -> PackedStringArray:
	return []


func body() -> PackedStringArray:
	return []


## Everything that decides what happens next, as plain numbers.
func read(_game: Object) -> PackedFloat64Array:
	return []


## What has happened since the event with this number: [{ what, side, text }], and how many there are by now.
func events(_game: Object, _from: int) -> Array[Dictionary]:
	return []


func event_count(_game: Object) -> int:
	return 0


## The largest each number may be before something is wrong: { name: limit }. Names are those of head() and body().
func limits() -> Dictionary:
	return {}


## What a number in a snapshot is, in words.
func name_of(snapshot: PackedFloat64Array, index: int) -> String:
	var first := head().size()
	if index < first:
		return head()[index]
	var each := body().size()
	var start := first + (index - first) / each * each
	return "%s of player %d" % [body()[(index - first) % each], int(snapshot[start])]


## A whole number of 64 bits doesn't fit into a float, so a state of the dice is kept in two halves.
static func halves(state: int) -> Array[float]:
	return [float((state >> 32) & 0xFFFFFFFF), float(state & 0xFFFFFFFF)]
