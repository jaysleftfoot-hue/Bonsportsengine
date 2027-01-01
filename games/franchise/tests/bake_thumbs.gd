extends SceneTree
## Goes through everything a batter does, collects how the bat lies in his hands and writes how the thumbs go over it into
## watch/play/thumbs.gd. Run it again when a swing changes: godot --headless -s res://tests/bake_thumbs.gd

const FILE := "res://watch/play/thumbs.gd"


func _initialize() -> void:
	await process_frame
	var man := Man.new()
	man.id = 5
	man.first = "Joe"
	man.last = "Sample"
	man.height = 74
	man.weight = 200
	man.age = 27
	var club := Team.new()
	club.id = "TST"
	club.uniform = {"home": {"design": "classic", "base": "#f4f4f2", "word": "TAMPA", "lines": 1}}
	var actor := BallActor.make(man, club, "home", "field")
	root.add_child(actor)
	actor.dress()
	actor.wear("bat")
	var mover := actor.mover
	var rows: Array = []
	var seen := [0, 0]
	mover.grips = func(i: int, spot: Vector3, way: Vector3) -> void:
		var near := spot - way * spot.dot(way)
		seen[i] += 1
		for row: Array in rows:
			if row[0] == i and near.distance_to(row[1]) < 0.007 and way.distance_to(row[2]) < 0.16:
				return
		rows.append([i, near, way, mover._fingers._find_thumb(i, mover._fingers._fingers[i][0], spot, way, BodyMover.HANDLE + BseFingers.FINGER)])
	for left: bool in [false, true]:
		mover.bats_left = left
		mover.reset()
		for style in BattingStances.ALL.size():
			for name: String in ["bat", "carry", "stand"] if style == 0 else ["bat"]:
				BodyPose.mix(mover.pose, BallMoves.still(name, left, style), 1.0)
				for i in 20:
					mover.advance(1.0 / 60.0)
		for move: String in ["swing", "take", "bunt"]:
			for style in BattingStances.ALL.size() if move != "bunt" else 1:
				mover.reset()
				for i in int((BallMoves.ends(move) - BallMoves.starts(move, style)) * 240.0):
					BallMoves.sample(move, left, BallMoves.starts(move, style) + i / 240.0, mover.pose, 1.0, style)
					mover.advance(1.0 / 240.0)
	var lines := PackedStringArray()
	for row: Array in rows:
		var found: Array = row[3].map(func(x: float) -> float: return snappedf(x, 0.001))
		lines.append("\t[%d, Vector3%s, Vector3%s, %s]," % [row[0], row[1].snappedf(0.001), row[2].snappedf(0.01), found])
	var text := FileAccess.get_file_as_string(FILE)
	var from := text.find("const FOUND")
	var to := text.find("\n\n\n", from)
	text = text.substr(0, from) + "const FOUND: Array = [\n" + "\n".join(lines) + "\n]" + text.substr(to)
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("ways a bat lies in a hand: ", rows.size(), " of ", seen)
	quit()
