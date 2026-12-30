class_name BseSeries
extends BseTrial
## A trial in which each athlete does the same thing many times, alone or with a helper, such as sending something from the
## same spot. The sport does it with its own game and hands over the numbers of every try. Here they are only counted.
##
## In try number five everybody has the same dice as anybody else in his try number five, so what differs between two of
## them is what their ratings make of it. With the same number it all comes out the same again.

## The sport's own word for what is to be done.
var task := ""
## How often each of them does it.
var tries := 8
var number := 1
## Whoever else is needed, by the ids of the sport's players. They are the same for everybody and aren't measured.
var helpers: Array[int] = []
## What is shown: [name of the number, words with a place for it, factor, "mean", "spread" or "share"].
var reads: Array[Array] = []
## Of each athlete, the numbers of each of his tries.
var got: Array[Array] = []
var _done := 0


func begin() -> void:
	super()
	_done = 0
	got.clear()
	for i in athletes.size():
		got.append([])


func is_over() -> bool:
	return _done >= tries * athletes.size()


## Whose turn it is, and which of his tries.
func turn() -> int:
	return _done % athletes.size()


func attempt() -> int:
	return _done / athletes.size()


## The dice for this try.
func dice() -> int:
	return hash(Vector2i(number, attempt()))


## A try is over, and this was measured. What couldn't be measured is left out.
func keep(numbers: Dictionary) -> void:
	got[turn()].append(numbers)
	_done += 1


func values(i: int, key: String) -> PackedFloat64Array:
	var all := PackedFloat64Array()
	for one: Dictionary in got[i]:
		if one.has(key):
			all.append(float(one[key]))
	return all


func mean(i: int, key: String) -> float:
	var all := values(i, key)
	var sum := 0.0
	for one in all:
		sum += one
	return sum / all.size() if not all.is_empty() else NAN


## How far the tries lie from their own middle: two out of three are nearer than this.
func spread(i: int, key: String) -> float:
	var all := values(i, key)
	if all.size() < 2:
		return NAN
	var middle := mean(i, key)
	var sum := 0.0
	for one in all:
		sum += (one - middle) * (one - middle)
	return sqrt(sum / (all.size() - 1))


func result(i: int) -> String:
	if i >= got.size() or got[i].is_empty():
		return "waiting"
	var parts: Array[String] = []
	for read in reads:
		var number_now := NAN
		match read[3]:
			"mean":
				number_now = mean(i, read[0]) * float(read[2])
			"spread":
				number_now = spread(i, read[0]) * float(read[2])
			"share":
				number_now = mean(i, read[0]) * 100.0
		if is_finite(number_now):
			parts.append(str(read[1]) % number_now)
	return "%d tries: %s" % [got[i].size(), "   ".join(parts)]
