class_name BseStreams
extends RefCounted
## Dice for each purpose, all from one seed. Rolling more often for one thing doesn't change what comes up for another, so a
## trial with a changed player meets the same luck in everything else.

var seed_used := 0
var _streams := {}


func _init(from: int) -> void:
	seed_used = from


func of(purpose: String) -> RandomNumberGenerator:
	if not _streams.has(purpose):
		var dice := RandomNumberGenerator.new()
		dice.seed = ("%d/%s" % [seed_used, purpose]).md5_text().left(15).hex_to_int()
		_streams[purpose] = dice
	return _streams[purpose]
