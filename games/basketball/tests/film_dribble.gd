extends SceneTree
## Films one player alone who goes through every dribble move. It isn't a test.
## godot --path . --script res://tests/film_dribble.gd -- <folder or -> <seconds> <pictures a second> [player's place in the five] [behind|front|side] [cross|shots|rim] [close|hands]

const M := LiveDribble.Move
const SHOW: Array = [M.POUND, M.POUND, M.CROSS, M.POUND, M.CROSS, M.POUND, M.BETWEEN, M.BETWEEN, M.POUND, M.BEHIND, M.POUND, M.BEHIND, M.HESI, M.CROSS, M.BETWEEN, M.BEHIND, M.POUND]

## Only crossovers, one after the other and mixed with the plain dribble.
const OVER: Array = [M.POUND, M.CROSS, M.POUND, M.CROSS, M.CROSS, M.HESI, M.CROSS, M.POUND, M.CROSS, M.CROSS, M.CROSS]


## Everybody else watches from the side, and he only dribbles.
class Practice:
	extends LiveMind
	var star: LiveMan
	var spot := Vector2(6.0, 0.0)
	var next := 0
	var list := SHOW
	var was := -1

	var shoots := false
	var drives := false
	var stars: Array = []
	var rests := 0.0
	## Only dunks, one style after the other.
	var dunks: Array = []

	func _dunk_style(man: LiveMan, running: bool, skill: float, over: float) -> String:
		if dunks.is_empty():
			return super(man, running, skill, over)
		return dunks[(next - 1) % dunks.size()]

	func think() -> void:
		game.shot_clock = 30.0
		if shoots:
			_shots()
			return
		if drives:
			_drives()
			return
		var k := 0
		for man in game.men:
			if man == star:
				continue
			man.goes[0] = null
			man.goes[1] = null
			man.head_for(Vector2(1.0 + k * 1.2, -8.6), 0.9)
			man.look = Vector2(0, 1)
			k += 1
		if game.holder != star:
			return
		game.start_dribble()
		star.look = Vector2(1, 0)
		star.want = game.handle.sway(star) * 0.8 + (spot - star.at) * 1.2
		if not star.plan.has("moves"):
			star.plan["moves"] = [list[next % list.size()]]
			next += 1
		_follow_ball(star)


	## One after the other goes to the rim from the same place, all alone.
	func _drives() -> void:
		for man in game.men:
			if man != star:
				man.head_for(Vector2(1.0 + game.men.find(man) * 1.2, -8.6), 0.9)
				man.look = Vector2(0, 1)
		if star.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK]:
			rests = 0.0
			return
		if game.holder == star:
			game.start_dribble()
			if star.job != "drive":
				star.job = "drive"
				star.job_until = game.time + 9.0
				star.plan["bend"] = 1.0 if next % 2 == 0 else -1.0
			_drive(star, game.hoop(star.side), star.at.distance_to(game.hoop(star.side)))
			_follow_ball(star)
			return
		rests += LiveGame.STEP
		if rests > (0.7 if dunks.is_empty() else 0.15):
			next += 1
			star.at = Vector2(1.0, -8.6)
			star = stars[next % stars.size()]
			star.stop()
			star.at = spot
			star.face = Vector2(signf(game.hoop(star.side).x), 0)
			star.speed = star.face * 4.5
			star.job = ""
			rests = 0.0
			game.phase = LiveGame.Phase.LIVE
			game.flight = {}
			game.inbound = null
			game.holder = star
			game.dribbling = false
			game.bouncing = false
			game.may_dribble = true
			game.ball.speed = Vector3.ZERO
			game.ball.at = star.from_him(0.35, 0.1, 1.1)
			star.hands[0] = game.ball.at
			star.hands[1] = game.ball.at


	## One after the other shoots from the same place, each in his own way.
	func _shots() -> void:
		for man in game.men:
			if man != star:
				man.head_for(Vector2(1.0 + game.men.find(man) * 1.2, -8.6), 0.9)
				man.look = Vector2(0, 1)
		star.look = game.hoop(star.side) - star.at
		if star.act == LiveMan.Do.SHOOT:
			return
		star.want = (spot - star.at) * 2.0
		if game.holder == star and star.speed.length() < 0.3:
			rests += LiveGame.STEP
			if rests > 0.5:
				_try_shot(star, 0.0)
		elif game.holder != star and (star.since > 1.6 or game.holder != null):
			next += 1
			star.at = Vector2(1.0, -8.6)
			star = stars[next % stars.size()]
			star.stop()
			star.at = spot
			star.speed = Vector2.ZERO
			rests = 0.0
			game.phase = LiveGame.Phase.LIVE
			game.flight = {}
			game.inbound = null
			game.holder = star
			game.dribbling = false
			game.bouncing = false
			game.ball.speed = Vector3.ZERO
			game.ball.at = star.from_him(0.35, 0.0, 1.2)
			# He already faces the basket and has both hands on it.
			star.face = star.look.normalized()
			star.hands[0] = game.ball.at
			star.hands[1] = game.ball.at


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	league.user_team = league.teams[3]
	var fixture := Fixture.new()
	fixture.home = league.teams[3]
	fixture.away = league.teams[40]
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = 5
	root.add_child(view)
	view.set_process(false)
	var game := view.sim
	while game.phase != LiveGame.Phase.LIVE or game.holder == null or game.time < 4.0:
		game.step()
	var star: LiveMan = game.fives[0][int(args[3]) if args.size() > 3 else 0]
	star.player.ratings["ball_handle"] = 92.0
	var mind := Practice.new(game)
	mind.star = star
	if args.size() > 5 and args[5] == "cross":
		mind.list = OVER
	if args.size() > 5 and args[5] == "shots":
		mind.shoots = true
		mind.stars = game.fives[0]
		mind.spot = Vector2(game.hoop(0).x - signf(game.hoop(0).x) * 6.9, 0.0)
	if args.size() > 5 and args[5] == "rim":
		mind.drives = true
		mind.stars = game.fives[0]
		mind.spot = Vector2(game.hoop(0).x - signf(game.hoop(0).x) * 6.5, 1.5)
		mind.rests = 0.7
	if args.size() > 5 and args[5].begins_with("dunks"):
		mind.drives = true
		mind.stars = game.fives[0].slice(1, 4)
		mind.spot = Vector2(game.hoop(0).x - signf(game.hoop(0).x) * 6.5, 1.5)
		mind.rests = 0.7
		mind.dunks = Array(args[5].split("=")[1].split(",")) if "=" in args[5] else ["one", "two", "tomahawk", "windmill", "reverse"]
		for man: LiveMan in mind.stars:
			man.player.ratings["driving_dunk"] = 95.0
			man.player.ratings["standing_dunk"] = 90.0
			man.leap = maxf(man.leap, 0.98)
	game.mind = mind
	game.inbound = null
	game.holder = star if not mind.drives else null
	game.dribbling = false
	game.bouncing = false
	game.may_dribble = true
	game.flight = {}
	star.at = mind.spot
	star.speed = Vector2.ZERO
	star.stop()
	game.ball.at = star.from_him(0.3, 0.3, 1.0)
	for i in 60:
		game.step()
	view._after = LiveFrame.take(game)
	view._before = view._after
	view.set_process(true)
	while view._settles > 0 or view._cover:
		await process_frame
	view._hud.hide()
	var lens := Camera3D.new()
	var eye := star.at
	lens.fov = 30.0
	root.add_child(lens)
	lens.current = true
	var from: Vector3 = {"behind": Vector3(-5.2, 2.0, 0.9), "front": Vector3(5.0, 1.6, 1.4), "side": Vector3(0.6, 1.5, 5.2)}[args[4] if args.size() > 4 else "behind"]
	print("starts at %.2f s" % (Engine.get_process_frames() / 60.0))
	var close := args.size() > 6 and args[6] == "close"
	var hands := args.size() > 6 and args[6] == "hands"
	if close or hands:
		lens.fov = 13.0 if close else 8.0
	var every := int(round(60.0 / float(args[2])))
	var was: LiveMan = mind.star
	var act := LiveMan.Do.NOTHING
	for i in int(float(args[1]) * 60.0):
		await process_frame
		if mind.star.act != act:
			act = mind.star.act
			if act == LiveMan.Do.DUNK:
				print("jumps %.2f %s" % [i / 60.0, mind.star.plan["style"]])
		if mind.star != was:
			was = mind.star
			(view.figures[was.player.id] as LiveFigure).jump_to(view._after.men[was.player.id])
		eye = eye.lerp(view._after.men[star.player.id].at as Vector2, 0.06) if not mind.shoots else mind.spot
		if mind.drives:
			eye = view._after.men[mind.star.player.id].at
		if not mind.dunks.is_empty():
			# The camera stays at the basket, with the floor and the top of the board in the picture.
			var goal := game.hoop(0)
			var turned: Vector3 = {"side": Vector3(-1.0, 1.9, 8.4), "behind": Vector3(-8.2, 2.2, 2.4), "front": Vector3(-4.6, 2.6, -6.6)}[args[4]]
			lens.fov = 28.0 if close else 36.0
			var way := signf(goal.x)
			var mid := Vector2(clampf(eye.x, minf(goal.x - way * 0.4, goal.x - way * 3.0), maxf(goal.x - way * 0.4, goal.x - way * 3.0)), eye.y * 0.5)
			var spot := Vector3(mid.x, 2.15, mid.y)
			lens.look_at_from_position(Vector3(goal.x + turned.x * way, turned.y, turned.z), spot)
			if args[0] != "-" and i % every == 0:
				root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [args[0], i / every], 0.9)
			continue
		var at := eye
		lens.look_at_from_position(Vector3(at.x, 0, at.y) + from * (1.15 if mind.drives else (1.25 if mind.shoots else 1.0)), Vector3(at.x, 1.45 if mind.shoots else (1.65 if mind.drives else 0.95), at.y) + (Vector3(0, 0.15, 0) if close else (Vector3(0.1, 1.05, 0) if hands else Vector3.ZERO)))
		if args[0] != "-" and i % every == 0:
			root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [args[0], i / every], 0.9)
	quit()
