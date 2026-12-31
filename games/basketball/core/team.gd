class_name Team
extends RefCounted
## A college team: its school, players, coach, plan and results of this season.

## The five starters are the first five in `order`, in this order.
const SPOTS: Array[String] = ["PG", "SG", "SF", "PF", "C"]
## How much worse, in overall, the coach thinks a player is one, two, three or four places away from his own position.
const MISFIT: Array[float] = [0.0, 1.5, 6.0, 14.0, 25.0]

const TOPICS := {"playing_time": "Playing time", "winning": "Winning", "money": "Sponsor money", "home": "Close to home", "coach": "Coach", "campus": "Campus life", "facilities": "Facilities", "spotlight": "Spotlight", "development": "Player development"}

var id := ""
var school := ""
var name := ""
var state := ""
var conference := ""
var primary := Color.WHITE
var secondary := Color.BLACK
## How big the program is, 1 to 99. It moves a little every year.
var prestige := 50.0
var facilities := 50
var campus := 50
var roster: Array[Player] = []
var coach: Coach
## The head coach and his two assistants as people who learn, see Bench.
var staff: Array = []
## What they add to something, against the usual staff. Worked out again every week.
var gives := {}
## What they add to every shot of the next game.
var edge := 0.0
## The order players are used in, by id. The first five start.
var order: Array[int] = []
## Whether the coach sets the order himself.
var auto_order := true
var plan := Tactics.usual()
var wins := 0
var losses := 0
var conference_wins := 0
var conference_losses := 0
var home_wins := 0
var home_losses := 0
var scored := 0
var allowed := 0
## "W" and "L" in order.
var results: Array = []
## Team totals of the season, with the same names as a player's and "poss" and "opp_...".
var stats := {}
## Places in the poll and in the power rating, from 1. Zero is not ranked.
var rank := 0
var last_rank := 0
var power := 0.0
var power_rank := 0
var preseason_rank := 0
## The seed in the national tournament, or 0.
var seed_number := 0
## The company that makes its uniforms and shoes, from brands.json, and what its uniforms look like if a pack says so.
var brand := ""
var uniform := {}
var _overall := -1


func full_name() -> String:
	return "%s %s" % [school, name]


## The name with the place in the poll in front, such as "#4 Harbor Mills".
func ranked_name() -> String:
	return ("#%d " % rank if rank > 0 else "") + school


func games() -> int:
	return wins + losses


func record_text() -> String:
	return "%d-%d" % [wins, losses]


func conference_record() -> String:
	return "%d-%d" % [conference_wins, conference_losses]


func win_share() -> float:
	return float(wins) / games() if games() > 0 else 0.0


func margin() -> float:
	return float(scored - allowed) / games() if games() > 0 else 0.0


func forget() -> void:
	_overall = -1


## What the players who play most are worth together.
func overall() -> int:
	if _overall < 0:
		_overall = roundi(strength())
	return _overall


func strength() -> float:
	var values: Array[float] = []
	for player in roster:
		if player.can_play():
			values.append(player.exact_overall())
	values.sort()
	values.reverse()
	var total := 0.0
	var weights := 0.0
	for i in mini(values.size(), 9):
		var weight := 1.0 if i < 5 else 0.55 - (i - 5) * 0.1
		total += values[i] * weight
		weights += weight
	return total / maxf(weights, 0.01)


func find(player_id: int) -> Player:
	for player in roster:
		if player.id == player_id:
			return player
	return null


## The players who can play now, in the order they are used.
func rotation() -> Array[Player]:
	var found: Array[Player] = []
	var missing: Array[int] = []
	for i in order.size():
		var player := find(order[i])
		if player and player.can_play():
			found.append(player)
		elif i < SPOTS.size():
			missing.append(i)
	for player in roster:
		if player.can_play() and not player in found:
			found.append(player)
	# Who comes in for a missing starter: the best fit for the spot among the first men off the bench. The others stay where they are.
	for spot in missing:
		var first := 5 - missing.size() + missing.find(spot)
		var best := -1
		for i in range(first, mini(first + 4, found.size())):
			if best < 0 or misfit(found[i], spot) < misfit(found[best], spot):
				best = i
		if best >= 0:
			var player := found[best]
			found.remove_at(best)
			found.insert(mini(spot, found.size()), player)
	return found


## How many places a player is away from his own position when he starts at one of the SPOTS.
static func misfit(player: Player, spot: int) -> int:
	return absi(SPOTS.find(player.position) - spot)



## The coach's choice: the five who are worth most at the five spots together, and then the best of the rest.
func set_order() -> void:
	var fit := roster.filter(func(player: Player) -> bool: return player.can_play())
	fit.sort_custom(func(a: Player, b: Player) -> bool: return a.exact_overall() > b.exact_overall())
	var starters := best_five(fit.slice(0, 8))
	order.clear()
	for player: Player in starters + fit.filter(func(player: Player) -> bool: return not player in starters):
		order.append(player.id)


## The best starters for the SPOTS out of a few players, in that order.
static func best_five(players: Array) -> Array:
	var worths: Array[PackedFloat64Array] = []
	for spot in SPOTS.size():
		var at_spot := PackedFloat64Array()
		for player: Player in players:
			at_spot.append(player.exact_overall() - MISFIT[misfit(player, spot)] + (player.height - 78) * (spot - 2) * 0.04)
		worths.append(at_spot)
	# The best way to fill the first spots with each set of players: [worth, who]. A set is a number with a bit for every player.
	var ways := {0: [0.0, []]}
	for spot in mini(SPOTS.size(), players.size()):
		var longer := {}
		for taken: int in ways:
			for i in players.size():
				if taken & (1 << i):
					continue
				var worth: float = ways[taken][0] + worths[spot][i]
				var set_now := taken | (1 << i)
				if not longer.has(set_now) or worth > longer[set_now][0]:
					longer[set_now] = [worth, ways[taken][1] + [players[i]]]
		ways = longer
	var best: Array = [-INF, []]
	for way: Array in ways.values():
		if way[0] > best[0]:
			best = way
	return best[1]


func new_season() -> void:
	for key: String in ["wins", "losses", "conference_wins", "conference_losses", "home_wins", "home_losses", "scored", "allowed", "seed_number"]:
		set(key, 0)
	results = []
	stats = {}
	forget()


const SAVED: Array[String] = ["id", "school", "name", "state", "conference", "prestige", "facilities", "campus", "auto_order", "plan", "wins", "losses", "conference_wins", "conference_losses", "home_wins", "home_losses", "scored", "allowed", "results", "stats", "rank", "last_rank", "power", "power_rank", "preseason_rank", "seed_number", "brand", "uniform", "staff", "gives"]


func to_dict() -> Dictionary:
	var data := {}
	for key in SAVED:
		data[key] = get(key)
	data["primary"] = primary.to_html(false)
	data["secondary"] = secondary.to_html(false)
	data["order"] = order
	data["coach"] = coach.to_dict()
	data["roster"] = roster.map(func(player: Player) -> Dictionary: return player.to_dict())
	return data


static func from_dict(data: Dictionary) -> Team:
	var team := Team.new()
	for key in SAVED:
		if not data.has(key):
			continue
		if team.get(key) is int:
			team.set(key, int(data[key]))
		elif key == "gives":
			team.gives = data[key]
		elif key == "staff":
			team.staff = (data[key] as Array).map(func(one: Dictionary) -> Dictionary: return BseCoachTree.from_save(one))
		elif team.get(key) is Dictionary:
			team.set(key, Player._whole(data[key]))
		else:
			team.set(key, data[key])
	team.primary = Color(str(data["primary"]))
	team.secondary = Color(str(data["secondary"]))
	if team.brand == "":
		team.brand = Brands.pick(team)["id"]
	for player_id: Variant in data.get("order", []):
		team.order.append(int(player_id))
	if data.has("coach"):
		team.coach = Coach.from_dict(data["coach"])
	for entry: Dictionary in data.get("roster", []):
		team.roster.append(Player.from_dict(entry))
	return team
