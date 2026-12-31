class_name SnapReader
extends BseReader
## Everything that moves in a football play as one row of numbers, for the shared recorder.


func read(game: Object) -> PackedFloat64Array:
	var snap := game as Snap
	var row := PackedFloat64Array([snap.time, snap.ball.at.x, snap.ball.at.y, snap.ball.at.z, snap.ball.turning.x, snap.ball.turning.y, snap.ball.turning.z])
	for man in snap.crowd.men:
		for point in man.x:
			row.append(point.x)
			row.append(point.y)
			row.append(point.z)
	return row


func event_count(game: Object) -> int:
	return (game as Snap).log.size()


func events(game: Object, from: int) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for i in range(from, (game as Snap).log.size()):
		made.append(((game as Snap).log[i] as Dictionary).duplicate())
	return made
