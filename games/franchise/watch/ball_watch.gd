class_name BallWatch
extends Node3D
## A baseball game to watch. The game engine plays it batter by batter while it is on; every play is then made up of real ball
## flights, chases and throws that end the way the engine says, and shown like on television.

signal over

const PACES: Array[String] = ["Every pitch", "At-bats", "Big moments"]
const POSITIONS := {"P": "pitcher", "C": "catcher", "1B": "first base", "2B": "second base", "SS": "shortstop", "3B": "third base", "LF": "left field", "CF": "center field", "RF": "right field"}

var world: World
var game: Dictionary
var sim: BallSim
var bug: BallBug
var pace := 1
var speed := 1.0
var paused := false
var ready_to_show := false
## Told while everything is being made: 0 to 1.
var loading := 0.0
var park: Ballpark
var camera := Camera3D.new()
var sound: BallSound

var _actors := {}
var _umpires: Array[BallActor] = []
var _teams: Array[Team] = []
var _ball: SewnBall
var _loose := Node3D.new()
var _loose_of: BallActor
var _scenes: Array[Dictionary] = []
var _now := {}
var _clock := 0.0
var _shot := ""
var _target := Vector3.ZERO
var _wide := 20.0
var _last_held := Vector3.ZERO
var _last_row := {}
var _ball_off := Vector3.ZERO
var _ball_since := 9.0
var _task := -1
var _made: Array[Dictionary] = []
var _asked := false
## What the last task made. Only read when it is done.
var _worked_out := {}
var _rng := RandomNumberGenerator.new()
var _line: Array = [[0], [0]]
var _hits: Array[int] = [0, 0]
var _errors: Array[int] = [0, 0]
var _today := {}
var _arm: Array = [null, null]
var _pitches: Array[int] = [0, 0]
var _skip_half := -1
var _ended := false
## For tests: only these kinds of plays.
var only: Array = []
## For measuring.
var spent := 0


static func make(w: World, its_game: Dictionary) -> BallWatch:
	var made := BallWatch.new()
	made.world = w
	made.game = its_game
	return made


func _ready() -> void:
	# Made first: leaving while the park still loads sims the whole game.
	sim = BallSim.new(world, game, true)
	sim.told = true
	_rng.randomize()
	add_child(camera)
	camera.near = 0.2
	camera.far = 1200.0
	camera.current = true
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = false
	lens.dof_blur_amount = 0.06
	camera.attributes = lens
	bug = BallBug.new()
	bug.watch = self
	var over_it := CanvasLayer.new()
	over_it.layer = 5
	add_child(over_it)
	over_it.add_child(bug)
	sound = BallSound.make(world.college, _stake())
	add_child(sound)
	bug.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load()


## How full the park is and how much is at stake, 0 to 1: how well both have done, and whether it is for the title.
func _stake() -> float:
	var home: Club = game["home"]
	var away: Club = game["away"]
	return clampf((home.share() * 0.7 + away.share() * 0.3 - 0.3) * 1.1 + (0.45 if world.phase == "playoffs" else 0.0) + (0.0 if world.college else 0.1), 0.0, 1.0)


func _load() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var home: Club = game["home"]
	Ballpark.wears = [home.primary.srgb_to_linear() * 0.9, home.secondary.srgb_to_linear() * 0.9]
	park = Ballpark.new()
	add_child(park)
	loading = 0.15
	await get_tree().process_frame
	for side in 2:
		_teams.append(team_of(sim.clubs[side], side, world.college))
	var all: Array = []
	for side in 2:
		for row: Array in sim.orders[side]:
			all.append([row[0], row[1], side])
		all.append([sim.arms[side][0], "P", side])
	var k := 0
	for row: Array in all:
		_actor(row[0], row[1], row[2])
		k += 1
		loading = 0.15 + 0.7 * k / all.size()
		await get_tree().process_frame
	var black := Team.new()
	black.id = "UMP"
	black.school = ""
	black.name = ""
	black.primary = Color("14181f")
	black.secondary = Color("8a94a3")
	black.uniform = {"home": {"design": "classic", "base": "#a3bdd6", "shorts": "#4b525c", "word": "", "lines": 0}}
	for i in 4:
		var man := Man.new()
		man.id = 900100 + i + sim.clubs[0].id.hash() % 1000
		man.first = ""
		man.last = ""
		man.number = 11 + i * 7
		man.height = 72 + i % 3
		man.weight = 200 + i * 6
		man.age = 45
		var made := BallActor.make(man, black, "home", "umpire" if i == 0 else "coach")
		add_child(made)
		made.dress()
		_umpires.append(made)
		await get_tree().process_frame
	_ball = SewnBall.new()
	add_child(_ball)
	add_child(_loose)
	bug.set_up(sim.clubs, _teams)
	loading = 0.95
	# Everything is drawn once before anybody looks, so that nothing stutters later.
	while _now.is_empty() and not _ended:
		_collect()
		if not _asked:
			_ask()
		if not _made.is_empty():
			_next()
		await get_tree().process_frame
	for i in 4:
		await get_tree().process_frame
	loading = 1.0
	ready_to_show = true


static func team_of(club: Club, side: int, college := false) -> Team:
	var made := Team.new()
	made.id = club.id
	made.metal_bats = college
	made.school = club.city
	made.name = club.name
	made.primary = club.primary
	made.secondary = club.secondary
	var word := club.city if side == 0 else club.name
	if word.length() > 11:
		word = club.name if side == 0 else club.city
	made.uniform = {"home": {"design": "classic", "base": "#ecece8", "shorts": "#ecece8", "word": word, "lines": 1}, "away": {"design": "classic", "base": "#a9adb2", "shorts": "#a9adb2", "word": word, "lines": 1}}
	return made


func _actor(man: Man, place: String, side: int) -> BallActor:
	if _actors.has(man):
		return _actors[man]
	var made := BallActor.make(man, _teams[side], "away" if side == 0 else "home", {"C": "catcher", "1B": "first", "2B": "field", "SS": "field", "3B": "field", "P": "pitcher"}.get(place, "outfield"))
	add_child(made)
	made.dress()
	made.visible = false
	_actors[man] = made
	return made


# ---------------------------------------------------------------- what comes next

## Lets the engine play on by one batter and has the play made up somewhere else, so that the picture never stops.
func _ask() -> void:
	if _asked or sim.over:
		return
	_asked = true
	var step := sim.step()
	while not sim.over and not _wanted(step):
		_made.append({"step": step, "plans": []})
		step = sim.step()
	var side: int = step["side"]
	var fielders := {}
	for row: Array in sim.orders[1 - side]:
		if row[1] != "DH":
			fielders[row[1]] = row[0]
	fielders["P"] = step["arm"]
	var next: Man = sim.orders[side][(int(step.get("spot", 0)) + 1) % 9][0]
	var places := {}
	for man: Man in [step["man"], next]:
		var bats: String = man.bats if man.bats != "S" else ("L" if (step["arm"] as Man).hand == "R" else "R")
		var actor: BallActor = _actors[man]
		actor.bats_left = bats == "L"
		actor._sweet = Vector3.INF
		var at := Basis(Vector3.UP, -PI / 2.0 if bats == "L" else PI / 2.0) * actor.sweet()
		var x := clampf(absf(at.x), 0.64, 1.02) * (1.0 if bats == "L" else -1.0)
		places[man] = [Vector3(x, 0, 0.12), Vector3(0, at.y, 0.12 + at.z)]
	var arm := _actor(step["arm"], "P", 1 - side)
	places["P"] = Vector3(0, BallFlight.high(PlayPlan.RUBBER), PlayPlan.RUBBER.z) + arm.lets_go("pitch")
	var seeds := _rng.randi()
	_task = WorkerThreadPool.add_task(_plan.bind(step, fielders, next, places, seeds, pace))


## Whether this time at bat is worth showing at this pace.
func _wanted(step: Dictionary) -> bool:
	if _skip_half >= 0:
		if int(step["inning"]) * 2 + int(step["side"]) <= _skip_half:
			return false
		_skip_half = -1
	if not only.is_empty():
		return step["kind"] in only or int(step["steal"]) != 0 and "steal" in only
	if pace < 2:
		return true
	var on: Array = step["on"]
	return step["kind"] in ["hr", "3b", "2b"] or on[1] != null or on[2] != null or not (step["scored"] as Array).is_empty() or int(step["inning"]) >= 9


func _plan(step: Dictionary, fielders: Dictionary, next: Man, places: Dictionary, seeds: int, how: int) -> void:
	var plans: Array = []
	var luck := RandomNumberGenerator.new()
	luck.seed = seeds
	var kind: String = step["kind"]
	var on: Array = step["on"]
	var fresh := func(men_on: Array, batter: Man, about: Dictionary) -> PlayPlan:
		var plan := PlayPlan.new()
		plan.bat_at = places[batter][0]
		plan.meets = places[batter][1]
		plan.lets_go = places["P"]
		plan.set_up(about, fielders, batter, men_on, luck.randi())
		return plan
	# How the count went.
	var balls := 3 if kind == "bb" else luck.rand_weighted(PackedFloat32Array([0.30, 0.32, 0.24, 0.14]))
	var strikes := 2 if kind == "k" else luck.rand_weighted(PackedFloat32Array([0.32, 0.32, 0.36]))
	if kind in ["bunt", "bad_bunt", "drag", "bad_drag"]:
		balls = mini(balls, 1)
		strikes = mini(strikes, 1)
	if step["wild"]:
		var plan: PlayPlan = fresh.call(on, step["man"], step)
		plan.wild_one()
		plans.append({"plan": plan, "count": [0, 0], "say": "Wild pitch", "wild": true})
		on = step["wild_on"]
		balls = maxi(balls, 1)
	var early: Array = []
	for i in balls:
		early.append("ball")
	for i in strikes:
		early.append(["strike", "miss", "foul"][luck.rand_weighted(PackedFloat32Array([0.4, 0.25, 0.35]))])
	for i in early.size():
		var k := luck.randi_range(i, early.size() - 1)
		var held: String = early[i]
		early[i] = early[k]
		early[k] = held
	var count := [0, 0]
	for what: String in early:
		if how == 0 and not (step["wild"] and what == "ball" and count[0] == 0):
			var plan: PlayPlan = fresh.call(on, step["man"], step)
			plan.only_pitch(what)
			plans.append({"plan": plan, "count": count.duplicate(), "small": true})
		count[0 if what == "ball" else 1] += 1
	if kind != "":
		var plan: PlayPlan = fresh.call(on, step["man"], step)
		if kind == "k":
			plan.only_pitch("miss" if luck.randf() < 0.75 else "strike", true)
		elif kind == "bb":
			plan.only_pitch("ball", true)
		else:
			plan.in_play()
		plans.append({"plan": plan, "count": [balls, strikes], "last": true, "seen": early.size() + 1})
	if int(step["steal"]) != 0:
		var about := step.duplicate()
		var bats := next.bats if next.bats != "S" else ("L" if (fielders["P"] as Man).hand == "R" else "R")
		about["stands"] = bats
		var plan: PlayPlan = fresh.call(step["on_hit"], next, about)
		plan.steal(int(step["steal"]) > 0)
		plans.append({"plan": plan, "count": [0, 0], "steal": true, "say": "Stolen base" if int(step["steal"]) > 0 else "Caught stealing"})
	for made: Dictionary in plans:
		(made["plan"] as PlayPlan).keep_apart()
	_worked_out = {"step": step, "plans": plans}


func _collect() -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		# Handed over before anything after it is asked for, so that plays stay in order.
		_made.append(_worked_out)
		_asked = false


## Turns a time at bat into scenes with cameras.
func _stage(made: Dictionary) -> void:
	var step: Dictionary = made["step"]
	var plans: Array = made["plans"]
	if plans.is_empty():
		_scenes.append({"after": step})
		return
	var first := true
	for row: Dictionary in plans:
		var plan: PlayPlan = row["plan"]
		var scene := {"plan": plan, "step": step, "count": row["count"], "to": plan.ends, "from": plan.starts, "shots": [], "rate": 1.0}
		var shots: Array = scene["shots"]
		if first and pace < 2 or row.has("last") and pace == 2:
			scene["from"] = plan.starts - 1.5
			shots.append([-INF, "pitcher" if step.has("change") else "batter"])
			scene["card"] = "pitcher" if step.has("change") else "batter"
		elif pace == 0:
			scene["from"] = plan.starts - 0.4
			shots.append([-INF, ["batter", "pitcher", "bench"][_rng.randi() % 3]])
		shots.append([plan.starts + 0.25 if not shots.is_empty() else -INF, "center"])
		if row.has("last"):
			scene["seen"] = row["seen"]
			if plan.does in ["contact", "bunt"]:
				shots.append([0.16, "high"])
				if plan.gone:
					shots.append([plan.moment + 1.3, "hero"])
			scene["after"] = step
			scene["say"] = _words(step, plan)
			scene["say_at"] = plan.moment + 0.55
			if step["kind"] == "k":
				shots.append([1.35, "batter"])
			elif step["kind"] == "bb":
				shots.append([1.2, "first"])
			scene["parts"] = plans.size() > 1 and plans[-1].has("steal")
		elif row.has("steal") or row.has("wild"):
			shots.append([0.10 if row.has("steal") else 0.25, "high"])
			scene["say"] = row["say"]
			scene["say_at"] = plan.moment + 0.5
			scene["after_steal" if row.has("steal") else "after_wild"] = step
		_scenes.append(scene)
		var again := _replay(plan, row)
		if not again.is_empty():
			_scenes.append(again)
		first = false
	if step["half_over"] and not step["over"]:
		_scenes.append({"break": true, "from": 0.0, "to": 3.6, "step": step})


func _replay(plan: PlayPlan, row: Dictionary) -> Dictionary:
	if row.has("small"):
		return {}
	# A good piece of work with the glove is shown again from nearby.
	var luck := float(absi(hash([plan.pitch.get("mph", 0.0), plan.first_at])) % 1000) / 1000.0
	if plan.first_at < INF and not plan.gone and (plan.dived or not plan.close_call and plan.kind in ["out", "dp", "fly", "move"] and luck < 0.34):
		return {"plan": plan, "step": plan.step, "count": row["count"], "replay": true, "rate": 0.5, "from": plan.first_at - 1.3, "to": plan.first_at + (1.9 if plan.dived else 1.1), "shots": [[-INF, "glove"]]}
	if plan.runner_from < INF:
		return {}
	var big := plan.gone or plan.kind in ["dp", "3b"] or plan.close_call or plan.kind == "k" and _rng.randf() < 0.18
	if not big:
		return {}
	var scene := {"plan": plan, "step": plan.step, "count": row["count"], "replay": true, "rate": 0.45, "from": plan.moment - 1.5, "to": plan.moment + 0.7, "shots": []}
	if plan.gone or plan.kind == "k":
		scene["from"] = -0.85
		scene["to"] = 1.0 if plan.gone else 0.7
		scene["rate"] = 0.32
		scene["shots"] = [[-INF, "swing"]]
	else:
		scene["shots"] = [[-INF, "close"]]
	return scene


func _words(step: Dictionary, plan: PlayPlan) -> Array:
	var last := (step["man"] as Man).last
	var place: String = POSITIONS.get(str(plan.men.keys().filter(func(k: String) -> bool: return false)), "")
	var by := ""
	for row in plan.ball:
		if row.has("by") and row["at"] > 0.0:
			by = row["by"]
			break
	place = POSITIONS.get(by, "")
	var runs := (step["scored"] as Array).size()
	var under := "" if runs == 0 else ("1 run scores" if runs == 1 else "%d runs score" % runs)
	var title := ""
	match step["kind"]:
		"k":
			title = "Strikeout" if plan.does == "swing" else "Called strike three"
		"bb":
			title = "Walk"
		"1b", "drag":
			title = "Single" if step["kind"] == "1b" else "Bunt single"
		"2b":
			title = "Double"
		"3b":
			title = "Triple"
		"hr":
			title = "Grand slam" if runs == 4 else "Home run"
			under = "%d feet  ·  %d mph off the bat" % [roundi(plan.pitch["far"]), roundi(plan.pitch["exit"])]
		"dp":
			title = "Double play"
		"fly":
			title = "Sacrifice fly"
		"err":
			title = "Error, " + place
		"bunt":
			title = "Sacrifice bunt"
		"bad_bunt":
			title = "Lead runner is out"
		_:
			var up: float = plan.pitch.get("angle", 0.0)
			title = ("Pop out" if up > 50 else ("Fly out" if up > 20 else ("Line out" if up > 6 else "Ground out"))) + (" to " + place if place != "" else "")
			if plan.kind == "bad_drag":
				title = "Out on a bunt"
	return [title, under, last]


# ---------------------------------------------------------------- showing it

func _process(delta: float) -> void:
	if sim == null or _ball == null:
		return
	sound.still(paused, delta, speed)
	_collect()
	if not _asked and _made.size() < 2 and not sim.over:
		_ask()
	if _now.is_empty():
		return
	var dt := 0.0 if paused or not ready_to_show and loading < 0.95 else minf(delta, 0.05) * speed * float(_now.get("rate", 1.0))
	_clock += dt
	if _clock >= float(_now["to"]):
		_next()
		if _now.is_empty():
			return
		dt = 0.0
	var started := Time.get_ticks_usec()
	_show(dt)
	sound.run(_clock, speed, camera)
	sound.feet(_running(), _clock, speed, camera)
	spent = Time.get_ticks_usec() - started


func _next() -> void:
	if not _now.is_empty():
		_finish(_now)
	while true:
		if _scenes.is_empty():
			if _made.is_empty():
				if sim.over and not _asked:
					_end()
					return
				# The next play isn't ready: the picture holds for a moment.
				_clock = minf(_clock, float(_now.get("to", 0.0)))
				if not _now.is_empty():
					_now["finished"] = true
				return
			_stage(_made.pop_front())
			continue
		var scene: Dictionary = _scenes.pop_front()
		if not scene.has("plan") and not scene.has("break"):
			_finish(scene)
			continue
		if scene.get("replay", false) and speed > 2.5:
			continue
		_begin(scene)
		return


func _begin(scene: Dictionary) -> void:
	_now = scene
	_clock = scene["from"]
	sound.begin(scene)
	_shot = ""
	if scene.has("break"):
		bug.interlude(scene["step"], _line, _hits, _errors)
		_shot = "wide"
		return
	bug.interlude({}, _line, _hits, _errors)
	var plan: PlayPlan = scene["plan"]
	var step: Dictionary = scene["step"]
	var side: int = step["side"]
	if not scene.has("replay"):
		if plan.who["P"] != _arm[1 - side]:
			_arm[1 - side] = plan.who["P"]
			_pitches[1 - side] = 0
		bug.situation(step, plan, scene["count"], _pitches[1 - side], _today)
	bug.replaying(scene.has("replay"))
	bug.card(scene.get("card", ""), plan, _today)
	# What each of them does looks a little different every time, and the same again in the replay.
	var this_one := hash([plan.ends, plan.ball_at(-0.1).get("at", Vector3.ZERO), plan.ball_at(0.2).get("at", Vector3.ZERO)])
	for key: String in plan.men:
		for act: Dictionary in plan.men[key].acts:
			act["way"] = absi(hash([this_one, key, act["at"], act["move"]]))
	# Who is on the field.
	for man: Man in _actors:
		(_actors[man] as BallActor).visible = false
	for key: String in plan.men:
		if key.begins_with("U"):
			continue
		var man: Man = plan.who[key]
		var fields := not key in ["B", "R1", "R2", "R3"]
		var actor := _actor(man, key if fields else "LF", 1 - side if fields else side)
		if key == "P" and fields:
			actor.role = "pitcher"
		actor.wear("field" if fields else ("bat" if key == "B" else "run"))
		if key == "B":
			actor.bats_left = plan.left
			actor.two_strikes = int((scene["count"] as Array)[1]) == 2
	_loose.visible = false
	_loose_of = null
	_last_row = {}
	_ball_since = 9.0
	_show(0.0, true)


## Those whose feet are heard: who runs the bases, and whoever goes for the ball.
func _running() -> Dictionary:
	var made := {}
	if _now.has("plan"):
		var plan: PlayPlan = _now["plan"]
		for key: String in ["B", "R1", "R2", "R3", plan.first_by]:
			if plan.men.has(key):
				made[key] = _actors[plan.who[key]]
	return made


## What a scene leaves behind: the score, the count, the numbers of the day.
func _finish(scene: Dictionary) -> void:
	if scene.has("finished") or scene.has("replay"):
		return
	scene["finished"] = true
	if scene.has("after_wild"):
		var step: Dictionary = scene["after_wild"]
		_runs_in(step, (step["wild_scored"] as Array).size())
	if scene.has("after"):
		var step: Dictionary = scene["after"]
		var side: int = step["side"]
		var wild := (step.get("wild_scored", []) as Array).size() if scene.has("plan") else 0
		_runs_in(step, int(step["score_after"][side]) - int(step["score"][side]) - wild)
		_pitches[1 - side] += int(scene.get("seen", 4))
		var row: Array = _today.get_or_add(step.get("man"), [0, 0, 0])
		var kind: String = step["kind"]
		if not kind in ["bb", "bunt", "fly", ""]:
			row[0] += 1
		if kind in ["1b", "2b", "3b", "hr", "drag"]:
			row[1] += 1
			_hits[side] += 1
			if kind == "hr":
				row[2] += 1
		if kind == "err":
			_errors[1 - side] += 1
		if step["half_over"]:
			if not step["over"] and (side == 1 or (_line[1] as Array).size() < int(step["inning"])):
				_line[1 - side].append(0)
		bug.settled(step, _line)
	_write_board()


func _runs_in(step: Dictionary, runs: int) -> void:
	var row: Array = _line[step["side"]]
	while row.size() < int(step["inning"]):
		row.append(0)
	row[int(step["inning"]) - 1] += runs


func _write_board() -> void:
	for side in 2:
		park.write("name%d" % side, sim.clubs[side].city.to_upper().left(14))
		var sum := 0
		var from := maxi((_line[side] as Array).size() - 9, 0)
		for i in (_line[side] as Array).size():
			sum += _line[side][i]
			park.write("%d-%d" % [side, i - from], str(_line[side][i]))
		for k in 3:
			park.write("rhe%d-%d" % [side, k], str([sum, _hits[side], _errors[side]][k]))


func _end() -> void:
	if _ended:
		return
	_ended = true
	_now = {}
	if game.has("box"):
		# As the books have it, also when the rest was simmed.
		_line = (game["box"]["line"] as Array).duplicate(true)
		_hits.assign(game["box"]["hits"])
	bug.final(sim, _line, _hits, _errors)
	_shot = "wide"
	camera.transform = Transform3D(Basis(), Vector3(-16, 50, -150)).looking_at(Vector3(0, 0, -34))
	camera.fov = 58


## Where the ball is at the moment, from the row it is in.
func _place_ball(plan: PlayPlan, dt: float) -> Vector3:
	var now := plan.ball_at(_clock)
	var at := Vector3.ZERO
	if now.has("at"):
		at = now["at"]
		if now["row"] != _last_row and not _last_row.is_empty() and _last_row.has("by"):
			# Where it would have been a picture ago, had it flown then already: so it leaves the hand as fast as it goes on.
			_ball_off = _last_held - (at - (plan.ball_at(_clock + 0.005).get("at", at) - at) / 0.005 * dt)
			if _ball_off.length() > 1.2:
				_ball_off = Vector3.ZERO
			_ball_since = 0.0
		_ball_since += dt
		at += _ball_off * exp(-_ball_since * 22.0)
	else:
		at = _last_held
	return at


func _show(dt: float, snap := false) -> void:
	if _now.has("break"):
		var share := _clock / float(_now["to"])
		camera.fov = 40
		camera.transform = Transform3D(Basis(), Vector3(lerpf(-22, -8, share), 40, -140)).looking_at(Vector3(0, 7, -20))
		return
	var plan: PlayPlan = _now["plan"]
	var ball := _place_ball(plan, dt)
	var has := plan.ball_at(_clock)
	# Runners first: whoever tags one of them has to know where he is now.
	for key: String in plan.men.keys().filter(func(one: String) -> bool: return one[0] in "RB") + plan.men.keys().filter(func(one: String) -> bool: return not one[0] in "RB"):
		var actor: BallActor = _umpires[int(key[1])] if key.begins_with("U") else _actors[plan.who[key]]
		if key == "B":
			var drop := 0.50 if plan.does in ["contact", "bunt"] else (1.15 if plan.kind == "bb" and _now.has("last") else 99.0)
			if _clock > drop and actor.job == "bat":
				_let_go(actor)
				if _clock - drop > 0.25:
					# The picture starts later than that, so the bat lies near the plate already.
					_loose.transform = Transform3D(Basis.from_euler(Vector3(0, 0.7, PI / 2)), Vector3(1.1 if plan.left else -1.1, 0.035, 1.3))
					_drop_speed = Vector3.ZERO
				actor.wear("run")
		for act in (plan.men[key] as ManTrack).acts:
			if act.has("tags") and absf(_clock - float(act["at"]) - 0.4) < 0.6:
				act["touch"] = (_actors[plan.who[act["tags"]]] as BallActor).touched(actor)
				act["runner"] = _actors[plan.who[act["tags"]]]
		actor.mover.has_ball = has.get("by", "") == key and has["how"] == "hand"
		actor.mover.gloved_ball = has.get("by", "") == key and has["how"] == "glove"
		actor.mover.takes = plan.takes(key, _clock) if actor.mover.gloved_ball else 0.0
		actor.gathers = plan.takes(key, _clock, 0.55) if actor.mover.gloved_ball else 0.0
		actor.show_at(plan.men[key], _clock, dt, ball, snap)
		if key.begins_with("U"):
			# He would stand in the picture from center field.
			# And a base coach would have his head in the one of a batter going round after a home run.
			actor.visible = (_shot != "center" or actor.position.z > -25.0) and (_shot != "hero" or actor.role != "coach") and (_shot != "glove" or actor.position.distance_to(plan.first_spot) > 7.5)
		elif _shot == "center" and actor.position.z < -25.0:
			actor.visible = false
		else:
			actor.visible = not (plan.men[key] as ManTrack).hidden and _clock < (plan.men[key] as ManTrack).gone
			if _shot == "hero" and key != "B" and actor.position.distance_to(camera.position) < 7.0:
				actor.visible = false
	var row: Dictionary = plan.ball_at(_clock)
	if row.has("by"):
		var holder: BallActor = _actors[plan.who[row["by"]]]
		ball = holder.held(row["how"])
		_last_held = ball
		_ball.visible = row["how"] == "glove" or holder.job == "field"
		_ball.lies(holder.holds_by(row["how"]), row["by"] + row["how"], row["how"] == "hand", dt, snap)
	else:
		_ball.visible = true
		# One that lies there he scoops up, which takes longer than one that comes flying in.
		var rolls := 0.13 if row["row"].has("off") else 0.05
		var next := plan.taken_soon(_clock, rolls)
		if not next.is_empty():
			# Off the ground it rolls up on the leather, and into the pocket.
			var taker: BallActor = _actors[plan.who[next["by"]]]
			ball += (taker.held("glove") - plan.ball_at(float(next["at"]) - 0.0001).get("at", taker.held("glove"))).limit_length(0.25) * (1.0 - (float(next["at"]) - _clock) / rolls)
			ball = taker.before_glove(ball, rolls > 0.05)
		elif row["row"].has("off") and _clock - float(row["row"]["at"]) < 0.5:
			# It came off his glove, so it stays in front of the leather.
			ball = (_actors[plan.who[row["row"]["off"]]] as BallActor).before_glove(ball)
		_ball.flies(ball, row["row"], dt)
	_last_row = row["row"]
	_ball.position = ball
	if _loose.visible:
		_drop(dt)
	_film(plan, ball, dt, snap)
	# Never smaller than one can see.
	var pixels := 720.0 / (2.0 * tan(deg_to_rad(camera.fov) / 2.0) * maxf(camera.position.distance_to(ball), 0.1)) * BallFlight.ROUND * 2.0
	_ball.scale = Vector3.ONE * clampf(4.2 / maxf(pixels, 0.1), 1.0, 5.0) if not row.has("by") else Vector3.ONE
	bug.tick(_clock, _now)


## The bat falls where he lets go of it.
var _drop_speed := Vector3.ZERO
var _drop_turn := Vector3.ZERO


func _let_go(actor: BallActor) -> void:
	if not is_instance_valid(actor.figure.bat):
		return
	for old in _loose.get_children():
		old.free()
	var copy := actor.figure.bat.get_child(0).duplicate()
	_loose.add_child(copy)
	_loose.global_transform = actor.figure.bat.global_transform
	_loose.visible = true
	_drop_speed = Vector3(signf(actor.position.x) * 1.0, 0.6, 1.2)
	_drop_turn = Vector3(1.5, 0.8, 2.2)


func _drop(dt: float) -> void:
	var middle := _loose.position + _loose.basis.y * 0.45
	if middle.y > 0.05:
		_drop_speed.y -= 9.81 * dt
		middle += _drop_speed * dt
		var way := _drop_turn.length()
		_loose.basis = (Basis(_drop_turn / way, way * dt) * _loose.basis).orthonormalized()
	else:
		# It comes to lie flat.
		var y := _loose.basis.y
		var flat := Vector3(y.x, 0.0, y.z).normalized()
		var axis := y.cross(flat)
		if axis.length() > 0.01:
			_loose.basis = (Basis(axis.normalized(), minf(y.angle_to(flat), 7.0 * dt)) * _loose.basis).orthonormalized()
		middle.y = maxf(middle.y - dt, 0.035)
	_loose.position = middle - _loose.basis.y * 0.45


# ---------------------------------------------------------------- cameras

## Where the ball goes next: to a glove, or where the play was decided.
func _next_stop(plan: PlayPlan, ball: Vector3) -> Vector3:
	var now: Dictionary = plan.ball_at(_clock)
	if now.has("by"):
		# He is about to throw it.
		var soon: Dictionary = plan.ball_at(_clock + 0.5)
		return soon["at"] if soon.has("at") else ball
	for row: Dictionary in plan.ball:
		if row.has("by") and float(row["at"]) > _clock:
			var last: Dictionary = plan.ball_at(float(row["at"]) - 0.02)
			return last["at"] if last.has("at") else ball
	return plan.ball_at(minf(_clock + 0.8, plan.ends)).get("at", ball)


func _film(plan: PlayPlan, ball: Vector3, dt: float, snap: bool) -> void:
	var shot := ""
	for row: Array in _now["shots"]:
		if _clock >= row[0]:
			shot = row[1]
	var cut := snap or shot != _shot
	_shot = shot
	var batter: BallActor = _actors[plan.who["B"]]
	var side := signf(plan.bat_at.x)
	var from := camera.position
	var to := Vector3.ZERO
	var fov := 20.0
	var quick := 5.0
	match shot:
		"batter":
			from = Vector3(-side * 5.2, 1.45, -4.6)
			to = batter.position + Vector3(0, 1.32, 0)
			fov = 19.0
		"pitcher":
			from = Vector3(6.5, 2.0, 4.5)
			to = PlayPlan.RUBBER + Vector3(0, 1.15, 0.6)
			fov = 7.2
		"bench":
			from = Vector3(-7.5, 1.7, -10.0)
			to = Vector3(0, 1.0, 0.6)
			fov = 15.0
		"center":
			from = Vector3(-20.0, 9.6, -113.0)
			to = Vector3(-0.6, 0.95, -6.0)
			fov = 3.75
		"high":
			from = Vector3(0, 21.0, 37.0)
			# The ball and the place where it comes to somebody, both with some room round them.
			var there := _next_stop(plan, ball)
			to = (ball + there) / 2.0
			var one := (ball - from).normalized()
			var two := (there - from).normalized()
			var up := absf(asin(one.y) - asin(two.y))
			var across := absf(Vector2(one.x, one.z).angle_to(Vector2(two.x, two.z)))
			# The nearer the ball is to him, the nearer the picture.
			var room := lerpf(4.0, 6.5, smoothstep(2.0, 16.0, ball.distance_to(there))) / from.distance_to(to)
			var needs := maxf(up, across / 1.6) + room
			if needs > deg_to_rad(33.0):
				# Too far apart for one picture: it goes with the ball.
				to = from + one.slerp(two, minf(deg_to_rad(13.0) / maxf(one.angle_to(two), 0.01), 1.0)) * from.distance_to(ball)
			fov = clampf(rad_to_deg(needs), 2.9, 33.0)
			quick = 4.2
			if _clock > plan.runner_from:
				to = batter.position + Vector3(0, 1.0, 0)
				fov = 11.0
		"hero":
			from = Vector3(-2.0, 2.6, -21.0)
			to = batter.position + Vector3(0, 1.2, 0)
			fov = clampf(rad_to_deg(2.0 * atan(1.75 / from.distance_to(to))), 5.0, 30.0)
			quick = 9.0
		"first":
			from = Vector3(28.0, 3.0, 2.0)
			to = batter.position + Vector3(0, 1.1, 0)
			fov = 13.0
		"swing":
			from = Vector3(-side * 4.6, 0.95, -2.9)
			to = Vector3(side * 0.35, 1.05, 0.0)
			fov = 34.0
		"glove":
			# Low and beside the man who takes the ball.
			var who: BallActor = _actors[plan.who[plan.first_by]]
			var home := PlayPlan.flat(-plan.first_spot).normalized()
			from = PlayPlan.flat(plan.first_spot) + home * 6.4 + Vector3(-home.z, 0, home.x) * (3.4 if plan.first_spot.x < 0.0 else -3.4) + Vector3(0, 1.5, 0)
			from.y += BallFlight.high(from)
			to = who.position + Vector3(0, 0.85 if plan.first_spot.y < 1.5 else 1.25, 0)
			fov = 27.0
			quick = 7.0
		"close":
			var middle := plan.spot
			middle.y = 0.0
			from = middle + (Vector3(7.5, 0, 5.0) if middle.x < 10 else Vector3(-6.0, 0, 7.5)) + Vector3(0, 1.9, 0)
			if middle.length() > 60.0:
				from = middle * 0.80 + Vector3(0, 2.4, 0)
			to = middle + Vector3(0, 0.95, 0)
			fov = 34.0
	var share := 1.0 if cut else 1.0 - exp(-quick * dt)
	_target = _target.lerp(to, share)
	_wide = lerpf(_wide, fov, 1.0 if cut else 1.0 - exp(-2.6 * dt))
	camera.position = from
	camera.look_at_from_position(from, _target)
	camera.fov = _wide
	# Close pictures have a soft background, like a long lens.
	var lens: CameraAttributesPractical = camera.attributes
	lens.dof_blur_far_enabled = shot in ["batter", "pitcher", "bench", "hero", "first", "glove"]
	lens.dof_blur_far_distance = from.distance_to(_target) + 3.5
	lens.dof_blur_far_transition = 14.0


# ---------------------------------------------------------------- what the viewer can do

func skip_half() -> void:
	var step: Dictionary = _now.get("step", {})
	if step.is_empty():
		return
	_skip_half = int(step["inning"]) * 2 + int(step["side"])
	# What has been asked for already still counts, but isn't shown.
	_drop_scenes()


func _drop_scenes() -> void:
	if not _now.is_empty():
		_finish(_now)
	for scene in _scenes:
		_finish(scene)
	_scenes.clear()
	for made in _made:
		if not _wanted(made["step"]):
			made["plans"] = []
	_now = {"to": 0.0, "from": 0.0, "finished": true, "shots": [], "plan": null, "break": true, "step": _now.get("step", {})}
	_clock = 0.0


## The rest at once. The engine plays it, so it counts as much as what was watched.
func finish_game() -> void:
	while not sim.over:
		sim.step()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	if sim and not sim.over:
		finish_game()
	elif _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
