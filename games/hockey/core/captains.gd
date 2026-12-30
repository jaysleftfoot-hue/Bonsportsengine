class_name Captains
extends RefCounted
## The captain and the two alternates of every team, who wear a C and an A on the jersey. Goalies can't be either.
## They keep the letter until they leave the team. Then the next leader in the room gets it.

const ALTERNATES := 2
const TITLES := {"C": "Captain", "A": "Alternate captain"}


## Gives out every letter that nobody wears.
static func fill(league: League) -> void:
	for team in league.teams:
		settle(team)


static func settle(team: Team) -> void:
	var here := team.everyone().filter(can_wear).map(func(player: Player) -> int: return player.id)
	if not team.captain in here:
		team.captain = -1
	team.alternates.assign(team.alternates.filter(func(id: int) -> bool: return id in here and id != team.captain))
	if team.captain >= 0 and team.alternates.size() >= ALTERNATES:
		return
	var leaders := team.roster.filter(can_wear)
	leaders.sort_custom(func(a: Player, b: Player) -> bool: return standing(a) > standing(b) if standing(a) != standing(b) else a.id < b.id)
	for player: Player in leaders:
		if team.captain < 0:
			team.captain = player.id
			team.alternates.erase(player.id)
		elif team.alternates.size() < ALTERNATES and player.id != team.captain and not player.id in team.alternates:
			team.alternates.append(player.id)


static func can_wear(player: Player) -> bool:
	return not player.is_goalie()


## How much the room looks up to a player: how good he is, his character and his years in the game.
## Nobody much under 24 gets a letter unless he is head and shoulders above the rest.
static func standing(player: Player) -> float:
	return player.overall() * 1.2 + float(player.personality.get("leadership", 50)) * 0.35 + minf(player.age, 33) * 0.5 - maxf(24 - player.age, 0) * 3.0


## "C", "A" or "".
static func letter(player: Player, team: Team) -> String:
	if team == null or player == null:
		return ""
	return "C" if player.id == team.captain else ("A" if player.id in team.alternates else "")


## The user's choice. The old captain becomes an alternate.
static func make_captain(team: Team, player: Player) -> void:
	var before := team.captain
	team.alternates.erase(player.id)
	team.captain = player.id
	if before >= 0 and before != player.id:
		team.alternates.push_front(before)
	team.alternates.resize(mini(team.alternates.size(), ALTERNATES))


## Takes the place of whoever has been an alternate the longest. A captain can't be made one, only replaced.
static func make_alternate(team: Team, player: Player) -> void:
	if letter(player, team) != "":
		return
	team.alternates.append(player.id)
	while team.alternates.size() > ALTERNATES:
		team.alternates.remove_at(0)
