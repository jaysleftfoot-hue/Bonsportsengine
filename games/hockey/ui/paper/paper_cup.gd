class_name PaperCup
extends RefCounted
## The playoff pictures of the newspaper: which one a page gets, who stands where in it, and what the caption says.
## Regular-season pages get none of them. Everything is worked out from the edition's saved fact sheet when a page
## is opened, never while games are being played. PaperStudio takes the picture.

const SEAT := 0.80
const STAND := 0.70
const OFF_ICE: Array[String] = ["stick", "tape"]
## Where the middle of the hoisted cup is, and how far it leans over, in degrees.
const HOIST_AT := Vector3(0, 2.130, -0.08)
const HOIST_LEAN := 97.0


## "team_photo" for the champions, "series_goal" when a series was won, "handshake" when the paper's own team went
## out, "shutout" for a playoff shutout, and "" for every other page.
static func kind(facts: Dictionary, is_week: bool) -> String:
	if facts.has("cup"):
		return "team_photo"
	if is_week or not bool(facts.get("playoff", false)):
		return ""
	var goals: Array = facts["goals"]
	if int(goals[0]) == int(goals[1]):
		return ""
	var winner := 0 if int(goals[0]) > int(goals[1]) else 1
	var series: Dictionary = facts.get("series", {})
	if not series.is_empty() and bool(series["over"]):
		return "handshake" if int(facts.get("side", 0)) != winner or deciding_goal(facts).is_empty() else "series_goal"
	if int(goals[1 - winner]) == 0 and not shutout_goalie(facts).is_empty():
		return "shutout"
	return ""


## The goal that put the winners one ahead of what the losers finished with, or {}.
static func deciding_goal(facts: Dictionary) -> Dictionary:
	var goals: Array = facts["goals"]
	var winner := 0 if int(goals[0]) > int(goals[1]) else 1
	var count := 0
	for goal: Dictionary in facts.get("scoring", []):
		if int(goal["side"]) == winner:
			count += 1
			if count == int(goals[1 - winner]) + 1:
				return goal
	return {}


## The key of the winning goalie if he played the whole shutout, or "".
static func shutout_goalie(facts: Dictionary) -> String:
	var goals: Array = facts["goals"]
	var winner := 0 if int(goals[0]) > int(goals[1]) else 1
	var keepers: Array = (facts.get("goalies", [[], []]) as Array)[winner]
	if keepers.size() != 1:
		return ""
	var keeper: Dictionary = (facts["players"] as Dictionary).get(str(keepers[0]), {})
	return str(keepers[0]) if not keeper.is_empty() and int(keeper.get("ga", 1)) == 0 else ""


static func _full(player: Dictionary) -> String:
	return ("%s %s" % [player["first"], player["last"]]).strip_edges()


static func _word(team: Dictionary) -> String:
	return str(team["name"]) if str(team["name"]) != "" else str(team["city"])


## { key, plan, caption } for PaperStudio, or {} when the people in the picture are no longer in the league.
static func shot(league: League, facts: Dictionary, what: String, size: Vector2i) -> Dictionary:
	match what:
		"team_photo":
			return _team_photo(league, facts["cup"], size)
		"hoist":
			# The lead picture of the champions' week; the team photo if the leader has left the league since.
			var lifted := _hoist(league, facts["cup"], size)
			return lifted if not lifted.is_empty() else _team_photo(league, facts["cup"], size)
		"series_goal":
			return _series_goal(league, facts, size)
		"handshake":
			return _handshake(league, facts, size)
		"shutout":
			return _shutout(league, facts, size)
	return {}


## Three rows, the way a team sits for its picture: the front row seated on a bench with the goalies at its ends and
## the captain in the middle behind the cup, two rows standing behind, the last on a step, and the coach
## standing at the right.
static func _team_photo(league: League, cup: Dictionary, size: Vector2i) -> Dictionary:
	var team := league.team_by_id(str(cup["team"]))
	if team == null:
		return {}
	var skaters: Array[Player] = []
	var goalies: Array[Player] = []
	var leader: Player = null
	for id: Variant in cup["skaters"]:
		var player := league.player_by_id(int(id))
		if player and int(id) == int(cup["captain"]):
			leader = player
		elif player:
			skaters.append(player)
	for id: Variant in cup["goalies"]:
		var player := league.player_by_id(int(id))
		if player:
			goalies.append(player)
	var count := skaters.size() + goalies.size() + (1 if leader else 0)
	if count < 6:
		return {}
	# The front row sits: goalies outside, the captain in the middle, the best skaters beside him.
	var seats := mini(7, maxi(count / 3, mini(goalies.size(), 2) + 1))
	var front: Array[Player] = []
	var beside := maxi(seats - mini(goalies.size(), 2) - (1 if leader else 0), 0)
	var near: Array[Player] = skaters.slice(0, beside)
	skaters = skaters.slice(beside)
	if goalies.size() > 0:
		front.append(goalies[0])
	front.append_array(near.slice(0, near.size() / 2))
	if leader:
		front.append(leader)
	front.append_array(near.slice(near.size() / 2))
	if goalies.size() > 1:
		front.append(goalies[1])
	# Everyone else stands behind on steps, at most six to a row, each row in the gaps of the one in front.
	var rest: Array[Player] = skaters + goalies.slice(2)
	var row_count := maxi(ceili(rest.size() / 6.0), 1)
	var rows: Array = []
	for index in row_count:
		var from := rest.size() * index / row_count
		rows.append(rest.slice(from, rest.size() * (index + 1) / row_count))
	var people: Array = []
	var boxes: Array = [{"at": Vector3(0, 0.2, -0.98), "size": Vector3(front.size() * SEAT + 0.2, 0.4, 0.36), "color": Color(0.12, 0.12, 0.14)}]
	var widest := front.size() * SEAT
	var cup_at := Vector3(0, 0, -1.64)
	var luck := "%s/%s" % [cup["year"], cup["team"]]
	var before := ""
	for index in front.size():
		var across := (index - (front.size() - 1) / 2.0) * SEAT
		var one := {"player": front[index], "team": team, "at": Vector3(-across, 0, -1.0), "seat": 0.4}
		before = _easy(one, PhotoPose.SITTING, before, luck, index > 0, index < front.size() - 1)
		if front[index] == leader:
			# The cup stands between his feet: one hand lies on its shoulder, the other holds the bowl from the side.
			cup_at.x = -across
			one["wide"] = true
			one["mood"] = "smile"
			one["at"] = Vector3(-across, 0, -1.22)
			one["hands"] = {"L": {"at": cup_at + Vector3(-0.190, 0.562, 0.03), "palm": Vector3(0.5, -0.86, 0), "fingers": Vector3(-0.25, -0.1, -1), "out": 0.9},
				"R": {"at": cup_at + Vector3(0.143, 0.830, 0.02), "palm": Vector3(-0.97, 0.25, 0), "fingers": Vector3(0, -0.15, -1), "out": 0.9}}
		people.append(one)
	var top := 0.0
	for index in rows.size():
		var members: Array = rows[index]
		var step := 0.38 + index * 0.46
		var back := 0.05 + index * 0.72
		var shift := STAND / 2.0 if index > 0 and members.size() % 2 == (rows[index - 1] as Array).size() % 2 else 0.0
		widest = maxf(widest, members.size() * STAND + shift * 2.0)
		top = step + 1.95
		# Nobody lines up to the centimetre.
		boxes.append({"at": Vector3(0, step / 2.0, back + 0.25), "size": Vector3(members.size() * STAND + 1.0, step, 0.72), "color": Color(0.3, 0.31, 0.34)})
		for place in members.size():
			var across := (place - (members.size() - 1) / 2.0) * STAND + shift
			var one := {"player": members[place], "team": team, "at": Vector3(-across, step, back)}
			before = _easy(one, PhotoPose.STANDING, before if place > 0 else "", luck, place > 0, place < members.size() - 1)
			people.append(one)
	for one: Dictionary in people:
		# They all look at the camera.
		one["look"] = Vector3(0, 3.0, -15.0)
	var coach := str(cup.get("coach", ""))
	if coach != "":
		var edge := widest / 2.0 + 0.55
		var age := team.coach.age if team.coach and team.coach.name == coach else 50
		people.append({"coach": true, "player": CoachFigure.person_for(coach, age, team), "team": team, "at": Vector3(-edge, 0.0, -0.6)})
		widest = edge * 2.0 + 0.5
	var far := 15.0
	var aspect := float(size.x) / size.y
	# Wide enough for the longest row and tall enough for the back row on its step.
	var fov := rad_to_deg(2.0 * atan(maxf((widest / 2.0 + 0.45) / aspect, (top + 0.5) / 2.0) / far))
	var captain_text := ""
	if leader:
		captain_text = " Front and centre behind the cup is %s." % leader.full_name()
	var caption := "The %s %s champions: the %s.%s%s" % [cup["season"], cup["title"], ("%s %s" % [cup["city"], cup["name"]]).strip_edges(), captain_text, " Coach %s stands at right." % coach if coach != "" else ""]
	return {
		"key": "team/%s/%s/%d/%dx%d" % [cup["year"], cup["team"], count, size.x, size.y], "caption": caption,
		"plan": {"size": size, "camera": [Vector3(0, 3.0, -far), Vector3(0, top / 2.0 - 0.1, 0), fov], "people": people, "boxes": boxes,
			"cup": _trophy(league, cup, Transform3D(Basis.IDENTITY, cup_at))},
	}


## The trophy for a picture: the cup's name in this league, and the champions the paper has on record engraved on it.
static func _trophy(league: League, cup: Dictionary, pose: Transform3D) -> Dictionary:
	var champions: Array = []
	for past: Dictionary in league.paper.cups:
		if int(past["year"]) <= int(cup["year"]):
			champions.append(("%s %s %s" % [past["season"], past["city"], past["name"]]).strip_edges())
	return {"pose": pose, "title": str(cup["title"]), "champions": champions, "outline": 0.011}


## Gives one man in a photo a way to hold himself that the man before him doesn't have. Only someone with a neighbour
## puts an arm round him. Returns the way chosen.
static func _easy(one: Dictionary, ways: Array[String], before: String, luck: String, on_right: bool, on_left: bool) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("photo/%s/%d" % [luck, (one["player"] as Player).id])
	var open: Array[String] = ways.filter(func(way: String) -> bool:
		return way != before and (on_left or not way in ["round_left", "round_both"]) and (on_right or not way in ["round_right", "round_both"]))
	var style := open[rng.randi() % open.size()]
	one.merge({"pose": "photo", "style": style, "luck": rng.randi(), "off": OFF_ICE, "turn": rng.randf_range(-13.0, 13.0),
		"mood": PlayerLooks.WINNERS[rng.randi() % PlayerLooks.WINNERS.size()]})
	one["at"] = (one["at"] as Vector3) + Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.05, 0.05))
	if style.begins_with("round"):
		# His hand has to land on the man beside him.
		one["turn"] = float(one["turn"]) * 0.2
	return style


## The champions' leader with the cup over his head and teammates round him.
static func _hoist(league: League, cup: Dictionary, size: Vector2i) -> Dictionary:
	var team := league.team_by_id(str(cup["team"]))
	if team == null:
		return {}
	var leader := league.player_by_id(int(cup["captain"]))
	var others: Array[Player] = []
	for id: Variant in cup["skaters"]:
		var player := league.player_by_id(int(id))
		if player and player != leader and others.size() < 6:
			others.append(player)
	if leader == null or others.size() < 2:
		return {}
	# The cup lies flat over his head, a hand under each end: one at the base and one at the collar. A tall man has it higher.
	var lean := Basis(Vector3(0, 0, 1), deg_to_rad(HOIST_LEAN))
	var high := HOIST_AT * Vector3(1, float(leader.looks["height"]) / 185.0, 1)
	# The middle between his hands is over his head.
	var pose := Transform3D(lean, high - lean * Vector3(0, 0.33, 0))
	var luck := "%s/%s" % [cup["year"], cup["team"]]
	var people: Array = [{"player": leader, "team": team, "at": Vector3.ZERO, "pose": "photo", "off": OFF_ICE, "luck": luck,
		"effort": true, "mood": "cheering", "look": Vector3(0.2, 2.4, -8.5), "hands": {}}]
	# Palms up against the underside, fingers pointing back over his head.
	for grip: Array in [[0.07, 0.220], [0.615, 0.112]]:
		var spot := pose * Vector3(0, float(grip[0]), 0) + Vector3(0, -float(grip[1]), 0)
		people[0]["hands"]["R" if spot.x > 0.0 else "L"] = {"at": spot, "palm": Vector3.UP, "fingers": Vector3(0, 0.1, 1), "out": 1.6}
	var spots: Array[Vector3] = [Vector3(1.05, 0, 0.55), Vector3(-1.05, 0, 0.55), Vector3(1.95, 0, 0.1), Vector3(-1.95, 0, 0.1), Vector3(0.55, 0, 1.25), Vector3(-0.55, 0, 1.25)]
	var first := absi(hash(luck)) % PhotoPose.CHEERING.size()
	for index in others.size():
		var one := {"player": others[index], "team": team, "at": spots[index]}
		_easy(one, [PhotoPose.CHEERING[(first + index) % PhotoPose.CHEERING.size()]], "", luck, false, false)
		one["turn"] = 16.0 * signf(spots[index].x) + float(one["turn"])
		one["effort"] = true
		one["mood"] = "cheering" if index % 3 != 1 else "smile"
		# Half of them look up at the cup, the others at the camera.
		one["look"] = high if index % 2 == 0 else Vector3(0.3, 1.8, -8.5)
		people.append(one)
	var caption := "%s lifts the %s as the %s celebrate." % [leader.full_name(), cup["title"], ("%s %s" % [cup["city"], cup["name"]]).strip_edges()]
	return {
		"key": "hoist/%s/%s/%d/%dx%d" % [cup["year"], cup["team"], people.size(), size.x, size.y], "caption": caption,
		"plan": {"size": size, "camera": [Vector3(0.3, 1.5, -8.5), Vector3(0, 1.42, 0.3), rad_to_deg(2.0 * atan(maxf(2.75 / (float(size.x) / size.y), 1.6) / 8.5))], "people": people,
			"cup": _trophy(league, cup, pose)},
	}


## The scorer of the series-winning goal with his arms up, and whoever set him up behind him.
static func _series_goal(league: League, facts: Dictionary, size: Vector2i) -> Dictionary:
	var goal := deciding_goal(facts)
	var scorer := league.player_by_id(int(str(goal.get("scorer", "-1"))))
	if scorer == null or scorer.is_goalie():
		return {}
	var side := int(goal["side"])
	var team := league.team_by_id(str(facts["teams"][side]["id"]))
	if team == null:
		return {}
	var people: Array = [{"player": scorer, "team": team, "home": side == 0, "at": Vector3(0, 0, 0), "turn": -12.0, "pose": "cheer", "bare": false}]
	var spots: Array = [Vector3(1.35, 0, 1.3), Vector3(-1.5, 0, 1.7)]
	for key: Variant in goal.get("assists", []):
		var helper := league.player_by_id(int(str(key)))
		if helper and not helper.is_goalie() and people.size() <= spots.size():
			people.append({"player": helper, "team": team, "home": side == 0, "at": spots[people.size() - 1], "turn": 20.0 if people.size() == 1 else -25.0, "pose": "cheer", "bare": false})
	var entry: Dictionary = facts["players"][str(goal["scorer"])]
	var series: Dictionary = facts["series"]
	var when := PaperSheet._period_title(int(goal["period"]), int(facts["periods"])).to_lower()
	if int(goal["period"]) <= int(facts["periods"]):
		when = "the " + when
	var caption := "%s scored the goal that won the %s for the %s, at %s of %s." % [_full(entry), "series" if not bool(series["final"]) else str(facts["title"]),
		_word(facts["teams"][side]), PaperText.clock(int(goal["time"])), when]
	return {
		"key": "goal/%s/%s/%s/%dx%d" % [facts["year"], facts["day"], goal["scorer"], size.x, size.y], "caption": caption,
		"plan": {"size": size, "camera": [Vector3(0.7, 1.3, -6.0), Vector3(0, 1.22, 0.4), 23.0], "people": people},
	}


## Two lines passing each other at centre ice, gloves out.
static func _handshake(league: League, facts: Dictionary, size: Vector2i) -> Dictionary:
	var goals: Array = facts["goals"]
	var winner := 0 if int(goals[0]) > int(goals[1]) else 1
	var people: Array = []
	for side in 2:
		var team := league.team_by_id(str(facts["teams"][side]["id"]))
		if team == null:
			return {}
		var found := 0
		for key: String in facts["players"]:
			var entry: Dictionary = facts["players"][key]
			var player := league.player_by_id(int(key))
			if int(entry["side"]) != side or entry.has("sv") or player == null or player.is_goalie() or found >= 3:
				continue
			# One line faces left and the other right, a step apart, each man opposite a gap.
			var along := (found - 1.0) * 2.2 + (-0.5 if side == 0 else 0.5)
			var at := Vector3(along, 0, 0.12 if side == 0 else -0.12)
			# Upright, facing the man opposite, right hand out to where the two hands meet.
			var meet := Vector3((found - 1.0) * 2.2, 1.2, 0)
			people.append({"player": player, "team": team, "home": side == 0, "at": at, "turn": -90.0 if side == 0 else 90.0, "pose": "stand", "bare": false,
				"off": OFF_ICE, "reach": {"R": meet}})
			found += 1
		if found < 2:
			return {}
	var series: Dictionary = facts["series"]
	var caption := "The handshake line after game %s. The %s are out; the %s %s." % [PaperText.number(int(series["game"])), _word(facts["teams"][1 - winner]), _word(facts["teams"][winner]),
		"are champions" if bool(series["final"]) else "move on"]
	return {
		"key": "hands/%s/%s/%dx%d" % [facts["year"], facts["day"], size.x, size.y], "caption": caption,
		"plan": {"size": size, "camera": [Vector3(0.4, 1.6, -9.6), Vector3(0, 1.0, 0), 22.0], "people": people},
	}


## The goalie in his stance in front of his net.
static func _shutout(league: League, facts: Dictionary, size: Vector2i) -> Dictionary:
	var key := shutout_goalie(facts)
	var keeper := league.player_by_id(int(key))
	if keeper == null or not keeper.is_goalie():
		return {}
	var entry: Dictionary = facts["players"][key]
	var side := int(entry["side"])
	var team := league.team_by_id(str(facts["teams"][side]["id"]))
	if team == null:
		return {}
	var red := Color(0.75, 0.1, 0.1)
	var boxes: Array = [
		{"at": Vector3(-0.94, 0.61, 1.1), "size": Vector3(0.07, 1.22, 0.07), "color": red}, {"at": Vector3(0.94, 0.61, 1.1), "size": Vector3(0.07, 1.22, 0.07), "color": red},
		{"at": Vector3(0, 1.22, 1.1), "size": Vector3(1.95, 0.07, 0.07), "color": red}, {"at": Vector3(0, 0.6, 2.0), "size": Vector3(1.9, 1.2, 0.04), "color": Color(0.8, 0.82, 0.85)},
		{"at": Vector3(0, 0.005, 1.1), "size": Vector3(8.0, 0.012, 0.06), "color": red},
	]
	var caption := "%s stopped all %s shots for the %s in the playoff shutout." % [_full(entry), PaperText.number(int(entry["sv"])), _word(facts["teams"][side])]
	return {
		"key": "shutout/%s/%s/%s/%dx%d" % [facts["year"], facts["day"], key, size.x, size.y], "caption": caption,
		"plan": {"size": size, "camera": [Vector3(1.3, 1.15, -4.6), Vector3(0, 0.8, 0.2), 21.0], "people": [{"player": keeper, "team": team, "home": side == 0, "at": Vector3.ZERO, "turn": -10.0, "pose": "ready", "bare": false}], "boxes": boxes},
	}
