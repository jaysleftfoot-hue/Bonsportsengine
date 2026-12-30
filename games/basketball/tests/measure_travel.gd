extends SceneTree
## Watches the feet of whoever holds the ball in a live game and counts steps by the college rule. It isn't a test.
## The first foot on the floor after he has the ball is his pivot. It may come up before a pass or a shot, but not down again, and not
## come up before a dribble. A foot that slides counts too.
## godot --headless --path . --fixed-fps 60 --script res://tests/measure_travel.gd -- [seconds] [home] [away] [seed]

var view: LiveView
var holds := {}
var wrong := {}
var shown := 0
var _man: LiveMan
var _pivot := -1
var _free := false
var _lifted := false
var _downs := 0
var _was := [true, true]
var _place := [Vector2.ZERO, Vector2.ZERO]
var _slid := 0.0
var _why := ""
var _since := 0.0
var _fast := 0.0
var _kind := ""


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[int(args[1]) if args.size() > 1 else 3]
	fixture.away = league.teams[int(args[2]) if args.size() > 2 else 40]
	league.user_team = fixture.home
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	view = LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = int(args[3]) if args.size() > 3 else 5
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	for i in int(float(args[0]) * 60.0) if args.size() > 0 else 3600:
		await process_frame
		_look()
	var all := 0
	var bad := 0
	for kind: String in holds:
		all += holds[kind]
	for kind: String in wrong:
		bad += wrong[kind]
	print("%d holds, %d travels (%.0f%%)" % [all, bad, 100.0 * bad / maxi(all, 1)])
	print("holds ", holds)
	print("travels ", wrong)
	print("called ", view.sim.get("travels"))
	quit()


func _look() -> void:
	var game := view.sim
	var pose: LiveFrame.Pose
	var man: LiveMan
	for one: LiveMan in game.men:
		var figure: LiveFigure = view.figures.get(one.player.id)
		if figure and figure.pose and figure.visible and figure.pose.has_ball and not figure.pose.dribbles:
			man = one
			pose = figure.pose
	if game.phase != LiveGame.Phase.LIVE or (man and man == game.inbound):
		_man = null
		return
	if man != _man:
		if _man:
			_ends()
		_man = man
		if man:
			var figure: LiveFigure = view.figures[man.player.id]
			_pivot = -1
			_free = false
			_lifted = false
			_downs = 0
			_slid = 0.0
			_why = ""
			_since = game.time
			_fast = figure.speed_now.length() if "speed_now" in figure else man.speed.length()
			for i in 2:
				_was[i] = figure.feet[i].is_down
				_place[i] = figure.feet[i].at
			if _was[0] != _was[1]:
				_pivot = 0 if _was[0] else 1
			elif _was[0]:
				_free = true
	if not man:
		return
	var figure: LiveFigure = view.figures[man.player.id]
	_kind = LiveMan.Do.keys()[pose.act] if pose.act != LiveMan.Do.NOTHING else _kind
	var landed := 0
	for i in 2:
		var foot := figure.feet[i]
		if foot.is_down and _was[i]:
			var gap: float = foot.at.distance_to(_place[i])
			if i == _pivot:
				_slid += gap
		if _was[i] and not foot.is_down:
			if _free:
				_free = false
				_pivot = 1 - i
			elif i == _pivot:
				_lifted = true
		if foot.is_down and not _was[i]:
			landed += 1
			_downs += 1
			if _pivot < 0 and not _free:
				_pivot = i
			elif i == _pivot and _lifted and _why == "":
				_why = "pivot came down again"
			elif _lifted and _why == "" and _downs > 2:
				_why = "third step"
		_was[i] = foot.is_down
		_place[i] = foot.at
	if landed == 2 and _downs == 2:
		_free = true


func _ends() -> void:
	var game := view.sim
	if _kind == "":
		_kind = "dribble" if game.dribbling else "other"
	holds[_kind] = holds.get(_kind, 0) + 1
	if _kind == "dribble" and _lifted and _why == "":
		_why = "pivot up before the dribble"
	if _why == "" and _slid > 0.20:
		_why = "slides"
	if _why != "":
		var name := _kind + ": " + _why
		wrong[name] = wrong.get(name, 0) + 1
		if shown < 25:
			shown += 1
			print("%.1f %s %s, %d down, slid %.2f, %.2f s, %.1f m/s" % [_since, _man.player.short_name(), name, _downs, _slid, game.time - _since, _fast])
	_kind = ""
