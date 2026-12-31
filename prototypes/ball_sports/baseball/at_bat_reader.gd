class_name AtBatReader
extends BseReader
## Everything that moves in a pitch and what follows as one row of numbers, for the shared recorder.


func read(game: Object) -> PackedFloat64Array:
	var play := game as AtBat
	var row := PackedFloat64Array([play.time])
	var places := PackedVector3Array([play.ball.at, play.ball.spin])
	places.append_array(play.batter.bat.x)
	for id: int in play.gloves:
		places.append(play.gloves[id].at)
	for man in play.crowd.men:
		places.append_array(man.x)
	for point in places:
		row.append(point.x)
		row.append(point.y)
		row.append(point.z)
	return row


func event_count(game: Object) -> int:
	return (game as AtBat).log.size()


func events(game: Object, from: int) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for i in range(from, (game as AtBat).log.size()):
		made.append(((game as AtBat).log[i] as Dictionary).duplicate())
	return made
