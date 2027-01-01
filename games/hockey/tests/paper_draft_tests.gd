extends "res://tests/test_base.gd"
## Checks the newspaper's big board and mock draft through a whole year:
##   godot --headless --path . --script res://tests/paper_draft_tests.gd [-- season or summer]


func _initialize() -> void:
	var only := "".join(OS.get_cmdline_user_args())
	if only != "summer":
		_season()
	if only != "season":
		_summer()
	_finish()


func _start() -> League:
	var league := _new_league(3)
	league.user_team = league.teams[4]
	Owner.set_goal(league)
	return league


func _season() -> void:
	var league := _start()
	_look(league, "on opening day")
	var week := DraftDesk.board(league).slice(0, 32)
	_check(week.all(func(row: Dictionary) -> bool: return row["move"] == 0), "nobody has moved before the first week")
	SeasonCycle.let_assistant_handle(league)
	if league.phase == League.PRESEASON:
		SeasonCycle.advance(league)
	league.sim_until(league.day + 75)
	_look(league, "in the season")
	var board := DraftDesk.board(league)
	_check(board.slice(0, 32).any(func(row: Dictionary) -> bool: return row["move"] != 0), "somebody moved this week")
	_check(board.slice(0, 32).all(func(row: Dictionary) -> bool: return absi(row["move"]) <= 12), "and nobody jumped wildly")
	# The same league without the pages plays the same games.
	var copy := _copy(league)
	for i in 5:
		league.sim_until(league.day + 1)
		DraftDesk.words(league, true, DraftDesk.board(league), DraftDesk.mock(league, DraftDesk.board(league)))
	copy.sim_until(copy.day + 5)
	_check(league.standings().map(func(team: Team) -> String: return team.record_text()) == copy.standings().map(func(team: Team) -> String: return team.record_text()), "looking at the pages changes no result")
	# Who can really become how good may not matter: only what people believe.
	var before := DraftDesk.board(league).map(func(row: Dictionary) -> int: return row["who"])
	for player in league.draft.prospects:
		var seen := player.scouted_potential()
		player.potential = clampi(player.potential + (player.id % 7) - 3, player.overall(), 99)
		player.scout_error = seen - player.potential
	_check(DraftDesk.board(league).map(func(row: Dictionary) -> int: return row["who"]) == before, "the board follows what people believe, not the truth")


func _summer() -> void:
	var league := _start()
	_play_until(league, league.year, League.DRAFT)
	_look(league, "on draft day")
	_check(DraftDesk.mock(league, DraftDesk.board(league)).map(func(row: Dictionary) -> Team: return row["team"]) == DraftDesk.first_round(league).map(func(pick: DraftPick) -> Team: return pick.owner), "the mock draft uses the real order")
	league.draft.run(league, true, 5)
	_look(league, "after five picks")
	var made := DraftDesk.mock(league, DraftDesk.board(league)).filter(func(row: Dictionary) -> bool: return row["made"])
	_check(made.size() == 5 and made[0]["name"] == league.draft.chosen[0]["name"], "the picks that were made are shown as made")
	league.draft.run(league, true)
	_look(league, "after the draft")
	_play_until(league, league.year + 1, League.PRESEASON)
	_look(league, "the next year")


func _look(league: League, when: String) -> void:
	var start := Time.get_ticks_usec()
	var board := DraftDesk.board(league)
	var mock := DraftDesk.mock(league, board)
	var took := (Time.get_ticks_usec() - start) / 1000.0
	_check(mock.size() == league.teams.size(), "%s everybody picks once (%d picks)" % [when, mock.size()])
	var names := {}
	for row in mock:
		names[row["player"]] = true
	_check(names.size() == mock.size(), "and no player twice")
	_check(took < 150.0, "in %.1f ms" % took)
	for is_mock: bool in [false, true]:
		var words := DraftDesk.words(league, is_mock, board, mock)
		print("      ", words["headline"], " | ", words["subhead"])
		for paragraph: String in words["paragraphs"]:
			print("        ", paragraph)
		var all := " ".join([words["headline"], words["subhead"]] + words["paragraphs"])
		_check(not all.contains("%") and not all.contains("  ") and not all.contains("null"), "the words are whole")
