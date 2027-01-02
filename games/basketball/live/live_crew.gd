class_name LiveCrew
extends Node3D
## The three officials and the two coaches of a live game. They only watch it: nothing here changes what the game does, and nothing
## draws from its luck. The officials run with the play, keep out of everybody's way and show what they call; the coaches stand in
## front of their benches, and everybody comes to them in a timeout.

enum Job {LEAD, TRAIL, CENTER, COACH}
const STRIPES := "official"
const SUIT := "coach"
## Nobody of the crew comes closer to a player than this, in metres.
const ROOM := 1.10
const LEAST := 0.80
## And from a ball that isn't his, in metres.
const BALL_ROOM := 0.50

## One of them.
class One:
	var id := 0
	var job := Job.LEAD
	var side := 0
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	## How fast he really moves, with the steps out of somebody's way: his feet go along with it.
	var goes := Vector2.ZERO
	var face := Vector2.UP
	var goal := Vector2.ZERO
	var look := Vector2.ZERO
	var figure: LiveFigure
	## What he shows now, since when, with which hand, and what comes after it: [gesture, seconds, where to face].
	var sign := 0
	var signed := 0.0
	var ends := 0.0
	var hand := 1
	var turns := Vector2.ZERO
	var after: Array = []
	var has_ball := false
	var hurries := 1.0


var all: Array[One] = []
## Somebody of the crew has the ball, and where he holds it.
var carrier: One

var _sim: LiveGame
var _lines := 0
var _phase := -1
var _way := 0.0
var _waits := 0.0
var _shot := {}
var _points := [0, 0]
var _swaps := false


func begin(sim: LiveGame, teams: Array[Team], key: int) -> void:
	_sim = sim
	_lines = sim.lines().size()
	for i in 3:
		_add([Job.LEAD, Job.TRAIL, Job.CENTER][i], 0, _somebody(key, i, false), _nobody(), STRIPES)
	for side in 2:
		_add(Job.COACH, side, _somebody(hash(teams[side].id), 3 + side, true), teams[side], SUIT)
	_places(sim.way(maxi(sim.attack, 0)))
	for one in all:
		one.at = one.goal
		one.face = -one.at.normalized()
	if sim.phase == LiveGame.Phase.TIP:
		all[2].at = Vector2(0, -0.72)
		all[2].face = Vector2(0, 1)


func _add(job: Job, side: int, player: Player, team: Team, clothes: String) -> void:
	var one := One.new()
	one.id = player.id
	one.job = job
	one.side = side
	one.figure = LiveFigure.new()
	one.figure.id = player.id
	add_child(one.figure)
	one.figure.staff = clothes
	one.figure.wear(player, team)
	all.append(one)


static func _nobody() -> Team:
	return PlayerFigure.nobodys_team()


## Somebody who doesn't play any more. The same one for the same key.
static func _somebody(key: int, i: int, coach: bool) -> Player:
	var luck := RandomNumberGenerator.new()
	luck.seed = key * 31 + i * 977 + 5
	var who := Player.new()
	who.id = 7000000 + i * 3 + luck.randi() % 1000 * 30
	who.first_name = "Official"
	who.last_name = str(i)
	who.height = luck.randi_range(70, 75)
	who.wingspan = who.height + luck.randi_range(0, 2)
	who.weight = luck.randi_range(178, 232) if coach else luck.randi_range(172, 205)
	who.age = luck.randi_range(38, 60) if coach else luck.randi_range(33, 54)
	PlayerRandomizer.fill(who, "crew %d/%d" % [key, i])
	who.looks.merge({"hair_style": ["bald", "buzz cut", "crew cut", "crew cut", "fade", "slicked back"][luck.randi() % 6], "hairline": "receding" if luck.randf() < 0.5 else "high", "hair_tips": "none", "hair_design": "none", "expression": "serious"}, true)
	if not coach:
		who.looks["beard"] = ["clean", "clean", "stubble"][luck.randi() % 3]
	who.gear.merge({"headband": "none", "eyewear": "none", "wristband": "none", "shooting_sleeve": "none", "leg_sleeve": "none", "elbow_pad": "none", "knee_pad": "none", "ankle_brace": "none", "finger_tape": "none", "shorts": "long", "undershirt": "long sleeve" if coach else "tee", "undershirt_color": "black", "socks": "crew", "sock_color": "black", "shoe_color": "black"}, true)
	return who


# --- Every step of the game ---

func step() -> void:
	var sim := _sim
	if sim.quick:
		return
	_listen()
	_places(sim.way(sim.attack) if sim.attack >= 0 else 1.0)
	_carry()
	for one in all:
		_sign(one)
		_walk(one)
	_phase = sim.phase


## Where everybody of them belongs now.
func _places(way: float) -> void:
	var sim := _sim
	var ball := Vector2(sim.ball.at.x, sim.ball.at.z)
	if way != _way:
		# The play goes the other way: who was behind it is in front of it now.
		if _way != 0.0:
			for one in all:
				if one.job == Job.LEAD:
					one.job = Job.TRAIL
				elif one.job == Job.TRAIL:
					one.job = Job.LEAD
		_way = way
	# Trail and lead work on one side of the floor, the center on the other one.
	var near := -1.0
	var up := ball.x * way
	for one in all:
		one.hurries = 1.0
		match one.job:
			Job.LEAD:
				var wide := clampf(ball.y * 0.45 + near * 2.6, -4.4, 4.4)
				if absf(wide) < 2.4:
					wide = 2.4 * (signf(wide) if absf(wide) > 0.6 else near)
				one.goal = Vector2(way * (LiveGame.HALF_LONG + 0.95), wide)
				if sim.phase == LiveGame.Phase.FREE:
					one.goal.y = near * 3.1
			Job.TRAIL:
				var x := clampf(up - 2.6, -9.0, LiveGame.HALF_LONG - 9.3)
				one.goal = Vector2(way * x, near * (LiveGame.HALF_WIDE - 0.15))
				if sim.phase == LiveGame.Phase.FREE:
					one.goal = Vector2(way * (LiveGame.HALF_LONG - 9.6), near * 4.6)
			Job.CENTER:
				var x := clampf(up + 1.5, -6.0, LiveGame.HALF_LONG - 5.8)
				one.goal = Vector2(way * x, -near * (LiveGame.HALF_WIDE + 0.45))
				if sim.phase == LiveGame.Phase.FREE:
					one.goal = Vector2(way * (LiveGame.HALF_LONG - 5.8), -near * 5.6)
			Job.COACH:
				var home := -1.0 if one.side == 0 else 1.0
				# He goes along with the play as far as his box lets him.
				one.goal = Vector2(home * clampf(7.0 + home * ball.x * 0.18, 5.4, 9.4), -(LiveGame.HALF_WIDE + 0.72))
		one.look = ball - one.at
	if sim.phase == LiveGame.Phase.TIP:
		all[2].goal = Vector2(0, -0.92) if sim.ball.speed.length() < 0.1 else Vector2(0, -2.6)
	elif sim.phase == LiveGame.Phase.BREAK:
		_break_places()


## In a break the officials stand together away from the huddles, and one has the ball. The coaches are in the middle of theirs.
func _break_places() -> void:
	for one in all:
		if one.job == Job.COACH:
			one.goal = LiveGame.huddle(one.side)
			one.look = Vector2(0, 1).rotated(0.5 * sin(_waits * 0.9 + one.side * 2.0)) if one.at.distance_to(one.goal) < 0.5 else one.goal - one.at
		elif one != carrier:
			one.goal = Vector2(-1.5 if one.job == Job.LEAD else (0.2 if one.job == Job.TRAIL else 1.7), 2.4 + 0.5 * one.job)
			one.look = Vector2(0, -1)
	if carrier:
		carrier.goal = _hands_over() if _sim.wait < 4.0 else Vector2(0.2, 3.0)
		carrier.look = Vector2(0, -1) if carrier.at.distance_to(carrier.goal) < 0.4 else carrier.goal - carrier.at
		if _sim.wait < 4.0:
			carrier.look = -_hands_over().normalized() if carrier.at.distance_to(carrier.goal) < 0.6 else carrier.look


## How far ahead of himself an official holds the ball, in metres: clear of his shirt, and his shoes clear of those of the man who gets it.
const BALL_AHEAD := 0.46


## Where the official with the ball waits for the man who gets it.
func _hands_over() -> Vector2:
	var spot := _sim.handed_at()
	return Vector2(spot.x, spot.z) + _sim.hands_from() * BALL_AHEAD


## The ball in a break, and at the opening tip.
func _carry() -> void:
	var sim := _sim
	_waits += LiveGame.STEP
	var ball := Vector2(sim.ball.at.x, sim.ball.at.z)
	if sim.phase == LiveGame.Phase.TIP and sim.ball.speed.length() < 0.1:
		carrier = all[2]
	elif sim.phase == LiveGame.Phase.BREAK:
		if carrier == null:
			var best := 1e9
			var who: One
			for one in all:
				if one.job != Job.COACH and one.at.distance_to(ball) < best:
					best = one.at.distance_to(ball)
					who = one
			who.goal = ball - (ball - who.at).normalized() * 0.42
			who.look = ball - who.at
			if best < 0.75 and sim.ball.at.y < 1.3:
				carrier = who
	elif carrier and not sim.kept:
		if sim.phase == LiveGame.Phase.LIVE and carrier == all[2] and _phase == LiveGame.Phase.TIP or sim.ball.speed.y > 1.0:
			_show(carrier, LiveGesture.TOSS, 0.5)
		carrier = null
	elif carrier:
		carrier.goal = _hands_over()
		carrier.look = -sim.hands_from()
	for one in all:
		one.has_ball = one == carrier


## Where the ball is in the hands of whoever of them has it.
func ball_place(one: One) -> Vector3:
	var flat := one.at + one.face * BALL_AHEAD
	return Vector3(flat.x, 1.06, flat.y)


# --- Whistles ---

func _show(one: One, what: int, seconds: float, turns := Vector2.ZERO) -> void:
	one.sign = what
	one.signed = 0.0
	one.ends = seconds
	one.turns = turns


func _sign(one: One) -> void:
	if one.sign == 0:
		if one.job == Job.COACH:
			_coach(one)
		return
	one.signed += LiveGame.STEP
	if one.signed >= one.ends:
		one.sign = 0
		if not one.after.is_empty():
			var next: Array = one.after.pop_front()
			_show(one, next[0], next[1], next[2])


## The official closest to a place, who has no ball to carry.
func _closest(at: Vector2) -> One:
	var best: One
	for one in all:
		if one.job != Job.COACH and one != carrier and (best == null or one.at.distance_squared_to(at) < best.at.distance_squared_to(at)):
			best = one
	return best


## What was just called, from the play by play and the way the game goes on.
func _listen() -> void:
	var sim := _sim
	var ball := Vector2(sim.ball.at.x, sim.ball.at.z)
	var log := sim.lines()
	var said := ""
	while _lines < log.size():
		said += str(log[_lines][3]) + "\n"
		_lines += 1
	var caller := _closest(ball)
	if said != "" and caller:
		# The way the ball goes now.
		var gives := Vector2(sim.way(int(sim.restart["side"])), 0) if sim.restart.has("side") else Vector2.ZERO
		var point := [LiveGesture.POINT, 1.3, gives]
		var shows: Array = []
		if "Offensive foul" in said:
			shows = [[LiveGesture.FOUL, 1.1, Vector2.ZERO], [LiveGesture.CHARGE, 1.3, Vector2.ZERO], point]
		elif "Foul on" in said or "fouled on" in said:
			shows = [[LiveGesture.FOUL, 1.5, Vector2.ZERO]]
			if gives != Vector2.ZERO:
				shows.append(point)
		elif "Traveling" in said:
			shows = [[LiveGesture.STOP, 0.8, Vector2.ZERO], [LiveGesture.TRAVEL, 1.3, Vector2.ZERO], point]
		elif "hot clock" in said:
			shows = [[LiveGesture.STOP, 0.8, Vector2.ZERO], [LiveGesture.CLOCK, 1.3, Vector2.ZERO], point]
		elif sim.phase == LiveGame.Phase.DEAD and str(sim.restart.get("why", "")) == "out":
			shows = [[LiveGesture.STOP, 0.9, Vector2.ZERO], point]
		if "imeout" in said:
			shows.append([LiveGesture.TIMEOUT, 2.0, Vector2.ZERO])
		if not shows.is_empty():
			var first: Array = shows.pop_front()
			_show(caller, first[0], first[1], first[2])
			caller.after = shows
			_react(said)
	# A three goes up: one arm for the try, both when it is good.
	if sim.flight.get("kind", "") == "shot" and sim.flight != _shot and int(sim.flight.get("points", 2)) == 3:
		_shot = sim.flight
		var sees := _closest_of([Job.TRAIL, Job.CENTER], ball)
		if sees and sees.sign == 0:
			_show(sees, LiveGesture.THREE, 1.6)
	for side in 2:
		var now: int = sim.squad(side).points
		var gained: int = now - int(_points[side])
		_points[side] = now
		if gained >= 3:
			for one in all:
				if one.sign == LiveGesture.THREE:
					_show(one, LiveGesture.GOOD_THREE, 1.3)
		if gained >= 2:
			var coach := all[3 + side]
			if coach.sign == 0 and (sim.lines().size() + side) % 2 == 0:
				_show(coach, LiveGesture.CLAP, 1.8)


func _closest_of(jobs: Array, at: Vector2) -> One:
	var best: One
	for one in all:
		if one.job in jobs and one != carrier and (best == null or one.at.distance_squared_to(at) < best.at.distance_squared_to(at)):
			best = one
	return best


## A coach doesn't always like the call.
func _react(said: String) -> void:
	var side := int(_sim.restart.get("side", -1))
	if side < 0 or not ("foul" in said.to_lower() or "Travel" in said):
		return
	_show(all[3 + 1 - side], LiveGesture.WHAT if said.length() % 3 else LiveGesture.HEAD, 2.2)


## What he does while nothing special happens.
func _coach(one: One) -> void:
	if _sim.phase == LiveGame.Phase.BREAK:
		if one.at.distance_to(one.goal) < 0.4:
			_show(one, LiveGesture.ROUND if int(_waits * 3.0 + one.side) % 3 else LiveGesture.POINT, 1.6)
		return
	var turn := int(_waits / 4.0) + one.side * 3 + one.id
	if one.speed.length() < 0.4:
		_show(one, [LiveGesture.FOLDED, LiveGesture.NONE, LiveGesture.CHIN, LiveGesture.FOLDED, LiveGesture.ROUND, LiveGesture.NONE][turn % 6], 3.9 if turn % 6 != 4 else 1.6)


# --- Legs ---

func _walk(one: One) -> void:
	var gap := one.goal - one.at
	var far := gap.length()
	var top := 6.4 if one.job != Job.COACH else 1.5
	if _sim.phase in [LiveGame.Phase.BREAK, LiveGame.Phase.FREE, LiveGame.Phase.DEAD] and one.job != Job.COACH:
		top = 2.4 if far < 6.0 else 4.6
	elif _sim.phase == LiveGame.Phase.BREAK:
		top = 2.0
	if one.sign != 0 and one.job != Job.COACH and one.sign != LiveGesture.THREE and one.sign != LiveGesture.GOOD_THREE:
		# He stands while he shows what he called.
		top = 0.0
	# Small moves of the play don't move him.
	var least := 0.9 if one.speed.length() < 0.2 and one != carrier and _sim.phase != LiveGame.Phase.BREAK else 0.10
	var want := Vector2.ZERO
	if far > least:
		want = gap / far * minf(top, sqrt(2.0 * 2.6 * maxf(far - 0.05, 0.0)))
	want = _round(one, want)
	one.speed = one.speed.move_toward(want, LiveGame.STEP * (4.2 if want.length() > one.speed.length() else 5.0))
	var was := one.at
	one.at += one.speed * LiveGame.STEP
	_clear_of_ball(one)
	_apart(one)
	one.goes = one.goes.lerp((one.at - was) / LiveGame.STEP, 0.25).limit_length(5.0)
	var to := one.turns if one.sign != 0 and one.turns != Vector2.ZERO else one.look
	if one.sign == LiveGesture.POINT and one.turns != Vector2.ZERO:
		# He faces the floor and points along it.
		var in_ := Vector2(0, -signf(one.at.y + 0.01))
		to = in_
		# A man who faces +y has his left at +x.
		one.hand = 0 if Vector2(in_.y, -in_.x).dot(one.turns) > 0.0 else 1
	elif one.sign == LiveGesture.POINT:
		one.hand = 1
	elif one.speed.length() > 3.6:
		to = one.speed + to.normalized() * 1.5
	if to.length() > 0.1:
		one.face = one.face.rotated(clampf(one.face.angle_to(to), -6.5 * LiveGame.STEP, 6.5 * LiveGame.STEP)).normalized()


## Round whoever is in the way.
func _round(one: One, want: Vector2) -> Vector2:
	if want.length() < 0.2:
		return want
	var way := want.normalized()
	for man: LiveMan in _sim.men:
		var to := man.at - one.at
		var along := to.dot(way)
		if along > 0.0 and along < 1.9:
			var beside := to - way * along
			if beside.length() < 1.10:
				var out := -beside.normalized() if beside.length() > 0.05 else way.orthogonal()
				want += out * want.length() * (1.10 - beside.length()) * (1.9 - along) * 0.9
	return want


## Who doesn't carry the ball steps out of its way, as soon as he sees that it comes to him.
func _clear_of_ball(one: One) -> void:
	if one == carrier or _sim.ball.at.y > 2.2 or (carrier == null and _sim.phase == LiveGame.Phase.BREAK):
		return
	var ball := _sim.ball
	var pace := Vector2(ball.speed.x, ball.speed.z)
	var from := Vector2(ball.at.x, ball.at.z)
	var gap := one.at - from
	var soon := clampf(gap.dot(pace) / maxf(pace.length_squared(), 0.01), 0.0, 0.6)
	gap -= pace * soon
	if gap.length() < BALL_ROOM:
		var way := gap.normalized() if gap.length() > 0.02 else (pace.orthogonal().normalized() if pace.length() > 0.1 else -one.face)
		one.at += way * minf(BALL_ROOM - gap.length(), 2.6 * LiveGame.STEP)


## Nobody of the crew touches a player, and it is always he who gives way.
func _apart(one: One) -> void:
	for man: LiveMan in _sim.men + _sim.leaving:
		var gap := one.at - man.at
		if gap.length() < ROOM:
			# He steps back in time, and only who is about to be run over is out of the way at once.
			var clear := maxf(minf(gap.length() + 4.0 * LiveGame.STEP, ROOM), LEAST)
			one.at = man.at + (gap.normalized() if gap.length() > 0.01 else Vector2.DOWN) * clear
	for other in all:
		var gap := one.at - other.at
		if other != one and gap.length() < 0.8:
			one.at += (gap.normalized() if gap.length() > 0.01 else Vector2.RIGHT) * (0.8 - gap.length()) * 0.5
	# The post and the base of the baskets.
	var deep := absf(one.at.x) - (LiveGame.HALF_LONG + 0.5)
	if deep > 0.0 and absf(one.at.y) < 0.95:
		one.at.y = signf(one.at.y + 0.001) * 0.95


# --- The picture ---

## Puts all of them into a picture of the game.
func put(frame: LiveFrame) -> void:
	if carrier and _sim.holder == null:
		frame.ball = ball_place(carrier) if _sim.phase != LiveGame.Phase.TIP else _sim.ball.at
		frame.held = true
		frame.pace = Vector3(carrier.speed.x, 0, carrier.speed.y)
	for one in all:
		var pose := LiveFrame.Pose.new()
		pose.at = one.at
		pose.speed = one.goes
		pose.face = one.face
		pose.sign = one.sign
		pose.signed = one.signed
		pose.main_hand = one.hand
		if one == carrier and _sim.holder == null:
			var across := Vector3(one.face.y, 0, -one.face.x) * 0.12
			pose.has_ball = true
			pose.sign = 0
			pose.goes_left = true
			pose.goes_right = true
			pose.on_left = true
			pose.on_right = true
			pose.left = frame.ball + across
			pose.right = frame.ball - across
			pose.left_pace = frame.pace
			pose.right_pace = frame.pace
		frame.others[one.id] = pose
