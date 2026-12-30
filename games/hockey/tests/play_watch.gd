class_name PlayWatch
extends RefCounted
## Watches a live game from outside and counts good and bad decisions of each side. It changes nothing in the game.
## Used by live_iq_tests.gd.

## Looks this often at where everybody is, in steps.
const EVERY := 4
const SETTLED := 2.5

var game: LiveGame
## One dictionary for each side.
var count: Array[Dictionary] = [{}, {}]
var _step := 0
var _doing := ""
var _by: LiveGame.Man
var _side := -1
var _seen := 0
## When the puck last came into the end it is in.
var _came_in := 0.0
var _in := 0.0


func _init(of: LiveGame) -> void:
	game = of


func add(side: int, key: String, by := 1.0) -> void:
	count[side][key] = float(count[side].get(key, 0.0)) + by


## Call after every step of the game.
func look() -> void:
	_step += 1
	for i in range(_seen, game.events.size()):
		var event := game.events[i]
		if event["what"] == "shot":
			add(event["side"], "xg", event["odds"])
			if event["odds"] > 0.09:
				add(event["side"], "chances")
	_seen = game.events.size()
	var man := game.owner
	if absf(game.puck_at().x) < LiveGame.BLUE:
		_came_in = game.clock
	if man == null or game.phase != LiveGame.Phase.PLAY or man.role == "G":
		_doing = ""
		return
	if _side != -1 and _side != man.side:
		add(_side, "lost")
	_side = man.side
	if not game.coach.is_even(0) or not game.coach.is_even(1):
		_doing = man.doing
		_by = man
		_in = man.pos.x * game.dir(man.side)
		return
	if man.doing != "" and (_doing != man.doing or _by != man):
		_decision(man)
	var ahead := man.pos.x * game.dir(man.side)
	if _by == man and _in <= LiveGame.BLUE and ahead > LiveGame.BLUE:
		_entry(man)
	_in = ahead
	_doing = man.doing
	_by = man
	if _step % EVERY == 0:
		_places(man)


## He has made up his mind: was it a good idea?
func _decision(man: LiveGame.Man) -> void:
	var at := game.puck_at()
	if man.doing == "pass":
		add(man.side, "sets_pass")
		var to := man.do_to
		if game._lane(at, to.pos + to.vel * 0.3, man.side) < 0.45:
			add(man.side, "into_cover")
		if cover_of(to, to.pos) < 1.5:
			add(man.side, "to_covered")
	elif man.doing == "shoot":
		add(man.side, "sets_shot")
		if man.role in ["LD", "RD"]:
			add(man.side, "by_defense")
		var lane := game._shot_lane(at, man.side)
		if lane < 0.5:
			add(man.side, "into_pads")
			if better_man(man):
				add(man.side, "pads_open")
	else:
		add(man.side, "dumps")


## How near the nearest opponent is to this place.
func cover_of(man: LiveGame.Man, spot: Vector2) -> float:
	var near := INF
	for other in game.sides[1 - man.side].on:
		if other.role != "G" and other.down <= 0.0:
			near = minf(near, other.pos.distance_to(spot))
	return near


## A mate in the zone with nobody on him, a clear lane to him and at least as good a look at the net.
func better_man(man: LiveGame.Man) -> LiveGame.Man:
	var at := game.puck_at()
	var mine := game.chance_from(at, man.side) * game._shot_lane(at, man.side)
	for mate in game.sides[man.side].on:
		if mate == man or mate.role == "G" or mate.down > 0.0 or mate.pos.x * game.dir(man.side) < LiveGame.BLUE + 0.3:
			continue
		if game._lane(at, mate.pos + mate.vel * 0.3, man.side) > 0.6 and cover_of(mate, mate.pos) > 2.0 and game.chance_from(mate.pos, man.side) * game._shot_lane(mate.pos, man.side) > mine + 0.01:
			return mate
	return null


## The puck is carried in: how close the nearest defender ahead of him is, and whether they are outnumbered.
func _entry(man: LiveGame.Man) -> void:
	var them := 1 - man.side
	var way := game.dir(man.side)
	var gap := 12.0
	var back := 0
	for other in game.sides[them].on:
		if other.role != "G" and other.down <= 0.0 and (other.pos.x - man.pos.x) * way > -0.5:
			back += 1
			gap = minf(gap, other.pos.distance_to(man.pos))
	var up := 0
	for mate in game.sides[man.side].on:
		if mate.role != "G" and (mate.pos.x - man.pos.x) * way > -7.0:
			up += 1
	add(them, "entries_against")
	add(them, "gap", gap)
	if back <= 2 and up > back:
		add(them, "odd_against")


## Who stands where.
func _places(man: LiveGame.Man) -> void:
	var them := 1 - man.side
	var net := game.net_of(them)
	var way := game.dir(man.side)
	var at := game.puck_at()
	add(man.side, "looks_with")
	var help := 0
	for mate in game.sides[man.side].on:
		if mate != man and mate.role != "G" and mate.down <= 0.0 and mate.pos.distance_to(man.pos) < 18.0 and cover_of(mate, mate.pos) > 1.6 and game._lane(at, mate.pos, man.side) > 0.5:
			help += 1
	if help == 0:
		add(man.side, "no_outlet")
	add(man.side, "outlets", help)
	# On the rush the defenders are still between their blue line and the net. This is about when they have had time to set up.
	if man.pos.distance_to(net) > 20.0 or man.pos.x * way < LiveGame.BLUE or game.clock - _came_in < SETTLED:
		return
	add(them, "looks")
	var front := net + net.direction_to(at) * 3.5
	var close := 0
	var slot := false
	for other in game.sides[them].on:
		if other.role == "G" or other.down > 0.0:
			continue
		if other.pos.distance_to(man.pos) < 2.6:
			close += 1
		if other.pos.distance_to(front) < 4.0:
			slot = true
	if close >= 2 and man.pos.distance_to(net) > 7.0:
		add(them, "two_on_one")
	if not slot:
		add(them, "slot_empty")
	var free := false
	for mate in game.sides[man.side].on:
		if mate == man or mate.role == "G":
			continue
		var cover := cover_of(mate, mate.pos)
		if game.chance_from(mate.pos, man.side) > 0.07 and cover > 2.5:
			free = true
		if mate.pos.distance_to(net) > 13.0 and mate.pos.x * way > LiveGame.BLUE + 0.3:
			add(them, "points")
			if cover > 5.0 and game._shot_lane(mate.pos, man.side) > 0.6:
				add(them, "points_open")
	if free:
		add(them, "free_in_slot")


## Everything counted, with the box score.
func total(side: int) -> Dictionary:
	var all := count[side].duplicate()
	for key: String in ["goals", "shots", "attempts", "blocked", "passes", "passes_made", "takeaways", "offsides", "hits"]:
		all[key] = float(game.stats[key][side])
	return all
