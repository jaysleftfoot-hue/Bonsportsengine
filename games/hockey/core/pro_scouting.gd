class_name ProScouting
extends RefCounted
## What the user's pro scouts know about the other teams: how they play, who is good at what, and how to beat them. There are
## points to spend on opponents every week, and whatever isn't spent goes to the next ones on the schedule. Teams change what
## they do, so what is known about a team fades, but what is known about its players stays for the season.
##
## A well scouted opponent is easier to play against: the coach knows what to prepare for. Computer teams always know a usual
## amount about everybody, so a GM who does nothing is about even with them.

const FULL := 400
const MOST_A_WEEK := 200
const STEPS: Array[int] = [0, 50, 100, 200]
const WEEK := 7
## From which share of a full report each part is known.
const SYSTEMS := 0.25
const SPECIAL_TEAMS := 0.5
const PLAYERS := 0.75
const PLAN := 1.0
## Every rating of an opponent's player is known from this share on. Some of them everybody can see.
const PUBLIC := 0.35
## What fades every week, and what is left over the summer of what is known about players.
const FADES := 0.07
const KEPT := 0.4
## What a team learns by playing against another.
const SEEN_LIVE := 30.0
## How the points nobody planned are shared between the next opponents.
const NEXT: Array[float] = [0.65, 0.35]
## What computer teams know, and the rating points for every player in a game for knowing everything instead of nothing.
const USUAL := 0.5
const WORTH := 0.7


# --- Knowing ---

static func points(league: League) -> int:
	var usual := int(league.rules.get("pro_scouting_points", 300))
	return usual + roundi(AmateurScouts.total(league, "pro_points")) if usual > 0 else 0


static func is_on(league: League) -> bool:
	return points(league) > 0


## What a team knows about another, from 0 to 1.
static func share(us: Team, them: Team) -> float:
	if us == null or them == null:
		return 1.0
	if us.reports == null:
		return clampf(USUAL + Staff.effect(us, "film"), SPECIAL_TEAMS, 1.0)
	return clampf(float((us.reports as Dictionary).get(them.id, 0.0)) / FULL, 0.0, 1.0)


## The rating points every player of a team gets because of what is known about the opponent.
static func edge(us: Team, them: Team) -> float:
	if us.reports == null and us.staff.is_empty():
		return 0.0
	return (share(us, them) - USUAL) * WORTH


## The most that was ever known about a team this season, for its players.
static func seen(league: League, team: Team) -> float:
	if team == null or team == league.user_team or not is_on(league):
		return 1.0
	return clampf(float(league.pro_seen.get(team.id, 0.0)) / FULL, 0.0, 1.0)


## Whether the GM can see a rating of a player. He knows his own men, and everyone has seen the free agents play.
static func knows(league: League, player: Player, key: String) -> bool:
	var team := league.team_of(player)
	if team == null or team == league.user_team or not is_on(league):
		return true
	if not player.is_goalie():
		key = Skills.main_of(key)
	return _order(player).find(key) < ceili(known_share(league, player) * _order(player).size() - 0.001)


static func known_share(league: League, player: Player) -> float:
	return clampf(PUBLIC + seen(league, league.team_of(player)) / PLAYERS * (1.0 - PUBLIC), 0.0, 1.0)


## The ratings in the order they are found out: what stands out most first.
static func _order(player: Player) -> Array[String]:
	var keys: Array[String] = []
	keys.assign(Player.GOALIE_RATINGS if player.is_goalie() else Skills.MAIN.keys())
	var middle := player.overall()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var x := absf(player.rating(a) - middle) + absi(hash("%d/%s" % [player.id, a])) % 9
		var y := absf(player.rating(b) - middle) + absi(hash("%d/%s" % [player.id, b])) % 9
		return x > y if x != y else a < b)
	return keys


# --- Planning ---

static func planned(league: League) -> int:
	var total := 0
	for amount: int in league.pro_board.values():
		total += amount
	return total


## Changes what is spent on a team every week. Returns what is wrong, or "".
static func plan(league: League, team: Team, amount: int) -> String:
	if team == league.user_team:
		return "You know your own team."
	amount = clampi(amount, 0, MOST_A_WEEK)
	if planned(league) - int(league.pro_board.get(team.id, 0)) + amount > points(league):
		return "Your pro scouts only have %d points a week." % points(league)
	if amount == 0:
		league.pro_board.erase(team.id)
	else:
		league.pro_board[team.id] = amount
	return ""


## The next opponents, soonest first, each once. In the playoffs that is one team.
static func coming(league: League, count := 2) -> Array[Team]:
	var found: Array[Team] = []
	for fixture in league.fixtures:
		if fixture.result == null and fixture.involves(league.user_team):
			var other := fixture.away if fixture.home == league.user_team else fixture.home
			if not other in found:
				found.append(other)
				if found.size() >= count:
					break
	return found


## The scouts report back every day.
static func daily(league: League) -> void:
	if league.user_team == null or not is_on(league):
		return
	connect_reports(league)
	var speed := (1.0 + Staff.effect(league.user_team, "film") + AmateurScouts.total(league, "film")) / WEEK
	var left := float(points(league))
	for id: String in league.pro_board:
		var spent := minf(float(league.pro_board[id]), left)
		left -= spent
		# Nothing is lost on a team that is known inside out.
		left += _add(league, id, spent * speed) / speed
	var next := coming(league, 6)
	var used := 0
	for team in next:
		if left <= 0.5 or used >= NEXT.size() and float(league.pro_known.get(team.id, 0.0)) >= FULL:
			continue
		var wanted := left * (NEXT[used] / (NEXT[used] + (NEXT[1] if used == 0 else 0.0))) if used < NEXT.size() else left
		left -= wanted
		left += _add(league, team.id, wanted * speed) / speed
		used += 1
	if league.day % WEEK == 0:
		var fades := FADES * clampf(1.0 - AmateurScouts.total(league, "memory"), 0.2, 1.0)
		for id: String in league.pro_known:
			league.pro_known[id] = snappedf(float(league.pro_known[id]) * (1.0 - fades), 0.01)


## Returns what was too much.
static func _add(league: League, id: String, amount: float) -> float:
	var before := float(league.pro_known.get(id, 0.0))
	var now := minf(before + amount, FULL)
	league.pro_known[id] = snappedf(now, 0.01)
	league.pro_seen[id] = maxf(float(league.pro_seen.get(id, 0.0)), league.pro_known[id])
	return maxf(before + amount - FULL, 0.0)


static func game_over(league: League, fixture: Fixture) -> void:
	if league.user_team and is_on(league) and fixture.involves(league.user_team):
		_add(league, (fixture.away if fixture.home == league.user_team else fixture.home).id, SEEN_LIVE)


## A new season: teams have changed, and only some of what was known about players still holds.
static func new_year(league: League) -> void:
	for id: String in league.pro_seen:
		league.pro_seen[id] = snappedf(float(league.pro_seen[id]) * KEPT, 0.01)
	for id: String in league.pro_known:
		league.pro_known[id] = snappedf(float(league.pro_known[id]) * KEPT, 0.01)


## A GM starts with what the scouts of his new team know, which is a little about everybody.
static func hire(league: League) -> void:
	for team in league.teams:
		team.reports = null
	league.pro_board.clear()
	league.pro_known.clear()
	league.pro_seen.clear()
	for team in league.teams:
		if team != league.user_team:
			league.pro_known[team.id] = FULL * 0.2
			league.pro_seen[team.id] = FULL * 0.3
	connect_reports(league)


## Games look at Team.reports. They only read it.
static func connect_reports(league: League) -> void:
	for team in league.teams:
		team.reports = league.pro_known if team == league.user_team and is_on(league) else null
	if league.user_team and is_on(league) and league.pro_known.is_empty():
		for team in league.teams:
			if team != league.user_team:
				league.pro_known[team.id] = FULL * 0.2
				league.pro_seen[team.id] = FULL * 0.3


# --- The report on a team ---

## What a group of players is good or bad at, next to the other teams: { what, ours, place, good, how }, best first.
## `how` is what to do about it.
const AREAS := {
	"legs_f": ["Fast forwards", "Slow forwards", "Get everyone back, and don't pinch.", "Skate. Rushes will be there all night."],
	"legs_d": ["Mobile defensemen", "Slow defensemen", "Don't chase them. Take away the middle instead.", "Send two forwards in hard, and carry the puck in wide."],
	"hands_f": ["Skilled forwards", "Forwards who fight the puck", "Stay between them and the net. Reaching gets you beaten.", "Press them, they give it away."],
	"hands_d": ["Defensemen who move the puck", "Defensemen who panic with the puck", "A trap works better than a chase.", "Forecheck hard. The puck will come."],
	"size_f": ["Heavy forwards", "Light forwards", "Move the puck early along the boards.", "Lean on them in the corners."],
	"size_d": ["Heavy defensemen", "Light defensemen", "Beat them with speed, not in the corners.", "Shoot it in and work the corners."],
	"shot_f": ["Forwards who can shoot", "Forwards who can't finish", "Block lanes and pack the slot.", "Let them shoot from outside."],
	"shot_d": ["Big shots from the blue line", "No threat from the blue line", "Man to man. Don't leave the points alone.", "Pack the slot and leave them the blue line."],
	"guard_d": ["Defensemen who win their battles", "Defensemen who lose their man", "Be patient, or take shots from the points.", "Attack one on one."],
	"goalie": ["A goalie who steals games", "A shaky goalie", "Wait for better chances, and stand in front of him.", "Shoot from everywhere."],
}


static func areas(league: League, team: Team) -> Array[Dictionary]:
	var levels := {}
	for other in league.teams:
		var lineup := other.lineup()
		var book := Tactics.read_team(other, lineup)
		var goalie: Player = lineup["goalie"]
		for key: String in AREAS:
			(levels.get_or_add(key, {}) as Dictionary)[other] = float(goalie.overall()) if key == "goalie" and goalie else (0.0 if key == "goalie" else float(book.get(key)))
	var found: Array[Dictionary] = []
	for key: String in AREAS:
		var own: float = levels[key][team]
		var place := 1
		for other: Team in levels[key]:
			place += 1 if levels[key][other] > own else 0
		var share_of := (place - 1) / maxf(league.teams.size() - 1, 1.0)
		var good := share_of < 0.5
		found.append({"key": key, "place": place, "good": good, "far": absf(share_of - 0.5) * 2.0, "what": AREAS[key][0 if good else 1], "how": AREAS[key][2 if good else 3]})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["far"] > b["far"])
	return found


## Answers to what they usually do: "topic/choice" of theirs -> [topic, choice of ours, why].
const ANSWERS := {
	"forecheck/aggressive": ["breakout", "stretch", "They send two men deep. One long pass and they are gone."],
	"forecheck/trap": ["attack", "cycle", "Nobody skates through their trap. Shoot it in and go get it."],
	"attack/rush": ["forecheck", "trap", "They live off the rush. Close the middle."],
	"attack/cycle": ["breakout", "safe", "They wear teams down in the corners. Get the puck out, no matter how."],
	"attack/points": ["defense", "pressure", "Everything goes through their blue line. Stay on those men."],
	"defense/collapse": ["attack", "points", "They pack the slot, which leaves our points open."],
	"defense/pressure": ["attack", "cycle", "They chase their men, so one lost man is alone. Keep it moving down low."],
	"backcheck/high": ["backcheck", "hard", "One of theirs stays up the ice. Don't lose him."],
	"power_play/umbrella": ["penalty_kill", "diamond", "Their power play shoots from up high. A diamond gets in the way."],
	"power_play/overload": ["penalty_kill", "box", "Their power play works one side down low. A box holds."],
}


## How to beat them: { topic, choice, why }. The first answer to each question counts.
static func answers(team: Team) -> Array[Dictionary]:
	var theirs := Tactics.plan_for(team)
	var found: Array[Dictionary] = []
	for topic: String in theirs:
		var answer: Array = ANSWERS.get("%s/%s" % [topic, theirs[topic]], [])
		if not answer.is_empty() and not found.any(func(entry: Dictionary) -> bool: return entry["topic"] == answer[0]):
			found.append({"topic": answer[0], "choice": answer[1], "why": answer[2]})
	return found


# --- The report on a player ---

## What to do about someone who is very good at something, and what to do to someone who is bad at it.
const PLAY_HIM := {
	"offensive_iq": ["Give him no time. He always finds the open man.", "Let him have the puck, he will force something."],
	"defensive_iq": ["Don't try to pass through him.", "Get in behind him. He loses his man."],
	"skating": ["Give him a cushion and keep him outside.", "Take him on wide with speed."],
	"acceleration": ["Don't let him get a step.", "Beat him to loose pucks."],
	"shooting": ["Take away his shot in the slot.", "Leave him the shot, take the pass."],
	"wrist_power": ["Close the gap before he can let it go.", ""],
	"slap_power": ["Get in his shooting lane early.", ""],
	"quick_release": ["Stay on his stick. He needs no time to shoot.", "Press him. He takes long to get a shot away."],
	"pass_accuracy": ["Cut off his options before he looks up.", "Press him. His passes go astray."],
	"deking": ["Play the body, not the puck.", "Stand him up. He won't get around you."],
	"puck_control": ["Don't wait for him to lose it.", "Poke at it. He loses the puck."],
	"puck_protection": ["Send a second man, one won't get it off him.", "Reach in. He leaves the puck open."],
	"strength": ["Stay out of battles with him along the boards.", "Lean on him along the boards."],
	"balance": ["Take the puck, he won't go down.", "Hit him. He loses his feet."],
	"checking_power": ["Keep your head up around him.", ""],
	"defending": ["Go around his side of the ice.", "Attack him one on one."],
	"gap_control": ["Dump it in on his side.", "Carry it in on his side, he backs off."],
	"stick_checking": ["Protect the puck, his stick is everywhere.", "Take him on, his stick is no danger."],
	"faceoffs": ["Send your best man to the dot against him.", "You will win your faceoffs against him."],
	"reflexes": ["Get him moving before you shoot.", "Shoot quickly, he is slow to react."],
	"positioning": ["Make him move side to side.", "Pick your corners, he leaves room."],
	"goalie_iq": ["Fool him with a pass. He reads every shot.", "Shoot through traffic. He finds the puck late."],
	"butterfly": ["Shoot high, he takes away the ice.", "Keep it low, he is slow to his pads."],
	"stand_up": ["Get close. He stops everything from far out.", "Shoot from the point. He is weak on his feet."],
	"rebounds": ["The first shot has to go in.", "Crash the net. He leaves rebounds."],
}


## What he does well and badly: { good: [[rating title, what to do]], bad: [...] }, compared with what is usual at his
## position. Only for a well scouted team, or anyone whose ratings are all known.
static func player_report(league: League, player: Player, usual: Dictionary) -> Dictionary:
	var gaps := {}
	for key: String in PLAY_HIM:
		if player.is_goalie() == (key in Player.GOALIE_RATINGS) and PLAY_HIM.has(key) and usual.has(key) and knows(league, player, key):
			gaps[key] = player.rating(key) - float(usual[key])
	var keys := gaps.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return gaps[a] > gaps[b] if gaps[a] != gaps[b] else a < b)
	var found := {"good": [], "bad": []}
	for key: String in keys.slice(0, 2):
		if gaps[key] >= 3.0:
			found["good"].append([Player.full_title(key), PLAY_HIM[key][0]])
	keys.reverse()
	for key: String in keys:
		if gaps[key] <= -3.0 and PLAY_HIM[key][1] != "" and found["bad"].size() < 2:
			found["bad"].append([Player.full_title(key), PLAY_HIM[key][1]])
	return found


## The players a team is built around, best first.
static func key_players(team: Team, count := 5) -> Array[Player]:
	var everyone := team.roster.duplicate()
	everyone.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall() if a.overall() != b.overall() else a.id < b.id)
	return everyone.slice(0, count)
