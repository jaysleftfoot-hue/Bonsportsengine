class_name BseAttributes
extends RefCounted
## A player's ratings as the engine sees them: under their own names, on their own scale, and only to be read. Nothing here
## can reach the player it came from. An experiment with another value gets a copy of its own.

var id := 0
var title := ""
var position := ""
## The sport's own names and values, exactly as stored.
var values: Dictionary
## Name -> [lowest, highest] of the scale that name is kept on.
var scales: Dictionary
## What was changed in this copy, for an experiment: name -> the value that is really his.
var changed := {}


func _init(its_id: int, its_title: String, its_position: String, stored: Dictionary, its_scales: Dictionary) -> void:
	id = its_id
	title = its_title
	position = its_position
	values = stored.duplicate(true)
	values.make_read_only()
	scales = its_scales.duplicate(true)
	scales.make_read_only()


func has(key: String) -> bool:
	return values.has(key)


## The stored value. Asking for one that isn't there is a mistake: nothing stands in for it.
func value(key: String) -> float:
	assert(values.has(key), "%s has no %s" % [title, key])
	return float(values[key])


## Where on its own scale a value is, from 0 to 1. For calculations only: it is never stored.
func share(key: String) -> float:
	var scale: Array = scales[key]
	return inverse_lerp(float(scale[0]), float(scale[1]), value(key))


## A copy with one value changed. The rest is the same, and so is the player himself.
func with(key: String, other: float) -> BseAttributes:
	assert(values.has(key), "%s has no %s" % [title, key])
	var stored := values.duplicate(true)
	stored[key] = other
	var made := BseAttributes.new(id, title, position, stored, scales)
	made.changed = changed.duplicate()
	if not made.changed.has(key):
		made.changed[key] = values[key]
	return made
