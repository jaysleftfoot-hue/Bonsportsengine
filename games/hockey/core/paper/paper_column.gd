class_name PaperColumn
extends RefCounted
## The numbers behind the weekly column: a power ranking, who is doing more or less than the roster promised, who
## looks shaky, the scoring race and what the user's team is short of. The writer only puts them into words, as
## opinion; every number it prints is here.

const FROM_WEEK := 4


## What the column is in turn, week by week. A week whose format has too little to go on gets the rankings.
const FORMATS: Array[String] = ["power", "team", "mail", "awards", "needs", "wrong"]
## How many weeks old a claim must be before the column checks it.
const CHECK_AFTER := 3


static func format_of(league: League, facts: Dictionary, desk: Newsroom) -> String:
	var format := FORMATS[(int(facts["week"]) - FROM_WEEK) % FORMATS.size()]
	if format == "team" and league.user_team == null:
		return "power"
	if format == "needs" and league.day > Trades.deadline_day(league):
		return "power"
	if format == "wrong" and (desk == null or _due(desk, int(facts["week"])).size() < 2):
		return "mail"
	return format


static func _due(desk: Newsroom, week: int) -> Array:
	var due: Array = []
	var seen := {}
	for claim: Dictionary in desk.claims:
		if int(claim["week"]) <= week - CHECK_AFTER and not seen.has(str(claim["id"])) and due.size() < 3:
			seen[str(claim["id"])] = true
			due.append(claim)
	return due


static func add(league: League, facts: Dictionary, desk: Newsroom = null) -> void:
	if bool(facts["playoff"]) or int(facts["week"]) < FROM_WEEK or league.teams.size() < 6:
		return
	var format := format_of(league, facts, desk)
	var week := int(facts["week"])
	var letters := TeamForm.everyone(league)
	var table := league.standings()
	# A team's rating takes a while to work out, so it is asked only in the weeks that print it, and once per team.
	var by_roster := _order(league, func(team: Team) -> float: return -team.overall()) if format in ["power", "mail"] else {}
	var by_for := _order(league, func(team: Team) -> float: return -team.count("gf"))
	var by_against := _order(league, func(team: Team) -> float: return team.count("ga"))
	var by_diff := _order(league, func(team: Team) -> float: return -(team.count("gf") - team.count("ga")))
	var rows: Array = []
	var by_id := {}
	for index in table.size():
		var team := table[index]
		var gp := maxi(team.games_played(), 1)
		var last: Array = (letters.get(team.id, []) as Array).slice(-10)
		var diff := team.count("gf") - team.count("ga")
		var worth := team.points(league.rules) / (gp * 2.0) * 60.0 + last.count("W") / float(maxi(last.size(), 1)) * 25.0 + clampf(diff / float(gp), -1.5, 1.5) * 10.0
		var row := {
			"id": team.id, "the": "the " + team.name if team.name != "" else team.city, "bare": team.name if team.name != "" else team.city, "record": team.record_text(), "place": index + 1,
			"w10": last.count("W"), "last": last.size(), "diff": diff, "gap": absi(diff), "roster": int(by_roster.get(team.id, 0)), "gf": int(by_for[team.id]), "ga": int(by_against[team.id]),
			"diff_rank": int(by_diff[team.id]), "worth": worth,
		}
		rows.append(row)
		by_id[team.id] = row
	var column := {"format": format}
	var leaders: Array = facts.get("leaders", [])
	if leaders.size() >= 2:
		var first := int(leaders[0]["g"]) + int(leaders[0]["a"])
		var second := int(leaders[1]["g"]) + int(leaders[1]["a"])
		column["award"] = {"points": first, "gap": first - second}
	if league.user_team:
		column["own"] = by_id[league.user_team.id]
	if format in ["power", "mail"]:
		_views(column, rows, table.size())
		if desk:
			for kind: String in ["over", "under", "worry"]:
				var row: Dictionary = column[kind]
				if not row.is_empty() and not (format == "mail" and kind == "worry"):
					desk.claims.append({"week": week, "kind": kind, "id": str(row["id"]), "the": str(row["the"]), "place": int(row["place"])})
			if desk.claims.size() > 24:
				desk.claims = desk.claims.slice(desk.claims.size() - 24)
	match format:
		"power":
			column["power"] = _ranked(rows)
		"team":
			_own_look(league, column, table.size())
		"awards":
			_ballot(league, column, desk)
		"mail":
			var quiet := {}
			for row: Dictionary in rows:
				if int(row["place"]) > table.size() / 2 and int(row["diff"]) > 0 and str(row["id"]) != str((column["under"] as Dictionary).get("id", "")) and (quiet.is_empty() or int(row["diff"]) > int(quiet["diff"])):
					quiet = row
			column["quiet"] = quiet
			# Printed instead in a week with too few questions.
			column["power"] = _ranked(rows)
		"needs":
			var needs: Array = []
			for row: Dictionary in rows:
				if int(row["place"]) > int(ceil(table.size() * 0.6)):
					continue
				var short_for := int(row["gf"]) - int(row["place"])
				var short_against := int(row["ga"]) - int(row["place"])
				if maxi(short_for, short_against) >= 6:
					needs.append([-maxi(short_for, short_against) - (100 if league.user_team and str(row["id"]) == league.user_team.id else 0), str(row["id"]), row.merged({"need": "goals" if short_for >= short_against else "defense"})])
			needs.sort()
			column["needs"] = needs.slice(0, 3).map(func(entry: Array) -> Dictionary: return entry[2])
			if (column["needs"] as Array).size() < 2:
				column["format"] = "power"
				column["power"] = _ranked(rows)
				_views(column, rows, table.size())
		"wrong":
			var checked: Array = []
			for claim: Dictionary in _due(desk, week):
				var now := int(by_id[str(claim["id"])]["place"]) if by_id.has(str(claim["id"])) else 0
				if now == 0:
					continue
				var then := int(claim["place"])
				var right := now > then if claim["kind"] == "worry" else (now >= then if claim["kind"] == "under" else now <= then)
				checked.append({"week": int(claim["week"]), "kind": str(claim["kind"]), "the": str(claim["the"]), "then": then, "now": now, "right": right})
				desk.claims.erase(claim)
			column["checked"] = checked
	facts["column"] = column


## The five best teams right now, best first.
static func _ranked(rows: Array) -> Array:
	var ranked := rows.duplicate()
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["worth"]) > float(b["worth"]) if float(a["worth"]) != float(b["worth"]) else str(a["id"]) < str(b["id"]))
	return ranked.slice(0, 5)


## Who is doing more than the roster promised, who less, and who near the top looks shaky. Needs the roster ranks.
static func _views(column: Dictionary, rows: Array, teams: int) -> void:
	var quarter := maxi(teams / 4, 2)
	var over := {}
	var under := {}
	var worry := {}
	for row: Dictionary in rows:
		var lift := int(row["roster"]) - int(row["place"])
		if int(row["roster"]) > 0 and lift >= quarter and (over.is_empty() or lift > int(over["roster"]) - int(over["place"])):
			over = row
		if int(row["roster"]) > 0 and -lift >= quarter and (under.is_empty() or -lift > int(under["place"]) - int(under["roster"])):
			under = row
		if int(row["place"]) <= teams / 2 and int(row["last"]) == 10 and int(row["w10"]) <= 3 and int(row["w10"]) >= 1 and (worry.is_empty() or int(row["w10"]) < int(worry["w10"])):
			worry = row
	if worry.is_empty():
		for row: Dictionary in rows:
			if int(row["place"]) <= teams / 2 and int(row["diff"]) < 0:
				worry = row.duplicate()
				worry["minus"] = -int(row["diff"])
				break
	column["over"] = over
	column["under"] = under
	column["worry"] = worry


## The user's team, looked at properly: home and away, its best scorer, and whether the goals agree with the table.
static func _own_look(league: League, column: Dictionary, teams: int) -> void:
	var team := league.user_team
	var own: Dictionary = (column["own"] as Dictionary).duplicate()
	var home: Array = []
	var road: Array = []
	for fixture in league.fixtures:
		if fixture.result != null and not fixture.is_playoff() and fixture.involves(team):
			(home if fixture.home == team else road).append(TeamForm.letter(fixture, team))
	own["home"] = TeamForm.record_text(home)
	own["road"] = TeamForm.record_text(road)
	var best: Player = null
	for player in team.everyone():
		if not player.is_goalie() and (best == null or player.points() > best.points()):
			best = player
	if best and best.points() > 0:
		own["scorer"] = best.full_name()
		own["points"] = best.points()
	var place := int(own["place"])
	own["verdict"] = "better" if int(own["diff"]) > 0 and int(own["diff_rank"]) <= place - 3 else ("worse" if int(own["diff"]) < 0 and place <= teams / 2 else "fair")
	column["own"] = own


## The column's votes: the scoring leaders, the goalie with the most wins, the rookie with the most points.
static func _ballot(league: League, column: Dictionary, _desk: Newsroom) -> void:
	var keeper: Player = null
	var keeper_team: Team = null
	var keeper_shared := false
	var rookie: Player = null
	var rookie_team: Team = null
	var rookie_shared := false
	for team in league.teams:
		for player in team.everyone():
			if player.is_goalie():
				if player.stat("w") >= 3 and (keeper == null or player.stat("w") > keeper.stat("w")):
					keeper = player
					keeper_team = team
					keeper_shared = false
				elif keeper and player.stat("w") == keeper.stat("w"):
					keeper_shared = true
				continue
			if not player.career.is_empty() or player.age > 23 or player.points() < 5:
				continue
			if rookie == null or player.points() > rookie.points():
				rookie = player
				rookie_team = team
				rookie_shared = false
			elif player.points() == rookie.points():
				rookie_shared = true
	if keeper and not keeper_shared:
		column["goalie"] = {"name": keeper.full_name(), "team": keeper_team.name if keeper_team.name != "" else keeper_team.city, "wins": keeper.stat("w")}
	if rookie and not rookie_shared:
		column["rookie"] = {"name": rookie.full_name(), "team": rookie_team.name if rookie_team.name != "" else rookie_team.city, "points": rookie.points()}


## Every team's place by some number, lowest first: team id -> place, from 1.
static func _order(league: League, value: Callable) -> Dictionary:
	var rows: Array = []
	for team in league.teams:
		rows.append([float(value.call(team)), team.id])
	rows.sort()
	var places := {}
	for index in rows.size():
		places[str(rows[index][1])] = index + 1
	return places
