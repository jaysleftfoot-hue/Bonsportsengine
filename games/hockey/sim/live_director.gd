class_name LiveDirector
extends MatchDirector
## Lets the 3D view watch a LiveGame. Everything the figures, the puck, the nets and the camera read from a MatchDirector
## is filled in here from the live game, one step at a time. Nothing is acted out: what is shown is what is happening.

var live: LiveGame

const LONG_WAIT := 99.0

var _by_id := {}
var _events_seen := 0
var _had: LiveGame.Man
var _draw_won := -1
var _draw_way := Vector2.ZERO
var _draws := 0
var _speed_was := Vector2.ZERO
var _was_playing := false
var _men := {}
var _stick_was := {}


## Where the game has his blade, and whether it is away from where he usually holds it.
func blade_of(skater: Skater) -> Vector2:
	var man: LiveGame.Man = _men.get(skater.player.id)
	return man.stick if man else Vector2.INF


## Whether he has only one hand on his stick.
func one_hand(skater: Skater) -> bool:
	var man: LiveGame.Man = _men.get(skater.player.id)
	return man != null and man.one_hand


## Where his blade is drawn: the game's blade, carried along with the figure between the game's steps so that it moves
## as smoothly as he does. `at` is where the figure is drawn and `ahead` how far into the step the picture is.
func blade_seen(skater: Skater, at: Vector2, ahead: float) -> Vector2:
	var man: LiveGame.Man = _men.get(skater.player.id)
	if man == null:
		return Vector2.INF
	var share := clampf(ahead / STEP, 0.0, 1.0)
	var before: Array = _stick_was.get(skater.player.id, [man.facing, man.reach])
	var facing := (before[0] as Vector2).slerp(man.facing, share) if (before[0] as Vector2).dot(man.facing) > -0.99 else man.facing
	var reach := (before[1] as Vector2).lerp(man.reach, share)
	return at + facing * 0.95 + facing.orthogonal() * BLADE.x + reach


## Where along his blade the puck is, from the heel (less than 0) to the toe, in metres.
func along_blade(skater: Skater) -> float:
	var man: LiveGame.Man = _men.get(skater.player.id)
	return man.along if man and man == live.owner and man.role != "G" else 0.0


## He has lost his stick, and whether he still has the top half of it in his hands.
func is_bare(skater: Skater) -> bool:
	var man: LiveGame.Man = _men.get(skater.player.id)
	return man != null and man.bare


func holds_half(skater: Skater) -> bool:
	for piece in live.sticks.pieces:
		if piece.held > 0.0 and piece.player == skater.player:
			return true
	return false


## How far his blade is from where he usually holds it, eased between the game's steps. The figure adds this to wherever
## its own motion has the stick, so the stick is never dragged round his body to match the game's idea of his facing.
func reach_seen(skater: Skater, ahead: float) -> Vector2:
	var man: LiveGame.Man = _men.get(skater.player.id)
	if man == null:
		return Vector2.ZERO
	var before: Array = _stick_was.get(skater.player.id, [man.facing, man.reach])
	return (before[1] as Vector2).lerp(man.reach, clampf(ahead / STEP, 0.0, 1.0))


## Lining up a pass or a shot, or following through.
func aims(skater: Skater) -> bool:
	var man: LiveGame.Man = _men.get(skater.player.id)
	return man != null and man.down <= 0.0 and ((man.doing != "" and man.swings and not man.back_move) or live.clock < man.follow_until)


func reaches(skater: Skater) -> bool:
	var man: LiveGame.Man = _men.get(skater.player.id)
	return man != null and man.reach.length() > 0.04


static func create(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> LiveDirector:
	# Rolled for nothing, so that the same luck still gives the same game as before.
	rng.randi()
	var director := LiveDirector.new(home, away, rules)
	director._begin(home, away, rules, rng)
	return director


## The test rink, an exhibition or a trial plays a game of its own here, see TestDirector.
func _new_game(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> LiveGame:
	return LiveGame.new(home, away, rules, rng)


func _begin(home: Team, away: Team, rules: Dictionary, rng: RandomNumberGenerator) -> void:
	live = _new_game(home, away, rules, rng)
	skaters.clear()
	stoppage = null
	sent_off = null
	carrier = null
	celebrating = -1
	dressed = [[], []]
	for side in 2:
		var squad := live.sides[side]
		for unit: Array in squad.lines + squad.pairs:
			for man: LiveGame.Man in unit:
				dressed[side].append(man.player)
		dressed[side].append(squad.goalie.player)
		for other in squad.team.depth("G"):
			# The other goalie is on the bench, in case.
			if other != squad.goalie.player and other.is_healthy():
				dressed[side].append(other)
				break
	_sync(Vector3.ZERO, true)


func attack_direction(side: int) -> float:
	return live.dir(side) if live else super(side)


func time_to_faceoff() -> float:
	if live.law.in_shootout() or live.law.stage == LiveRules.Stage.OVER: # RULES: the puck lies on the dot, and nobody drops it.
		return LONG_WAIT
	return live._wait if live.phase == LiveGame.Phase.WAIT else 0.0


func from_faceoff(ahead: float) -> float:
	if live.law.in_shootout() or live.law.stage == LiveRules.Stage.OVER: # RULES: nobody gets ready for a draw.
		return INF
	if live.phase == LiveGame.Phase.WAIT:
		return minf(ahead - live._wait, -0.001)
	return live.clock - live._dropped_at + ahead if live.phase == LiveGame.Phase.PLAY and _draw_won >= 0 else INF


func last_draw() -> Array:
	return [_draw_won, _draw_way, _draw_salt()]


## Different for every faceoff of every game. It is read off the game's dice and never rolls them.
func _draw_salt() -> int:
	return hash([live._rng.seed, _draws + (1 if live.phase == LiveGame.Phase.WAIT else 0)])


func is_period_over() -> bool:
	return live.law.is_break() or live.law.in_shootout() # RULES


## Hurt, and gone for the rest of the game.
func is_hurt(id: int) -> bool:
	for man in live.men:
		if man.player.id == id:
			return man.hurt
	return false


## In the penalty box.
func is_boxed(id: int) -> bool:
	for each in live.pens.box:
		if each.man.player.id == id:
			return true
	return false


func is_covered() -> bool:
	# Under a goalie who is lying on it, or in his glove.
	if live.phase != LiveGame.Phase.WAIT or live._wait < LiveGame.FETCHED:
		return false
	for man in live.men:
		if man.role == "G" and (man.covering or live._caught_by == man) and live.puck_at().distance_to(man.pos) < 0.5:
			return true
	return false


func clock_share() -> float:
	return clampf(1.0 - live.played / live.period_length, 0.0, 1.0)


func step() -> void:
	for skater in skaters:
		skater.was = skater.pos
		skater.was_vel = skater.vel
	thuds.clear()
	var from := Vector3(puck.x, puck_height, puck.y)
	_was_playing = live.phase == LiveGame.Phase.PLAY
	_stick_was.clear()
	for man in live.men:
		_stick_was[man.player.id] = [man.facing, man.reach]
	if not live.is_over():
		live.step()
	_sync(from, false)
	_follow_call() # PENALTIES


func skip_to_end() -> void:
	live.run()
	_sync(Vector3.ZERO, true)


func puck_holder() -> Skater:
	return carrier


func lets_go_in() -> float:
	# Off the backhand there is no wind-up: his blade stays on it and sweeps it away.
	return maxf(live.owner.do_at - live.clock, 0.0) if live.owner and live.owner.doing != "" and live.owner.swings and not live.owner.back_move else INF


## A slap shot: the only time his blade leaves the puck before it strikes it.
func slaps() -> bool:
	var man := live.owner
	return man != null and man.doing == "shoot" and man.swings and not man.back_move and man.kind == "slap"


## How soon he shoots or passes the puck he has, and which way that is.
func sends_in() -> float:
	var man := live.owner
	return maxf(man.do_at - live.clock, 0.0) if man != null and man.doing in ["shoot", "pass", "dump"] else INF


func sends_to() -> Vector2:
	var man := live.owner
	if man == null or man.doing == "":
		return Vector2.ZERO
	if man.doing != "pass" or man.do_to == null:
		return live._sends(man, man.doing)
	# Onto the other man's stick, where he will be: as LiveGame passes it.
	var to := man.do_to
	var far := live.puck_at().distance_to(to.pos)
	var time := far / clampf(9.0 + far * 0.75 + (man.passing - 60.0) * 0.05, 9.0, 24.0)
	return live.puck_at().direction_to(to.pos + to.vel * time * 0.9 + to.facing * 0.95 + to.facing.orthogonal() * MatchDirector.BLADE.x)


func pass_way() -> Vector2:
	if live.owner == null or live.owner.doing != "pass" or live.owner.do_to == null:
		return Vector2.ZERO
	return puck.direction_to(live.owner.do_to.pos)


func puck_end() -> Vector2:
	return Vector2.INF


func puck_getter() -> Skater:
	if live.owner or live._target == null or phase != Phase.PLAY:
		return null
	return _by_id.get(live._target.player.id)


func puck_soon(ahead: float, seconds: float) -> Vector2:
	var now := puck_seen(ahead)
	return inside_rink(Vector2(now.x, now.z) + puck_vel * seconds, 0.3)


func resting_place(player: Player, side: int) -> Dictionary:
	if not player in dressed[side]:
		return {}
	# PENALTIES: in the box, and on his feet at its gate when his time is nearly up.
	var kept := live.pens.seat_of(player)
	if not kept.is_empty():
		if float(kept["left"]) < 6.0:
			# The door first, and then he steps in front of the opening.
			var spot := Benches.box_wait(side)
			if float(kept["left"]) < 1.2:
				spot.x = Benches.box_gate(side).x
			return {"spot": spot, "standing": true, "in_box": true, "goes_out": float(kept["left"]) < 2.2}
		return {"spot": Benches.box_seat(side, kept["seat"]), "standing": false, "in_box": true}
	# A seat each: his place among those of his team who aren't on the ice.
	var seat := 0
	for other: Player in dressed[side]:
		if other == player:
			break
		if not (_by_id.has(other.id) and _by_id[other.id] in skaters):
			seat += 1
	return {"spot": Benches.bench_seat(side, seat % Benches.SEATS), "standing": false, "in_box": false}


## PENALTIES: after a call the camera looks at whoever did it on his way to the box, and once more when he sits there.
func _follow_call() -> void:
	if live.phase != LiveGame.Phase.WAIT or live.pens.called.is_empty() or celebrating >= 0:
		if stoppage:
			stoppage = null
			sent_off = null
		return
	var guilty: LiveGame.Man = live.pens.called[0]["man"]
	if stoppage == null:
		stoppage = Stoppage.new()
		stoppage.interest = live.pens.called[0]["spot"]
		stoppage.pause = 0.0
		# So that the wide picture follows him too, and not the faceoff spot from the start.
		stoppage.saluting = guilty.side
		stoppage.line_up = live._wait
		stoppage.shots.append({"who": guilty.player.id, "from": 3.5, "until": 5.6, "wide": true, "facing": Vector2.ZERO})
		sent_off = guilty.player
	stoppage.time += STEP
	if stoppage.time > 1.0 and guilty in live.men:
		stoppage.interest = guilty.pos


## PENALTIES
func strength() -> Dictionary:
	return live.pens.strength(live)


func period_text() -> String:
	return live.law.period_text() # RULES


func is_overtime() -> bool:
	return live != null and live.law.period_shown() > live.periods


func in_shootout() -> bool:
	return live != null and live.law.in_shootout()


func _faceoff_mood(man: LiveGame.Man) -> String:
	var at := from_faceoff(0.0)
	if at > FaceoffMotion.UP_AFTER:
		return ""
	if _draws == 0 and at < 0.0:
		# Everybody is down and ready when the picture comes up on the first faceoff of the night.
		at = maxf(at, -0.4)
	var place := inside_rink(live._faceoff_place(man), 0.6) if at < 0.0 else man.pos
	return FaceoffMotion.mood(man.player.id, man.role, man.side, at, man.pos.distance_to(place), man.vel.length(), _draw_salt())


func _sync(from: Vector3, jumped: bool) -> void:
	var now: Array[Skater] = []
	_men.clear()
	for man in live.men:
		_men[man.player.id] = man
		var skater: Skater = _by_id.get(man.player.id)
		if skater == null:
			skater = Skater.new()
			skater.player = man.player
			skater.side = man.side
			_by_id[man.player.id] = skater
			skater.vel = man.vel
			skater.place(man.pos)
		elif not skater in skaters:
			skater.vel = man.vel
			skater.place(man.pos)
		skater.role = man.role
		skater.pos = man.pos
		skater.vel = man.vel
		skater.facing = man.facing
		skater.spin = man.spin
		skater.accel = man.accel
		skater.stagger = man.stagger
		skater.leaving = man.leaving
		skater.knock += man.knock
		man.knock = Vector2.ZERO
		skater.down = man.down
		if man.role == "G":
			skater.post = man.post
			skater.is_low = man.low
			skater.mood = "cover" if man.covering and live.phase == LiveGame.Phase.WAIT else ""
		elif celebrating < 0 and man.down <= 0.0 and not man.leaving:
			skater.mood = _faceoff_mood(man)
		else:
			skater.mood = ""
		skater.down_for = man.down_for
		skater.up_for = man.up_for
		skater.falls = man.falls
		now.append(skater)
	skaters = now
	phase = Phase.PLAY if live.phase == LiveGame.Phase.PLAY else (Phase.FINISHED if live.is_over() else Phase.LINE_UP)
	period = live.law.period_shown() # RULES
	result = live.result()
	_sent_early = live.law.icing >= 0 # RULES: the back linesman's arm goes up.
	clock = maxf(live.period_length - live.played, 0.0) if not live.law.is_break() else 0.0
	for side in 2:
		goals[side] = live.stats["goals"][side]
		shots[side] = live.stats["shots"][side]
	faceoff_spot = live._spot
	carrier = _by_id.get(live.owner.player.id) if live.owner else null
	puck = live.puck_at()
	puck_vel = live.puck_speed()
	puck_height = live.puck.pos.y
	var here := Vector3(puck.x, puck_height, puck.y)
	if jumped or from.distance_to(here) > 3.0:
		_trail = PackedVector3Array([here, here])
	elif live.phase == LiveGame.Phase.PLAY and live.puck.trail.size() >= 2:
		_trail = live.puck.trail.duplicate()
	else:
		_trail = PackedVector3Array([from, here])
	if _was_playing:
		for strike in live.puck.strikes:
			# A body into the boards is heard whoever has the puck.
			if strike["what"] == "body" or (live.owner == null and strike["what"] != "ice"):
				thuds.append(strike)
	# The view wants to know whenever the puck sets off somewhere new.
	if (_had and live.owner == null) or (live.owner == null and (puck_vel - _speed_was).length() > 4.0):
		launches += 1
	_had = live.owner
	_speed_was = puck_vel
	if live.phase == LiveGame.Phase.PLAY:
		celebrating = -1
	while _events_seen < live.events.size():
		var event := live.events[_events_seen]
		_events_seen += 1
		var skater: Skater = _by_id.get(event["player"])
		match event["what"]:
			"winds":
				if skater:
					skater.strikes_in = event.get("in", 0.35)
					skater.start_move(event["move"])
			"hit":
				if skater:
					skater.start_move("check")
			"reaches":
				if skater:
					skater.start_move(event["move"])
			"faceoff":
				_draw_won = event["side"]
				_draw_way = live.puck_speed()
				_draws += 1
			"goal", "shootout_goal": # RULES
				celebrating = event["side"]
			"won":
				if event["decided_in"] != "REG":
					celebrating = event["side"]
