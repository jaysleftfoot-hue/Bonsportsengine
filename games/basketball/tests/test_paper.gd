extends "res://tests/test_base.gd"
## Reads the front page of the newspaper on every day of a year: whole words, true facts, somebody in the picture, and
## nothing in the league changes by looking.

var _headlines := {}
var _games := {}
var _slowest := 0.0
var _times: Array[float] = []
var _phases := {}


func _init() -> void:
	var league := _new_league()
	league.take_over(league.teams[3])
	_read(league)
	league.start_season()
	_read(league)
	while league.phase < League.LEAVING:
		league.advance()
		_read(league)
	league.open_portal()
	_read(league)
	_check(_phases.size() >= 5, "every part of the year had a paper (%d)" % _phases.size())
	_check(_headlines.size() > _games.size() * 0.55, "%d different headlines for %d games" % [_headlines.size(), _games.size()])
	_times.sort()
	_check(_times[_times.size() * 9 / 10] < 100.0, "nine of ten pages were written within %.0f ms, the slowest in %.0f" % [_times[_times.size() * 9 / 10], _slowest])
	_finish()


func _read(league: League) -> void:
	var luck := [league.rng.state, league.luck.state]
	var began := Time.get_ticks_usec()
	var page := PaperDesk.front(league)
	var took := (Time.get_ticks_usec() - began) / 1000.0
	_times.append(took)
	_slowest = maxf(_slowest, took)
	_phases[league.phase] = true
	var when := "day %d" % league.day
	if luck != [league.rng.state, league.luck.state]:
		_check(false, when + ": looking changed the luck")
	var text: Array = [page["headline"], page["subhead"], page["caption"]] + page["paragraphs"] + page["strip"]
	for one: String in text:
		for wrong: String in ["{", "}", "%", "  ", "..", " ,", " a 8", " a 11", "null", "(1 more days"]:
			if wrong in one:
				_check(false, "%s: '%s' in: %s" % [when, wrong, one])
		if one.strip_edges() == "":
			_check(false, "%s: an empty line in %s" % [when, text])
	if page["player"] == null:
		_check(false, when + ": nobody in the picture")
	var game: Fixture = page["fixture"]
	var fresh: bool = not _headlines.has(page["headline"])
	if game:
		_games[game.id] = true
		_headlines[page["headline"]] = true
	if fresh and (game == null or _games.size() % 7 == 1):
		_headlines[page["headline"]] = true
		print("      [%s] %s\n        %s\n        %s" % [when, page["headline"], page["subhead"], "\n        ".join(page["paragraphs"])])
