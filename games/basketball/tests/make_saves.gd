extends SceneTree
## Plays through a season and saves the league on the way, for the picture script and for trying things out. It isn't a test.
## godot --headless --path . --script res://tests/make_saves.gd -- <folder> [team id] [seed]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := LeagueLoader.new().load_league(LeagueLoader.DEFAULT_PACK, int(args[2]) if args.size() > 2 else 5)
	league.take_over(league.team_by_id(args[1]) if args.size() > 1 and args[1] != "" else league.teams[3])
	var clock := Time.get_ticks_msec()
	var keep := func(name: String) -> void:
		league.save(str(args[0]).path_join(name + ".json"))
		print("%s: day %d, %.1f s, news %d, save %d KB" % [name, league.day, (Time.get_ticks_msec() - clock) / 1000.0, league.news.size(), FileAccess.get_file_as_bytes(str(args[0]).path_join(name + ".json")).size() / 1024])
	Recruiting.fill_board(league)
	keep.call("preseason")
	league.start_season()
	while league.day < 60:
		league.advance()
	keep.call("season")
	while league.phase == League.SEASON:
		league.advance()
	for i in 2:
		league.advance()
	keep.call("conference")
	while league.phase != League.PLAYOFFS:
		league.advance()
	var may_9 := league.day_of("05-09")
	while league.day <= may_9 and league.phase == League.PLAYOFFS:
		league.advance()
	keep.call("playoffs")
	while league.phase == League.PLAYOFFS:
		league.advance()
	keep.call("leaving")
	while league.phase == League.LEAVING:
		league.advance()
	keep.call("portal")
	while league.phase == League.PORTAL:
		league.advance()
	keep.call("next")
	for fixture in league.fixtures:
		if fixture.event != "":
			print(fixture.event)
	quit()
