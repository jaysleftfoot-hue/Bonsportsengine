class_name LiveMind
extends RefCounted
## What the ten players want: where to go, who to guard, when to shoot, drive, pass or help. Offensive and defensive IQ decide how
## well they judge it and how soon. It never decides what comes of it: that is up to the bodies and the ball in LiveGame.

## The usual places around the arc, in metres out from the hoop and across, for the five from guard to center.
## How far in front of him a man catches a ball.
const CATCHES := 0.36
## And this far when he meets it with his arms out.
const MEETS := 0.60
## A ball over his shoulders he takes at this share of his arms' length: reached for, not waited for with bent arms.
const LONG := 0.90
## From the middle of the ball to each palm, waiting for it and on it.
const OPEN := 0.18
const CLOSED := 0.125
## This long before a pass arrives he turns all of him to it, also on the run.
const TURNS_FOR_IT := 0.55
const OPEN_FIVE: Array[Vector2] = [Vector2(7.2, 0.5), Vector2(3.9, 5.95), Vector2(3.9, -5.95), Vector2(0.4, 6.9), Vector2(0.4, -6.9)]
const FOUR_OUT: Array[Vector2] = [Vector2(7.1, 1.6), Vector2(3.8, -6.0), Vector2(0.4, 6.9), Vector2(4.4, 5.6), Vector2(0.9, -2.7)]
const THREE_OUT: Array[Vector2] = [Vector2(7.2, 0.4), Vector2(3.0, 6.4), Vector2(3.0, -6.4), Vector2(4.6, 2.3), Vector2(0.9, -2.6)]

var game: LiveGame
var play := {}
var helper: LiveMan
var _worth_now := 1.0
var _crash := {}
var _turn := 0


func _init(from: LiveGame) -> void:
	game = from


func nearest_foe(man: LiveMan) -> LiveMan:
	var best: LiveMan
	var close := 1e9
	for foe: LiveMan in game.fives[1 - man.side]:
		var far := foe.at.distance_squared_to(man.at)
		if far < close:
			close = far
			best = foe
	return best


func think() -> void:
	if game.phase != LiveGame.Phase.LIVE:
		_dead_ball()
		return
	for man in game.men:
		var foe := man.mark
		var share := minf(LiveGame.STEP / man.reads * 1.5, 1.0)
		man.seen = man.seen.lerp(foe.at + foe.speed * man.reads * 0.5, share)
		man.seen_speed = man.seen_speed.lerp(foe.speed, share)
		if game.holder != man and man.act == LiveMan.Do.NOTHING:
			man.goes[0] = null
			man.goes[1] = null
	_turn += 1
	_find_helper()
	var kind: String = game.flight.get("kind", "")
	var free := game.holder == null and kind != "pass"
	if free and kind == "shot" and not play.get("shot", false):
		play["shot"] = true
		on_shot(game.flight["by"])
	for man in game.men:
		if man.fall > 0.0 or man.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK]:
			continue
		if man.act == LiveMan.Do.PASS and (man == game.holder or man.since - float(man.plan.get("left", man.since)) < 0.10):
			# Once the ball is gone only his arms still follow it. His legs go on.
			continue
		if man.act == LiveMan.Do.NOTHING:
			man.crouch = move_toward(man.crouch, 0.0, LiveGame.STEP * 4.0)
		if man == game.holder:
			_with_ball(man)
		elif man.act == LiveMan.Do.CONTEST or man.act == LiveMan.Do.POKE:
			if man.act == LiveMan.Do.CONTEST and not man.is_up():
				var foe: LiveMan = man.plan["on"]
				var stop_at := foe.at + (man.at - foe.at).normalized() * (0.95 if man.at.distance_to(foe.at) < 3.0 else 0.8)
				man.head_for(stop_at, 1.0)
			elif man.act == LiveMan.Do.POKE:
				man.head_for(_guard_spot(man), 1.0)
		elif free:
			_go_for_ball(man, kind == "shot" and not game.flight.get("rim", false) and (game.ball.at.y > 2.9 or game.ball.speed.y > 0.0))
		elif kind == "pass" and _on_pass(man):
			pass
		elif (_turn + man.spot) % 2 == 1 and man != helper and man.mark != game.holder:
			# They look around fifteen times a second, and keep running in between.
			pass
		elif man.side == game.attack:
			_without_ball(man)
		else:
			_defend(man)


# --- Before the ball is in play ---

func _dead_ball() -> void:
	if game.phase == LiveGame.Phase.TIP:
		for man in game.men:
			# Everybody watches the ball with his knees bent, the two who jump the lowest.
			man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
			man.low = 0.48 if man.spot == 4 else 0.3
			if man.spot != 4:
				man.head_for(man.goal, 0.4)
		return
	var target: LiveMan = game.restart.get("man", game.free_shooter)
	var fetch: LiveMan
	if game.holder == null and target and game.flight.get("kind", "") != "free":
		var close := 1e9
		var there := game.ball.ahead(0.4)
		for man in game.men:
			if man.fall > 0.0:
				continue
			var far := man.at.distance_to(Vector2(there.x, there.z)) - (1.2 if man == target else 0.0)
			if far < close:
				close = far
				fetch = man
	for man in game.men:
		if man.act in [LiveMan.Do.SHOOT, LiveMan.Do.PASS]:
			continue
		var hurry := 0.75 if game.restart.get("why", "") == "made" else 0.42
		man.low = 0.0
		man.goes[0] = null
		man.goes[1] = null
		if man == fetch or (game.flight.get("kind", "") == "pass" and man == game.flight.get("to")):
			var there := game.ball.ahead(0.25)
			var flat := Vector2(there.x, there.z)
			man.head_for(_behind(man, flat), maxf(hurry, 0.6), true)
			man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
			hands_out(man)
			continue
		man.head_for(man.goal, hurry)
		var to_ball := Vector2(game.ball.at.x, game.ball.at.z) - man.at
		man.look = man.want if man.want.length() > 1.6 else to_ball
		if game.phase == LiveGame.Phase.FREE and man == game.free_shooter and man.want.length() < 0.5:
			man.look = game.hoop(man.side) - man.at
		elif game.phase == LiveGame.Phase.FREE and game.free_shooter and (game.holder == game.free_shooter or game.flight.get("kind", "") == "free") and man.want.length() < 0.5 and absf(man.goal.y) < 2.6 and man != game.free_shooter:
			# On the lane they wait low, ready for the rebound.
			man.low = 0.55
	# Whoever picked it up throws it to the man who needs it.
	var man := game.holder
	if man and target and man != target and man.act == LiveMan.Do.NOTHING and game.time - game.held_since > 0.35 and game.phase == LiveGame.Phase.DEAD and target.at.distance_to(target.goal) < 3.0:
		man.begin(LiveMan.Do.PASS, {"to": target})


func set_up_tip() -> void:
	for side in 2:
		var back := -game.way(side)
		for i in game.fives[side].size():
			var man: LiveMan = game.fives[side][i]
			man.goal = [Vector2(back * 4.6, 0.6), Vector2(back * 1.0, 2.6), Vector2(-back * 1.3, -2.5), Vector2(back * 1.6, -2.1), Vector2(back * 0.52, 0)][i]


## Who throws it in, and where everyone goes for that.
func set_up_inbound() -> void:
	var side: int = game.restart["side"]
	var at: Vector2 = game.restart["at"]
	var made: bool = game.restart["why"] == "made"
	var five: Array = game.fives[side]
	var thrower: LiveMan = five[mini(3 if made else 2, five.size() - 1)]
	if made:
		# The big man who is closest, so that nobody waits.
		for i in range(3, five.size()):
			if five[i].at.distance_to(at) < thrower.at.distance_to(at):
				thrower = five[i]
	game.restart["man"] = thrower
	new_possession(side)
	thrower.goal = at
	var far := at.distance_to(game.hoop(side))
	var spots: Array[Vector2] = []
	if far > 15.0:
		# Up the whole floor: two come for the ball and the rest run ahead.
		var x := clampf(at.x, -LiveGame.HALF_LONG + 0.5, LiveGame.HALF_LONG - 0.5)
		var across := signf(at.y + 0.01)
		spots = [Vector2(x + game.way(side) * 4.2, across * 0.8), Vector2(x + game.way(side) * 7.5, -across * 4.5)]
	else:
		var from := at.lerp(game.hoop(side), 0.42)
		spots = [from + (at - from).rotated(1.2).normalized() * 2.4, from + (at - from).rotated(-1.1).normalized() * 3.6]
	var n := 0
	for i in five.size():
		var man: LiveMan = five[i]
		if man == thrower:
			continue
		man.goal = spots[n] if n < spots.size() else game.spot(side, place_of(man).x, place_of(man).y)
		n += 1
	var press: bool = int(game.squad(1 - side).plan["defense"]) == 3
	for man: LiveMan in game.fives[1 - side]:
		var to := game.hoop(side)
		var where := man.mark.goal
		if man.mark == thrower:
			where = at.lerp(to, 0.22 if far < 15.0 else (0.12 if press else 0.72))
		elif far > 15.0 and not press:
			where = where.lerp(to, 0.60 if where.distance_to(to) > 14.0 else 0.22)
		else:
			where = where.lerp(to, 0.13)
		man.goal = where
	for man in game.men:
		if man != thrower:
			man.goal.x = clampf(man.goal.x, -LiveGame.HALF_LONG + 0.9, LiveGame.HALF_LONG - 0.9)
			man.goal.y = clampf(man.goal.y, -LiveGame.HALF_WIDE + 0.8, LiveGame.HALF_WIDE - 0.8)


func set_up_free() -> void:
	var shooter := game.free_shooter
	var side := shooter.side
	# His toes stay behind the line.
	shooter.goal = game.spot(side, LiveGame.LINE + 0.29, 0)
	var last := game.frees_left <= 1
	var beside := game.rules.lane + 0.32
	var lane := [Vector2(0.9, beside), Vector2(0.9, -beside), Vector2(2.85, beside), Vector2(2.85, -beside)]
	var ours := [Vector2(1.85, beside), Vector2(1.85, -beside)]
	var mine: Array = game.fives[side].filter(func(man: LiveMan) -> bool: return man != shooter)
	mine.reverse()
	var theirs: Array = game.fives[1 - side].duplicate()
	theirs.reverse()
	for i in mine.size():
		mine[i].goal = game.spot(side, ours[i].x, ours[i].y) if i < 2 else game.spot(side, 8.6, 3.0 if i == 2 else -3.0)
	for i in theirs.size():
		theirs[i].goal = game.spot(side, lane[i].x, lane[i].y) if i < 4 else game.spot(side, 7.6, 0.6)
	play["last"] = last


# --- What happened ---

## Places for the new attack. Shooters open the floor and bigs who can't shoot stay near the rim.
func new_possession(side: int) -> void:
	if side < 0 or game.fives[side].size() < 2:
		return
	var five: Array = game.fives[side]
	var shots: int = game.squad(side).plan["shots"]
	var center: LiveMan = five[-1]
	var forward: LiveMan = five[-2]
	var spots := FOUR_OUT
	if center.player.rating("three_point") >= 63 - shots * 2 and forward.player.rating("three_point") >= 58:
		spots = OPEN_FIVE
	elif forward.player.rating("three_point") < 52 + (1 - shots) * 5:
		spots = THREE_OUT
	var flip := 1.0 if game.rng.randf() < 0.5 else -1.0
	_crash.clear()
	play = {"start": game.time, "side": side, "action": "", "next": game.time + 6.0 - int(game.squad(side).plan["pace"]) * 0.7, "drives": 0}
	play["spots"] = []
	for one: Vector2 in spots:
		one = _past_the_line(one)
		play["spots"].append(Vector2(one.x, one.y * flip))
	for man in game.men:
		man.job = ""
		man.job_until = 0.0


## A place for a three behind the line that this game is played with.
func _past_the_line(one: Vector2) -> Vector2:
	if not game.rules.is_pro:
		return one
	if absf(one.y) > 6.6:
		return Vector2(one.x, signf(one.y) * 7.0)
	return one * game.rules.arc / 6.75 if one.length() > 6.75 else one


func place_of(man: LiveMan) -> Vector2:
	return play["spots"][man.spot] if play.has("spots") else OPEN_FIVE[man.spot]


## The best ball handler starts the play, whoever got the rebound.
func _is_guard(man: LiveMan) -> bool:
	return man.spot == 0 or man.player.rating("ball_handle") >= 58


func on_board(_man: LiveMan) -> void:
	pass


func on_steal(_man: LiveMan) -> void:
	pass


func on_second_chance(man: LiveMan) -> void:
	play["next"] = game.time + 1.5
	play["shot"] = false
	man.think_at = game.time + 0.12


func on_basket(_side: int) -> void:
	_crash.clear()


## A shot is up: who goes for the rebound, and who gets back.
func on_shot(by: LiveMan) -> void:
	_crash.clear()
	play["shot"] = true
	var go: int = game.squad(by.side).plan["boards"]
	var from: Vector2 = game.flight.get("from", by.at)
	var goal := game.hoop(by.side)
	for man in game.men:
		var want := true
		if man.side == by.side:
			var chance: float = [0.55, 0.78, 1.00][go] + (man.player.rating("offensive_rebound") - 50) * 0.014 - man.at.distance_to(goal) * 0.020
			want = game.rng.randf() < chance and not (man.spot == 0 and go < 2)
		if not want:
			continue
		# Most misses come off on the far side, and long shots bounce further.
		var skill := man.player.rating("offensive_rebound" if man.side == by.side else "defensive_rebound")
		var over := (goal - from).normalized()
		var far := 0.8 + from.distance_to(goal) * 0.16
		var guess := goal + over * far * 0.35 + Vector2(game.rng.randfn(0, 1.0), game.rng.randfn(0, 1.0)) * (1.8 - skill * 0.011)
		guess.x = clampf(guess.x, -LiveGame.HALF_LONG + 0.7, LiveGame.HALF_LONG - 0.7)
		_crash[man] = guess


# --- What a shot is worth ---

## What waiting is still worth, with this much time on the shot clock.
func _worth(side: int) -> float:
	var left := minf(game.shot_clock, game.seconds_left())
	var pace: int = game.squad(side).plan["pace"]
	var worth := game.rules.patience - (pace - 2) * 0.035
	worth -= 0.32 * (1.0 - clampf((left - 6.5) / 10.0, 0.0, 1.0))
	worth -= 0.55 * (1.0 - clampf((left - 1.2) / 5.0, 0.0, 1.0))
	var lead: int = game.squad(side).points - game.squad(1 - side).points
	if game.rules.is_late(game.period()) and game.seconds_left() < 120.0:
		if lead > 0:
			worth += 0.10
		elif lead < 0:
			worth -= 0.12
	return worth


## How likely it falls and what it brings, as he sees it from there.
func shot_value(man: LiveMan, at: Vector2, room: float, moving := false) -> float:
	var goal := game.hoop(man.side)
	var far := at.distance_to(goal)
	if far > 9.5:
		return 0.05
	var three := game.is_three(man.side, at)
	var error := ShotTouch.jumper(man.player, far, game.rules.back())
	error *= 1.0 + 0.62 * clampf((2.5 - room) / 1.5, 0.0, 1.0)
	if moving:
		error *= 1.1
	var points := 3.0 if three else 2.0
	var value := ShotTouch.chance(far, error) * points
	if far < 3.0:
		value += 0.12
	# What the coach asks for.
	var taste: int = game.squad(man.side).plan["shots"]
	if three:
		value *= [0.97, 1.03, 1.10][taste] * game.rules.likes_threes
	elif far > 3.2:
		value *= [1.14, 1.09, 0.98][taste]
	return value


func rim_value(man: LiveMan) -> float:
	var error := ShotTouch.finish(man.player, true) * 1.45
	return ShotTouch.chance(1.0, error) * 2.0 + 0.10


## How much room a man has: to the nearest one who could bother him.
func room(man: LiveMan, side: int) -> float:
	var goal := game.hoop(man.side)
	var close := 9.0
	for foe: LiveMan in game.fives[1 - side]:
		if foe.fall > 0.0:
			continue
		var gap := foe.at + foe.speed * 0.2 - man.at
		var far := gap.length()
		if far < 4.0 and gap.dot(goal - man.at) < 0.0:
			far += 0.5
		close = minf(close, far)
	return close


## How free the way to the hoop is from here, from 0 to 1, going a little to one side.
func _lane(man: LiveMan, aim: Vector2) -> float:
	var gap := aim - man.at
	var far := gap.length()
	if far < 0.5:
		return 1.0
	var line := gap / far
	var open := 1.0
	for foe: LiveMan in game.fives[1 - man.side]:
		var off := foe.at + foe.speed * 0.15 - man.at
		var along := off.dot(line)
		if along < 0.1 or along > far + 0.6:
			continue
		var wide := absf(off.cross(line))
		# Someone further away has more time to step in.
		var cover := 0.75 + along * 0.13
		open -= clampf((cover - wide) / 0.7, 0.0, 1.0) * (0.65 if along < 2.2 else 0.42)
	return clampf(open, 0.0, 1.0)


# --- With the ball ---

func _with_ball(man: LiveMan) -> void:
	if man == game.inbound:
		_throw_in(man)
		return
	var goal := game.hoop(man.side)
	var far := man.at.distance_to(goal)
	var iq := man.player.rating("offensive_iq")
	if game.time >= man.think_at:
		man.think_at = game.time + 0.42 - iq * 0.0028
		_decide(man, goal, far, iq)
		if man.act != LiveMan.Do.NOTHING:
			return
	_dribble_ways(man, goal, far)
	if game.bouncing and man == game.holder:
		_follow_ball(man)
	_mind_lines(man)


## Nobody with the ball runs out of the court when he can help it.
func _mind_lines(man: LiveMan) -> void:
	var soon := man.at + man.speed * (0.22 + man.speed.length() * 0.05)
	if absf(soon.x) > LiveGame.HALF_LONG - 0.45 and signf(man.want.x) == signf(man.at.x):
		man.want.x = -signf(man.at.x) * 2.5
	if absf(soon.y) > LiveGame.HALF_WIDE - 0.45 and signf(man.want.y) == signf(man.at.y):
		man.want.y = -signf(man.at.y) * 2.5


func _dribble_ways(man: LiveMan, goal: Vector2, far: float) -> void:
	match man.job:
		"drive":
			_drive(man, goal, far)
		"post":
			man.look = -(goal - man.at)
			if game.may_dribble:
				game.start_dribble()
			man.want = (goal - man.at).normalized() * (1.1 if game.dribbling else 0.0)
			if game.time > man.job_until or far < 1.5:
				_try_shot(man, 0.0)
		"hold":
			man.want = Vector2.ZERO
			man.look = goal - man.at
		_:
			_bring_up(man, goal, far)


## A dribble that gets away from him comes before everything else.
func _follow_ball(man: LiveMan) -> void:
	# He may go where he likes as long as the ball comes up within his reach.
	var left := maxf(game.meet_in, 0.10)
	var meet := Vector2(game.meet_at.x, game.meet_at.z)
	var off := man.at + man.want * left - meet
	if off.length() > 0.56:
		man.want = (meet + off.normalized() * 0.56 - man.at) / left


func _decide(man: LiveMan, goal: Vector2, far: float, iq: int) -> void:
	var noise := lerpf(0.30, 0.05, clampf((iq - 25) / 70.0, 0.0, 1.0))
	var rng := game.rng
	_worth_now = _worth(man.side)
	if game.time > man.mood_until:
		man.mood_until = game.time + 1.6
		for i in 3:
			man.moods[i] = rng.randfn()
	var usage := (man.line.use - 1.0) * 0.07
	var left := minf(game.shot_clock, game.seconds_left())
	var space := room(man, man.side)
	var early: float = game.time - float(play.get("start", 0.0))
	# A shot from here.
	var value := shot_value(man, man.at, space, man.speed.length() > 2.0) + man.moods[0] * noise + usage
	if far < 2.6 and man.job != "drive":
		value = maxf(value, rim_value(man) - 0.35 * clampf((1.6 - space) / 1.2, 0.0, 1.0) + man.moods[0] * noise)
	if early < 5.0 and far > 3.0 and space < 2.6:
		value -= 0.10
	# A pass to somebody better off.
	var best: LiveMan
	var best_value := 0.0
	var ahead := man.at.x * game.way(man.side) > 0.6
	for to: LiveMan in game.fives[man.side]:
		if to == man or to.fall > 0.0:
			continue
		if ahead and to.at.x * game.way(man.side) < 0.8:
			continue
		var risk := _pass_risk(man, to)
		if risk > 0.72:
			continue
		var there := to.at + to.speed * 0.35
		var its := to.at.distance_to(goal)
		var worth := shot_value(to, there, room(to, to.side)) + (to.line.use - 1.0) * 0.07
		if its < 3.0:
			worth = maxf(worth, rim_value(to) - 0.38 * clampf((1.7 - room(to, to.side)) / 1.2, 0.0, 1.0))
		if to.job == "post" and room(to, to.side) < 1.6:
			worth = maxf(worth, 0.72 + (to.player.rating("post_control") - 55) * 0.010)
		if not ahead and its < far - 4.0:
			worth = maxf(worth, _worth_now + 0.04)
		# The ball belongs to those who can handle it.
		if _is_guard(to) and not _is_guard(man):
			worth = maxf(worth, _worth_now - 0.01)
		worth = worth * (1.0 - 0.75 * risk) - 0.02 + man.moods[1] * noise * 0.6
		if worth > best_value:
			best_value = worth
			best = to
	# In the middle of a drive the way to the rim is what counts.
	if man.job == "drive":
		if far < 4.2 and best and best_value > maxf(value, 0.0) + 0.05 and _lane(man, goal) < 0.45 and rng.randf() < 0.55:
			_give(man, best)
		elif far > 1.9 and far < 6.0 and _lane(man, goal) < 0.35 and value > _worth_now - 0.18 and man.speed.length() < 3.4:
			_try_shot(man, 0.0)
		elif game.time > man.job_until:
			man.job = ""
		return
	if man.job == "post":
		if best and best_value > _worth_now + 0.12:
			_give(man, best)
		return
	# Shooting takes half a second, and so does a pass and a catch: there is no time for both any more.
	if left < 1.6 and far < 14.0:
		_try_shot(man, 9.0)
		return
	if value >= _worth_now and value >= best_value - 0.04 and far < 9.0:
		_try_shot(man, value)
		return
	if best and best_value > _worth_now:
		_give(man, best)
		return
	if not ahead:
		man.job = ""
		if not _is_guard(man) and best and best_value > 0.5:
			_give(man, best)
		return
	# Beat his man, when there is a way or he is simply quicker.
	if game.may_dribble or game.dribbling:
		var edge := (man.player.rating("speed_with_ball") + man.player.rating("ball_handle") + man.player.rating("agility")) / 3.0
		var foe := nearest_foe(man)
		var its := (foe.player.rating("perimeter_defense") * 2.0 + foe.player.rating("agility")) / 3.0
		var open := maxf(_lane(man, goal), 0.0)
		var chance: float = rim_value(man) * (0.36 + 0.46 * open) + (edge - its) * 0.007 + usage * 0.7 + man.moods[2] * noise + [0.05, 0.0, -0.05][int(game.squad(man.side).plan["shots"])]
		# Early on only an open road will do. Later a screen or a tired defense opens one.
		if open < 0.75:
			chance -= 0.24 * clampf(1.0 - early / 12.0, 0.0, 1.0)
		chance -= 0.05 * int(play.get("drives", 0))
		if chance > _worth_now and far < 10.5 and rng.randf() < 0.5:
			_start_drive(man, goal)
			return
	# Back him down.
	if far < 4.6 and man.spot >= 3 and space < 1.9 and man.player.rating("post_control") > 48 and rng.randf() < 0.5:
		man.job = "post"
		man.job_until = game.time + 0.9 + rng.randf() * 1.0
		return
	if not game.may_dribble and not game.dribbling:
		if best and rng.randf() < 0.6:
			_give(man, best)
		return
	# Swing the ball round, or start something.
	var holds := game.time - game.held_since
	if best and rng.randf() < (0.10 + holds * 0.05 if _is_guard(man) else 0.22 + holds * 0.08) and _pass_risk(man, best) < 0.3 and early > 2.0:
		_give(man, best)
		return
	if game.time > float(play.get("next", 0.0)) and early > 1.5 and far < 11.0:
		_start_action(man)


func _start_drive(man: LiveMan, goal: Vector2) -> void:
	man.job = "drive"
	man.job_until = game.time + 2.6
	play["drives"] = int(play.get("drives", 0)) + 1
	# Past the side where there is more room.
	var out := (goal - man.at).normalized()
	var side := Vector2(-out.y, out.x)
	var right := _lane(man, goal + side * 1.2)
	var left := _lane(man, goal - side * 1.2)
	man.plan["bend"] = 1.0 if right > left else -1.0
	if absf(right - left) < 0.05:
		man.plan["bend"] = 1.0 if game.rng.randf() < 0.5 else -1.0
	if game.dribbling:
		var moves := game.handle.set_up(man, 1 if man.plan["bend"] > 0.0 else 0)
		if not moves.is_empty():
			man.plan["moves"] = moves
			man.job_until += 0.6 * moves.size()
			man.plan["goes_at"] = game.time + 0.62 * moves.size() + 0.25


## The ball goes to the hand on the side he goes to, away from his man.
func _hand_for(man: LiveMan, bend: float) -> void:
	var hand := 1 if bend > 0.0 else 0
	if man.ball_hand != hand and game.dribbling:
		man.plan["cross"] = true


func _drive(man: LiveMan, goal: Vector2, far: float) -> void:
	if not game.dribbling:
		if game.may_dribble:
			game.start_dribble()
		else:
			man.job = ""
			return
	if game.time < float(man.plan.get("goes_at", 0.0)) and game.handle.is_busy(man):
		# First he shows his man something else.
		man.want = game.handle.sway(man)
		man.look = goal - man.at
		return
	var out := (goal - man.at) / maxf(far, 0.01)
	var side := Vector2(-out.y, out.x)
	# Of a few ways he takes the one that gets him closest with the least in it.
	var best := -9.0
	var take := out
	for bend: float in [-1.0, -0.6, -0.3, 0.0, 0.3, 0.6, 1.0]:
		var line := (out + side * bend).normalized()
		var score := line.dot(out) * 0.8 + 0.10 * signf(bend) * float(man.plan.get("bend", 0.0))
		var ends := man.at + line * 1.7
		if absf(ends.x) > LiveGame.HALF_LONG - 0.6 or absf(ends.y) > LiveGame.HALF_WIDE - 0.6:
			score -= 0.9
		for foe: LiveMan in game.fives[1 - man.side]:
			var gap := foe.at + foe.speed * 0.12 - man.at
			var along := gap.dot(line)
			if along < 0.0 or along > 2.6:
				continue
			score -= clampf((0.85 - absf(gap.cross(line))) / 0.6, 0.0, 1.0) * (1.0 - along / 3.4)
		if score > best:
			best = score
			take = line
	man.want = take * man.top
	man.look = take
	# Close enough to go up?
	var fast := man.speed.dot(out)
	if game.bouncing:
		return
	if _means_to_dunk(man, far, fast, out):
		if man.steps.on and man.steps.may_go():
			var from := _flies_from(fast)
			if far < from + 0.25 * fast or float(man.steps.way_up(far, fast, man.ball_hand, _off_both(man, fast), from)[3]) < 0.25:
				_go_up(man, far, fast)
		return
	var takes_off := 0.62 + maxf(fast, 0.8) * 0.42
	if far < takes_off or (fast > 2.5 and far < 5.5 and far - fast * 0.60 < 1.3):
		# The last steps, with the ball in both hands. He waits for the one that fits, unless he is too close for that.
		if fast > 1.8 and far > takes_off * 0.8 and man.steps and man.steps.on and man.steps.may_go():
			var way := man.steps.way_up(far, fast, man.ball_hand, false)
			if float(way[3]) > 0.35:
				return
		_go_up(man, minf(far, takes_off), fast)
	elif far < 2.2 and fast < 1.2:
		_go_up(man, far, fast)


## How far from the basket a dunk starts at this speed: what he covers on the way up, and the last bit that his arm does.
func _flies_from(fast: float) -> float:
	return 0.46 + 0.38 * fast


## On the run he makes up his mind before his last steps: a dunk leaves the floor further out than a layup. Somebody in the way takes
## it from him, unless he goes over people.
func _means_to_dunk(man: LiveMan, far: float, fast: float, out: Vector2) -> bool:
	if man.plan.has("dunks"):
		return man.plan["dunks"] and fast > 1.8
	if fast < 2.4 or far > _flies_from(fast) + 0.50 * fast or far < _flies_from(fast) or man.steps == null:
		return false
	var skill := man.player.rating("driving_dunk")
	for foe: LiveMan in game.fives[1 - man.side]:
		var gap := foe.at - man.at
		var along := gap.dot(out)
		if along > 0.3 and along < far and absf(gap.cross(out)) < 0.55 and skill < 82.0:
			return false
	man.plan["dunks"] = _tip(man, _jumps_up(skill, true)) > Basket.HEIGHT + 0.10 and game.rng.randf() < _likes_dunks(skill)
	return man.plan["dunks"]


## The share of his best jump that he gets out of this one, how high his hand gets with it, and how often he tries.
func _jumps_up(skill: float, running: bool) -> float:
	return (0.93 + (skill - 25) * 0.0029) if running else (0.88 + (skill - 25) * 0.0020)


func _tip(man: LiveMan, share: float) -> float:
	return man.tall * 0.835 + man.arm + man.leap * share * man.fresh()


func _likes_dunks(skill: float) -> float:
	return clampf((skill - 34) / 42.0, 0.03, 0.97)


## Layup or dunk. Who can get the ball over the rim and likes to do it, dunks. The rating is also how far away he takes off, how
## hard he goes through people and what it looks like.
func _go_up(man: LiveMan, far: float, fast: float) -> void:
	if game.dribbling and game.bouncing:
		return
	var running := fast > 1.8
	var steps := man.steps
	if running and (steps == null or not steps.on or not steps.may_go()):
		running = false
	var skill := man.player.rating("driving_dunk" if running else "standing_dunk")
	var share := _jumps_up(skill, running)
	var tip := _tip(man, share)
	var range_now := 0.42 + maxf(fast, 1.0) * (0.22 + sqrt(2.0 * man.leap * share / LiveMan.PULL) * 1.0)
	# What he made up his mind to on the way in stays.
	var means: bool = man.plan.get("dunks", false)
	if means or (not man.plan.has("dunks") and tip > Basket.HEIGHT + 0.10 and far < range_now + 0.2 and game.rng.randf() < _likes_dunks(skill)):
		var style := _dunk_style(man, running, skill, tip - Basket.HEIGHT)
		var feet := 1 if running and not _off_both(man, fast) else 2
		var way := steps.way_up(man.at.distance_to(game.hoop(man.side)), fast, man.ball_hand, feet == 2, _flies_from(fast) if means else 0.0) if running else []
		game.pick_up()
		man.last_dunk = style
		man.begin(LiveMan.Do.DUNK, {"up": way[0] if running else 0.22, "share": share, "running": running, "style": style, "two": style in ["two", "back"], "feet": feet})
		if running:
			steps.go_up(way)
		return
	var kind := 0 if running else (2 if man.player.rating("close_shot") >= man.player.rating("post_control") else 3)
	var out := game.hoop(man.side) - man.at
	var aside := Vector2(-out.y, out.x).normalized() * 0.25 * float(man.plan.get("bend", 0.0))
	var up := steps.way_up(man.at.distance_to(game.hoop(man.side)), fast, man.ball_hand, false) if running else []
	game.pick_up()
	man.begin(LiveMan.Do.LAYUP, {"up": up[0] if running else 0.28, "share": 0.72, "running": running, "way": kind, "aside": aside})
	if running:
		steps.go_up(up)


## Whether he goes up off both feet on the run: heavy men like to, and nobody does it at full speed.
func _off_both(man: LiveMan, fast: float) -> bool:
	return fast < 4.6 and float(hash(Vector2i(man.player.id, 21)) % 100) < 30.0 + (man.mass - 92.0) * 2.0


## What kind of dunk it is: what he can do, what his body is made for, and what is around him. over is how far above the rim his hand
## gets. He has his favourites, and seldom does the same twice in a row.
func _dunk_style(man: LiveMan, running: bool, skill: float, over: float) -> String:
	var alone := room(man, man.side)
	var heavy := clampf((man.mass - 92.0) / 20.0, 0.0, 1.0)
	var both := _off_both(man, man.speed.length()) or not running
	# In traffic and for big men both hands are safer, and a man alone shows what he has.
	var odds := {"one": 1.0 if running else 0.5, "two": 0.35 + 0.7 * heavy + (0.5 if both else 0.0) + (0.4 if alone < 1.2 else 0.0)}
	if skill >= 70 and over > 0.16:
		odds["tomahawk"] = 0.8 * (1.4 if alone > 1.4 else 0.8)
	if skill >= 74 and over > 0.18 and both:
		odds["back"] = 0.7 + 0.5 * heavy
	if skill >= 80 and over > 0.20 and alone > 1.3:
		# From beside the basket he goes past it and turns his back on it.
		odds["reverse"] = 1.3 if absf(man.at.y) > 1.6 else 0.5
	if skill >= 84 and over > 0.28 and alone > 1.6 and running:
		odds["windmill"] = 0.9
	var all := 0.0
	for style: String in odds:
		odds[style] *= 0.6 + 0.8 * float(hash(Vector2i(man.player.id, style.hash())) % 100) / 100.0
		if style == man.last_dunk:
			odds[style] *= 0.25
		all += odds[style]
	var at := game.rng.randf() * all
	for style: String in odds:
		at -= odds[style]
		if at <= 0.0:
			return style
	return "one"


func _try_shot(man: LiveMan, _value: float) -> void:
	if game.dribbling and game.bouncing:
		man.think_at = game.time + 0.05
		return
	var goal := game.hoop(man.side)
	var far := man.at.distance_to(goal)
	if far < 1.7:
		_go_up(man, far, man.speed.dot((goal - man.at).normalized()))
		return
	var off_dribble := game.dribbling
	if not game.pick_up():
		return
	var three := game.is_three(man.side, man.at)
	# Quick hands get it off sooner.
	var skill := man.player.rating("three_point" if three else "mid_range")
	var shape := LiveShot.form_of(man.player)
	man.begin(LiveMan.Do.SHOOT, {"form": shape, "up": (0.42 - (skill - 50) * 0.0014) * shape.pace, "share": 0.36 if three else 0.55, "three": three, "hard": 1.07 if off_dribble else 1.0})


func _give(man: LiveMan, to: LiveMan) -> void:
	if game.dribbling and game.bouncing:
		man.think_at = game.time + 0.05
		return
	if not game.pick_up():
		return
	man.begin(LiveMan.Do.PASS, {"to": to})
	over_or_under(man, to)


## Over a man in the way, or past him off the floor. He decides as he starts, and once more before he pushes.
func over_or_under(man: LiveMan, to: LiveMan) -> void:
	var far := man.at.distance_to(to.at)
	var closest := 9.0
	for foe: LiveMan in game.fives[1 - man.side]:
		var there := foe.at + foe.speed * LiveGame.PUSHES_FOR
		var near := Geometry2D.get_closest_point_to_segment(there, man.at, to.at)
		if near.distance_to(man.at) > 0.6 and near.distance_to(to.at) > 0.7:
			closest = minf(closest, near.distance_to(there))
	if closest < 1.0 and far > 4.5:
		man.plan["lob"] = true
		man.plan.erase("bounce")
	elif closest < 1.3 and far < 7.0 and not man.plan.get("lob", false):
		man.plan["bounce"] = true


## How likely somebody gets a hand on a pass from one to the other.
func _pass_risk(from: LiveMan, to: LiveMan) -> float:
	var gap := to.at - from.at
	var far := gap.length()
	if far > 17.0:
		return 1.0
	var line := gap / maxf(far, 0.01)
	var fast := 11.0
	var most := 0.0
	for foe: LiveMan in game.fives[1 - from.side]:
		# Where that one is by the time the ball is gone.
		var off := foe.at + foe.speed * 0.09 - from.at
		var along := off.dot(line)
		if along < 0.15 or along > far + 0.2:
			continue
		var wide := absf(off.cross(line))
		if along < 1.0 and wide < 0.42:
			# Right in front of his chest.
			most = maxf(most, 0.80)
		var takes := along / fast
		var reach := 0.75 + 3.4 * maxf(takes - 0.18, 0.0)
		most = maxf(most, clampf((reach - wide) / 0.75, 0.0, 1.0))
	return clampf(most + maxf(far - 10.0, 0.0) * 0.05, 0.0, 1.0)


func _bring_up(man: LiveMan, goal: Vector2, far: float) -> void:
	if not game.dribbling:
		if game.may_dribble and (far > 9.5 or game.time - game.held_since > 0.9):
			game.start_dribble()
		man.want = Vector2.ZERO if not game.dribbling else man.want
		man.look = goal - man.at
		if not game.dribbling:
			return
	var ahead := man.at.x * game.way(man.side)
	var place := place_of(man)
	var to := game.spot(man.side, maxf(place.x, 7.4), clampf(place.y, -5.0, 5.0)) if far > 8.8 else man.at
	var pace := 0.62 + (int(game.squad(man.side).plan["pace"]) - 2) * 0.06
	if game.brought_up > 6.0 and ahead < 0.0:
		pace = 0.95
	if far > 8.8:
		man.head_for(to, pace)
		# Round somebody in the way.
		var foe := nearest_foe(man)
		var gap := foe.at - man.at
		if gap.length() < 2.2 and gap.dot(man.want) > 0.0:
			var out := man.want.normalized()
			var side := Vector2(-out.y, out.x)
			man.want += side * (-3.0 if gap.dot(side) > 0.0 else 3.0)
			if absf(gap.normalized().dot(side)) > 0.25:
				_hand_for(man, -1.0 if gap.dot(side) > 0.0 else 1.0)
	else:
		# Moving a little to either side, to see what the defense does.
		var out := (goal - man.at).normalized()
		var side := Vector2(-out.y, out.x)
		var wave := sin(game.time * 1.7 + man.spot)
		man.want = side * wave * 0.7 + game.handle.sway(man)
		if far < 6.9 + game.rules.arc - 6.75:
			man.want -= out * 1.0
		if man.at.y > 6.3 and man.want.y > 0.0 or man.at.y < -6.3 and man.want.y < 0.0:
			man.want.y = 0.0
		var foe := nearest_foe(man)
		var across := (foe.at - man.at).normalized().dot(side)
		if foe.at.distance_to(man.at) < 1.5 and absf(across) > 0.4:
			# The ball belongs on the side where he isn't.
			_hand_for(man, -1.0 if across > 0.0 else 1.0)
	man.look = goal - man.at if far < 11.0 else man.want


func _throw_in(man: LiveMan) -> void:
	man.want = Vector2.ZERO
	man.look = game.hoop(man.side) - man.at if absf(man.at.x) > LiveGame.HALF_LONG else Vector2(0, -signf(man.at.y))
	var since := game.time - game.inbound_since
	if since < 0.35:
		return
	var best: LiveMan
	var most := -9.0
	for to: LiveMan in game.fives[man.side]:
		if to == man:
			continue
		var score := 1.0 - 1.5 * _pass_risk(man, to) + (0.35 if to.spot == 0 else (0.12 if _is_guard(to) else 0.0)) - man.at.distance_to(to.at) * 0.035
		if score > most:
			most = score
			best = to
	if best and (most > 0.5 or since > 2.6):
		man.begin(LiveMan.Do.PASS, {"to": best, "lob": _pass_risk(man, best) > 0.5})


# --- Without the ball ---

## Something to get somebody open: a screen on the ball, a post-up, a cut or a change of places.
func _start_action(man: LiveMan) -> void:
	var rng := game.rng
	var five: Array = game.fives[man.side]
	var shots: int = game.squad(man.side).plan["shots"]
	play["next"] = game.time + 3.2 + rng.randf() * 1.6
	var luck := rng.randf()
	var big: LiveMan = five[-1] if man != five[-1] and rng.randf() < 0.75 else five[-2]
	if big == man:
		big = five[-1] if man != five[-1] else five[-2]
	if luck < 0.50:
		big.job = "screen"
		big.job_until = game.time + 3.0
		big.plan = {"side": 1.0 if rng.randf() < 0.5 else -1.0}
	elif luck < 0.68 + (0.12 if shots == 0 else 0.0) and big.player.rating("post_control") > 50:
		big.job = "post"
		big.job_until = game.time + 4.0
	else:
		var others := five.filter(func(one: LiveMan) -> bool: return one != man and one.job == "" and one.spot != 4)
		if others.is_empty():
			return
		var cutter: LiveMan = others[rng.randi() % others.size()]
		cutter.job = "cut"
		cutter.job_until = game.time + 2.6
		# Someone else fills his place.
		var other: LiveMan = others[rng.randi() % others.size()]
		if other != cutter:
			var spots: Array = play["spots"]
			var place: Vector2 = spots[cutter.spot]
			spots[cutter.spot] = spots[other.spot]
			spots[other.spot] = place


func _without_ball(man: LiveMan) -> void:
	man.low = 0.0
	var goal := game.hoop(man.side)
	var place := place_of(man)
	var to := game.spot(man.side, place.x, place.y)
	var ball_man := game.holder
	var pace := 0.62
	man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
	if man.job != "" and man.job != "catch" and game.time > man.job_until:
		man.job = ""
	match man.job:
		"screen":
			if not ball_man or ball_man.side != man.side:
				man.job = ""
			else:
				var foe := ball_man.mark
				var out := (goal - ball_man.at).normalized()
				var side := Vector2(-out.y, out.x) * float(man.plan.get("side", 1.0))
				to = foe.at + side * 0.78 + out * 0.05
				if man.at.distance_to(to) < 0.55 or man.plan.has("set"):
					# He stands still, and the man with the ball goes past him.
					if not man.plan.has("set"):
						man.plan["set"] = game.time
						if ball_man.job == "" and _lane(ball_man, goal + side * 1.5) > 0.22:
							ball_man.job = "drive"
							ball_man.job_until = game.time + 2.6
							ball_man.plan["bend"] = float(man.plan.get("side", 1.0))
							_hand_for(ball_man, ball_man.plan["bend"])
					man.want = Vector2.ZERO
					man.look = foe.at - man.at
					if game.time - float(man.plan["set"]) > 0.75:
						man.job = "pop" if man.player.rating("three_point") > 61 and game.rng.randf() < 0.6 else "roll"
						man.job_until = game.time + 2.4
					return
				man.head_for(to, 0.85)
				man.look = man.want
				return
		"roll":
			to = game.spot(man.side, 0.9, signf(man.at.y + 0.01) * 0.9)
			pace = 0.95
		"pop":
			to = goal + (man.at - goal).normalized() * (7.2 + game.rules.arc - 6.75)
			pace = 0.8
		"cut":
			to = game.spot(man.side, 0.8, signf(man.at.y) * 0.8)
			pace = 1.0
			if man.at.distance_to(to) < 0.9:
				man.job = ""
		"post":
			to = game.spot(man.side, 1.6, signf(place.y + 0.01) * 2.5)
			if man.at.distance_to(to) < 0.8:
				man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
				man.low = 0.5
		_:
			# Out of the way of a drive, and no closer to a teammate than he has to be.
			if ball_man and ball_man.job == "drive" and ball_man.side == man.side:
				if to.distance_to(ball_man.at) < 2.6:
					to += (to - ball_man.at).normalized() * 1.4
				# He drifts to where a pass can reach him.
				to.y += clampf(ball_man.at.y - to.y, -1.0, 1.0) * -0.5
			elif ball_man and ball_man.side == man.side and ball_man.at.distance_to(to) < 2.8:
				var away := (to - ball_man.at)
				to = ball_man.at + (away.normalized() if away.length() > 0.2 else Vector2(0, signf(to.y + 0.1))) * 3.2
			if game.time - float(play.get("start", 0.0)) < 5.0 and man.at.distance_to(to) > 6.0:
				pace = 0.86 + (int(game.squad(man.side).plan["pace"]) - 2) * 0.04
			else:
				# Never quite still, so that his man has to follow.
				var wave := game.time * 0.9 + man.spot * 1.9
				to += Vector2(cos(wave), sin(wave * 1.3)) * 0.55
	to.x = clampf(to.x, -LiveGame.HALF_LONG + 0.55, LiveGame.HALF_LONG - 0.55)
	to.y = clampf(to.y, -LiveGame.HALF_WIDE + 0.45, LiveGame.HALF_WIDE - 0.45)
	man.goal = to
	man.head_for(to, pace)
	if man.want.length() > 3.0:
		man.look = man.want
	_give_room(man)


## Runs round teammates and, without the ball, round everybody.
func _give_room(man: LiveMan) -> void:
	var fast := man.want.length()
	if fast < 0.8:
		return
	var line := man.want / fast
	for other in game.men:
		if other == man:
			continue
		var gap := other.at - man.at
		var along := gap.dot(line)
		if along < 0.0 or along > 1.8:
			continue
		var wide := gap.cross(line)
		if absf(wide) < 0.7:
			var side := Vector2(-line.y, line.x)
			man.want += side * (1.0 if wide > 0.0 else -1.0) * fast * 0.55 * (1.0 - along / 2.2)


# --- Defense ---

func _find_helper() -> void:
	helper = null
	var man := game.holder
	if not man or man == game.inbound or man.side != game.attack:
		return
	var goal := game.hoop(man.side)
	var far := man.at.distance_to(goal)
	if far > 7.0:
		return
	var his := man.mark
	var beaten := his.at.distance_to(goal) > far - 0.1 or his.at.distance_to(man.at) > 2.0
	if not beaten:
		return
	var between := man.at.lerp(goal, 0.55)
	var close := 1e9
	for foe: LiveMan in game.fives[1 - man.side]:
		if foe == his:
			continue
		# Smart defenders see it sooner, and don't leave a shooter for it.
		var cost := foe.at.distance_to(between) - (foe.player.rating("defensive_iq") - 60) * 0.03
		if foe.mark.at.distance_to(goal) > 5.5 and foe.mark.at.distance_to(foe.at) < 2.0:
			cost += 0.6 + (foe.mark.player.rating("three_point") - 55) * 0.02
		if cost < close:
			close = cost
			helper = foe


func _guard_spot(man: LiveMan) -> Vector2:
	var foe := man.mark
	var goal := game.hoop(foe.side)
	var out := goal - man.seen
	var far := out.length()
	out /= maxf(far, 0.01)
	if foe != game.holder:
		return man.seen
	# Closer to a shooter, further from somebody quick.
	var gap := 1.12 - (foe.player.rating("three_point") - 58) * 0.007 + (foe.player.rating("speed_with_ball") - man.player.rating("agility")) * 0.004
	gap = clampf(gap, 0.85, 1.6)
	if far > 8.5 and int(game.squad(man.side).plan["defense"]) != 3:
		gap = maxf(far - 8.4, gap)
	if far < 3.5:
		gap = minf(gap, 0.75)
	# He stays ahead of where the man is going.
	return man.seen + man.seen_speed * 0.28 + out * gap


func _defend(man: LiveMan) -> void:
	var foe := man.mark
	var goal := game.hoop(foe.side)
	var ball_man := game.holder
	var at_ball := Vector2(game.ball.at.x, game.ball.at.z)
	var style: int = game.squad(man.side).plan["defense"]
	var iq := man.player.rating("defensive_iq")
	man.look = at_ball - man.at
	# A shot goes up near him.
	if ball_man and ball_man.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK] and not ball_man.plan.get("free", false):
		var far := man.at.distance_to(ball_man.at)
		if far < 2.7 and game.time > man.think_at:
			var close_in := ball_man.act != LiveMan.Do.SHOOT
			var skill := man.player.rating("interior_defense" if close_in else "perimeter_defense")
			if far > 1.9 and not close_in and iq < 45:
				man.think_at = game.time + 0.5
				return
			var tame := clampf((iq - 25) * 0.010 + (skill - 25) * 0.004, 0.0, 0.95)
			man.begin(LiveMan.Do.CONTEST, {"on": ball_man, "wait": man.reads * (0.35 + game.rng.randf() * 0.5), "wild": game.rng.randf() * (1.0 - tame) * 1.5,
				"share": 0.62 + (man.player.rating("block") - 25) * 0.005, "stay": far > 2.0 or (not close_in and game.rng.randf() < 0.45) or (close_in and man.player.rating("block") < 42 and game.rng.randf() < 0.5)})
			return
	if ball_man == foe:
		var to := _guard_spot(man)
		# The closer he is the lower he sits, and some sit lower than others.
		var gap := man.at.distance_to(foe.at)
		man.low = lerpf(0.95, 0.50, clampf((gap - 1.2) / 2.3, 0.0, 1.0)) - 0.15 * fmod(man.player.id * 0.61, 1.0) if gap < 4.5 else 0.3
		man.head_for(to, 1.0, foe.speed.length() < 1.5)
		man.look = foe.at - man.at
		if man.want.length() > 4.6 and man.want.normalized().dot(man.face) < 0.2:
			# Beaten: he turns and runs.
			man.look = man.want
		_foul_on_purpose(man, foe)
		if man.at.distance_to(foe.at) < 1.35 and game.time > man.poke_at and game.phase == LiveGame.Phase.LIVE and foe != game.inbound:
			var eager := 0.014 + (man.player.rating("steal") - 50) * 0.0009
			man.poke_at = game.time + 0.25
			var near := minf(man.shoulder(0).distance_to(game.ball.at), man.shoulder(1).distance_to(game.ball.at))
			if near < man.arm + 0.25 and game.rng.randf() < eager:
				man.poke_at = game.time + 1.6
				man.begin(LiveMan.Do.POKE)
		return
	if man == helper and ball_man:
		# Between the ball and the rim, early if he is smart.
		var far := ball_man.at.distance_to(goal)
		var to := ball_man.at + ball_man.speed * (0.10 + iq * 0.003) + (goal - ball_man.at).normalized() * minf(1.0, far * 0.5)
		man.low = 0.4
		man.head_for(to, 1.0, true)
		return
	# Knees soft, not in a crouch: lower the closer the ball is to him.
	man.low = lerpf(0.42, 0.20, clampf((man.at.distance_to(at_ball) - 3.0) / 4.0, 0.0, 1.0)) - 0.06 * fmod(man.player.id * 0.37, 1.0)
	# Off the ball: between his man and the hoop, and closer to the ball the further the ball is away.
	var away := foe.at.distance_to(at_ball)
	var sag := clampf(0.15 + (away - 4.0) * 0.045, 0.15, 0.46)
	var pull := clampf((away - 4.5) * 0.024, 0.0, 0.17)
	if ball_man and ball_man.job == "drive" and ball_man.at.distance_to(goal) < 6.5:
		# Everybody takes a step to the paint, and the shooters outside get their chance.
		sag += 0.13
		pull += 0.06
	if style == 1:
		sag += 0.10
	elif style == 2:
		sag += 0.05
		pull += 0.05
	elif style == 3:
		sag -= 0.04
	sag -= (foe.player.rating("three_point") - 60) * 0.002
	var to := man.seen.lerp(goal, clampf(sag, 0.06, 0.55)).lerp(at_ball, pull)
	if at_ball.distance_to(goal) > 14.0 and style != 3:
		# Back before the ball is.
		to = foe.at.lerp(goal, 0.4) if foe.at.distance_to(goal) < 10.0 else game.spot(foe.side, 5.0 + man.spot * 0.4, foe.at.y * 0.5)
	# A smart defender stands a little better.
	var off := (1.0 - iq / 100.0) * 0.8
	to += Vector2(cos(man.spot * 2.0 + game.time * 0.5), sin(man.spot * 3.0 + game.time * 0.4)) * off
	var gap := man.at.distance_to(to)
	man.head_for(to, clampf(0.45 + gap * 0.22, 0.45, 1.0))
	if man.want.length() > 4.0:
		man.look = man.want
	_give_room(man)


## Behind with little time, the only way to get the ball back is to stop the clock.
func _foul_on_purpose(man: LiveMan, foe: LiveMan) -> void:
	if not game.rules.is_late(game.period()) or game.seconds_left() > 42.0 or game.seconds_left() < 1.5:
		return
	var behind: int = game.squad(foe.side).points - game.squad(man.side).points
	if behind < 1 or behind > 10 or (behind <= 3 and game.seconds_left() > 30.0):
		return
	if man.at.distance_to(foe.at) < 1.0 and foe != game.inbound and game.time - game.held_since > 0.8:
		game._whistle_foul(man, foe, "body")


# --- A free ball ---

## Both hands up in front of his chest, to show where he wants the ball.
func ready_hands(man: LiveMan) -> void:
	for i in 2:
		man.goes[i] = man.from_him(CATCHES, 0.13 if i == 1 else -0.13, man.tall * 0.68)


## Where to stand to have the ball in front of his chest when it is at this place: behind it, on the way it flies.
func _behind(man: LiveMan, where: Vector2) -> Vector2:
	var way := Vector2(game.ball.speed.x, game.ball.speed.z)
	if way.length() < 1.5:
		way = man.at - where
	return where + way.normalized() * MEETS


## Hands to where the ball comes past, when he can get them there: out in front of him, not at his chest.
func hands_out(man: LiveMan) -> bool:
	if not man.knows_ball():
		# He looks for it first.
		man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
		return false
	if man.at.distance_squared_to(Vector2(game.ball.at.x, game.ball.at.z)) > 30.0:
		return false
	var best := 9.0
	var soon := 0.0
	var at := Vector3.ZERO
	var now := man.ball_ahead(game.ball, 0.0)
	var to_ball := Vector2(now.x, now.z) - man.at
	var ahead := to_ball.normalized() if to_ball.length() > 0.5 else man.face
	# A hard pass goes 40 cm in a step, so he looks at four moments within each.
	for k in range(0, 41):
		var i := k * 0.25
		var there := man.ball_ahead(game.ball, i * LiveGame.STEP)
		if not man.faces(there):
			# He turns to it first.
			continue
		var moved := Vector3(man.speed.x, 0, man.speed.y) * i * LiveGame.STEP
		var chest := man.place() + moved + Vector3(ahead.x * MEETS, man.tall * 0.76, ahead.y * MEETS)
		var far := chest.distance_to(there) + absf(i - 3) * 0.02
		var high := smoothstep(man.tall * 0.80, man.tall * 0.90, there.y)
		if high > 0.0:
			var reach := there - (man.place() + moved + Vector3(0, man.tall * 0.82, 0))
			var front := reach.x * ahead.x + reach.z * ahead.y
			far = lerpf(far, absf(reach.length() - man.arm * LONG) + maxf(0.20 - front, 0.0) + i * 0.01, high)
		if far < best:
			best = far
			at = there
			soon = i * LiveGame.STEP
	if at.y < man.tall * 0.42 and Vector2(at.x, at.z).distance_to(man.at) < 1.1:
		man.stoop_to = clampf((man.tall * 0.50 - at.y) / (man.tall * 0.42), 0.0, 1.0)
	if best > man.arm + 0.42 + man.stoop_to:
		return false
	_around(man, at, now, soon)
	return true


## One hand on each side of where the ball comes past, seen along its way to him: wider than the ball while he waits, and they
## close on it as it arrives.
func _around(man: LiveMan, at: Vector3, now: Vector3, soon: float) -> void:
	var right := Vector2(-man.face.y, man.face.x)
	var way := Vector2(at.x - now.x, at.z - now.z) - man.speed * soon
	if way.length() < 0.25:
		way = -man.face
	way = way.normalized()
	# As far as his chest is turned to it, the hands are square to the ball's way. The rest he has to turn.
	var off := clampf(right.angle_to(Vector2(way.y, -way.x)), -0.8, 0.8)
	right = right.rotated(off)
	var wide := lerpf(CLOSED, OPEN, smoothstep(0.03, 0.14, soon))
	# A little behind the ball, so that it comes into them.
	at += Vector3(way.x, 0, way.y) * 0.04
	man.goes[0] = at - Vector3(right.x, 0, right.y) * wide
	man.goes[1] = at + Vector3(right.x, 0, right.y) * wide


## The first moment and place at which he can have it: [seconds, place], or nothing.
func _meet(man: LiveMan, most: float) -> Array:
	if not man.knows_ball():
		return []
	var top := man.tall * 0.835 + man.arm
	var t := 0.05
	while t < most:
		var there := man.ball_ahead(game.ball, t)
		var flat := Vector2(there.x, there.z)
		if there.y < top + man.leap * 0.85 and absf(flat.x) < LiveGame.HALF_LONG + 0.4 and absf(flat.y) < LiveGame.HALF_WIDE + 0.4:
			var need := man.time_to(flat)
			if there.y > top:
				need += 0.15
			if need <= t:
				return [t, there]
		t += 0.1
	return []


## How far from a loose ball the third man of a side stays.
const WAITS_OFF := 1.15


func _go_for_ball(man: LiveMan, still_up: bool) -> void:
	var goal := game.hoop(man.side if man.side == game.attack else 1 - man.side)
	man.low = 0.3
	man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
	if still_up:
		# The shot is on its way: to the place where he thinks it will come down, with his man behind him.
		if _crash.has(man):
			var to: Vector2 = _crash[man]
			if man.side != game.attack:
				var foe := man.mark
				var gap := foe.at.distance_to(goal)
				if gap < 5.5 and _crash.has(foe):
					to = to.lerp(foe.at.lerp(goal, 0.30 if gap > 2.0 else 0.18), 0.22 + man.player.rating("defensive_rebound") * 0.004)
				elif man.spot < 2:
					to = to.lerp(foe.at, 0.35)
			man.head_for(to, 1.0 if man.side == game.attack else 0.9)
		else:
			_get_back(man)
		return
	var reads := man.reads * 0.5
	if game.time < man.think_at and man.plan.has("meet"):
		pass
	elif game.time - float(game.flight.get("since", 0.0)) > reads:
		man.think_at = game.time + 0.12
		man.plan.erase("meet")
		var close := man.at.distance_to(Vector2(game.ball.at.x, game.ball.at.z))
		if (close < 9.0 or _first_there(man)) and (_crash.has(man) or not game.flight.has("missed") and game.flight.get("kind", "") != "shot" or close < 3.0):
			var found := _meet(man, 1.9)
			if not found.is_empty():
				man.plan["meet"] = found[1]
				man.plan["when"] = game.time + float(found[0])
			elif _first_there(man) and man.knows_ball():
				# Out of reach for now: he runs after it all the same.
				var there := man.ball_ahead(game.ball, minf(close / 6.0, 1.2))
				there.x = clampf(there.x, -LiveGame.HALF_LONG, LiveGame.HALF_LONG)
				there.z = clampf(there.z, -LiveGame.HALF_WIDE, LiveGame.HALF_WIDE)
				man.plan["meet"] = there
				man.plan["when"] = game.time + 1.0
	if man.plan.has("meet"):
		var meet: Vector3 = man.plan["meet"]
		var flat := Vector2(meet.x, meet.z)
		var left := float(man.plan["when"]) - game.time
		if _closer_to(man, flat) >= 2:
			# Two of his own are on it already. He waits next to them for it to come loose, and doesn't climb on their backs.
			var off := man.at - flat
			if off.length() < WAITS_OFF + 0.8:
				man.head_for(flat + (off.normalized() if off.length() > 0.1 else -man.face) * WAITS_OFF, 0.8, true)
				if meet.y < man.tall:
					hands_out(man)
					return
			else:
				man.head_for(_behind(man, flat), 1.0, left > 0.35)
		else:
			man.head_for(_behind(man, flat), 1.0, left > 0.35)
		var top := man.tall * 0.835 + man.arm
		if meet.y > top - 0.05 and not man.is_up() and man.at.distance_to(flat) < 0.9:
			var need := minf(meet.y - top + 0.10, man.leap * 0.95)
			var takes := sqrt(2.0 * need / LiveMan.PULL)
			if left <= takes + 0.04:
				man.jump(clampf(need / man.leap, 0.2, 1.0))
			elif left <= takes + 0.24:
				# Nobody goes up from straight legs: he bends them first.
				man.crouch = minf(man.crouch + LiveGame.STEP * 7.0, 0.55 * clampf(need / (0.6 * man.leap), 0.0, 1.0))
	elif man.side != game.attack or not _crash.has(man):
		_get_back(man)
	hands_out(man)


## How many of his own side are closer to a place.
func _closer_to(man: LiveMan, to: Vector2) -> int:
	var far := man.at.distance_squared_to(to)
	var found := 0
	for other: LiveMan in game.fives[man.side]:
		if other != man and other.fall <= 0.0 and other.at.distance_squared_to(to) < far:
			found += 1
	return found


## Whether nobody on his side is closer to the ball.
func _first_there(man: LiveMan) -> bool:
	var flat := Vector2(game.ball.at.x, game.ball.at.z)
	var far := man.at.distance_squared_to(flat)
	for other: LiveMan in game.fives[man.side]:
		if other != man and other.at.distance_squared_to(flat) < far:
			return false
	return true


func _get_back(man: LiveMan) -> void:
	if man.side == game.attack:
		var to := game.spot(man.side, 11.0 + man.spot, man.at.y * 0.5)
		man.head_for(to, 0.7)
	else:
		var goal := game.hoop(game.attack)
		man.head_for(man.mark.at.lerp(goal, 0.3), 0.7)


## A pass is on its way. The one it is meant for comes to meet it, and a defender who can get there first goes for it.
func _on_pass(man: LiveMan) -> bool:
	var to: LiveMan = game.flight["to"]
	if man == to:
		if not man.knows_ball():
			# He keeps going and looks for it.
			man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
			return true
		var there := man.ball_ahead(game.ball, maxf(float(game.flight["lands"]) - game.time, 0.05))
		var flat := Vector2(there.x, there.z)
		man.low = 0.2
		man.head_for(_behind(man, flat), 1.0, true)
		man.turn_to(game.ball.at)
		if float(game.flight["lands"]) - game.time < TURNS_FOR_IT:
			# Chest to the ball before it is there.
			man.look = Vector2(game.ball.at.x, game.ball.at.z) - man.at
		if not hands_out(man) and flat.distance_to(man.at) < 3.0:
			ready_hands(man)
		return true
	if man.side == int(game.flight["side"]):
		return false
	if game.time - float(game.flight["since"]) < man.reads * 0.55:
		return false
	var close := man.at.distance_to(Vector2(game.ball.at.x, game.ball.at.z))
	if close > 7.0:
		return false
	var where: Vector2 = game.flight["where"]
	if game.time >= man.think_at:
		man.think_at = game.time + 0.1
		man.plan.erase("cut_off")
		var left := float(game.flight["lands"]) - game.time
		var found := _meet(man, left)
		if not found.is_empty():
			var at: Vector3 = found[1]
			# A gambler goes for everything. A smart one only when he gets there.
			if Vector2(at.x, at.z).distance_to(where) > 0.7 or man.mark == to:
				man.plan["cut_off"] = at
	if man.plan.has("cut_off"):
		var meet: Vector3 = man.plan["cut_off"]
		man.head_for(Vector2(meet.x, meet.z), 1.0, false)
		hands_out(man)
		return true
	return false
