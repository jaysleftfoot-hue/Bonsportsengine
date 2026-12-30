extends SceneTree
## Whether the shared engine takes games of other shapes than hockey and basketball, without a line of it being changed:
## one against one without a ball, 22 players, turns without a clock, and players who come and go. These are made-up numbers
## that move, not sports.
## Run: godot --headless --path launcher -s res://tests/shape_tests.gd

const SHAPES := {
	"one against one, no ball, a fast step": {"players": 2, "thing": false, "step": 1.0 / 120.0, "turns": 0},
	"22 players and a ball": {"players": 22, "thing": true, "step": 1.0 / 30.0, "turns": 0},
	"nine in the field, turns and no clock": {"players": 10, "thing": true, "step": 0.05, "turns": 40},
	"two against two over a net, players change": {"players": 4, "thing": true, "step": 0.02, "turns": 25},
}


class Pretend:
	extends RefCounted
	var men: Array[Dictionary] = []
	var thing := Vector3.ZERO
	var has_thing := false
	var turn := 0
	var turns := 0
	var steps := 0
	var happened: Array[Dictionary] = []
	var dice: BseStreams

	func _init(shape: Dictionary, number: int) -> void:
		dice = BseStreams.new(number)
		has_thing = shape["thing"]
		turns = shape["turns"]
		for i in int(shape["players"]):
			men.append({"id": i + 1, "pos": Vector2(i, 0), "vel": Vector2.ZERO, "weight": 60.0 + i * 4.0})

	func step(length: float) -> void:
		steps += 1
		for man in men:
			man["vel"] = (man["vel"] as Vector2 * 0.95 + Vector2(dice.of("legs").randfn(0, 0.5), dice.of("legs").randfn(0, 0.5))).limit_length(9.0)
			man["pos"] = (man["pos"] as Vector2 + man["vel"] * length).limit_length(60.0)
		if has_thing:
			thing = Vector3(dice.of("ball").randf(), dice.of("ball").randf(), dice.of("ball").randf()) * 20.0
		if men[0]["pos"].distance_to(men[1]["pos"]) < 0.8:
			var way: Vector2 = men[0]["pos"].direction_to(men[1]["pos"])
			var both := BseContact.changes(men[0]["vel"], men[1]["vel"], men[0]["weight"], men[1]["weight"], way, 0.1)
			men[0]["vel"] += both[0]
			men[1]["vel"] += both[1]
		if turns > 0 and steps % turns == 0:
			turn += 1
			happened.append({"what": "turn", "side": turn % 2, "text": "Turn %d" % turn})
			if turn % 3 == 0:
				men[-1]["id"] += 100


class PretendReader:
	extends BseReader

	func head() -> PackedStringArray:
		return ["turn", "thing x", "thing y", "thing z"]

	func body() -> PackedStringArray:
		return ["id", "x", "y", "vx", "vy"]

	func read(game: Object) -> PackedFloat64Array:
		var one := game as Pretend
		var now := PackedFloat64Array([one.turn, one.thing.x, one.thing.y, one.thing.z])
		for man in one.men:
			now.append_array([man["id"], man["pos"].x, man["pos"].y, man["vel"].x, man["vel"].y])
		return now

	func event_count(game: Object) -> int:
		return (game as Pretend).happened.size()

	func events(game: Object, from: int) -> Array[Dictionary]:
		return (game as Pretend).happened.slice(from)

	func limits() -> Dictionary:
		return {"x": 60.1, "y": 60.1, "vx": 20.0, "vy": 20.0}


var _bad := 0


func _check(fine: bool, text: String) -> void:
	print("PASS  " if fine else "FAIL  ", text)
	_bad += 0 if fine else 1


## Through the clock, as a view would do it, with pictures that take unevenly long.
func _play(shape: Dictionary, number: int, uneven: int, change_at := -1) -> Array:
	var game := Pretend.new(shape, number)
	var recorder := BseRecorder.new(PretendReader.new(), true)
	var guard := BseGuard.new(recorder.reader)
	var clock := BseClock.new(shape["step"])
	var pictures := RandomNumberGenerator.new()
	pictures.seed = uneven
	recorder.note(game)
	while clock.tick < 600:
		clock.add(pictures.randf_range(0.004, 0.05))
		while clock.due() and clock.tick < 600:
			clock.take()
			game.step(clock.step)
			if clock.tick == change_at:
				game.men[-1]["vel"] += Vector2(0.001, 0)
			clock.done()
			recorder.note(game)
			guard.look(recorder.latest(), clock.tick)
	return [recorder, guard]


func _init() -> void:
	for title: String in SHAPES:
		var shape: Dictionary = SHAPES[title]
		var one := _play(shape, 5, 1)
		var two := _play(shape, 5, 2)
		var other := _play(shape, 5, 1, 300)
		var parts := BseRecorder.parting(one[0], other[0])
		_check(BseRecorder.parting(one[0], two[0]).is_empty(), "%s: the same game at any picture rate" % title)
		_check(parts.get("tick", -1) == 301 and str(parts.get("what", "")).begins_with("vx of player"), "%s: a changed step is found (%s)" % [title, parts.get("what", "nothing")])
		_check(one[1].is_fine(), "%s: within its own limits" % title)
		_check((one[0] as BseRecorder).log.size() == (600 / int(shape["turns"]) if shape["turns"] > 0 else 0), "%s: its events are logged" % title)
	print("ALL PASSED" if _bad == 0 else "%d FAILED" % _bad)
	quit(_bad)
