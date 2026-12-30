class_name LiveOfficials
extends Officials
## The officials in a game that is played live. It has no script to tell them what is coming: they go by the whistle, the
## goal and where the next faceoff is.

## Whose arm is up for a penalty.
var _caller: Official


## What a linesman has picked up off the ice, who he is, and how long he has been bending down for the next piece.
var _picked: Array[LiveSticks.Piece] = []
var _cleaner: Official
var _bends := 0.0
## How long something, like a net, has kept him from getting any nearer.
var _held_up := 0.0
const PICKS_UP := 0.55


## While play is stopped the linesman who isn't dropping the puck clears lost sticks off the ice.
func _attend(official: Official, sim: MatchDirector) -> void:
	if official != dropper and not official.is_referee and official.duties.is_empty() and _clears_ice(official, sim):
		return
	super(official, sim)


func _clears_ice(official: Official, sim: MatchDirector) -> bool:
	var sticks := (sim as LiveDirector).live.sticks
	if sticks.pieces.is_empty() or (_cleaner != null and _cleaner != official):
		return false
	var next: LiveSticks.Piece
	for piece in sticks.pieces:
		if piece.lies() and not piece.wanted and (next == null or official.pos.distance_squared_to(piece.pos) < official.pos.distance_squared_to(next.pos)):
			next = piece
	official.mood = ""
	if next:
		_cleaner = official
		official.gaze = Vector3(next.pos.x, 0.0, next.pos.y)
		# The nearest he gets to it, which beside a net or the boards is an arm and a half away.
		var ends := next.ends()
		var stand := _open_ice(Geometry2D.get_closest_point_to_segment(official.pos, ends[0], ends[1]))
		_held_up = _held_up + STEP if official.vel.length() < 0.5 and official.pos.distance_to(stand) < 3.0 else 0.0
		# Then he reaches for it from there.
		if official.pos.distance_to(stand) > 0.75 and _held_up < 0.5 and _bends <= 0.0:
			_bends = 0.0
			_skate(official, stand, 6.5, sim)
		else:
			_skate(official, Vector2.INF, 0.0, sim)
			official.mood = "over_dot"
			_bends += STEP
			if _bends >= PICKS_UP:
				_bends = 0.0
				next.carried = true
				next.carried_by = crew.find(official)
				_picked.append(next)
		_look_at(official, next.pos)
		return true
	if _picked.is_empty():
		return false
	var bench := Vector2(Benches.half(_picked[0].side) * 3.0, -MatchDirector.HALF_WIDTH + 0.9)
	_skate(official, bench, 6.5, sim)
	_look_at(official, bench + Vector2(0, -3))
	if official.pos.distance_to(bench) < 1.1:
		for piece in _picked:
			sticks.take_away(piece)
		_picked.clear()
		_cleaner = null
	return true


## Whether it was an offside that stopped play just now.
func _was_offside(sim: LiveDirector) -> bool:
	for i in range(sim.live.events.size() - 1, -1, -1):
		var event := sim.live.events[i]
		if event["time"] < sim.live.played - 0.2:
			return false
		if event["what"] == "offside":
			return true
	return false


## How long the referee points out who it was, and how long he shows each foul. The camera is on him for that.
const POINTS_OUT := 1.4
const SHOWS := 2.3


## How far he skates at most to show it in the open, where everybody can see him.
const MOST_WALK := 9.0
## When, in seconds since the whistle, every foul that was called has been shown.
var _shown_by := 0.0


func is_showing_fouls() -> bool:
	return _phase == MatchDirector.Phase.LINE_UP and _time < _shown_by


## The arm of the referee nearest to a foul is up from the moment he sees it until play stops.
func _watch_icing(sim: MatchDirector) -> void:
	super(sim)
	var live := (sim as LiveDirector).live
	_watch_lines(live)
	var pens := live.pens
	if pens.pending.is_empty():
		_caller = null
		return
	if _caller == null:
		_caller = _nearest(crew.slice(0, 2), pens.pending[0].spot)
	_caller.mood = "arm_up"


## The linesman whose arm is up while an attacker is offside without having touched the puck, and the one who waves off an
## icing, and until when.
var _line_judge: Official
var _waves: Official
var _waves_until := 0.0
var _waved := 0


## A linesman's arm goes up for a delayed offside, and simply comes down when everybody is out again. An icing that isn't one
## is waved off with both arms.
func _watch_lines(live: LiveGame) -> void:
	if live._delayed < 0:
		_line_judge = null
	else:
		if _line_judge == null:
			_line_judge = _nearest(crew.slice(2), Vector2(signf(live.puck_at().x) * MatchDirector.BLUE_LINE, 0))
		_line_judge.mood = "arm_up"
	var waved := 0
	for i in range(live.events.size() - 1, -1, -1):
		var event := live.events[i]
		if event["time"] < live.played - 0.2:
			break
		if event["what"] == "icing_waved_off":
			waved = i + 1
			break
	if waved > _waved:
		_waved = waved
		_waves = _last_up if _last_up else _nearest(crew.slice(2), live.puck_at())
		_waves_until = live.played + 1.0
	if live.played >= _waves_until:
		_waves = null
	if _waves:
		_waves.mood = "wash_out"
	_last_up = _arm_up


## Whose arm was up for an icing a moment ago.
var _last_up: Official


## Whoever has seen the foul blows, points, shows what it was and reports it. A linesman sees the player to the box.
func _plan_call(sim: MatchDirector, calls: Array[Dictionary]) -> void:
	var spot: Vector2 = calls[0]["spot"]
	var lead := _caller if _caller else _nearest(crew.slice(0, 2), spot)
	var from := 0.05
	var shown := ""
	var stand := _clear_stand(sim, lead)
	# There, and turned round to the table.
	var begins := maxf(POINTS_OUT + 0.4, 1.4 + lead.pos.distance_to(stand) / CALM)
	var pointing := _signal(lead, from, POINTS_OUT, "call", spot)
	pointing.spot = stand
	pointing.on_the_way = true
	if begins > POINTS_OUT:
		_signal(lead, POINTS_OUT, begins, "", Vector2(stand.x, 40.0)).spot = stand
	from = begins
	for call in calls.slice(0, 2):
		shown = FOULS.get(call["foul"], "")
		# To the scorers' table, and so to the camera.
		_signal(lead, from + 0.05, from + SHOWS, shown, Vector2(stand.x, 40.0))
		from += SHOWS
	_shown_by = from
	_report(lead, from, shown)
	if sim.stoppage:
		# The picture is his until the last foul has been shown. Whoever goes off comes after that.
		for shot in sim.stoppage.shots:
			var later := maxf(from + 0.1 - float(shot["from"]), 0.0)
			shot["from"] = float(shot["from"]) + later
			shot["until"] = float(shot["until"]) + later
		sim.stoppage.shots.push_front({"who": -1 - crew.find(lead), "from": begins - 0.1, "until": from, "wide": false, "signal": true, "facing": Vector2(0, 1)})
	var guilty := sim.skater_for((calls[0]["man"] as LiveGame.Man).player.id)
	if guilty:
		_signal(_nearest(crew.slice(2), guilty.pos), 0.8, 7.0, "", Vector2.INF).beside = guilty


## Where a referee can show a foul with nobody around him or between him and the camera, and not too far off.
func _clear_stand(sim: MatchDirector, official: Official) -> Vector2:
	var best := official.pos
	var least := INF
	for x in range(-22, 23, 2):
		for y in range(-6, 5, 3):
			var spot := _open_ice(Vector2(x, y))
			var far := official.pos.distance_to(spot)
			var cost := far * 0.45 + 10.0 * maxf(far - MOST_WALK, 0.0)
			# They all come to the next faceoff.
			cost += 1.2 * maxf(6.0 - spot.distance_to(sim.faceoff_spot), 0.0)
			for skater in sim.skaters:
				var there := skater.pos + skater.vel * 0.8
				cost += 2.0 * maxf(3.0 - spot.distance_to(there), 0.0)
				if there.y > spot.y and absf(there.x - spot.x) < 2.0:
					cost += 1.5
			if cost < least:
				least = cost
				best = spot
	return best


func _change_phase(sim: MatchDirector) -> void:
	_picked.clear()
	_cleaner = null
	_bends = 0.0
	var law: LiveRules = (sim as LiveDirector).live.law # RULES
	if law.stage == LiveRules.Stage.OVER:
		# Nobody drops a puck any more.
		dropper = null
	if sim.phase != MatchDirector.Phase.LINE_UP:
		super(sim)
		return
	_phase = sim.phase
	_time = 0.0
	_shown_by = 0.0
	var arm_was := _arm_up # RULES
	_arm_up = null
	for official in crew:
		official.duties.clear()
		official.mood = ""
	if law.stage == LiveRules.Stage.OVER and not sim.live.puck.in_net:
		_gather(1.5)
		return
	var calls := (sim as LiveDirector).live.pens.called
	if not calls.is_empty() and sim.celebrating < 0:
		_plan_call(sim, calls)
	elif law.was_icing:
		var up := arm_was if arm_was else _furthest(crew.slice(2), sim.puck)
		_signal(crew[2] if up == crew[3] else crew[3], 0.1, 1.3, "blow", sim.puck)
		_signal(up, 0.0, 1.9, "arm_up", sim.puck)
	elif _was_offside(sim as LiveDirector):
		var line := Vector2(signf(sim.puck.x) * MatchDirector.BLUE_LINE, 0)
		var judge := _nearest(crew.slice(2), line)
		_signal(judge, 0.05, 1.1, "blow", sim.puck)
		# Along the blue line, to the other side of the ice.
		_signal(judge, 1.2, 2.6, "point", Vector2(line.x, -signf(judge.pos.y) * MatchDirector.HALF_WIDTH))
	elif law._on_break:
		_signal(_nearest(crew.slice(0, 2), sim.puck), 0.1, 1.2, "blow", sim.puck)
		var meet_until := maxf(sim.time_to_faceoff() - 2.5, 0.0)
		_gather(1.5)
		for official in crew:
			for duty in official.duties:
				duty.until = minf(duty.until, meet_until)
	elif sim.celebrating >= 0:
		var net := Vector2(sim.attack_direction(sim.celebrating) * MatchDirector.GOAL_LINE, 0)
		var lead := _nearest(crew.slice(0, 2), net)
		_signal(lead, 0.15, 2.4, "point_net", net)
		_report(lead, 2.9, "")
	else:
		_signal(_nearest(crew.slice(0, 2), sim.puck), 0.1, 1.2, "blow", sim.puck)
	_caller = null
	if law.stage != LiveRules.Stage.OVER: # RULES
		_choose_dropper(sim)


# RULES
## A new period is no reason for them to be somewhere else at once: they have the whole break to skate there.
func step(sim: MatchDirector) -> void:
	if _period > 0:
		_period = sim.period
	super(sim)
