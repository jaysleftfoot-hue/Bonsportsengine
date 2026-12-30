class_name Fixture
extends RefCounted
## One game of the schedule.

enum Kind { REGULAR, CONFERENCE, CONFERENCE_TOURNAMENT, TOURNAMENT }

var id := 0
var day := 0
var home: Team
var away: Team
var kind := Kind.REGULAR
var neutral := false
## Such as "Quarterfinal", for tournaments.
var title := ""
## A name of its own, for one very special game a year.
var event := ""
var result: GameResult


func involves(team: Team) -> bool:
	return home == team or away == team


func other(team: Team) -> Team:
	return away if home == team else home


func is_playoff() -> bool:
	return kind >= Kind.CONFERENCE_TOURNAMENT


func winner() -> Team:
	return null if result == null else (home if result.winner() == 0 else away)


func to_dict() -> Dictionary:
	var data := {"id": id, "day": day, "home": home.id, "away": away.id, "kind": kind}
	if neutral:
		data["neutral"] = true
	if title != "":
		data["title"] = title
	if event != "":
		data["event"] = event
	if result:
		data["result"] = result.to_dict()
	return data


static func from_dict(data: Dictionary, league: League) -> Fixture:
	var fixture := Fixture.new()
	fixture.id = int(data["id"])
	fixture.day = int(data["day"])
	fixture.home = league.team_by_id(str(data["home"]))
	fixture.away = league.team_by_id(str(data["away"]))
	fixture.kind = int(data["kind"]) as Kind
	fixture.neutral = bool(data.get("neutral", false))
	fixture.title = str(data.get("title", ""))
	fixture.event = str(data.get("event", ""))
	if data.has("result"):
		fixture.result = GameResult.from_dict(data["result"])
	return fixture
