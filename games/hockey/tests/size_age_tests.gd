extends "res://tests/test_base.gd"
## What height, weight and age do to a player: in the game, in his ratings and in how he looks.
##   godot --headless --path . --script res://tests/size_age_tests.gd


func _initialize() -> void:
	var league := _new_league(3)
	_test_neutral(league)
	_test_sizes(league)
	_test_no_size_is_best(league)
	_test_ages_differ(league)
	_test_nothing_is_written(league)
	_test_weight(league)
	_test_old_saves(league)
	_test_looks(league)
	_test_carriage(league)
	_finish()


func _skater(league: League, position := "C") -> Player:
	for player in league.teams[0].roster:
		if player.position == position:
			return player
	return null


func _built(player: Player, cm: int, kg: int) -> Player:
	var copy := Player.from_dict(player.to_dict())
	copy.looks["height"] = cm
	copy.looks["weight"] = kg
	return copy


func _test_neutral(league: League) -> void:
	var someone := _built(_skater(league), 186, 90)
	someone.age = 27
	someone.set_rating("edge_work", roundi((someone.rating("skating") + someone.rating("acceleration")) * 0.5))
	var body := BodyPlay.of(someone)
	_check(body.skates.distance_to(Vector3.ONE) < 0.002 and is_equal_approx(body.reach, 1.0) and is_equal_approx(body.spin, 1.0) and is_equal_approx(body.tips, 1.0)
		and is_zero_approx(body.shot) and is_equal_approx(body.target, 1.0) and is_equal_approx(body.width, 1.0), "a man of 186 cm and 90 kg plays exactly as his ratings say")
	for player in league.teams[0].roster:
		if player.is_goalie():
			var plain := BodyPlay.of(player)
			_check(plain.skates == Vector3.ONE and plain.reach == 1.0 and plain.shot == 0.0, "a goalie's size does nothing here")
			break


func _test_sizes(league: League) -> void:
	var someone := _skater(league)
	var small := BodyPlay.of(_built(someone, 175, 78))
	var big := BodyPlay.of(_built(someone, 198, 107))
	_check(big.reach > small.reach * 1.15 and big.shot > small.shot + 0.8 and big.width > small.width, "the big man reaches further, shoots harder and fills more of a lane")
	_check(small.skates.x > big.skates.x * 1.05 and small.skates.z > big.skates.z * 1.08 and small.spin > big.spin * 1.1, "the small man speeds up, turns and comes round more easily")
	_check(small.stick_speed > big.stick_speed and small.swing < big.swing and small.target < big.target, "he is quicker with the stick and harder to catch square")
	_check(small.wind > big.wind, "he lasts longer in a shift")
	_check(BodyPlay.of(_built(someone, 200, 90)).tips > BodyPlay.of(_built(someone, 180, 90)).tips, "of two men of the same weight the taller one goes over more easily")
	var small_man := _built(someone, 175, 78)
	var strong := Player.from_dict(small_man.to_dict())
	for part in ["balance", "strength"]:
		small_man.set_rating(part, 50)
		strong.set_rating(part, 90)
	_check(BodyPlay.of(strong).holds(70.0, 60.0) > BodyPlay.of(small_man).holds(70.0, 60.0) + 20.0, "balance and strength decide more than size")


## Over the whole range every size gets something and pays for it.
func _test_no_size_is_best(league: League) -> void:
	var someone := _skater(league)
	var worst := 0
	for cm in range(170, 205, 3):
		for kg in range(72, 116, 4):
			var body := BodyPlay.of(_built(someone, cm, kg))
			var usual := BodyPlay.of(_built(someone, 186, 90))
			var gains := int(body.skates.x > usual.skates.x) + int(body.skates.z > usual.skates.z) + int(body.reach > usual.reach) + int(body.shot > usual.shot) + int(body.tips < usual.tips) + int(body.target < usual.target)
			if gains == 6 or (gains == 0 and (cm != 186 or absi(kg - 90) > 3)):
				worst += 1
	_check(worst == 0, "no size has all of the advantages, and none has all of the drawbacks (%d do)" % worst)


func _aged(player: Player, age: int) -> Player:
	var copy := Player.from_dict(player.to_dict())
	copy.age = age
	return copy


func _test_ages_differ(league: League) -> void:
	for position: String in ["C", "D"]:
		var someone := _built(_skater(league, position), 186, 90)
		var boy := BodyPlay.of(_aged(someone, 19))
		var man := BodyPlay.of(_aged(someone, 27))
		var old := BodyPlay.of(_aged(someone, 38))
		_check(boy.first_step > man.first_step + 2.0 and man.first_step > old.first_step + 1.0, "%s: with the same ratings the first step goes (%.1f, %.1f, %.1f)" % [position, boy.first_step, man.first_step, old.first_step])
		_check(boy.strength < man.strength - 4.0 and boy.feet(70.0, 70.0) < man.feet(70.0, 70.0) - 3.0, "  the boy is easier to push around (strength %.0f, %.0f, %.0f)" % [boy.strength, man.strength, old.strength])
		_check(old.strength >= man.strength, "  the veteran is as strong as ever")


## The user's rule: size, weight, age and strength are read and used, never written.
func _test_nothing_is_written(league: League) -> void:
	var same := true
	for player: Player in league.teams[1].everyone():
		for age in [17, 19, 27, 38]:
			var copy := _aged(player, age)
			var before := JSON.stringify(copy.to_dict())
			BodyPlay.of(copy)
			Contact.weight(copy)
			BodyShape.new(copy)
			same = same and JSON.stringify(copy.to_dict()) == before
	_check(same, "no rating and no weight is changed by any of it")


func _test_weight(league: League) -> void:
	var at := {19: 0.0, 27: 0.0, 38: 0.0}
	var jump := 0.0
	var count := 0
	for player: Player in league.teams[4].roster + league.teams[5].roster + league.teams[6].roster:
		var copy := _built(player, 186, 90)
		count += 1
		var was := 0.0
		for age in range(19, 39):
			copy.age = age
			var now := AgeCurve.weight(copy)
			if was > 0.0:
				jump = maxf(jump, absf(now - was))
			was = now
			if at.has(age):
				at[age] += now
	_check(at[19] / count > 82.0 and at[19] / count < 87.0 and is_equal_approx(at[27] / count, 90.0), "a man of 90 kg was a boy of %.1f at 19" % (at[19] / count))
	_check(at[38] > at[27] and at[38] / count < 95.0, "and thickens a little to %.1f at 38" % (at[38] / count))
	_check(jump <= 4.0, "never by much in a year (%.1f kg at most)" % jump)


func _test_old_saves(league: League) -> void:
	var player := _skater(league)
	var data := player.to_dict()
	var back := Player.from_dict(data)
	_check(back.ratings == player.ratings and back.skills == player.skills and back.looks == player.looks, "a saved player comes back as he was: loading doesn't age him again")
	var twice := Player.from_dict(JSON.parse_string(JSON.stringify(data)))
	_check(twice.overall() == player.overall() and int(twice.looks["weight"]) == int(player.looks["weight"]), "through a file as well")
	var old := data.duplicate(true)
	old.erase("looks")
	old.erase("skills")
	var first := Player.from_dict(old)
	var second := Player.from_dict(old)
	_check(first.looks == second.looks and first.skills == second.skills and absi(first.overall() - player.overall()) <= 1, "one from before there were bodies and parts gets both, the same every time")


func _test_looks(league: League) -> void:
	var greys: Array[int] = []
	var shrank := false
	for player in league.teams[7].roster + league.teams[8].roster:
		var copy := Player.from_dict(player.to_dict())
		var last := Vector3.ZERO
		var first_grey := 60
		for age in range(18, 46):
			copy.age = age
			var line := AgeLooks.hairline(copy)
			var now := Vector3(AgeLooks.grey(copy), AgeLooks.lines(copy), line.x + line.y)
			shrank = shrank or now.x < last.x or now.y < last.y or now.z < last.z or now.x - last.x > 0.12 or now.z - last.z > 0.003
			if now.x > 0.05:
				first_grey = mini(first_grey, age)
			last = now
		greys.append(first_grey)
	_check(not shrank, "grey hair, lines and the hairline only ever go one way, a little each season")
	_check(greys.max() - greys.min() >= 5 and greys.min() >= 27, "some go grey at %d and others at %d" % [greys.min(), greys.max()])
	var boy := Player.from_dict(_skater(league).to_dict())
	boy.age = 19
	_check(AgeLooks.beard(boy, "full beard") == "scruff" and AgeLooks.grey(boy) == 0.0, "a boy has no full beard and no grey hair")
	boy.age = 30
	_check(AgeLooks.beard(boy, "full beard") == "full beard", "a man has the beard he wants")


func _test_carriage(league: League) -> void:
	var player := Player.from_dict(_skater(league).to_dict())
	player.age = 27
	_check(AgeLooks.carriage(player).is_plain() and AgeLooks.carriage(player).needs == 1.0, "a man in his prime skates as the animations are")
	player.age = 19
	var young := AgeLooks.carriage(player)
	player.age = 38
	var old := AgeLooks.carriage(player)
	_check(young.needs < 0.9 and old.needs > 1.1 and old.lasts < 1.0, "a boy takes more strides, a veteran fewer and shorter ones")
	_check(young.now(0.0, 0.5, 1.0).x > 0.03 and young.now(0.0, 0.5, 1.0).x < 0.06 and is_zero_approx(young.now(1.0, 0.5, 0.0).x), "the boy sits deeper and bounces, within a few centimetres")
	_check(old.now(1.0, 0.0, 0.0).y > old.now(0.0, 0.0, 1.0).y * 2.0 and old.now(1.0, 0.0, 0.0).y < deg_to_rad(12.0), "the veteran stands upright between plays, by a few degrees")
