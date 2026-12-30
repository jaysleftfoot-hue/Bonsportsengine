class_name BseGuard
extends RefCounted
## Looks at snapshots for numbers that can't be: not a number, or further, higher or faster than the sport allows.

## Every problem once: name -> { tick (the first), count, value (the worst) }.
var found := {}
var _limits := {}
var _head: PackedStringArray
var _body: PackedStringArray


func _init(reader: BseReader) -> void:
	_limits = reader.limits()
	_head = reader.head()
	_body = reader.body()


func look(snapshot: PackedFloat64Array, tick: int) -> void:
	for i in snapshot.size():
		var name := _head[i] if i < _head.size() else _body[(i - _head.size()) % _body.size()]
		var value := snapshot[i]
		if not is_finite(value) or absf(value) > float(_limits.get(name, INF)):
			if not found.has(name):
				found[name] = {"tick": tick, "count": 0, "value": value}
			found[name]["count"] += 1
			if not is_finite(value) or absf(value) > absf(found[name]["value"]):
				found[name]["value"] = value


func is_fine() -> bool:
	return found.is_empty()
