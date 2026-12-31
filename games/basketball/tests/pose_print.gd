extends SceneTree
## A print of everybody's bones in a live game, to see whether two builds draw exactly the same. See BsePosePrint.
## godot --headless --path . --fixed-fps 60 --script res://tests/pose_print.gd -- [seed] [pictures]


func _init() -> void:
	seed(1)
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, 3)
	var fixture := Fixture.new()
	fixture.home = league.teams[3]
	fixture.away = league.teams[40]
	league.user_team = fixture.home
	for team: Team in [fixture.home, fixture.away]:
		team.set_order()
		team.rotation()
	var view := LiveView.new()
	view.league = league
	view.fixture = fixture
	view.game_seed = int(args[0]) if not args.is_empty() else 5
	root.add_child(view)
	while view._settles > 0 or view._cover:
		await process_frame
	var all: RefCounted = preload("res://bse/tools/bse_pose_print.gd").new()
	for i in int(args[1]) if args.size() > 1 else 1800:
		for id: Variant in view.figures:
			all.follow((view.figures[id] as LiveFigure).skeleton)
		all.next_picture()
		await process_frame
	all.say()
	quit()
