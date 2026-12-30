class_name Awards
extends RefCounted
## Who had the best season. It is decided by official statistics and wins.


static func worth(team: Team, player: Player) -> float:
	var s := player.stats
	var games := maxf(float(s.get("gp", 0)), 1.0)
	if games < team.games() * 0.6:
		return 0.0
	var line := float(s.get("pts", 0)) + 1.1 * (float(s.get("orb", 0)) + float(s.get("drb", 0))) + 1.5 * float(s.get("ast", 0)) + 2.0 * (float(s.get("stl", 0)) + float(s.get("blk", 0))) - float(s.get("tov", 0)) - 0.6 * (float(s.get("fga", 0)) - float(s.get("fgm", 0)))
	return line / games + team.power * 0.35


static func give(league: League) -> Dictionary:
	var all: Array = []
	for team in league.teams:
		for player in team.roster:
			all.append([worth(team, player), player, team])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var given := {"player": _entry(all[0]), "freshman": {}, "team": []}
	(all[0][1] as Player).awards.append("%s Player of the Year" % league.season_text())
	for entry: Array in all:
		if (entry[1] as Player).year == 1 and not (entry[1] as Player).redshirted:
			given["freshman"] = _entry(entry)
			(entry[1] as Player).awards.append("%s Freshman of the Year" % league.season_text())
			break
	for entry: Array in all.slice(0, 5):
		given["team"].append(_entry(entry))
		(entry[1] as Player).awards.append("%s All-America" % league.season_text())
	return given


static func _entry(entry: Array) -> Dictionary:
	var player: Player = entry[1]
	return {"id": player.id, "name": player.full_name(), "team_id": (entry[2] as Team).id, "position": player.position, "pts": player.per_game("pts"), "reb": player.per_game("reb"), "ast": player.per_game("ast")}
