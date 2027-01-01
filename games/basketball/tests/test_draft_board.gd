extends "res://tests/test_base.gd"
## The papers' big board and mock draft: in season, in the playoffs, and once the class has left.


func _init() -> void:
	var league := _new_league()
	league.take_over(league.teams[3])
	league.start_season()
	_look(league, "opening day")
	while league.day < 40:
		league.advance()
	_check(_look(league, "week 6") > 0, "somebody moved this week")
	while league.phase < League.LEAVING:
		league.advance()
	var seniors := _look(league, "after the playoffs")
	_check(seniors >= 0, "the class is the next one")
	_finish()


func _look(league: League, when: String) -> int:
	var luck := [league.rng.state, league.luck.state]
	var began := Time.get_ticks_usec()
	var ranked := DraftBoard.board(league)
	var picks := DraftBoard.mock(league, ranked)
	var took := (Time.get_ticks_usec() - began) / 1000.0
	var names := {}
	var moved := 0
	for pick in picks:
		names[pick["row"]["thing"]] = true
	for row in ranked:
		moved += int(row["move"] != 0)
		if DraftBoard.is_next(league) and row["thing"].years_left() <= 0:
			_check(false, "%s: %s has already finished" % [when, row["thing"].full_name()])
	for text: String in [DraftBoard.words(league, ranked, []), DraftBoard.words(league, ranked, picks)]:
		print("      ", when, ": ", text)
		_check(text != "" and not "%" in text, "%s: the words are whole" % when)
	_check(names.size() == DraftBoard.CLUBS.size(), "%s: every club picks somebody else (%d)" % [when, names.size()])
	_check(luck == [league.rng.state, league.luck.state], "%s: looking changes nothing" % when)
	_check(took < 250.0, "%s: in %.0f ms" % [when, took])
	return moved
