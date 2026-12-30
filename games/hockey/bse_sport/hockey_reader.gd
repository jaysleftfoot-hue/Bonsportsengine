class_name HockeyReader
extends BseReader
## Lets the Bon Sports Engine look at a hockey game that is being played. It only reads.


func head() -> PackedStringArray:
	return ["clock", "played", "period", "phase", "wait", "puck x", "puck height", "puck z", "puck speed x", "puck speed up", "puck speed z", "carrier", "goals home", "goals away", "dice high", "dice low"]


func body() -> PackedStringArray:
	return ["id", "side", "x", "z", "speed x", "speed z", "facing x", "facing z", "spin", "blade x", "blade z", "stagger", "down"]


func read(game: Object) -> PackedFloat64Array:
	var live := game as LiveGame
	var puck := live.puck
	var dice := halves(live._rng.state)
	var goals: Array = live.stats["goals"]
	var all := PackedFloat64Array([live.clock, live.played, live.period, live.phase, live._wait, puck.pos.x, puck.pos.y, puck.pos.z, puck.vel.x, puck.vel.y, puck.vel.z, live.owner.player.id if live.owner else -1, goals[0], goals[1], dice[0], dice[1]])
	for man in live.men:
		all.append_array([man.player.id, man.side, man.pos.x, man.pos.y, man.vel.x, man.vel.y, man.facing.x, man.facing.y, man.spin, man.stick.x, man.stick.y, man.stagger, man.down])
	return all


func event_count(game: Object) -> int:
	return (game as LiveGame).events.size()


func events(game: Object, from: int) -> Array[Dictionary]:
	var live := game as LiveGame
	var names := {}
	for man in live.men:
		names[man.player.id] = man.player.last_name
	var new: Array[Dictionary] = []
	for event: Dictionary in live.events.slice(from):
		var who: Variant = event.get("player", -1)
		new.append({"what": str(event.get("what", "")), "side": int(event.get("side", -1)), "text": str(names.get(who, "")) if who is int else ""})
	return new


## The rink is 61 by 26 metres, and the benches are beside it. A puck leaves a stick at 45 m/s at the most, and nobody
## skates faster than 14.
func limits() -> Dictionary:
	return {"x": 32.0, "z": 18.0, "speed x": 14.0, "speed z": 14.0, "puck x": 45.0, "puck z": 30.0, "puck height": 12.0, "puck speed x": 46.0, "puck speed z": 46.0, "puck speed up": 25.0}
