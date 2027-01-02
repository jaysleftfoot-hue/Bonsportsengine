class_name Rankings
extends RefCounted
## The power rating, the weekly Top 25 and who gets invited to the national tournament.

const TOP := 25
const HOME_POINTS := 3.2
## A game counts for no more than this many points, so that beating up small schools doesn't help.
const MOST := 22.0


## What a team should be worth before it has played: points better than the average team.
static func expected(league: League, team: Team) -> float:
	return (team.strength() - league.average_strength()) * 2.0


## Points better than the average team on a neutral floor, from margins and who they were against.
static func rate(league: League) -> void:
	var games: Array = []
	var played := {}
	var place := {}
	var now := PackedFloat64Array()
	for i in league.teams.size():
		place[league.teams[i]] = i
		played[i] = []
		now.append(expected(league, league.teams[i]))
	var before := now.duplicate()
	for fixture in league.fixtures:
		if fixture.result == null:
			continue
		var gap := float(fixture.result.score[0] - fixture.result.score[1]) - (0.0 if fixture.neutral else HOME_POINTS)
		gap = clampf(gap, -MOST, MOST)
		# Winning counts for something of its own.
		gap += 2.0 if fixture.result.winner() == 0 else -2.0
		played[place[fixture.home]].append([place[fixture.away], gap])
		played[place[fixture.away]].append([place[fixture.home], -gap])
	for turn in 14:
		var next := PackedFloat64Array()
		var mean := 0.0
		for i in now.size():
			# What was expected counts as four games, so that November isn't silly.
			var total := before[i] * 4.0
			for game: Array in played[i]:
				total += now[game[0]] + game[1]
			next.append(total / (4.0 + (played[i] as Array).size()))
			mean += next[i] / now.size()
		for i in next.size():
			next[i] -= mean
		now = next
	for i in now.size():
		league.teams[i].power = now[i]
	var order := by_power(league)
	for i in order.size():
		order[i].power_rank = i + 1


static func by_power(league: League) -> Array[Team]:
	var order := league.teams.duplicate()
	order.sort_custom(func(a: Team, b: Team) -> bool: return a.power > b.power)
	return order


## The voters look at the rating, at wins, and at where a team was last week.
static func vote(league: League) -> void:
	var points := {}
	for team in league.teams:
		var habit := 0.0 if team.rank == 0 else (TOP + 1 - team.rank) * 0.16
		points[team] = team.power + (team.win_share() * 10.0 if team.games() > 3 else 5.0) + habit
	var order := league.teams.duplicate()
	order.sort_custom(func(a: Team, b: Team) -> bool: return points[a] > points[b])
	for i in order.size():
		order[i].last_rank = order[i].rank
		order[i].rank = i + 1 if i < TOP else 0


## How good a team's season looks to the people who hand out invitations: its rating, and good wins and bad losses.
static func resume(league: League) -> Dictionary:
	var value := {}
	for team in league.teams:
		# Losing half of the games keeps almost anybody out, whoever they were against.
		value[team] = team.power - maxf(0.62 - team.win_share(), 0.0) * 30.0 - (12.0 if team.wins - team.losses < 3 else 0.0)
	for fixture in league.fixtures:
		if fixture.result == null:
			continue
		var winner := fixture.winner()
		var loser := fixture.other(winner)
		if loser.power_rank <= 25:
			value[winner] += 0.9
		elif loser.power_rank <= 75:
			value[winner] += 0.4
		if winner.power_rank > league.teams.size() / 2:
			value[loser] -= 0.8
	return value


## The best teams that didn't win their conference.
static func invited(league: League, champions: Array[Team], count: int) -> Array[Team]:
	var value := resume(league)
	var others: Array[Team] = league.teams.filter(func(team: Team) -> bool: return not team in champions)
	others.sort_custom(func(a: Team, b: Team) -> bool: return value[a] > value[b])
	return others.slice(0, count)
