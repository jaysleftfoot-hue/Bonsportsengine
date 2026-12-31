class_name Tactics
extends RefCounted
## How a team plays. Every choice gives something and costs something, and which one is right depends on the players.

## Each choice has a title and what it does. The numbers behind them are in GameSim.
const CHOICES := {
	"pace": {"title": "Pace", "options": [
		["Walk it up", "Long possessions and few of them. Fewer chances for a better team to pull away, and starters stay fresh."],
		["Patient", "Works for a good shot before it shoots."],
		["Balanced", "Runs when it is there."],
		["Quick", "Pushes the ball after every rebound. Needs speed."],
		["Run and gun", "As many possessions as possible. Tires players quickly, so a deep bench helps."]]},
	"shots": {"title": "Shot choice", "options": [
		["Pound it inside", "Feeds the post and drives. More fouls drawn, fewer threes."],
		["Balanced", "Takes what the defense gives."],
		["Let it fly", "Hunts for threes. A hot night wins anywhere and a cold one loses anywhere."]]},
	"star": {"title": "Who shoots", "options": [
		["Share the ball", "Everybody shoots. Harder to defend, but your best scorer gets less."],
		["Balanced", "The better scorers shoot a bit more."],
		["Ride the star", "The best scorer takes a lot of shots, and the hard ones too."]]},
	"defense": {"title": "Defense", "options": [
		["OnCourt to man", "Every man stops his own. As good as your defenders are."],
		["Pack line", "Guards the rim and gives up threes. Protects slow teams."],
		["Zone", "Guards space. Smart, long teams do it well. Fewer fouls, but more rebounds lost."],
		["Full-court press", "Forces turnovers and gives up easy baskets. Needs speed and tires players."]]},
	"boards": {"title": "Offensive rebounds", "options": [
		["Get back", "Nobody waits for the miss, so the other team doesn't run."],
		["Balanced", "The big men go."],
		["Crash the boards", "Everyone goes. More second chances, more fast breaks against you."]]},
}


static func usual() -> Dictionary:
	return {"pace": 2, "shots": 1, "star": 1, "defense": 0, "boards": 1}


static func title(key: String, plan: Dictionary) -> String:
	return CHOICES[key]["options"][int(plan[key])][0]


static func text(key: String, choice: int) -> String:
	return CHOICES[key]["options"][choice][1]


## The average rating of the players who play most.
static func level(team: Team, key: String) -> float:
	var total := 0.0
	var players := team.rotation().slice(0, 8)
	for player: Player in players:
		total += player.rating(key)
	return total / maxf(players.size(), 1.0)


## What the coach would do with these players. His own taste counts about as much as the roster.
static func advice(team: Team) -> Dictionary:
	var taste := team.coach.style if team.coach and not team.coach.style.is_empty() else usual()
	var base := team.strength()
	var speed := level(team, "speed") - base + 1.0
	var threes := level(team, "three_point") - (level(team, "close_shot") + level(team, "driving_layup") + level(team, "post_control")) / 3.0 + 6.0
	var plan := {}
	plan["pace"] = clampi(roundi(float(taste["pace"]) * 0.6 + 0.8 + speed * 0.12), 0, 4)
	plan["shots"] = clampi(roundi(float(taste["shots"]) * 0.5 + 0.5 + threes * 0.09), 0, 2)
	var scorers: Array = team.rotation().slice(0, 8).map(func(player: Player) -> float: return GameSim.scoring(player))
	scorers.sort()
	plan["star"] = 1 if scorers.size() < 3 else clampi(roundi(0.4 + (scorers[-1] - scorers[-3]) * 0.12), 0, 2)
	if float(taste["defense"]) == 3.0 and speed > -1.0:
		plan["defense"] = 3
	elif float(taste["defense"]) == 0.0:
		plan["defense"] = 0
	else:
		plan["defense"] = 2 if level(team, "defensive_iq") > base else 1
	plan["boards"] = clampi(roundi(float(taste["boards"]) * 0.6 + 0.4 + (level(team, "offensive_rebound") - base + 11.0) * 0.08), 0, 2)
	return plan
