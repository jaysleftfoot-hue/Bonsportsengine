class_name BseRosterKnown
extends RefCounted
## Finds the people of a roster file among those a game already has, so that they keep their history. In a league with
## hundreds of teams many share a name, so a name alone isn't always enough.

## Name -> [{ team, position, height, who }].
var _named := {}


func add(who: Object, team: String, name: String, position: String, height: int) -> void:
	if not _named.has(name):
		_named[name] = []
	_named[name].append({"team": team, "position": position, "height": height, "who": who})


## Who every row is, or null for somebody new. Nobody is found twice. rows: { team, name, position, height }, height 0 if
## the file doesn't say. Those who stay with their team are found first, whatever order the teams come in.
func find(rows: Array) -> Array:
	var found: Array = []
	found.resize(rows.size())
	var taken := {}
	for way in 3:
		for i in rows.size():
			if found[i] != null:
				continue
			var row: Dictionary = rows[i]
			var same: Array = _named.get(row["name"], [])
			var left := same.filter(func(one: Dictionary) -> bool: return not taken.has(one["who"]))
			match way:
				0:
					left = left.filter(func(one: Dictionary) -> bool: return one["team"] == row["team"])
					left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _like(a, row) > _like(b, row))
				1:
					# He has moved. With two who fit equally well nobody can tell which one it is.
					left = left.filter(func(one: Dictionary) -> bool: return _like(one, row) == 3)
					if left.size() > 1:
						left = []
				2:
					if same.size() > 1:
						left = []
			if not left.is_empty():
				found[i] = left[0]["who"]
				taken[found[i]] = true
	return found


static func _like(one: Dictionary, row: Dictionary) -> int:
	return int(one["position"] == row["position"]) * 2 + int(one["height"] == row["height"])
