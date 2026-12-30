class_name BasketballReader
extends BseReader
## Lets the Bon Sports Engine look at a basketball game that is being played. It only reads.


func head() -> PackedStringArray:
	return ["time", "left", "period", "phase", "shot clock", "ball x", "ball height", "ball z", "ball speed x", "ball speed up", "ball speed z", "ball spin x", "ball spin y", "ball spin z", "holder", "points home", "points away", "dice high", "dice low"]


func body() -> PackedStringArray:
	return ["id", "side", "x", "z", "height", "speed x", "speed z", "speed up", "facing x", "facing z", "left hand x", "left hand height", "left hand z", "right hand x", "right hand height", "right hand z", "doing", "stagger", "energy"]


func read(game: Object) -> PackedFloat64Array:
	var live := game as LiveGame
	var ball := live.ball
	var dice := halves(live.rng.state)
	var all := PackedFloat64Array([live.time, live.seconds_left(), live.period(), live.phase, live.shot_clock, ball.at.x, ball.at.y, ball.at.z, ball.speed.x, ball.speed.y, ball.speed.z, ball.spin.x, ball.spin.y, ball.spin.z, live.holder.player.id if live.holder else -1, live.squad(0).points, live.squad(1).points, dice[0], dice[1]])
	for man in live.men:
		all.append_array([man.player.id, man.side, man.at.x, man.at.y, man.high, man.speed.x, man.speed.y, man.rise, man.face.x, man.face.y, man.hands[0].x, man.hands[0].y, man.hands[0].z, man.hands[1].x, man.hands[1].y, man.hands[1].z, man.act, man.stagger, man.line.energy])
	return all


func event_count(game: Object) -> int:
	return (game as LiveGame).lines().size()


## A line of the play by play is [period, seconds left, side, text].
func events(game: Object, from: int) -> Array[Dictionary]:
	var new: Array[Dictionary] = []
	for line: Array in (game as LiveGame).lines().slice(from):
		new.append({"what": "play", "side": int(line[2]), "text": str(line[3])})
	return new


## The floor is 28.7 by 15.2 metres, with the benches beside it.
func limits() -> Dictionary:
	return {"x": 17.0, "z": 11.0, "height": 1.4, "speed x": 11.0, "speed z": 11.0, "speed up": 8.0, "ball x": 40.0, "ball z": 30.0, "ball height": 16.0, "ball speed x": 32.0, "ball speed z": 32.0, "ball speed up": 32.0}
