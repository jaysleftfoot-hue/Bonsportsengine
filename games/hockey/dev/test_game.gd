class_name TestGame
extends LiveGame
## A live game for the test rink: the same engine, with only the men a test needs on the ice, and up to the hit they can be made to skate
## exactly where the test wants them.

## Only some of them are on the ice: nobody changes and there is no offside.
var is_drill := false
## Several pairs beside each other. Nobody thinks and nobody has the puck: they come, they hit, and they glide on.
var in_lanes := false
## Man -> the speed he keeps until his hit, in m/s.
var tracks := {}
## [who hits, who is hit] for each pair, and whether the ones who are hit see it coming. "" leaves it to them.
var pairs: Array[Array] = []
var sees := ""
## Men who turn when they are told to: { man, way, goes (m/s), turns: [[when, which way], ...], took: [seconds, ...] }.
var turners: Array[Dictionary] = []


func _change_lines() -> void:
	if not is_drill:
		super()


func _offside() -> void:
	if not is_drill:
		super()


## Whether this man has hit somebody, or anybody has.
func has_hit(who: Man = null) -> bool:
	return events.any(func(event: Dictionary) -> bool: return event["what"] == "hit" and (who == null or event["player"] == who.player.id))


## Whether every pair is done.
func is_done() -> bool:
	return pairs.all(func(pair: Array) -> bool: return has_hit(pair[0])) if not pairs.is_empty() else has_hit()


func _think() -> void:
	for pair in pairs:
		if not has_hit(pair[0]):
			pair[0].commits = true
			pair[0].commits_until = clock + 1.0
			pair[0].poke_at = clock + 1.0
			if pair[1] in tracks:
				pair[1].think_at = clock + 1.0
	if in_lanes:
		for man in men:
			man.want = Vector2.ZERO
			man.look = man.facing
		return
	super()


func _makes_room() -> void:
	if not in_lanes:
		super()
	for pair in pairs:
		if has_hit(pair[0]):
			tracks.erase(pair[0])
			tracks.erase(pair[1])
		elif sees != "":
			pair[1].checker = pair[0]
			pair[1].checker_at = clock
			pair[1].sees_check = sees == "yes"
	for one in turners:
		var man: Man = one["man"]
		for i in one["turns"].size():
			if played >= one["turns"][i][0]:
				one["way"] = one["turns"][i][1]
				if one["took"].size() == i and absf(man.facing.angle_to(one["way"])) < deg_to_rad(8.0):
					one["took"].append(played - one["turns"][i][0])
		man.want = (one["way"] as Vector2) * one["goes"]
		man.look = one["way"]
	for man: Man in tracks:
		man.vel = tracks[man]
		man.want = tracks[man]
		man.look = tracks[man] if (tracks[man] as Vector2).length() > 0.1 else man.facing


## The game only looks at checks on the man with the puck. In lanes each of them is that man for a moment, so it is the game's own check that
## decides what happens.
func _check() -> void:
	if not in_lanes:
		super()
		return
	var held := owner
	for pair in pairs:
		if not has_hit(pair[0]):
			owner = pair[1]
			super()
	owner = held


## Nobody goes round anybody here: they skate at each other on purpose.
func _steer_clear() -> void:
	if not in_lanes:
		super()
