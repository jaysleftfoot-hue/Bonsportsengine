class_name LiveGame
extends GameSim
## A game that is really played, 30 steps a second: ten bodies with legs, weight and hands, and a ball that obeys gravity.
## A shot falls when the ball drops through the rim, a pass arrives when somebody gets his hands on it, and a rebound belongs to
## whoever reaches it. LiveMind decides what the players try. This part moves them and the ball, and keeps the rules and the book.
## Rosters, minutes, fouls and the box score are those of GameSim, so both kinds of game end in the same GameResult.

signal happened(what: String, where: Vector3)

const STEP := 1.0 / 30.0
enum Phase {TIP, LIVE, DEAD, FREE, BREAK, OVER}
const HALF_LONG := Court.LONG / 2.0
const HALF_WIDE := Court.WIDE / 2.0
const LINE := 4.19
## A hand holds the ball when its palm is this close to the middle of it.
const TOUCH := 0.20

var phase := Phase.TIP
## Skips the walking and waiting while the ball is dead, for games nobody watches.
var quick := false
var time := 0.0
var ball := BallFlight.new()
## An official holds the ball out for the man who gets it.
var kept := false
var handle := LiveDribble.new(self)
var men: Array[LiveMan] = []
var fives: Array = [[], []]
## Players on their way to the bench, only for show.
var leaving: Array[LiveMan] = []
var holder: LiveMan
## Where the ball was a step ago.
var ball_was := Vector3.ZERO
var dribbling := false
## The dribble is on its way to the floor and back, and not in the hand.
var bouncing := false
var hand_time := 0.0
## Where and how soon the dribble comes back up to the hand.
var meet_at := Vector3.ZERO
var meet_in := 0.3
var may_dribble := true
## The side that has the ball or had it last.
var attack := 0
var shot_clock := 30.0
var clock_runs := false
## What a ball in the air is: kind "pass", "shot", "free" or "loose", by, to, points, since, rim.
var flight := {}
var inbound: LiveMan
var inbound_since := 0.0
var restart := {}
var wait := 0.0
var passer: LiveMan
var passed_at := -9.0
var dribbles := 0
var last_touch: LiveMan
var has_crossed := false
var brought_up := 0.0
var held_since := 0.0
## Where he had the ball when he got it, from him: ahead, to his right and up. Zero once he has brought it down.
var took_from := Vector3.ZERO
var free_shooter: LiveMan
var frees_left := 0
var free_and_one := false
var one_and_one := false
var mind: LiveMind
var result: GameResult
## The biggest moments, for replays: [time, what, side].
var highlights: Array = []
var counts := {}
## How often a travel was called.
var travels := 0
var trace := false
var _before: Array[int] = [0, 0]
var _second := 0.0
var _first_ball := 0
## Whose ball it is the next time nobody can tell.
var arrow := 0
var _shot_out: Dictionary = {}
var _late_foul: Dictionary = {}


static func play_all(home: Team, away: Team, neutral: bool, game_seed: int, record := false) -> LiveGame:
	var game := LiveGame.new()
	game.quick = true
	game.begin(home, away, neutral, game_seed, record)
	# Only its own clock ends a game that never ends: how fast the computer is may not change a result.
	while game.phase != Phase.OVER and game.time < 9000.0:
		game.step()
	return game


func begin(home: Team, away: Team, neutral: bool, game_seed: int, record := true) -> void:
	rng.seed = game_seed
	records = record
	mind = LiveMind.new(self)
	for team: Team in [home, away]:
		_sides.append(_side(team, _sides.size()))
	if not neutral:
		_sides[0].edge = HOME
		_sides[1].edge = -HOME
	result = GameResult.new()
	_period = 1
	_left = rules.length
	_choose_fives(true)
	_jump_ball()


func squad(side: int) -> Squad:
	return _sides[side]


## Every line of the play by play so far.
func lines() -> Array:
	return _log


func seconds_left() -> float:
	return _left


func period() -> int:
	return _period


## +1 when this side shoots at the basket at +x. They change ends at the half.
func way(side: int) -> float:
	return 1.0 if (side == 0) == rules.first_ends(_period) else -1.0


## The hoop this side shoots at.
func hoop(side: int) -> Vector2:
	return Vector2(BallFlight.HOOP_X * way(side), 0)


## A place on the attacking half: so far out from the hoop, and so far to the side.
func spot(side: int, out: float, across: float) -> Vector2:
	return Vector2(way(side) * (BallFlight.HOOP_X - out), across)


func is_three(side: int, at: Vector2) -> bool:
	return at.distance_to(hoop(side)) > rules.arc or absf(at.y) > rules.corner


func others(side: int) -> Array:
	return fives[1 - side]


# --- The clockwork ---

func step() -> void:
	if phase == Phase.OVER:
		return
	time += STEP
	ball_was = ball.at
	for man in men:
		# A bump counts for one step, whether anybody takes a picture of it or not.
		man.knock = Vector2.ZERO
	if phase == Phase.BREAK:
		wait -= STEP
		if wait > 0.0 and not quick:
			_stroll()
			return
		_go_on()
		return
	mind.think()
	for man in men:
		_act(man)
	for man in men:
		if man.called > time and man != holder:
			# He hears his name and turns to the ball.
			man.turn_to(ball.at)
			if man.act == LiveMan.Do.NOTHING and man.goes[0] == null and man.want.length() < 2.5:
				mind.ready_hands(man)
		if man.steps and man.steps.on:
			man.steps.guide()
		man.holds = holder == man and not dribbling and man.act != LiveMan.Do.SHOOT and not (man.act == LiveMan.Do.DUNK and man.is_up())
		_go_round(man)
		man.move(STEP, holder == man and dribbling)
		man.watch(ball.at, STEP)
		man.note(ball, holder)
		_keep_in(man)
	_bodies_meet()
	_fall_down()
	_keep_feet()
	_move_ball()
	_rules()
	_run_clock()
	_walk_off()


## Whoever was taken out goes to the bench.
func _walk_off() -> void:
	for i in range(leaving.size() - 1, -1, -1):
		var man := leaving[i]
		man.head_for(man.goal, 0.5)
		man.look = man.want
		man.move(STEP, false)
		if man.at.distance_to(man.goal) < 0.5:
			leaving.remove_at(i)


var _strolled := 0.0


func _stroll() -> void:
	for man in men:
		if man.steps and man.steps.on:
			man.steps.stop()
		# One after the other, and not all at the same pace.
		_strolled = _strolled + STEP if man == men[0] else _strolled
		man.head_for(man.goal if _strolled > 0.3 + 0.45 * ((man.spot * 3 + man.side) % 5) else man.at, 0.30 + 0.03 * (man.spot % 3))
		man.look = man.want if man.want.length() > 0.3 else huddle(man.side) - man.at
		man.move(STEP, false)
	_walk_off()
	_bodies_meet()
	if holder:
		_carry()
	else:
		ball.move(STEP)
		_walls()


## Whose feet the engine has to know: those of the man with the ball, and of everybody who may have it soon.
func _keep_feet() -> void:
	for man in men:
		var near := false
		if phase == Phase.LIVE and man != inbound and man.fall <= 0.0:
			near = man == holder or (holder == null and (man == flight.get("to") or man.at.distance_squared_to(Vector2(ball.at.x, ball.at.z)) < 25.0)) or man.called > time
		if near:
			if man.steps == null:
				man.steps = LiveSteps.new(self, man)
			if not man.steps.on:
				man.steps.start()
			man.steps.step()
			if phase != Phase.LIVE:
				return
		elif man.steps and man.steps.on:
			man.steps.stop()


func _keep_in(man: LiveMan) -> void:
	man.at.x = clampf(man.at.x, -HALF_LONG - 1.6, HALF_LONG + 1.6)
	man.at.y = clampf(man.at.y, -HALF_WIDE - 1.5, HALF_WIDE + 1.5)
	# The post and the base of the basket behind the baseline.
	var deep := absf(man.at.x) - (HALF_LONG + 0.6)
	var beside := 0.9 - absf(man.at.y)
	if deep > 0.0 and beside > 0.0:
		if deep < beside:
			man.at.x = signf(man.at.x) * (HALF_LONG + 0.6)
		else:
			man.at.y = 0.9 if man.at.y >= 0.0 else -0.9


func _run_clock() -> void:
	if not clock_runs or phase != Phase.LIVE:
		return
	_left = maxf(_left - STEP, 0.0)
	var state := "s " + (str(flight.get("kind", "")) if not holder else ("back" if holder.at.x * way(holder.side) < 0.6 else (holder.job if holder.job != "" else ("front dribble" if dribbling else "front held"))))
	counts[state] = float(counts.get(state, 0.0)) + STEP
	_elapsed += STEP
	_second += STEP
	if _second >= 1.0:
		_second -= 1.0
		_left += 1.0
		_elapsed -= 1.0
		_spend(1.0)
	if shot_clock > 0.0 and (holder or flight.get("kind", "") != "shot"):
		shot_clock = maxf(shot_clock - STEP, 0.0)


# --- What a body does ---

func _act(man: LiveMan) -> void:
	match man.act:
		LiveMan.Do.SHOOT:
			_shooting(man)
		LiveMan.Do.LAYUP, LiveMan.Do.DUNK:
			_finishing(man)
		LiveMan.Do.PASS:
			_passing(man)
		LiveMan.Do.CONTEST:
			_contesting(man)
		LiveMan.Do.POKE:
			_poking(man)
		LiveMan.Do.GRAB:
			if man.since > 0.7 and not man.is_up():
				man.stop()
	if man == holder and man.act == LiveMan.Do.NOTHING:
		_dribble_or_hold(man)


## The push of a pass and the follow-through, in seconds, as recorded.
const PUSHES_FOR := 0.20
const FOLLOWS := 0.50


## Who had it in both hands last, and when.
var _had: LiveMan
var _had_at := -1.0


## Both palms on the ball around a place.
func _both_hands(man: LiveMan, where: Vector3, line := Vector2.ZERO) -> void:
	# With the ball in his hands he stands up from the dribble.
	man.hunch = move_toward(man.hunch, 0.0, 2.6 * STEP)
	if line == Vector2.ZERO:
		line = man.face
	where = man.bring(where, Vector3.INF if man == _had and time - _had_at < STEP * 1.5 else ball.at, STEP)
	_had = man
	_had_at = time
	var right := Vector3(-line.y, 0, line.x) * 0.115
	man.goes[0] = where - right
	man.goes[1] = where + right


func _dribble_or_hold(man: LiveMan) -> void:
	if not dribbling:
		# In front of the hip, away from whoever is close.
		var near := mind.nearest_foe(man)
		var out := -1.0 if near and Vector2(-man.face.y, man.face.x).dot(near.at - man.at) > 0.0 else 1.0
		var tight := near != null and near.at.distance_to(man.at) < 1.3
		var height := man.tall * (0.60 if not tight else 0.52)
		if man == inbound:
			height = man.tall * 0.9
		var where := man.from_him(0.36, 0.12 * out, height)
		if man == inbound or phase != Phase.LIVE:
			took_from = Vector3.ZERO
		if took_from != Vector3.ZERO:
			# A ball that he caught comes down in front of him the way it does in the recordings: ahead first, then in to his hip.
			var up := (took_from.z + man.high - man.shoulder(0).y) / man.arm
			var on := LiveMotion.brings(LiveMotion.down_from(up), time - held_since, lerpf(0.08, 0.26, smoothstep(0.0, 0.9, up)))
			var from := man.from_him(took_from.x, took_from.y, took_from.z)
			var in_by := man.from_him(0.36, 0.12 * out, 0.0)
			where = Vector3(lerpf(from.x, in_by.x, on.y), lerpf(from.y, where.y, on.x), lerpf(from.z, in_by.z, on.y))
			if on.x >= 1.0 and on.y >= 1.0:
				took_from = Vector3.ZERO
		_both_hands(man, where)
		man.low = 0.4 if tight else 0.15
		if man == free_shooter:
			# At the line nobody bothers him: he holds it at his belt and looks up at the rim.
			_both_hands(man, man.from_him(0.36, 0.03, man.tall * 0.56))
			man.low = 0.0
		return
	handle.step(man)


## Takes the ball off the dribble into both hands. It has to be in the hand for that.
func pick_up() -> bool:
	if not holder:
		return false
	if dribbling and bouncing:
		return false
	if dribbling:
		dribbling = false
		may_dribble = false
	return true


func start_dribble() -> void:
	if holder and not dribbling and may_dribble and holder != inbound and (holder.steps == null or holder.steps.may_start()) and (quick and phase != Phase.LIVE or _ball_is_down(holder)):
		dribbling = true
		bouncing = false
		hand_time = 0.0
		var man := holder
		man.ball_hand = 1 if man.shoulder(1).distance_to(ball.at) < man.shoulder(0).distance_to(ball.at) else 0
		handle.take(man, true)


## A dribble starts with the ball in both hands in front of him and no higher than his chest, never from over his head.
func _ball_is_down(man: LiveMan) -> bool:
	var gap := Vector2(ball.at.x, ball.at.z) - man.at
	return gap.dot(man.face) > 0.10 and ball.at.y - man.high < man.tall * 0.66 and not man.is_up()


## Jump shots and free throws: down, up over the head and off the fingers near the top of the jump.
func _shooting(man: LiveMan) -> void:
	if man != holder:
		# Both arms stay up where they let go until he lands, then come down past his shoulders.
		var shape: LiveShot.Form = man.plan["form"]
		var after: float = man.since - float(man.plan.get("left", man.since))
		var strong := man.strong_hand
		var beside := 0.15 if strong == 1 else -0.15
		var down := smoothstep(shape.holds, shape.holds + 0.38, after)
		var over := man.from_him(lerpf(0.42, 0.40, down), beside * (1.0 + down), lerpf(man.reach - 0.03 + 0.05 * man.toes, man.tall * 0.70, down))
		# The other hand only steadied the ball: it comes off to the side and stays lower.
		var off := smoothstep(0.0, 0.22, after)
		var guide := man.from_him(lerpf(0.34, 0.40, down), -beside * lerpf(lerpf(1.25, 1.6, off), 1.9, down), lerpf(man.reach - lerpf(0.18, 0.24, off) + 0.08 * man.toes, man.tall * 0.70, down))
		man.goes[strong] = over if after < shape.holds + 0.42 else null
		man.goes[1 - strong] = guide if after < shape.holds + 0.36 else null
		if not man.is_up() and man.plan.get("jumped", false) and not man.plan.get("free", false):
			# The knees take the landing.
			if not man.plan.has("landed"):
				man.plan["landed"] = man.since
			var soft: float = man.since - float(man.plan["landed"])
			man.crouch = 0.25 * sin(PI * clampf(soft / 0.34, 0.0, 1.0))
		if man.plan.get("free", false):
			# He stays up on his toes and watches it, then his heels come down.
			man.crouch = 0.0
			man.toes = 1.0 - smoothstep(0.45, 0.80, after)
			if after > 1.05:
				man.stop()
		elif man.since > 1.2 and not man.is_up():
			man.stop()
		return
	var free: bool = man.plan.get("free", false)
	var up: float = man.plan["up"]
	var gone := man.since / up
	var spot3 := man.place()
	var aim := hoop(man.side)
	man.look = aim - man.at
	man.want = Vector2.ZERO
	# Whatever hand he dribbled with: this is the one that goes under the ball.
	man.ball_hand = man.strong_hand
	if not man.plan.has("form"):
		man.plan["form"] = LiveShot.form_of(man.player)
	var shape: LiveShot.Form = man.plan["form"]
	var share := clampf(man.since / up, 0.0, 1.0)
	var overhead := man.reach - (0.21 if free else 0.04)
	var place := LiveShot.ball_place(shape, man, share, free)
	# From the set point it goes on up with the jump.
	# It is as far up as his arm is long just as he lets go, so that he never waits with a bent arm.
	var leaves := up * 1.12
	if not free:
		leaves = maxf(leaves, up * 0.90 + (man.rise_of(man.plan["share"]) - shape.early) / LiveMan.PULL)
	# It goes up faster and faster and leaves the fingers at its fastest.
	var push := pow(clampf((man.since - up * 0.62) / maxf(leaves - up * 0.62, 0.05), 0.0, 1.0), 1.8)
	place = place.lerp(Vector2(0.27 if free else 0.36, overhead), push)
	man.low = 0.0
	# The legs push first and are straight when the arms are.
	if free:
		# A free throw is calm: a small dip, then the legs straighten while the ball comes up, and he ends on his toes.
		man.crouch = 0.10 + 0.34 * smoothstep(0.0, 0.40, gone) - 0.44 * smoothstep(0.52, 1.02, gone)
		man.toes = smoothstep(0.72, 1.12, gone)
	else:
		man.crouch = LiveShot.knees(share)
	# It comes up on the side of the hand that shoots, so that the elbow is under it and not across his chest.
	var beside := lerpf(0.05, shape.set_aside * man.tall / 1.95, smoothstep(0.24, 0.70, share))
	_both_hands(man, man.from_him(place.x, beside * (1.0 if man.strong_hand == 1 else -1.0), place.y))
	if share >= 0.90 and not man.plan.get("jumped", false):
		man.plan["jumped"] = true
		if not free:
			man.jump(man.plan["share"])
	if man.plan.get("jumped", false) and (free or man.rise < shape.early) and man.since > maxf(up * 1.12, leaves - STEP * 0.5):
		_let_fly(man, spot3)


func _let_fly(man: LiveMan, _from: Vector3) -> void:
	var free: bool = man.plan.get("free", false)
	var aim3 := Vector3(hoop(man.side).x, Basket.HEIGHT, 0)
	var far := Vector2(ball.at.x - aim3.x, ball.at.z).length()
	var three: bool = man.plan.get("three", false)
	var error: float = ShotTouch.free_throw(man.player) if free else ShotTouch.jumper(man.player, far, rules.back()) * man.plan.get("hard", 1.0)
	if not free:
		var press := pressure(man)
		man.plan["press"] = press
		error *= (1.0 + 0.36 * press) * ShotTouch.HIGH
		error *= 1.0 + 0.05 * man.speed.length()
	error *= _form(man, free)
	man.plan["left"] = man.since
	man.ball_hand = man.strong_hand
	var angle := deg_to_rad(lerpf(58.0, 51.0, clampf((far - 2.0) / 4.5, 0.0, 1.0)))
	var go := BallFlight.throw(ball.at, aim3, angle)
	go = go.rotated(Vector3.UP, rng.randfn(0, error)) * (1.0 + rng.randfn(0.004, error * 0.8))
	_release(man, go, "free" if free else "shot", 1 if free else (3 if three else 2))
	flight["press"] = man.plan.get("press", 0.0)
	flight["kind_of"] = 0 if free else (3 if three else (2 if far > 2.8 else 1))
	flight["way"] = 3 if man.player.rating("post_control") > man.player.rating("close_shot") else 2


## Everything that isn't skill: the day he has, tired legs, the crowd.
func _form(man: LiveMan, free: bool) -> float:
	var line := man.line
	var night := line.night + _sides[man.side].night + _sides[man.side].edge
	return clampf(1.0 - night * (0.8 if free else 2.4) + 0.38 * (1.0 - line.energy), 0.7, 1.6)


func _release(man: LiveMan, go: Vector3, kind: String, points: int) -> void:
	ball.speed = go
	var flat := Vector3(go.x, 0, go.z)
	ball.spin = Vector3.ZERO if flat.length() < 0.01 else flat.normalized().cross(Vector3.UP) * TAU * 1.8
	if kind == "pass":
		count("passes")
	if kind == "shot":
		var job := man.job if man.job != "" else ("dribble" if dribbles > 0 else "catch")
		var late: float = time - float(mind.play.get("start", time))
		count("from %s" % job)
		count("after %s" % ("0-6" if late < 6.0 else ("6-12" if late < 12.0 else ("12-20" if late < 20.0 else "20-30"))))
	flight = {"kind": kind, "by": man, "points": points, "since": time, "rim": false, "from": man.at, "side": man.side, "tall": ball.at.y}
	holder = null
	dribbling = false
	bouncing = false
	last_touch = man
	if kind != "pass":
		man.plan["let_go"] = true


## How much the defense bothers a shooter, from 0 to 1: somebody's body close by, and his hand up near the ball.
func pressure(man: LiveMan) -> float:
	var most := 0.0
	var home_way := (hoop(man.side) - man.at).normalized()
	for foe: LiveMan in fives[1 - man.side]:
		var gap := foe.at - man.at
		var far := gap.length()
		if far > 2.3 or foe.fall > 0.0:
			continue
		var top := foe.shoulder(1).y + foe.arm * 0.95
		if foe.act != LiveMan.Do.CONTEST:
			top -= 0.55
		var cover := clampf((top - (ball.at.y - 0.58)) / 0.65, 0.0, 1.0)
		var close := clampf((2.2 - far) / 1.4, 0.0, 1.0)
		var front := 0.55 + 0.45 * clampf(gap.normalized().dot(home_way) + 0.3, 0.0, 1.0)
		var skill := 0.85 + (foe.player.rating("interior_defense" if man.at.distance_to(hoop(man.side)) < 3.2 else "perimeter_defense") - 58) * 0.007
		most = maxf(most, close * (0.35 + 0.65 * cover) * front * skill)
	return minf(most, 1.15)


## Layups and dunks: off one foot near the basket, up, and out of the hand where he really got to.
func _finishing(man: LiveMan) -> void:
	if man != holder:
		if man.act == LiveMan.Do.DUNK and man.plan.has("slammed") and man.is_up():
			_after_dunk(man)
			return
		man.goes[0] = null
		man.goes[1] = null
		if man.act == LiveMan.Do.LAYUP and man.plan.has("left_at") and man.is_up():
			_lay_arms(man)
		if man.since > 0.5 and not man.is_up():
			man.stop()
		return
	var goal := hoop(man.side)
	var gap := goal - man.at
	var far := gap.length()
	man.look = gap
	var dunk := man.act == LiveMan.Do.DUNK
	var hand := man.ball_hand
	var up: float = man.plan["up"]
	if not man.plan.get("jumped", false):
		man.want = gap.normalized() * minf(man.speed.length() + 0.4, man.top) if man.plan.get("running", true) else gap.normalized() * 1.2
		var share := clampf(man.since / up, 0.0, 1.0)
		var left := up - man.since
		var strong := 1.0 if hand == 1 else -1.0
		# He comes up out of the dribble. On the run his legs only give a little, in the last step; from a stand they load like for a shot.
		man.low = move_toward(man.low, 0.0, 5.0 * STEP)
		if man.plan.get("running", true):
			man.crouch = (0.34 if man.plan.get("feet", 1) == 1 else 0.52) * smoothstep(0.26, 0.10, left) - 0.16 * smoothstep(0.08, 0.0, left)
		else:
			man.crouch = 0.62 * sin(share * PI)
		# As recorded: both hands take it at his waist, and it comes up in front of his chest with the last push of his leg.
		var told := LiveMotion.hands("layup", -left)
		told.x = 0.0
		told.z = maxf(told.z, 0.39 / man.arm)
		_both_hands(man, man.from_chest(told, man.face) + Vector3(-man.face.y, 0, man.face.x) * 0.05 * strong)
		# Whoever caught it in the air lands first: nobody jumps off nothing.
		if man.since >= up and not man.is_up():
			man.plan["jumped"] = true
			man.plan["left_at"] = man.since
			man.jump(man.plan["share"])
			if dunk:
				_take_off(man, gap)
				return
			# The jump carries him to the rim, no further than his legs can take him.
			var air := man.rise / LiveMan.PULL
			var need := maxf(far - 1.05, 0.0) / maxf(air * 1.15, 0.1)
			var fast := man.speed.length()
			var line: Vector2 = gap.normalized() if not man.plan.has("aside") else (gap + man.plan["aside"]).normalized()
			man.speed = line * clampf(need, 0.0, maxf(fast * 1.05, 1.6))
		return
	var rim := Vector3(goal.x, Basket.HEIGHT, 0)
	if dunk:
		# Up along the path of his kind of dunk, over the front of the rim, and down through it.
		var line: Vector2 = man.plan["line"]
		var on: float = (man.since - float(man.plan["left_at"]) + STEP) / float(man.plan["slams"])
		man.plan["on"] = minf(on, 1.0)
		var turned: float = man.plan["turns"] * smoothstep(0.10, 0.85, on)
		man.face = line.rotated(turned)
		man.look = man.face
		var where := LiveDunk.ball_place(man, man.plan["style"], minf(on, 1.0)) + Vector3(man.speed.x, man.rise, man.speed.y) * STEP
		var over := rim + Vector3(-line.x * 0.10, 0.27, -line.y * 0.10)
		where = where.lerp(over, smoothstep(0.66, 0.92, on)).lerp(rim + Vector3(-line.x * 0.03, 0.15, -line.y * 0.03), smoothstep(0.90, 1.0, on))
		if man.plan["two"]:
			_both_hands(man, where)
		else:
			man.goes[hand] = where
			man.goes[1 - hand] = LiveDunk.free_hand(man, on)
		var off := Vector2(ball.at.x - rim.x, ball.at.z).length()
		if on >= 1.0 and ball.at.y > Basket.HEIGHT + 0.09 and off < 0.30:
			var power := 4.0 + man.player.rating("driving_dunk") * 0.045
			var clean := 0.055 * exp(-(man.player.rating("driving_dunk") - 60) * 0.022) * (1.0 + 0.9 * pressure(man)) * _form(man, false)
			var to := rim + Vector3(rng.randfn(0, clean), -0.15, rng.randfn(0, clean))
			var down := (to - ball.at).normalized()
			_release(man, down * power, "shot", 2)
			flight["kind_of"] = 1
			flight["dunk"] = true
			flight["way"] = 1 if man.plan.get("running", true) else 4
			man.plan["slammed"] = man.since
			_grab_rim(man)
			happened.emit("dunk", ball.at)
			return
		# Not high enough after all: he lays it up.
		if man.rise < -1.2 or man.stagger > 0.0:
			man.act = LiveMan.Do.LAYUP
			man.plan["way"] = 0
		return
	# A layup leaves the hand at the top, or when he comes too close to wait.
	var out := man.from_him(clampf(far - 0.62, 0.08, 0.45), 0.10 * (1 if hand == 1 else -1), man.reach - 0.10)
	_lay_arms(man)
	# The hand with the ball comes over from the recorded way to where this one has to leave it.
	man.goes[hand] = (man.goes[hand] as Vector3).lerp(out, smoothstep(0.0, 0.16, man.since - float(man.plan.get("left_at", man.since))))
	if man.rise < 0.9:
		var error := ShotTouch.finish(man.player, man.plan.get("running", true))
		var press := pressure(man)
		man.plan["press"] = press
		error *= (1.0 + 0.95 * press) * _form(man, false) * (1.35 if man.stagger > 0.0 else 1.0)
		var from := ball.at
		var go := ShotTouch.lay_up(from, way(man.side), error, rng)
		_release(man, go, "shot", 2)
		flight["kind_of"] = 1
		flight["press"] = press
		flight["way"] = man.plan.get("way", 0)


## Both arms of a layup after he left the floor: the free hand comes off the ball on the way up and swings down, the other one stays up
## after the ball until he lands. The recording lays it up with the right hand.
func _lay_arms(man: LiveMan) -> void:
	var after: float = man.since - float(man.plan.get("left_at", man.since))
	for i in 2:
		var told := LiveMotion.hand("layup", i if man.ball_hand == 1 else 1 - i, after)
		if man.ball_hand == 0:
			told.x = -told.x
		if i != man.ball_hand:
			# It is off the ball before the ball goes its own way.
			told.x += (1.0 if i == 0 else -1.0) * 0.22 * smoothstep(0.0, 0.10, after)
		man.goes[i] = man.from_chest(told, man.face)


## He leaves the floor for a dunk. The moment the ball goes in is when his hand is high enough, at the top or just after it.
func _take_off(man: LiveMan, gap: Vector2) -> void:
	var line := gap.normalized()
	var style: String = man.plan["style"]
	var top := man.rise / LiveMan.PULL
	var highest := man.tall * 0.835 + 0.08 + man.rise * man.rise / (2.0 * LiveMan.PULL)
	var over := highest + sqrt(maxf(man.arm * man.arm - 0.12, 0.0)) - (Basket.HEIGHT + 0.18)
	var slams := top + minf(sqrt(2.0 * maxf(over, 0.0) / LiveMan.PULL) * (0.60 if style in ["windmill", "tomahawk", "back"] else 0.35), 0.14)
	man.plan["left_at"] = man.since
	man.plan["slams"] = slams
	man.plan["line"] = line
	man.plan["over"] = over
	man.plan["on"] = 0.0
	man.plan["turns"] = LiveDunk.AWAY * (-1.0 if man.ball_hand == 1 else 1.0) if style == "reverse" else 0.0
	# The jump carries him to the rim, no further than his legs can take him. Who only just gets there has to be closer.
	var need := maxf(gap.length() - lerpf(0.36, 0.47, clampf(over / 0.15, 0.0, 1.0)), 0.0) / slams
	man.speed = line * clampf(need, 0.0, maxf(man.speed.length() * 1.05, 1.6))


## The hand follows the ball down onto the front of the rim. How long he holds on depends on how fast he came and how high he got.
func _grab_rim(man: LiveMan) -> void:
	var over: float = man.plan["over"]
	var fast := man.speed.length()
	man.plan["out"] = -(man.plan["line"] as Vector2)
	if over < 0.03:
		return
	var goal := hoop(man.side)
	var places: Array = [null, null]
	for i in 2:
		if i != man.ball_hand and not man.plan["two"]:
			continue
		var side := 0.45 if i == 1 else -0.45
		var out: Vector2 = -(man.plan["line"] as Vector2).rotated(side if man.plan["two"] else 0.0)
		places[i] = Vector3(goal.x, BallFlight.RIM_Y + 0.012, 0) + Vector3(out.x, 0, out.y) * (BallFlight.RING + 0.02)
	man.grab(places, clampf(0.10 + fast * 0.055 + minf(over, 0.3) * 0.5 + (0.12 if man.plan["two"] else 0.0) + rng.randf() * 0.10, 0.12, 0.62) * (0.4 if man.plan["style"] == "reverse" else 1.0))


func _after_dunk(man: LiveMan) -> void:
	man.look = man.face
	var on := 1.0 + (man.since - float(man.plan["slammed"])) / LiveDunk.AFTER
	man.plan["on"] = minf(on, 2.0)
	for i in 2:
		if man.grips[i] != null:
			man.goes[i] = man.grips[i]
		elif man.plan["two"] or i == man.ball_hand:
			# It comes down in front of him, not through the rim.
			man.goes[i] = man.from_him(0.34, 0.26 if i == 1 else -0.26, man.tall * lerpf(0.98, 0.66, smoothstep(1.2, 2.0, on)))
		else:
			man.goes[i] = LiveDunk.free_hand(man, on)


## The ball comes back a little, then out of both hands at the place where the other man will be.
func _passing(man: LiveMan) -> void:
	if man != holder:
		# His arms stay out after the ball and come down together.
		var after: float = man.since - float(man.plan.get("left", man.since))
		# After a pass to the side they come back in front of him, each on its own side: the far one never went all the way across.
		var aside := man.face.angle_to(man.plan.get("line", man.face))
		var front := man.face.rotated(aside * lerpf(1.0, 0.35, smoothstep(0.02, 0.26, after)))
		for i in 2:
			var told := LiveMotion.hand("pass", i, after)
			told.y += float(man.plan.get("higher", 0.0)) * smoothstep(0.35, 0.0, after)
			# face.rotated turns to his right when it is more than 0.
			var across := clampf(aside * (1.0 if i == 0 else -1.0), 0.0, 1.1)
			told.z *= 1.0 - 0.38 * across * smoothstep(0.0, 0.16, after)
			man.goes[i] = man.from_chest(told, front)
		if after > FOLLOWS or (after > 0.1 and flight.get("to") == man):
			man.stop()
		return
	var to: LiveMan = man.plan["to"]
	var gap := to.at - man.at
	man.want = man.want.move_toward(Vector2.ZERO, 8.0 * STEP)
	man.look = gap
	if not man.plan.has("up"):
		# First the ball comes to his chest, from wherever he has it. That takes longer from the hip.
		var starts := man.from_chest(LiveMotion.hands("pass", -PUSHES_FOR), man.face)
		man.plan["up"] = PUSHES_FOR + clampf(ball.at.distance_to(starts) / 4.5, 0.0, 0.05)
	var up: float = man.plan["up"]
	var line := gap.normalized()
	# He turns before he throws. Until then the ball stays in front of him.
	var off := man.face.angle_to(line)
	if absf(off) > 1.1:
		if man.since < 0.8:
			man.plan["up"] = maxf(up, man.since + 0.10)
		line = man.face.rotated(clampf(off, -1.1, 1.1))
	if man != inbound and not man.plan.has("looked") and man.since > up - 0.14:
		man.plan["looked"] = true
		mind.over_or_under(man, to)
	# As recorded: in to the chest, and out from there with both hands. Over a man he throws it higher, and a bounce pass lower.
	var told := LiveMotion.hands("pass", man.since - up)
	man.plan["higher"] = 0.42 if man.plan.get("lob", false) else (-0.16 if man.plan.get("bounce", false) else 0.0)
	man.plan["line"] = line
	told.x = 0.0
	told.y += float(man.plan["higher"]) * smoothstep(-0.25, 0.0, man.since - up)
	told.z = maxf(told.z, HELD_ROOM / man.arm)
	_both_hands(man, man.from_chest(told, line), line)
	to.called = time + 0.25
	if man.since < up:
		return
	if to.fall > 0.0 or not to.sees_ball():
		# Nobody throws it at a man who looks the other way. If he never looks, there is no pass.
		if man.since > 1.1 and man != inbound:
			man.stop()
		return
	var skill := man.player.rating("pass_accuracy")
	var fast := 9.5 + (skill - 25) * 0.045 + (man.strong - 1.0) * 2.0
	var far := gap.length()
	var slow := 1.28 if man.plan.get("lob", false) else 1.0
	var takes := maxf(far / fast, 0.14) * slow
	var there := to.at
	for i in 3:
		var lead := to.speed * takes
		if to.want.length() > 1.0:
			lead = lead.lerp(to.want * takes, 0.35)
		lead = lead.limit_length(to.speed.length() * takes * 0.92 + 0.4)
		# A man on his way somewhere stops when he is there.
		if to.job != "cut" and to.job != "roll":
			lead = lead.limit_length(to.at.distance_to(to.goal) + 0.3)
		there = to.at + lead
		there.x = clampf(there.x, -HALF_LONG + 0.75, HALF_LONG - 0.75)
		there.y = clampf(there.y, -HALF_WIDE + 0.75, HALF_WIDE - 0.75)
		# In front of him, and away from his man.
		there -= (there - man.at).normalized() * 0.34
		takes = maxf(there.distance_to(man.at) / fast, 0.14) * slow
	var foe := mind.nearest_foe(to)
	if foe and foe.at.distance_to(to.at) < 1.6:
		there += (to.at - foe.at).normalized() * 0.16
	var target := Vector3(there.x, to.tall * (0.68 if not man.plan.get("lob", false) else 1.0), there.y)
	var go := BallFlight.throw_in(ball.at, target, takes)
	var error := 0.017 * exp(-(skill - 57) * 0.018) * (1.0 + 0.5 * pressure(man))
	go = go.rotated(Vector3.UP, rng.randfn(0, error))
	go.y += rng.randfn(0, error * fast * 0.6)
	if man.plan.get("bounce", false):
		# To the floor two thirds of the way.
		var floor_at := ball.at.lerp(target, 0.62)
		floor_at.y = BallFlight.R
		go = BallFlight.throw_in(ball.at, floor_at, takes * 0.62).rotated(Vector3.UP, rng.randfn(0, error))
	passer = man
	passed_at = time
	man.plan["left"] = man.since
	_release(man, go, "pass", 0)
	flight["to"] = to
	flight["lands"] = time + takes
	flight["where"] = there
	flight["how"] = "far %.1f fast %.1f lob %s to at %s v %s there %s takes %.2f" % [far, fast, man.plan.has("lob"), to.at, to.speed, there, takes] if trace else ""
	to.job = "catch"
	if man == inbound:
		inbound = null
		flight["in"] = true


func _contesting(man: LiveMan) -> void:
	var foe: LiveMan = man.plan["on"]
	man.look = foe.at - man.at
	man.low = 0.0
	var at_ball := ball.at
	if holder == foe:
		# Where the ball will leave his hand.
		at_ball = foe.from_him(0.2, 0.0, foe.reach - 0.1)
	if holder == foe or (flight.get("by") == foe and time - float(flight["since"]) < 0.25):
		var top := Vector3(at_ball.x, maxf(at_ball.y + 0.05, man.tall), at_ball.z)
		if man.since > float(man.plan["wait"]):
			man.goes[man.strong_hand] = top
			man.goes[1 - man.strong_hand] = null
		if not man.plan.get("jumped", false) and man.since > float(man.plan["wait"]) and (foe.is_up() or foe.plan.get("jumped", false)):
			man.plan["jumped"] = true
			var far := man.at.distance_to(foe.at)
			if far < 2.4 and not man.plan.get("stay", false):
				man.jump(float(man.plan.get("share", 0.9)))
				# A smart defender goes straight up.
				var wild := float(man.plan.get("wild", 0.0))
				man.speed = man.speed * 0.35 + (foe.at - man.at).normalized() * 1.7 * wild
	elif not man.is_up():
		man.stop()
	if man.since > 1.4 and not man.is_up():
		man.stop()


## A quick hand at the ball. If the arm gets there first, it is a foul.
func _poking(man: LiveMan) -> void:
	var foe := holder
	if not foe or foe.side == man.side or man.since > 0.34:
		man.stop()
		return
	var hand := 0 if man.shoulder(0).distance_to(ball.at) < man.shoulder(1).distance_to(ball.at) else 1
	var where := ball.ahead(0.07) if bouncing else ball.at
	man.goes[hand] = where if man.faces(where) and man.knows_ball() else null
	man.goes[1 - hand] = null
	man.look = foe.at - man.at
	var tip := man.hands[hand]
	if man.plan.get("hit", false) or tip.distance_to(ball.at) < TOUCH + 0.06:
		return
	# Between his hand and the ball there may be an arm or a body.
	var arm := foe.shoulder(foe.ball_hand)
	var near := Geometry3D.get_closest_point_to_segment(tip, arm, foe.hands[foe.ball_hand])
	if near.distance_to(tip) < 0.13 or (Vector2(tip.x, tip.z).distance_to(foe.at) < foe.wide - 0.02 and tip.y < foe.tall):
		man.plan["hit"] = true
		if rng.randf() < 0.45 * rules.whistle:
			_whistle_foul(man, foe, "reach")


# --- Bodies ---

## This much of the closing speed comes back when two bodies meet.
const BOUNCE := 0.08
## How much further ahead of him than his body a runner touches somebody.
const STRIDES := 0.09


func _bodies_meet() -> void:
	for i in men.size():
		var one := men[i]
		for k in range(i + 1, men.size()):
			var two := men[k]
			if one.fall > 0.0 or two.fall > 0.0:
				_round_a_fallen(one, two)
				continue
			var gap := two.at - one.at
			var room := one.wide + two.wide
			var far2 := gap.length_squared()
			if far2 >= (room + 2.0 * STRIDES) * (room + 2.0 * STRIDES) or absf(one.high - two.high) > 1.1:
				continue
			var far := sqrt(far2)
			var out := gap / far if far > 0.001 else Vector2.RIGHT
			# A runner's knees and feet are ahead of him, so he needs more room that way.
			room += STRIDES * (smoothstep(1.5, 4.5, one.speed.dot(out)) + smoothstep(1.5, 4.5, -two.speed.dot(out)))
			if far >= room:
				continue
			var heavy := one.mass * one.strong
			var other := two.mass * two.strong
			# Someone planted is harder to move than someone on his toes or in the air.
			heavy *= 0.6 if one.is_up() else (1.5 if one.set_for > 0.2 else 1.0)
			other *= 0.6 if two.is_up() else (1.5 if two.set_for > 0.2 else 1.0)
			var share := other / (heavy + other)
			one.at -= out * (room - far) * share
			two.at += out * (room - far) * (1.0 - share)
			var closing := (one.speed - two.speed).dot(out)
			if closing <= 0.0:
				continue
			# BSE: the engine works out the bump, for hockey as for basketball.
			var changes := BseContact.changes(one.speed, two.speed, heavy, other, out, BOUNCE)
			one.speed += changes[0]
			two.speed += changes[1]
			one.knock += changes[0]
			two.knock += changes[1]
			one.hit(changes[0], out)
			two.hit(changes[1], -out)
			if closing > 1.6:
				if closing * share > 1.5:
					one.stagger = maxf(one.stagger, 0.10 + closing * share * 0.07)
				if closing * (1.0 - share) > 1.5:
					two.stagger = maxf(two.stagger, 0.10 + closing * (1.0 - share) * 0.07)
				happened.emit("bump", Vector3(one.at.x, 1.2, one.at.y))
			if one.side != two.side and phase == Phase.LIVE and restart.is_empty():
				# Knees and feet that touch are less of a bump than chests.
				_judge(one, two, closing * (1.0 - 1.6 * (room - one.wide - two.wide)), out)


## Nobody walks through a man on the floor. He is long, and doesn't move out of the way.
func _round_a_fallen(one: LiveMan, two: LiveMan) -> void:
	if one.high > 0.5 or two.high > 0.5:
		return
	var from := one.nearest_part(two.at)
	var to := two.nearest_part(from)
	var gap := to - from
	var room := (0.24 if one.fall > 0.0 else one.wide) + (0.24 if two.fall > 0.0 else two.wide)
	var far := gap.length()
	if far >= room:
		return
	var out := gap / far if far > 0.001 else Vector2.RIGHT
	var share := 0.5 if (one.fall > 0.0) == (two.fall > 0.0) else (0.0 if one.fall > 0.0 else 1.0)
	one.at -= out * (room - far) * share
	two.at += out * (room - far) * (1.0 - share)
	var closing := (one.speed - two.speed).dot(out)
	if closing > 0.0:
		one.speed -= out * closing * share
		two.speed += out * closing * (1.0 - share)


## Whoever was hit harder than his feet can make up for goes down. A ball in his hands doesn't stay there.
func _fall_down() -> void:
	for man in men:
		if not man.loses_balance():
			continue
		count("fall " + ("back" if man.off.dot(man.face) < 0.35 * man.off.length() else "front") + (" with the ball" if man == holder else ""))
		var gone := man.off
		if man == holder:
			var live := phase == Phase.LIVE and restart.is_empty()
			ball.speed = Vector3(man.speed.x * 0.8 + gone.x * 0.3, 0.6, man.speed.y * 0.8 + gone.y * 0.3)
			if live:
				_lose(man)
			else:
				holder = null
				dribbling = false
				bouncing = false
		man.go_down()
		happened.emit("fall", Vector3(man.at.x, 0.2, man.at.y))


## On the run a man goes round whoever he sees in his way, as people do. It isn't meant for those who want to meet: a drive picks its own
## way, and the defender stays with the ball.
func _go_round(man: LiveMan) -> void:
	if man.fall > 0.0 or man.is_up() or man.want.length_squared() < 4.0 or flight.get("to") == man or man.called > time or man.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK]:
		return
	var line := man.want.normalized()
	var turn := 0.0
	for other in men:
		if other == man or (man == holder and other.side != man.side and other.fall <= 0.0) or (other == holder and other.side != man.side):
			continue
		var there := other.nearest_part(man.at)
		var gap := there - man.at
		var far := gap.length()
		if far > 3.2 or gap.dot(man.face) < far * 0.1:
			continue
		var closes := man.want * 0.5 + man.speed * 0.5 - other.speed
		var soon := gap.dot(closes) / maxf(closes.length_squared(), 0.01)
		if soon <= 0.0 or soon > 0.9:
			continue
		var miss := gap - closes * soon
		var room := man.wide + other.wide + 0.10
		if miss.length() < room:
			var side := line.cross(miss)
			turn -= (1.0 if side >= 0.0 else -1.0) * (room - miss.length()) / maxf(far, 0.7) * (1.15 - soon)
	if turn != 0.0:
		man.want = man.want.rotated(clampf(turn, -0.75, 0.75))


## What the referee makes of two opponents running into each other.
func _judge(one: LiveMan, two: LiveMan, closing: float, out: Vector2) -> void:
	if closing < 0.7 or time - one.bumped_at < 0.6 or time - two.bumped_at < 0.6:
		return
	one.bumped_at = time
	two.bumped_at = time
	var attacker := one if one.side == attack else two
	var defender := two if attacker == one else one
	var toward := out if attacker == one else -out
	# How much of the bump each of them brought.
	var his := maxf((attacker.speed + attacker.knock * 0.5).dot(toward), 0.0)
	var its := maxf(-defender.speed.dot(toward), 0.0) + maxf(closing - his, 0.0) * 0.5
	var shooting: bool = attacker.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK] and (attacker == holder or (flight.get("by") == attacker and time - float(flight["since"]) < 0.25))
	var strict: float = [1.0, 0.95, 0.85, 1.08][int(_sides[defender.side].plan["defense"])] * rules.whistle
	# A man who goes down is hard to miss.
	var floors := attacker.loses_balance()
	if shooting:
		var straight := defender.is_up() and defender.speed.length() < 0.8
		var chance := clampf((closing - 0.6) * (0.17 if straight else 0.35), 0.0, 0.75) * strict
		if defender.set_for > 0.45 and not defender.is_up() and his > 2.4 and defender.at.distance_to(hoop(attack)) > 1.25:
			if rng.randf() < 0.3:
				_whistle_foul(attacker, defender, "charge")
				return
			chance *= 0.3
		if floors:
			chance = maxf(chance, 0.85)
		if rng.randf() < chance:
			_whistle_foul(defender, attacker, "shot")
		return
	if attacker == holder:
		if defender.set_for > 0.35 and his > 2.6 and defender.face.dot(-toward) > 0.3:
			if rng.randf() < 0.22:
				_whistle_foul(attacker, defender, "charge")
			return
		if rng.randf() < maxf(clampf((closing - 1.0) * 0.20 + its * 0.08, 0.0, 0.5) * strict * (1.0 if attacker.job == "drive" else 0.45), 0.8 * float(floors and its > his * 0.4)):
			_whistle_foul(defender, attacker, "body")
		return
	if closing > 2.4 and rng.randf() < (closing - 2.2) * 0.075 * rules.whistle:
		# Loose balls, cuts and screens.
		if its >= his:
			_whistle_foul(defender, attacker, "body")
		elif not holder and flight.get("kind", "") != "pass":
			_whistle_foul(attacker, defender, "over the back")


# --- The ball ---

## From the middle of a player to the middle of a ball that he holds, at least.
const HELD_ROOM := 0.32


func _carry() -> void:
	var man := holder
	if dribbling or (man.act == LiveMan.Do.DUNK and man.plan.get("jumped", false) and not man.plan.get("two", false)) or (man.act == LiveMan.Do.LAYUP and man.plan.get("jumped", false)):
		var hand := man.ball_hand
		# Under the hand on a dribble and on top of it on the way to the rim.
		var side := -handle.palm if dribbling else Vector3(0, 0.02, 0)
		var goal := man.hands[hand] + side
		ball.speed = Vector3(man.speed.x, 0, man.speed.y)
		ball.at = ball.at.move_toward(goal, (18.0 if man.act == LiveMan.Do.DUNK else 9.0) * STEP) + Vector3(man.speed.x, man.rise, man.speed.y) * STEP * 0.0
	else:
		# Between his hands. While one of them is still on its way, the other has it.
		var has := 0 if man.hands[0].distance_squared_to(ball.at) < man.hands[1].distance_squared_to(ball.at) else 1
		var middle := man.hands[has] + ((man.hands[1 - has] - man.hands[has]) * 0.5).limit_length(BallFlight.R + 0.02)
		ball.speed = Vector3(man.speed.x, man.rise, man.speed.y)
		# Off the floor or out of the air it comes into the hands within a few hundredths of a second.
		ball.at = middle if phase != Phase.LIVE and quick else ball.at.move_toward(middle, 10.0 * STEP + ball.speed.length() * STEP)
		if man.act != LiveMan.Do.SHOOT:
			ball.at = man.beside(ball.at, HELD_ROOM)
	ball.at.y = maxf(ball.at.y, BallFlight.R)


func _move_ball() -> void:
	if holder and not (dribbling and bouncing):
		_carry()
		_knock_away()
		return
	var from := ball.at
	if kept:
		_hands_on(from)
		return
	ball.move(STEP)
	_walls()
	for what in ball.touched:
		happened.emit(what, ball.at)
	if holder:
		_off_bodies(holder)
		_back_to_hand(from)
		if holder:
			_knock_away()
		return
	if flight.get("kind", "") == "pass" and phase == Phase.LIVE and time > float(flight["lands"]) + 0.35:
		# Nobody was there.
		flight["kind"] = "loose"
		flight["was"] = "pass"
	if not flight.is_empty():
		if "rim" in ball.touched or "glass" in ball.touched:
			if "rim" in ball.touched:
				if not flight["rim"] and flight["kind"] == "shot":
					count("~n")
					for man in men:
						if man.at.distance_to(hoop(attack)) < 3.0:
							count("~%s near" % ("ours" if man.side == attack else "theirs"))
						if mind._crash.has(man) and man.side == attack:
							count("~crash")
				flight["rim"] = true
				if flight["kind"] == "shot":
					shot_clock = maxf(shot_clock, rules.shot_clock_again)
		if ball.through >= 0:
			_basket(ball.through)
			return
	_hands_on(from)


## The ball stays in the arena.
func _walls() -> void:
	if absf(ball.at.x) > HALF_LONG + 2.0:
		ball.at.x = signf(ball.at.x) * (HALF_LONG + 2.0)
		ball.speed.x *= -0.25
	# The padded base of the basket.
	var deep := absf(ball.at.x) - (HALF_LONG + 0.95)
	var beside := 0.70 - absf(ball.at.z)
	if deep > 0.0 and beside > 0.0 and ball.at.y < 1.3:
		if deep < beside:
			ball.at.x = signf(ball.at.x) * (HALF_LONG + 0.95)
			ball.speed.x *= -0.4
		else:
			ball.at.z = 0.70 * (1.0 if ball.at.z >= 0.0 else -1.0)
			ball.speed.z *= -0.4
	if absf(ball.at.z) > HALF_WIDE + 1.9:
		ball.at.z = signf(ball.at.z) * (HALF_WIDE + 1.9)
		ball.speed.z *= -0.25


func _back_to_hand(_from: Vector3) -> void:
	var man := holder
	if handle.caught(man):
		handle.take(man)
		return
	# Gone: it went past the top without a hand on it.
	var off := Vector2(ball.at.x, ball.at.z).distance_to(man.at)
	if off > man.arm + 0.75:
		_lose(man)
		return
	# A dribble that comes up a second time is picked up lower down.
	if "floor" in ball.touched:
		hand_time += 1.0
		if hand_time > (2.5 if off < 0.8 else 1.5):
			_lose(man)


func _lose(man: LiveMan) -> void:
	count("lost %s v%d t%d" % [man.job, int(man.speed.length() / 2.0) * 2, int(hand_time * 2)])
	if trace:
		print("LOST %.2f %s at %s v %s want %s ball %s %s hand %s meet %s in %.2f stag %.2f" % [time, man.job, man.at, man.speed, man.want, ball.at, ball.speed, man.hands[man.ball_hand], meet_at, meet_in, man.stagger])
	holder = null
	dribbling = false
	bouncing = false
	hand_time = 0.0
	last_touch = man
	flight = {"kind": "loose", "by": man, "since": time, "side": man.side, "rim": false}
	man.stop()


## Defenders' hands on a ball that somebody has.
func _knock_away() -> void:
	var man := holder
	if phase != Phase.LIVE or man == inbound:
		return
	for foe: LiveMan in fives[1 - man.side]:
		if foe.at.distance_squared_to(man.at) > 3.4 or foe.act not in [LiveMan.Do.POKE, LiveMan.Do.CONTEST]:
			continue
		for i in 2:
			if foe.goes[i] == null or foe.hands[i].distance_to(ball.at) > TOUCH:
				continue
			if foe.act == LiveMan.Do.POKE and foe.plan.get("hit", false):
				continue
			var free := dribbling and bouncing
			if man.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK]:
				# Getting a hand on a ball that is held in the air: strength against timing.
				if man.plan.get("free", false) or man.plan.get("fought", false):
					continue
				man.plan["fought"] = true
				var power := 0.03 + (foe.player.rating("block") - 50) * 0.006 - (man.player.rating("driving_dunk") - 60) * 0.006 * float(man.act == LiveMan.Do.DUNK)
				if rng.randf() > power:
					if rng.randf() < 0.22:
						_whistle_foul(foe, man, "shot")
						return
					continue
				_shot_away(foe, man, i)
				return
			if foe.plan.get("tried", false):
				continue
			if not free and rng.randf() > 0.22 + (foe.player.rating("steal") - man.player.rating("ball_handle")) * 0.004:
				foe.plan["tried"] = true
				continue
			var push := foe.hand_velocity(i, STEP).limit_length(4.0) * 0.6
			ball.speed = push + Vector3(rng.randf_range(-0.8, 0.8), 0.8, rng.randf_range(-0.8, 0.8))
			_lose(man)
			flight["poked"] = foe
			last_touch = foe
			foe.stop()
			return


## A shot blocked while it is still in the hand, or just out of it.
func _shot_away(foe: LiveMan, man: LiveMan, hand: int) -> void:
	man.line.fga += 1
	var points := 3 if man.plan.get("three", false) else 2
	if points == 3:
		man.line.tpa += 1
	foe.line.blk += 1
	_say(foe.side, "%s blocks %s" % [foe.player.short_name(), man.player.short_name()])
	_mark("block", foe.side)
	var out := (man.at - hoop(man.side)).normalized()
	ball.speed = Vector3(out.x, 0.2, out.y) * rng.randf_range(2.0, 5.5) + foe.hand_velocity(hand, STEP).limit_length(3.0) * 0.5
	holder = null
	dribbling = false
	last_touch = foe
	flight = {"kind": "loose", "by": man, "since": time, "side": man.side, "rim": false, "missed": true, "blocked": true}
	happened.emit("block", ball.at)


## Everyone whose hands are near a free ball: they catch it, or they get a finger on it.
func _hands_on(from: Vector3) -> void:
	if phase == Phase.FREE and flight.get("kind", "") == "free" and not flight["rim"]:
		return
	var best: LiveMan
	var best_hand := 0
	var closest := TOUCH
	var both := false
	var when := 1.0
	var thrower: LiveMan = flight.get("by")
	for man in men:
		if man == thrower and time - float(flight["since"]) < 0.35 and not flight.get("rim", false):
			continue
		if man.fall > 0.0 or man.at.distance_squared_to(Vector2(ball.at.x, ball.at.z)) > 2.6:
			continue
		if man.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK] and man.is_up():
			continue
		# Nobody catches a ball he doesn't see, or behind his back: he turns first, or it goes by.
		if not man.sees_ball() or (Vector2(ball.at.x, ball.at.z) - man.at).dot(man.face) < -0.10:
			continue
		var gaps := [9.0, 9.0]
		var shares := [1.0, 1.0]
		for i in 2:
			if man.goes[i] == null:
				continue
			var path := (ball.at - from) - (man.hands[i] - man.hand_was[i])
			var off := from - man.hand_was[i]
			var share := clampf(-off.dot(path) / maxf(path.length_squared(), 0.0001), 0.0, 1.0)
			gaps[i] = (off + path * share).length()
			shares[i] = share
		var near := minf(gaps[0], gaps[1])
		if near < closest:
			closest = near
			best = man
			best_hand = 0 if gaps[0] < gaps[1] else 1
			both = maxf(gaps[0], gaps[1]) < 0.34
			when = shares[best_hand]
	if best:
		# He has it where it met his hands, and not where it would have been after them.
		var goes_to := ball.at
		ball.at = from.lerp(ball.at, when)
		_hand_on_ball(best, best_hand, both)
		if holder != best:
			ball.at = goes_to
		return
	_off_bodies(thrower if time - float(flight.get("since", -9.0)) < 0.4 else null)


## The ball doesn't go through anybody.
func _off_bodies(but: LiveMan) -> void:
	if ball.at.y > 2.1:
		return
	for man in men:
		if man == but:
			continue
		if (man == flight.get("to") and man.sees_ball()) or ball.at.y > man.tall * 0.95 + man.high or ball.at.y < man.high:
			continue
		var gap := Vector2(ball.at.x, ball.at.z) - man.at
		var room := man.wide + BallFlight.R - 0.06
		if gap.length_squared() > room * room:
			continue
		var out := gap.normalized() if gap.length() > 0.01 else Vector2.RIGHT
		ball.at.x = man.at.x + out.x * room
		ball.at.z = man.at.y + out.y * room
		var into := (ball.speed.x - man.speed.x) * out.x + (ball.speed.z - man.speed.y) * out.y
		if into < 0.0:
			ball.speed.x -= out.x * into * 1.35
			ball.speed.z -= out.y * into * 1.35
			last_touch = man
			if flight.get("kind", "") == "pass":
				flight["kind"] = "loose"
				flight["was"] = "pass off body"
				if trace:
					print("OFF BODY %s at %s height %.2f after %.2f, " % ["foe" if man.side != int(flight["side"]) else "mate", man.at, ball.at.y, time - float(flight["since"])], flight.get("how", ""), " from ", flight["from"])


func _hand_on_ball(man: LiveMan, hand: int, both: bool) -> void:
	var kind: String = flight.get("kind", "loose")
	var fresh := time - float(flight.get("since", -9.0))
	var rim: bool = flight.get("rim", false)
	if kind == "shot" and not rim:
		if man.side == flight["side"]:
			return
		# Over the rim and on its way down nobody may touch it.
		if ball.speed.y < 0.0 and ball.at.y > Basket.HEIGHT:
			if man.act != LiveMan.Do.CONTEST:
				return
			_say(man.side, "Goaltending on %s" % man.player.short_name())
			count("goaltend")
			_basket(0 if hoop(flight["side"]).x < 0.0 else 1)
			return
		if man.goes[hand] == null or fresh > 0.7:
			return
		var by: LiveMan = flight["by"]
		var chance := 0.04 + (man.player.rating("block") - 55) * 0.007
		if rng.randf() > chance:
			# Only a finger: it goes on, a little off.
			flight["tipped"] = true
			ball.speed += Vector3(rng.randfn(0, 0.25), rng.randfn(-0.1, 0.2), rng.randfn(0, 0.25))
			man.goes[hand] = null
			return
		holder = by
		by.plan["three"] = int(flight["points"]) == 3
		_shot_away(man, by, hand)
		return
	var rel := (ball.speed - Vector3(man.speed.x, man.rise, man.speed.y)).length()
	var chance := 0.0
	var intended: bool = kind == "pass" and man == flight.get("to")
	if kind == "loose" and man == flight.get("to") and fresh < 1.6:
		intended = true
	if intended or (kind == "pass" and man.side == flight["side"]):
		chance = 1.01 - maxf(rel - 9.0, 0.0) * 0.006 + (man.player.rating("ball_handle") - 55) * 0.0007 - (0.0 if both else 0.045)
	elif kind == "pass":
		chance = 0.30 + (man.player.rating("steal") - 55) * 0.006 + (0.25 if both else 0.0)
	else:
		count("board hand " + ("off" if man.side == int(flight.get("side", attack)) else "def"))
		var key := "offensive_rebound" if man.side == int(flight.get("side", attack)) else "defensive_rebound"
		chance = 0.60 + (man.player.rating(key) - 55) * 0.0075 + (man.strong - 1.0) * 0.12 + (0.14 if both else -0.12) - maxf(rel - 5.0, 0.0) * 0.03
		# Others pull at it too.
		for foe: LiveMan in fives[1 - man.side]:
			if minf(foe.hands[0].distance_squared_to(ball.at), foe.hands[1].distance_squared_to(ball.at)) < 0.16:
				chance -= 0.16
				break
		if man.side == int(flight.get("side", attack)):
			chance += 0.10
		if ball.at.y < 0.9:
			chance += 0.2
	if phase != Phase.LIVE:
		chance = 1.0
	last_touch = man
	if rng.randf() < chance:
		take(man)
		return
	# A tip goes the way of the hand, and loses most of its speed.
	ball.speed = ball.speed * 0.25 + man.hand_velocity(hand, STEP).limit_length(3.0) * 0.4 + Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.3, 2.2), rng.randf_range(-1.2, 1.2))
	if kind == "pass":
		flight["kind"] = "loose"
		flight["was"] = "pass"
		if man.side != int(flight["side"]):
			flight["poked"] = man
	happened.emit("tip", ball.at)


## Somebody has the ball in his hands.
func take(man: LiveMan) -> void:
	var was := flight
	holder = man
	kept = false
	last_touch = man
	flight = {}
	dribbling = false
	bouncing = false
	hand_time = 0.0
	may_dribble = true
	dribbles = 0
	held_since = time
	var gap := Vector2(ball.at.x, ball.at.z) - man.at
	took_from = Vector3(clampf(gap.dot(man.face), 0.30, man.arm), clampf(gap.dot(Vector2(-man.face.y, man.face.x)), -0.35, 0.35), ball.at.y - man.high)
	if man.act != LiveMan.Do.NOTHING:
		man.stop()
	man.job = ""
	man.think_at = time + 0.16 + rng.randf() * 0.1
	if phase != Phase.LIVE:
		return
	if not clock_runs and inbound == null:
		clock_runs = true
	var kind: String = was.get("kind", "")
	var missed: bool = was.get("missed", false) or (kind == "shot")
	if kind == "shot":
		_missed(was)
	if man.side != attack:
		if missed:
			man.line.got_drb += 1
			mind.on_board(man)
		elif not was.is_empty() and kind != "tip":
			var loser: LiveMan = was.get("by")
			if loser and loser.side != man.side:
				loser.line.tov += 1
				var thief: LiveMan = was.get("poked", man)
				if thief.side != man.side:
					thief = man
				thief.line.stl += 1
				count("live turnover " + str(was.get("was", kind)) + (" poked" if was.has("poked") else ""))
				_say(man.side, "%s steals it from %s" % [thief.player.short_name(), loser.player.short_name()])
				_mark("steal", man.side)
				mind.on_steal(man)
		_change_sides(man.side)
	else:
		if missed:
			man.line.got_orb += 1
			_say(man.side, "%s gets the offensive rebound" % man.player.short_name())
			mind.on_second_chance(man)
			passer = null
		if missed and shot_clock < rules.shot_clock_again and was.get("rim", false):
			shot_clock = rules.shot_clock_again


func _change_sides(side: int) -> void:
	attack = side
	_sides[side].possessions += 1
	shot_clock = rules.shot_clock
	has_crossed = false
	brought_up = 0.0
	passer = null
	mind.new_possession(side)


# --- The book ---

func count(what: String) -> void:
	counts[what] = int(counts.get(what, 0)) + 1


func _mark(what: String, side: int) -> void:
	highlights.append([time, what, side])


func _missed(shot: Dictionary) -> void:
	if shot.get("counted", false):
		return
	shot["counted"] = true
	var man: LiveMan = shot["by"]
	man.line.fga += 1
	if int(shot["points"]) == 3:
		man.line.tpa += 1
	_note_shot(shot, false)
	_say(man.side, "%s misses %s" % [man.player.short_name(), ["", "at the rim", "a jumper", "a three"][int(shot["kind_of"])]])


func _note_shot(shot: Dictionary, made: bool) -> void:
	var man: LiveMan = shot["by"]
	var far: float = (shot["from"] as Vector2).distance_to(hoop(man.side))
	var name := "three" if int(shot["points"]) == 3 else ("dunk" if shot.get("dunk", false) else ("rim" if int(shot["kind_of"]) == 1 else ("short" if far < 3.2 else "middle")))
	count(name + " tried")
	if shot.has("press"):
		var how := " p%d" % int(float(shot["press"]) * 3.0)
		count(name + how + " tried")
		if made:
			count(name + how + " made")
	if made:
		count(name + " made")


## The ball fell through.
func _basket(end: int) -> void:
	var shot := flight
	happened.emit("made", ball.at)
	var kind: String = shot.get("kind", "loose")
	if kind == "free":
		_free_result(true)
		return
	var side := 0 if signf(BallFlight.hoop(end).x) == way(0) else 1
	if phase != Phase.LIVE and _late_foul.is_empty():
		return
	if kind != "shot" or int(shot["side"]) != side:
		# Tipped in by somebody.
		_sides[side].points += 2
		_count_run(side, 2)
		var by: LiveMan = shot.get("by")
		var man: LiveMan = by if by and by.side == side else fives[side][-1]
		man.line.fgm += 1
		man.line.fga += 1
		man.line.pts += 2
		_say(side, "%s gets the last touch and it drops in" % man.player.short_name())
	else:
		var man: LiveMan = shot["by"]
		_note_shot(shot, true)
		var dunk: bool = shot.get("dunk", false)
		_score(side, man.line, int(shot["points"]), int(shot["kind_of"]), int(shot.get("way", 2)))
		_big = "dunk" if dunk else _big
		_mark("dunk" if dunk else ("three" if int(shot["points"]) == 3 else "basket"), side)
		if passer and passer != man and passer.side == side and time - passed_at < 4.5 and dribbles <= 3:
			passer.line.ast += 1
			if records:
				_log[-1][3] += ", from %s" % passer.player.short_name()
	mind.on_basket(side)
	flight = {"kind": "loose", "since": time, "side": side, "rim": true, "dead": true}
	if not _late_foul.is_empty():
		var foul := _late_foul
		_late_foul = {}
		_big = "and one"
		_say(side, "And one! Foul on %s" % foul["by"].player.short_name())
		_to_the_line(foul["on"], 1, false)
		return
	if _left <= 0.0:
		return
	_dead(1 - side, Vector2(hoop(side).x + way(side) * (Court.HOOP_IN + 0.35), 1.6 if rng.randf() < 0.5 else -1.6), "made")
	if rules.stops(_period, _left):
		clock_runs = false


# --- Whistles ---

func _whistle_foul(by: LiveMan, on: LiveMan, how: String) -> void:
	if phase != Phase.LIVE or not restart.is_empty() or not _late_foul.is_empty():
		return
	happened.emit("whistle", Vector3(on.at.x, 1.5, on.at.y))
	count("foul " + how + (" " + (on.job if on == holder else "off ball") if how == "body" else ""))
	var offense := by.side == attack
	# In the pros a foul with the ball is only his own.
	if not offense or not rules.is_pro:
		_sides[by.side].fouls += 1
		_sides[by.side].late_fouls += int(_left < 120.0)
	by.line.pf += 1
	if by.line.pf >= rules.foul_limit:
		_say(by.side, "%s has fouled out" % by.player.short_name())
	if how == "charge" and on.off.length() > 0.7:
		# He took it standing up straight, and goes down with it.
		on.off = on.off.normalized() * maxf(on.off.length(), on.holds_out(on.off.normalized()) * 1.12)
	if offense:
		by.line.tov += int(holder == by)
		_say(by.side, "Offensive foul on %s" % by.player.short_name())
		_dead(on.side, _side_spot(on.at), "foul")
		return
	if how == "shot":
		var points: int = 3 if on.plan.get("three", false) else 2
		if flight.get("by") == on and flight.get("kind", "") == "shot":
			# The ball is in the air: it counts if it falls.
			_late_foul = {"by": by, "on": on, "points": points, "since": time}
			return
		if holder == on and on.is_up() and not on.plan.get("let_go", false):
			_late_foul = {"by": by, "on": on, "points": points, "since": time}
			on.stagger = maxf(on.stagger, 0.15)
			return
		_say(on.side, "%s is fouled on the shot by %s" % [on.player.short_name(), by.player.short_name()])
		_to_the_line(on, points, false)
		return
	var frees := rules.free_throws(_sides[by.side].fouls, _period, _sides[by.side].late_fouls)
	if frees > 0:
		_say(on.side, "Foul on %s, %s to the line" % [by.player.short_name(), on.player.short_name()])
		_to_the_line(on, frees, frees == 1)
	else:
		_say(by.side, "Foul on %s" % by.player.short_name())
		var clock := shot_clock
		_dead(on.side, _side_spot(on.at), "foul")
		shot_clock = maxf(clock, rules.shot_clock_again if has_crossed or not rules.is_pro else rules.shot_clock)


## Where the ball comes in again: the nearest place on a line.
func _side_spot(at: Vector2) -> Vector2:
	var x := clampf(at.x, -HALF_LONG + 1.0, HALF_LONG - 1.0)
	if absf(at.x) > HALF_LONG - 4.0 and absf(at.y) < 6.0 and HALF_LONG - absf(at.x) < HALF_WIDE - absf(at.y):
		return Vector2(signf(at.x) * (HALF_LONG + 0.35), signf(at.y + 0.01) * maxf(absf(at.y), 2.6))
	return Vector2(x, (1.0 if at.y >= 0.0 else -1.0) * (HALF_WIDE + 0.35))


## Called by the referee: steps with the ball that the rule doesn't give him.
func travel(man: LiveMan, how: String) -> void:
	travels += 1
	count("travel " + how)
	turnover(man, "Traveling on %s")


func turnover(man: LiveMan, text: String) -> void:
	man.line.tov += 1
	count("dead turnover " + text.replace("%s", "").left(12))
	_say(man.side, text % man.player.short_name())
	_dead(1 - man.side, _side_spot(man.at), "out")


## The play is over. `side` gets the ball at this place.
func _dead(side: int, at: Vector2, why: String) -> void:
	_late_foul = {}
	if why != "made":
		clock_runs = false
		happened.emit("whistle", Vector3(at.x, 1.5, at.y))
	phase = Phase.DEAD
	wait = 0.0
	restart = {"side": side, "at": at, "why": why}
	if side != attack or why == "made":
		_change_sides(side)
	for man in men:
		if man.act in [LiveMan.Do.POKE, LiveMan.Do.PASS] or (man == holder):
			man.stop()
		man.job = ""
	if holder and holder.side != side:
		var man := holder
		holder = null
		dribbling = false
		ball.speed = Vector3(man.speed.x * 0.3, 0.5, man.speed.y * 0.3)
	dribbling = false
	bouncing = false
	flight = {"kind": "loose", "since": time, "side": side, "rim": true, "dead": true}
	kept = false
	if why != "made":
		_stop_in_play()
	if phase == Phase.DEAD:
		mind.set_up_inbound()
	if quick and phase == Phase.DEAD:
		_hurry()


## Substitutions, breaks for television and timeouts all wait for a whistle.
func _stop_in_play() -> void:
	if _period <= rules.periods and _media_done < rules.media_marks.size() and _left <= rules.media_marks[_media_done]:
		if _media_break():
			_choose_fives(false)
			_break_for(9.0)
			return
	_timeouts()
	if phase != Phase.BREAK and _elapsed - _last_change > 60.0:
		_choose_fives(false)


func _timeouts() -> void:
	for side in 2:
		var team := _sides[side]
		if team.against >= 9 and team.timeouts > 0 and _left > 30.0:
			_maybe_timeout(side)
			_choose_fives(false)
			_break_for(7.0)
			return


func _break_for(seconds: float) -> void:
	phase = Phase.BREAK
	wait = seconds
	_strolled = 0.0
	for man in men:
		man.stop()
		if man.steps and man.steps.on:
			# His feet are his own again.
			man.steps.stop()
		# Half a circle round the coach, open to the bench.
		man.goal = huddle(man.side) + Vector2.from_angle(deg_to_rad(8.0 + 41.0 * man.spot) if man.side == 0 else deg_to_rad(172.0 - 41.0 * man.spot)) * HUDDLE
	kept = false


## How far from the coach they stand in a break, and where he does.
const HUDDLE := 1.50


static func huddle(side: int) -> Vector2:
	return Vector2(-7.4 if side == 0 else 7.4, -HALF_WIDE - 0.10)


## Where an official gives somebody the ball after a break, and the way from there to him.
func handed_at() -> Vector3:
	var to: Vector2 = restart["at"] if restart.has("at") else (spot(free_shooter.side, LINE + 0.29, 0) if free_shooter else Vector2(0, HALF_WIDE + 0.35))
	var flat := to + hands_from() * 0.66
	return Vector3(flat.x, 1.06, flat.y)


func hands_from() -> Vector2:
	if not restart.has("at"):
		return Vector2(0, -1)
	var at: Vector2 = restart["at"]
	if absf(at.x) > HALF_LONG:
		return Vector2(0, 1.0 if at.y >= 0.0 else -1.0)
	return Vector2(-1.0 if at.x > 0.0 else 1.0, 0)


func _keep_for_him() -> void:
	if quick or holder or phase == Phase.TIP:
		return
	ball.at = handed_at()
	ball.speed = Vector3.ZERO
	kept = true


func _go_on() -> void:
	if not restart.is_empty():
		phase = Phase.DEAD
		wait = 0.0
		mind.set_up_inbound()
		if quick:
			_hurry()
	elif free_shooter:
		phase = Phase.FREE
		wait = 0.0
		mind.set_up_free()
	else:
		_next_period()
	_keep_for_him()


## In a game nobody watches, everybody is at his place at once.
func _hurry() -> void:
	for man in men:
		man.at = man.goal
		man.stand_up()
		man.speed = Vector2.ZERO
		man.high = 0.0
		man.rise = 0.0
		man.stop()
		for i in 2:
			man.hands[i] = man.from_him(0.3, 0.3 * (1 if i == 1 else -1), man.tall * 0.6)
		if man == free_shooter:
			man.face = (hoop(man.side) - man.at).normalized()
	var made: bool = restart.get("why", "") == "made"
	var man: LiveMan = restart["man"] if restart.has("man") else free_shooter
	if made and clock_runs:
		_left = maxf(_left - 1.8, 0.0)
	ball.at = man.from_him(0.3, 0, man.tall * 0.6)
	ball.speed = Vector3.ZERO
	take(man)
	wait = 9.0


## Nobody has the ball or everybody waits: how a dead ball gets back into play.
func _restart_when_ready() -> void:
	var man: LiveMan = restart["man"]
	wait += STEP
	var place: Vector2 = restart["at"]
	if holder == man and man.at.distance_to(place) < (0.12 if wait < 7.0 else 0.4) and (wait > (0.9 if restart["why"] == "made" else 2.4)):
		phase = Phase.LIVE
		inbound = man
		inbound_since = time
		restart = {}
		may_dribble = false
		return
	if wait > 5.0:
		# He can't get through to his place: whoever stands in his way lets him by.
		for other in men:
			var beside := other.at - Geometry2D.get_closest_point_to_segment(other.at, man.at, man.at.move_toward(place, 2.0))
			if other != man and beside.length() < 0.95:
				var across := (place - man.at).orthogonal().normalized()
				var out := across * (1.0 if across.dot(other.at - man.at) > 0.0 else -1.0)
				other.goal = other.at + out * 0.8 - man.at.direction_to(place) * 0.3
	if wait > 12.0 and holder != man:
		# It got stuck somewhere: he is handed another ball.
		ball.at = man.from_him(0.3, 0, man.tall * 0.6)
		take(man)
	if wait > 25.0:
		man.at = place


# --- Free throws ---

func _to_the_line(man: LiveMan, shots: int, one: bool) -> void:
	_late_foul = {}
	var line := man.line
	phase = Phase.FREE
	clock_runs = false
	restart = {}
	free_shooter = man
	frees_left = shots
	one_and_one = one
	wait = 0.0
	if holder:
		holder.stop()
	holder = null
	dribbling = false
	bouncing = false
	flight = {"kind": "loose", "since": time, "side": man.side, "rim": true, "dead": true}
	_stop_in_play()
	# He shoots them even when his coach would like to rest him.
	for other in men:
		if other.line == line:
			free_shooter = other
	if not free_shooter in men:
		free_shooter = fives[man.side][0]
	if phase == Phase.FREE:
		mind.set_up_free()


func _free_when_ready() -> void:
	var man := free_shooter
	wait += STEP
	if quick and wait < 1.0 and holder == null and flight.get("kind", "") != "free":
		_hurry()
	if holder == man and man.act == LiveMan.Do.NOTHING and not quick and _routine(man):
		return
	if holder == man and man.act == LiveMan.Do.NOTHING and man.at.distance_to(man.goal) < (0.10 if wait < 9.0 else 0.3) and absf(man.face.angle_to(hoop(man.side) - man.at)) < 0.06 and (wait > 3.0 or quick) and time - held_since > (0.1 if quick else 1.3):
		man.begin(LiveMan.Do.SHOOT, {"up": 0.45 if quick else 0.85, "free": true, "share": 0.0})
	if holder and holder != man and holder.act == LiveMan.Do.NOTHING and man.at.distance_to(man.goal) < 0.6 and time - held_since > 0.5:
		holder.begin(LiveMan.Do.PASS, {"to": man})
	if wait > 15.0 and flight.get("kind", "") != "free" and holder != man:
		ball.at = man.from_him(0.3, 0, man.tall * 0.6)
		take(man)
	if flight.get("kind", "") == "free":
		var since := time - float(flight["since"])
		if since > 0.6 and ball.at.y < 2.7:
			_free_result(false)


## The few bounces everybody takes before a free throw, always the same number. True while he is busy with them.
func _routine(man: LiveMan) -> bool:
	if man.at.distance_to(man.goal) > 0.10 or absf(man.face.angle_to(hoop(man.side) - man.at)) > 0.06:
		return false
	var wanted := 1 + man.player.id % 3
	if not man.plan.has("bounces"):
		if time - held_since < 0.9:
			return true
		man.plan["bounces"] = 0
		man.plan["down"] = false
		may_dribble = true
		start_dribble()
		return true
	if not dribbling:
		return false
	if bouncing and not man.plan["down"]:
		man.plan["bounces"] += 1
	man.plan["down"] = bouncing
	if not bouncing and int(man.plan["bounces"]) >= wanted and hand_time > 0.10 and pick_up():
		held_since = time
		return false
	return true


func _free_result(made: bool) -> void:
	var man := free_shooter
	var side := man.side
	man.line.fta += 1
	frees_left -= 1
	var more := frees_left > 0
	if made:
		man.line.ftm += 1
		man.line.pts += 1
		_sides[side].points += 1
		_count_run(side, 1)
		_say(side, "%s makes the free throw" % man.player.short_name())
		if one_and_one:
			one_and_one = false
			frees_left = 1
			more = true
	else:
		_say(side, "%s misses the free throw" % man.player.short_name())
		one_and_one = false
	var by := man
	if more:
		flight = {"kind": "loose", "since": time, "side": side, "rim": true, "dead": true}
		wait = 0.0
		if quick:
			by.stop()
		return
	free_shooter = null
	by.stop()
	if made:
		_dead(1 - side, Vector2(hoop(side).x + way(side) * (Court.HOOP_IN + 0.35), 1.6), "made")
		return
	phase = Phase.LIVE
	attack = side
	flight = {"kind": "loose", "by": by, "since": time, "side": side, "rim": true, "missed": true}
	shot_clock = rules.shot_clock_again
	mind.on_shot(by)


# --- Rules ---

func _rules() -> void:
	match phase:
		Phase.DEAD:
			_restart_when_ready()
			return
		Phase.FREE:
			_free_when_ready()
			return
		Phase.TIP:
			_tip()
			return
	if phase != Phase.LIVE:
		return
	if not _late_foul.is_empty():
		var on: LiveMan = _late_foul["on"]
		var over: bool = time - float(_late_foul["since"]) > 2.6 or (holder != on and flight.get("kind", "") != "shot") or (flight.get("rim", false) and ball.at.y < 2.7)
		if over:
			var foul := _late_foul
			var by: LiveMan = foul["by"]
			_say(on.side, "%s is fouled on the shot by %s" % [on.player.short_name(), by.player.short_name()])
			_to_the_line(on, foul["points"], false)
			return
	if inbound:
		if holder == inbound:
			if time - inbound_since > 5.0:
				var man := inbound
				inbound = null
				turnover(man, "Five seconds on %s")
			return
	if _left <= 0.0 and clock_runs:
		# A shot in the air may still fall.
		if flight.get("kind", "") == "shot" and time - float(flight["since"]) < 3.0 and ball.at.y > 2.4:
			return
		if flight.get("kind", "") == "shot":
			_missed(flight)
		_end_period()
		return
	# Stuck between the rim and the glass: the arrow says whose ball it is.
	if flight.get("kind", "") == "shot" and time - float(flight["since"]) > 5.0:
		_missed(flight)
		arrow = 1 - arrow
		_say(arrow, ("The ball is stuck on the rim, and %s get it" if rules.is_pro else "The ball is stuck on the rim, and the arrow points to %s") % _sides[arrow].team.name)
		_dead(arrow, _side_spot(Vector2(ball.at.x, ball.at.z)), "out")
		return
	# Over the line?
	var out := absf(ball.at.x) > HALF_LONG or absf(ball.at.z) > HALF_WIDE
	if holder:
		out = absf(holder.at.x) > HALF_LONG - 0.02 or absf(holder.at.y) > HALF_WIDE - 0.02
		if out and holder.is_up():
			out = false
	elif flight.has("in"):
		# The throw-in still has to come in.
		if out and time - float(flight["since"]) < 1.2:
			out = false
		elif not out:
			flight.erase("in")
	elif out and ball.at.y > 0.2 and absf(ball.at.x) < HALF_LONG + 1.0 and absf(ball.at.z) < HALF_WIDE + 1.0:
		out = false
	if out:
		_out_of_bounds()
		return
	if shot_clock <= 0.0 and (holder or flight.get("kind", "") in ["pass", "loose"]) and clock_runs and not flight.get("missed", false):
		var man: LiveMan = holder if holder else (flight["by"] as LiveMan if flight.get("by") else fives[attack][0])
		if man.side == attack:
			turnover(man, "Shot clock violation, %s had the ball")
			return
	# Over half court in time, and not back again.
	if holder and holder.side == attack:
		var ahead := holder.at.x * way(attack)
		if ahead > 0.6:
			has_crossed = true
		elif not has_crossed:
			brought_up += STEP
			if brought_up > rules.cross:
				turnover(holder, "%s needs more than " + ("eight" if rules.is_pro else "ten") + " seconds to cross half court")
				return
		elif ahead < -0.25:
			turnover(holder, "%s goes back over half court")


func _out_of_bounds() -> void:
	var man := holder if holder else last_touch
	var shot: bool = flight.get("kind", "") == "shot" or flight.get("missed", false)
	if flight.get("kind", "") == "shot":
		_missed(flight)
	var side := 1 - man.side if man else 1 - attack
	var at := _side_spot(Vector2(ball.at.x, ball.at.z))
	if shot:
		count("miss out " + ("keeps" if side == attack else "other"))
	if trace:
		print("OUT ", at, " ", flight)
	if side != attack and not shot:
		var loser: LiveMan = holder if holder else (flight["by"] as LiveMan if flight.get("by") else man)
		if loser.side == attack:
			loser.line.tov += 1
			count("dead turnover out" + (" holding" if holder else " " + str(flight.get("was", flight.get("kind", "")))))
			_say(loser.side, "%s loses the ball out of bounds" % loser.player.short_name())
	var clock := shot_clock
	_dead(side, at, "out")
	if side == attack and not shot and side == int(restart.get("side", side)):
		shot_clock = clock if man and man.side != side else shot_clock


# --- Halves ---

func _jump_ball() -> void:
	phase = Phase.TIP
	wait = 0.0
	clock_runs = false
	restart = {}
	free_shooter = null
	inbound = null
	holder = null
	attack = -1
	ball.at = Vector3(0, 1.15, 0)
	ball.speed = Vector3.ZERO
	flight = {"kind": "loose", "since": time, "side": 0, "rim": true, "dead": true}
	mind.set_up_tip()
	for man in men:
		man.at = man.goal
		man.stand_up()
		man.speed = Vector2.ZERO
		man.face = (-man.at).normalized() if man.at.length() > 0.1 else Vector2.RIGHT
		for i in 2:
			man.hands[i] = man.from_him(0.2, 0.3 * (1 if i == 1 else -1), man.tall * 0.5)


## The two centers go up for it, and one of them taps it to a teammate.
func _tip() -> void:
	wait += STEP
	if wait < 1.6:
		ball.at = Vector3(0, 1.15, 0)
		ball.speed = Vector3.ZERO
		return
	if not restart.has("thrown"):
		restart["thrown"] = true
		ball.speed = Vector3(0, 6.95, 0)
	var falling := ball.speed.y < 0.9
	for side in 2:
		var man: LiveMan = fives[side][-1]
		if falling and not restart.has("up%d" % side):
			restart["up%d" % side] = true
			man.jump(0.93 + rng.randfn(0.0, 0.05))
		# The fingers from below and behind it, never the hand where the ball is.
		man.goes[1] = ball.at + Vector3(man.at.x - ball.at.x, -0.12, man.at.y - ball.at.z).limit_length(1.0).normalized() * 0.15 if falling else null
	for side: int in ([0, 1] if rng.randf() < 0.5 else [1, 0]):
		var man: LiveMan = fives[side][-1]
		if falling and man.hands[1].distance_to(ball.at) < TOUCH + 0.03:
			var to: LiveMan = fives[side][rng.randi() % 3]
			ball.speed = BallFlight.throw_in(ball.at, Vector3(to.at.x, 1.4, to.at.y), 0.75)
			_win_tip(side, to, man)
			return
	if wait > 4.0:
		_win_tip(rng.randi() % 2, fives[0][0], fives[0][-1])


func _win_tip(side: int, to: LiveMan, by: LiveMan) -> void:
	phase = Phase.LIVE
	restart = {}
	clock_runs = true
	if _period == 1:
		_first_ball = side
		arrow = 1 - side
	attack = side
	flight = {"kind": "pass", "by": by, "to": to if to.side == side else fives[side][0], "since": time, "side": side, "rim": false, "lands": time + 0.75, "where": to.at, "points": 0}
	last_touch = by
	_say(side, "%s win the tip" % _sides[side].team.name)
	_change_sides(side)


func _end_period() -> void:
	clock_runs = false
	happened.emit("buzzer", Vector3(0, 6, 0))
	result.periods.append([_sides[0].points - _before[0], _sides[1].points - _before[1]])
	_before.assign([_sides[0].points, _sides[1].points])
	_say(-1, "End of the %s" % rules.name_of(_period))
	restart = {}
	free_shooter = null
	inbound = null
	_late_foul = {}
	if _period >= rules.periods and _sides[0].points != _sides[1].points:
		_finish()
		return
	_break_for(12.0 if rules.is_half(_period) else 8.0)


func _next_period() -> void:
	_period += 1
	_left = rules.length_of(_period)
	_media_done = 0
	_second = 0.0
	for side in _sides:
		side.timeouts = rules.timeouts_at(_period, side.timeouts)
		side.late_fouls = 0
		if _period <= rules.periods or rules.is_pro:
			side.fouls = 0
	for one in _sides:
		for man in one.men:
			man.energy = minf(man.energy + rules.breath(_period), 1.0)
	_choose_fives(true)
	if _period > rules.periods:
		_jump_ball()
		return
	holder = null
	flight = {"kind": "loose", "since": time, "side": 0, "rim": true, "dead": true}
	ball.at = Vector3(0, 1.0, HALF_WIDE + 0.3)
	ball.speed = Vector3.ZERO
	attack = -1
	var starts := rules.starts(_period, _first_ball)
	# In the pros a quarter starts from behind the baseline.
	_dead(starts, Vector2(-way(starts) * (HALF_LONG + 0.35), 2.6) if rules.is_pro else Vector2(0, HALF_WIDE + 0.35), "half")


## The rest of the game by the odds of GameSim, for somebody who stops watching. It takes no time.
func by_odds() -> void:
	if phase == Phase.OVER:
		return
	quick = true
	records = false
	holder = null
	_shot_out = {}
	var side := maxi(attack, 0)
	# In a break between two periods this one is already written down.
	var written := result.periods.size() >= _period
	while true:
		if not written:
			_play_on(side)
			result.periods.append([_sides[0].points - _before[0], _sides[1].points - _before[1]])
			_before.assign([_sides[0].points, _sides[1].points])
		written = false
		if _period >= rules.periods and _sides[0].points != _sides[1].points:
			break
		side = rng.randi() % 2 if _period >= rules.periods else rules.starts(_period + 1, _first_ball)
		_next_period()
	_finish()


func _finish() -> void:
	phase = Phase.OVER
	result.score = [_sides[0].points, _sides[1].points]
	_write_box(result)
	result.log = _log
	mind.game = null


# --- Who is on the floor ---

func _choose_fives(all_new: bool) -> void:
	super(all_new)
	# With too many men fouled out, the last of them may stay.
	for one in _sides:
		for line in one.men:
			if one.five.size() >= 5:
				break
			if not line in one.five:
				one.five.append(line)
				line.on = true
	var before := men.duplicate()
	men.clear()
	for side in 2:
		var five: Array = []
		for i in _sides[side].five.size():
			var line := _sides[side].five[i]
			var man: LiveMan
			for old: LiveMan in before:
				if old.line == line:
					man = old
			if not man:
				man = LiveMan.new(line.player, line, side)
				man.at = Vector2((-5.5 if side == 0 else 5.5) + i * 0.8 - 1.6, -HALF_WIDE - 0.4)
				man.face = Vector2(0, 1)
				man.goal = man.at
				for k in 2:
					man.hands[k] = man.from_him(0.1, 0.3 * (1 if k == 1 else -1), man.tall * 0.5)
			man.spot = i
			five.append(man)
			men.append(man)
		fives[side] = five
	for i in mini(fives[0].size(), fives[1].size()):
		fives[0][i].mark = fives[1][i]
		fives[1][i].mark = fives[0][i]
	for old: LiveMan in before:
		if not old in men:
			if holder == old:
				holder = null
			old.stop()
			if old.steps:
				# His feet walk off with him, and don't stay where he stood last in the game.
				old.steps.stop()
			old.goal = Vector2((-7.0 if old.side == 0 else 7.0), -HALF_WIDE - 1.3)
			if not quick:
				leaving.append(old)
