class_name GridWatch
extends Node3D
## A football game to watch. GridDirector plays it on behind the scenes, always a snap or two ahead, and here every play is shown from
## what was kept of it: how they line up, the play, how they come down from it, and the big ones once more from another side.

signal over

const PACES: Array[String] = ["Every play", "Key plays", "Big plays"]
const VIEWS: Array[String] = ["Behind", "Sideline", "High", "Close"]
## Seconds they stand before the snap.
const BEFORE := 2.4
## The moment of the film, in seconds, at which everybody stands still and the ball has not moved yet.
const SET := 0.86
const SEES_OUT := 3.2

var world: World
var game: Dictionary
var play: GridGame
var director: GridDirector
var bug: GridBug
var pace := 0
var view := 0
var speed := 1.0
var paused := false
var ready_to_show := false
var loading := 0.0
var camera := Camera3D.new()
var crew: GridCrew
var stadium: GridStadium
## What is on: { told, kind "play", "replay", "referee" or "card", at, ends }. at is in seconds of the film.
var now := {}
var _next: Array[Dictionary] = []
var _wait := 0.0
var _look := Vector3(1, 1, 0)
var _near := 0.0
## The camera man on the field brings his own lamp, or a face under a cap is black.
var _lamp := SpotLight3D.new()
var _ended := false
## Who goes towards the board in the first quarter.
var _way := 1


static func make(w: World, its_game: Dictionary) -> GridWatch:
	var made := GridWatch.new()
	made.world = w
	made.game = its_game
	return made


func _ready() -> void:
	# Made first: leaving while the stadium still loads plays the whole game by the odds.
	var begins := {}
	for club: Club in [game["away"], game["home"]]:
		for man: Man in club.men:
			begins[man] = man.raw.duplicate()
	begins.merge(world.live.get("before", {}), true)
	play = GridGame.new(world, game, true)
	director = GridDirector.new(play)
	director.begins = begins
	director.wanted = _wanted
	add_child(camera)
	camera.near = 0.1
	camera.far = 1500.0
	camera.current = true
	_lamp.spot_range = 14.0
	_lamp.spot_angle = 24.0
	_lamp.spot_attenuation = 0.6
	_lamp.light_energy = 2.2
	_lamp.visible = false
	camera.add_child(_lamp)
	bug = GridBug.new()
	bug.watch = self
	var over_it := CanvasLayer.new()
	over_it.layer = 5
	add_child(over_it)
	over_it.add_child(bug)
	bug.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load()


func _load() -> void:
	for k in 2:
		await get_tree().process_frame
	director.go_on()
	stadium = GridStadium.new(game["home"], game["away"])
	add_child(stadium)
	loading = 0.12
	await get_tree().process_frame
	await stadium.paint_it()
	crew = GridCrew.new(game["away"], game["home"])
	add_child(crew)
	await crew.bench(stadium)
	loading = 0.25
	for k in GridCrew.OFFICIALS:
		crew.prepare_official(k)
		await get_tree().process_frame
	var all: Array = []
	for side in 2:
		for row: Array in [["LT", 1], ["LG", 1], ["C", 1], ["RG", 1], ["RT", 1], ["TE", 1], ["QB", 1], ["HB", 2], ["WR", 3], ["LE", 1], ["DT", 2], ["RE", 1], ["MLB", 1], ["LOLB", 1], ["ROLB", 1], ["CB", 2], ["SS", 1], ["FS", 1]]:
			for man: Man in (play.men[side][row[0]] as Array).slice(0, row[1]):
				all.append([man, side, row[0]])
	# Who only comes on for kicks.
	for side in 2:
		for what: String in ["goal", "punt"]:
			var ours: Dictionary = play.men[side]
			var foot: Man = play.kicker(side) if what == "goal" or ours["P"].is_empty() else ours["P"][0]
			var on := GridKick.units(ours, play.men[1 - side], what, foot)
			for i in on.size():
				if not all.any(func(row: Array) -> bool: return row[0] == on[i]):
					all.append([on[i], side if i < 11 else 1 - side, GridKick.PLACES[what][i]])
	for k in all.size():
		crew.prepare(all[k][0], all[k][1], all[k][2])
		loading = 0.25 + 0.6 * k / all.size()
		director.go_on()
		await get_tree().process_frame
	bug.set_up(play.clubs)
	loading = 0.9
	while now.is_empty() and not _ended:
		_go_to_next()
		director.go_on()
		await get_tree().process_frame
	# Drawn a few times before anybody looks, so that nothing stutters later.
	for k in 4:
		await get_tree().process_frame
	loading = 1.0
	ready_to_show = true
	bug.queue_redraw()


## Which plays get a picture at this pace.
func _wanted(its: Dictionary, odds: Dictionary) -> bool:
	match its["what"]:
		"goal": return true
		"flag": return pace == 0 or pace == 1 and int(its["quarter"]) >= 3 and absi(its["behind"]) <= 8 and float(its["clock"]) < 240.0
		"punt", "extra": return pace == 0
	var big: bool = odds["lost"] or odds["gain"] >= 100 - int(its["spot"]) or odds["gain"] >= (30 if its["run"] else 35)
	var late: bool = its["quarter"] >= 3 and absi(its["behind"]) <= 8 and float(its["clock"]) < 240.0
	match pace:
		0: return true
		1: return big or late or its["down"] >= 3 or int(its["spot"]) >= 80 or odds["gain"] >= 18
	return big or late and its["down"] >= 3


func _process(delta: float) -> void:
	if not now.is_empty() and not _ended:
		if not paused:
			director.go_on()
		_show(0.0 if paused else delta * speed)
	if ready_to_show and not paused and not _ended:
		now["at"] += delta * speed * float(now.get("slow", 1.0))
		if now["at"] >= now["ends"]:
			_go_to_next()


## The next picture, if there is one. Until then the one on the screen stays: they go on walking back.
func _go_to_next() -> void:
	if _next.is_empty():
		var told := director.take()
		if told.is_empty():
			if play.over and not director.busy() and director.ready.is_empty():
				_end()
			elif ready_to_show:
				_bridge()
			return
		_plan(told)
		if _next.is_empty():
			return
	_wait = 0.0
	now = _next.pop_front()
	_begin()


## The next play isn't ready yet: nobody is left standing like a statue, the picture goes to the whole stadium.
func _bridge() -> void:
	_wait += get_process_delta_time()
	if _wait < 0.5 or now["kind"] == "card" and now.get("waits", false):
		return
	now = {"told": now["told"], "kind": "card", "waits": true, "at": 0.0, "ends": 0.7}
	bug.begin(now)


## What there is to see of a snap.
func _plan(told: Dictionary) -> void:
	bug.passes(told)
	var its: Dictionary = told["now"]
	if told["play"] is GridKick:
		_plan_kick(told, told["play"], its)
	elif told["play"]:
		var shown: GridPlay = told["play"]
		var whistle := shown.over + 1.0
		_next.append({"told": told, "kind": "play", "at": SET, "pre": BEFORE, "ends": whistle + SEES_OUT, "whistle": whistle})
		_plan_flag(told, shown)
		var end: Dictionary = told["end"]
		if told.get("flag", {}).get("voids", false):
			# It never was: nobody sees it again.
			pass
		elif told["points"] >= 6 or end["lost"] or end["gain"] >= 20 or end["how"] == "sack" and its["down"] >= 3:
			_next.append({"told": told, "kind": "replay", "at": maxf(whistle - 3.6, 1.0), "ends": whistle + 0.7, "whistle": whistle, "slow": 0.5, "side": 1.0 if shown.ball.at.z < 0.0 else -1.0})
	if told.has("kick"):
		_plan_kick(told, told["kick"], told["its"])
	elif its["what"] in ["goal", "punt"] and told["play"] == null or told["points"] >= 6 or told["safety"]:
		_next.append({"told": told, "kind": "card", "at": 0.0, "ends": 3.0})


## The referee, who shows everybody what it was.
func _plan_flag(told: Dictionary, film: GridPlay) -> void:
	if film.flag.is_empty():
		return
	var at := film.over + 1.0 + GridPlay.SIGNALS_AT
	_next.append({"told": told, "film": film, "its": told["now"], "kind": "referee", "at": at, "ends": at + GridSignals.LONG, "whistle": film.over + 1.0})


## A kick, and once more from behind the posts when it was a long one or went wrong.
func _plan_kick(told: Dictionary, kick: GridKick, its: Dictionary) -> void:
	var whistle := kick.over + 1.0
	_next.append({"told": told, "film": kick, "its": its, "kind": "play", "at": 0.0, "pre": BEFORE, "ends": whistle + SEES_OUT, "whistle": whistle})
	_plan_flag(told, kick)
	if kick.kicks == "goal" and (not kick.good or int(its["far"]) >= 45):
		_next.append({"told": told, "film": kick, "its": its, "kind": "replay", "at": maxf(kick.kicked + 0.35, 0.0), "ends": whistle + 0.5, "whistle": whistle, "slow": 0.5, "side": 1.0})


func _begin() -> void:
	_lamp.visible = now["kind"] == "referee"
	var told: Dictionary = now["told"]
	var its: Dictionary = now.get("its", told["now"])
	var quarter: int = its["quarter"]
	# They change ends after every quarter.
	var way := (1 if int(its["side"]) == 0 else -1) * (1 if quarter % 2 == 0 else -1) * _way
	if now["kind"] in ["play", "replay", "referee"]:
		stadium.put_under(its["spot"], way)
		crew.bring(now.get("film", told["play"]), its["side"])
		_near = 0.0
		_look = Vector3(1, 1, 0) if now["kind"] == "play" else crew.ball.position
		crew.show_at(now["at"], 1.0)
	bug.begin(now)
	stadium.write_board({"home": bug.score[1], "away": bug.score[0], "down": bug.down_words(its), "clock": "%s  %s" % [bug.quarter_words(its), bug.clock_words(its["clock"])], "spot": "BALL ON %d" % (int(its["spot"]) if its["spot"] <= 50 else 100 - int(its["spot"]))})


func _show(delta: float) -> void:
	var at: float = now["at"]
	if now["kind"] == "card":
		_pan(delta, at)
		bug.tick(now, delta)
		return
	if now.has("pre") and float(now["pre"]) > 0.0:
		# Set means set: they only breathe until the ball is snapped. Before this moment of the film they still sort their feet.
		now["pre"] -= delta
		at = SET - 0.05 * (1.0 - cos(maxf(float(now["pre"]), 0.0) * TAU / 3.2))
		now["at"] = SET
	crew.show_at(at, delta * float(now.get("slow", 1.0)))
	bug.tick(now, delta)
	_film(delta)


func _film(delta: float) -> void:
	if now["kind"] == "referee":
		# From the front, at the height of his chest, a little closer all the time.
		var man := crew.snap.official
		var near := smoothstep(0.0, GridSignals.LONG, float(now["ends"]) - float(now["at"]))
		var spot := Vector3(man.hips().x, 0, man.hips().z)
		camera.fov = 30.0
		camera.position = spot + Vector3(0.5, 1.45, 4.5 + 0.7 * near)
		camera.look_at(spot + Vector3(0, 1.10, 0))
		return
	if crew.snap is GridKick:
		_film_kick(crew.snap, delta)
		return
	var shown := crew.snap
	var to := crew.ball.position
	to.y = 0.9 + maxf(to.y - 3.0, 0.0) * 0.5
	# A pass that fell to the ground is over: nobody looks where it rolls.
	if float(now["at"]) < float(now["whistle"]) or shown.ball.holder:
		_look = _look.lerp(to, 1.0 - exp(-delta * 4.5))
	var which: String = ["behind", "side", "high", "close"][view] if now["kind"] == "play" else "replay"
	match which:
		"behind":
			_near = lerpf(_near, 1.0 if shown.ball.holder and shown.time > 1.0 or shown.over >= 0.0 else 0.0, 1.0 - exp(-delta * 1.1))
			camera.fov = 38.0
			camera.position = _look + Vector3(lerpf(-16.0, -8.5, _near), lerpf(7.0, 3.6, _near), 0.01)
			# Once he is down he stays in the middle of the picture, with room for those who get there late.
			var ended := smoothstep(0.0, 1.0, float(now["at"]) - shown.over) if shown.over >= 0.0 else 0.0
			camera.position.x -= 1.5 * ended
			camera.look_at(_look + Vector3(3.0 - 2.4 * ended, -0.25 * ended, 0))
		"side":
			camera.fov = 24.0
			camera.position = Vector3(_look.x * 0.8 - 1.0, 15.0, 37.0)
			camera.look_at(Vector3(_look.x, 0.8, _look.z * 0.5))
		"close":
			# Near enough to see faces and hands; before the throw far enough back for the whole line.
			_near = lerpf(_near, 1.0 if shown.ball.holder and shown.time > 2.6 or shown.ball.holder and shown.thrown or shown.over >= 0.0 else 0.0, 1.0 - exp(-delta * 1.6))
			camera.fov = 30.0
			camera.position = _look + Vector3(lerpf(-12.5, -8.5, _near), lerpf(4.6, 2.9, _near), lerpf(2.5, 3.5, _near))
			camera.look_at(_look + Vector3(lerpf(2.5, 0.8, _near), 0.1, 0))
		"high":
			camera.fov = 40.0
			camera.position = Vector3(_look.x - 24.0, 17.0, _look.z * 0.5)
			camera.look_at(_look + Vector3(5.0, 0, 0))
		"replay":
			var side: float = now["side"]
			camera.fov = 30.0
			camera.position = Vector3(_look.x + 4.5, 2.2, _look.z + 9.5 * side)
			camera.look_at(_look + Vector3(0, 0.15, 0))


## Kicks are seen from behind the kicker, so that one sees whether it is straight. A punt is followed through the air to whoever waits.
func _film_kick(kick: GridKick, delta: float) -> void:
	var spot := crew.ball.position
	var posts := Vector3(kick.line_of_posts(), 4.5, 0)
	if kick.kicks == "goal":
		if now["kind"] == "replay":
			camera.fov = 32.0
			camera.position = Vector3(posts.x + 13.0, 6.5, 3.0)
			camera.look_at(Vector3(posts.x - 22.0, 5.0, 0))
			return
		match VIEWS[view]:
			"Sideline":
				_look = _look.lerp(Vector3(spot.x, 1.0 + spot.y * 0.35, 0), 1.0 - exp(-delta * 5.0))
				camera.fov = 30.0
				camera.position = Vector3(_look.x * 0.85 - 2.0, 11.0, 36.0)
				camera.look_at(_look)
			"High":
				camera.fov = 36.0
				camera.position = Vector3(posts.x + 17.0, 11.0, 5.0)
				camera.look_at(Vector3(lerpf(posts.x - 30.0, posts.x - 12.0, clampf((spot.x + 7.0) / posts.x, 0.0, 1.0)), 2.0 + minf(spot.y, 9.0) * 0.5, 0))
			_:
				# Goes along behind it a little, and looks up with it.
				var far := clampf((spot.x + 7.0) / (posts.x + 7.0), 0.0, 1.0)
				_look = _look.lerp(Vector3(lerpf(4.0, posts.x, minf(far * 1.6, 1.0)), lerpf(1.2, 5.0, minf(far * 1.6, 1.0)), 0), 1.0 - exp(-delta * 3.0))
				camera.fov = lerpf(36.0, 26.0, smoothstep(0.1, 1.0, far))
				camera.position = Vector3(-21.0 + 6.0 * far, 5.2, -1.2)
				camera.look_at(_look)
		return
	var flies := kick.kicked >= 0.0 and kick.time >= kick.kicked and kick.ball.holder == null
	var to := Vector3(spot.x, 0.9 + maxf(spot.y - 3.0, 0.0) * 0.42, spot.z)
	if kick.kicked < 0.0 or kick.time < kick.kicked:
		to.x += 4.0
	elif flies:
		to.x += 5.0
	_look = _look.lerp(to, 1.0 - exp(-delta * 4.0))
	_near = lerpf(_near, 1.0 if kick.kicked >= 0.0 and not flies and kick.time > kick.kicked else 0.0, 1.0 - exp(-delta * 1.2))
	match VIEWS[view]:
		"Sideline":
			camera.fov = 30.0
			camera.position = Vector3(_look.x * 0.85 - 1.0, 15.0, 37.0)
			camera.look_at(Vector3(_look.x, _look.y, _look.z * 0.5))
		"High":
			camera.fov = 42.0
			camera.position = Vector3(_look.x - 26.0, 17.0, _look.z * 0.5)
			camera.look_at(_look + Vector3(5.0, 0, 0))
		_:
			camera.fov = 38.0
			camera.position = _look + Vector3(lerpf(-17.0, -11.0, _near), lerpf(6.0, 4.4, _near), 0.01)
			camera.look_at(_look + Vector3(3.0, 0, 0))


## Between plays: along the stand, with the field below.
func _pan(_delta: float, at: float) -> void:
	for man in crew.men:
		if man:
			man.visible = false
	crew.ball.visible = false
	stadium.put_under(50.0, 1)
	var turn := 0.5 + at * 0.05
	camera.fov = 50.0
	camera.position = Vector3(cos(turn) * -62.0, 21.0, sin(turn) * 44.0)
	camera.look_at(Vector3(20.0, 2.0, -6.0))


func _end() -> void:
	if _ended:
		return
	_ended = true
	_pan(0.0, 0.0)
	bug.final()


## The rest is played by the odds.
func finish_game() -> void:
	_next.clear()
	director.finish()


## To the next time somebody else has the ball.
func skip_drive() -> void:
	director.skips = play.side
	_next.clear()
	now["at"] = now["ends"]


func _exit_tree() -> void:
	director.finish()
