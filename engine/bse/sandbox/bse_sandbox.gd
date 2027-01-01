class_name BseSandbox
extends RefCounted
## Sandbox mode: whoever runs the league may change everything in it. It is chosen when a league is made and stays on for good.
## A game says with these fields what can be changed; BseSandboxBoard shows them.
##
## The league keeps it in a variable of its own that only goes one way:
##     var sandbox := false:
##         set(on): sandbox = sandbox or on

const NAME := "Sandbox mode"
const ABOUT := "Change any player, contract, team or coach, whenever you like."
const WARNING := "It can't be turned off again in this league."


## A number with a bar when `bar` is set. put gets the new number and returns what is wrong with it, or "".
static func number(name: String, now: Callable, put: Callable, least: float, most: float, step := 1.0, bar := false) -> Dictionary:
	return {"kind": "number", "name": name, "now": now, "put": put, "least": least, "most": most, "step": step, "bar": bar}


static func words(name: String, now: Callable, put: Callable, longest := 24) -> Dictionary:
	return {"kind": "words", "name": name, "now": now, "put": put, "longest": longest}


## One of a few: [[value, words], ...].
static func choice(name: String, now: Callable, put: Callable, options: Array) -> Dictionary:
	return {"kind": "choice", "name": name, "now": now, "put": put, "options": options}


static func switch(name: String, now: Callable, put: Callable) -> Dictionary:
	return {"kind": "choice", "name": name, "now": now, "put": put, "options": [[false, "No"], [true, "Yes"]]}


static func color(name: String, now: Callable, put: Callable) -> Dictionary:
	return {"kind": "color", "name": name, "now": now, "put": put}


## A button. What it does returns words for the user. With `sure` it has to be pressed twice.
static func action(name: String, button: String, does: Callable, sure := false) -> Dictionary:
	return {"kind": "action", "name": name, "button": button, "put": does, "sure": sure}


static func heading(name: String) -> Dictionary:
	return {"kind": "heading", "name": name}


## The field of an object or a table as it stands. What was a whole number stays one. `after` is called when it has changed.
static func held(name: String, thing: Variant, key: Variant, least: float, most: float, after := Callable(), step := 1.0, bar := false) -> Dictionary:
	return number(name, func() -> float: return float(_read(thing, key)), func(value: float) -> String:
		_write(thing, key, value)
		if after.is_valid():
			after.call()
		return "", least, most, step, bar)


static func held_words(name: String, thing: Variant, key: Variant, longest := 24, after := Callable()) -> Dictionary:
	return words(name, func() -> String: return str(_read(thing, key)), func(value: String) -> String:
		if value.strip_edges() == "":
			return "%s can't be empty." % name
		_write(thing, key, value.strip_edges())
		if after.is_valid():
			after.call()
		return "", longest)


static func _read(thing: Variant, key: Variant) -> Variant:
	return (thing as Dictionary).get(key, 0) if thing is Dictionary else (thing as Object).get(key)


static func _write(thing: Variant, key: Variant, value: Variant) -> void:
	var was: Variant = _read(thing, key)
	if was is int and value is float:
		value = roundi(value)
	if thing is Dictionary:
		thing[key] = value
	else:
		(thing as Object).set(key, value)


## Makes somebody exactly this good: all ratings in `names` go up or down together, so that he stays the kind of player he is.
## judge() works out his overall anew and returns it.
static func make_overall(ratings: Dictionary, names: Array, wanted: int, judge: Callable) -> int:
	var now: int = judge.call()
	var step := 8.0
	var way := signi(wanted - now)
	for turn in 400:
		var off := wanted - now
		if off == 0 or names.is_empty():
			break
		if signi(off) != way:
			way = signi(off)
			step = maxf(step / 2.0, 1.0)
		if step <= 1.0:
			# One rating at a time, so that it can't jump over the number.
			var name: Variant = names[turn % names.size()]
			_write(ratings, name, clampf(float(ratings.get(name, 0)) + way, 0, 99))
		else:
			for name: Variant in names:
				_write(ratings, name, clampf(float(ratings.get(name, 0)) + way * minf(step, maxf(absf(off), 1.0)), 0, 99))
		now = judge.call()
	return now
