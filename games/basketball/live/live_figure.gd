class_name LiveFigure
extends PlayerFigure
## A player on the floor of a live game. His body follows what the engine worked out: his feet stay where they were planted until
## it is their turn to step, and his hands go where the engine has them. LiveBody bends the skeleton to that.

## Where a foot is: the ankle on the floor, the way it points, how high it is, and how far the toes point down (radians).
class Foot:
	var at := Vector2.ZERO
	var yaw := 0.0
	var lift := 0.0
	var tip := 0.0
	var from := Vector2.ZERO
	var from_yaw := 0.0
	var is_down := true
	## A single step while he stands: how far it is, from 0 to 1, or -1.
	var step := -1.0


const TWIST_MOST := 1.05
const STEP_TIME := 0.24

var id := 0
var side := 0
var body: LiveBody
var feet: Array[Foot] = [Foot.new(), Foot.new()]
## What LiveBody draws, in the world.
var place := Vector2.ZERO
var high := 0.0
var hips := 0.0
## How far the chest is turned from the hips, and where he looks.
var twist := 0.0
var watch := Vector3.ZERO
var pose: LiveFrame.Pose
var hand_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How much each hand follows the engine and not the animation, and how much it is on the ball.
var hand_share: Array[float] = [0.0, 0.0]
var hand_ball: Array[float] = [0.0, 0.0]
var ball_at := Vector3.ZERO
var lean := Vector2.ZERO
var bend := 0.0
var toes := 0.0
var stoop := 0.0
## Swinging arms at a walk.
var walk := 0.0
var phase := 0.0
## 1 while he sits on the bench.
var sits := 0.0
var seat := Vector2.INF
## 1 at the height of a jump for a layup, with one knee up.
var knee := 0.0

## What makes a body look alive: how far he sinks (metres), the swing of the hips against the shoulders, the weight going from
## one leg to the other, arms that lag behind the body, and 1 while the game is on and he is ready for it.
var sink := 0.0
var swing := 0.0
var sway := 0.0
var drag := Vector2.ZERO
var alert := 0.0
var breath := 0.0
var strides := 0.0

## The dribble as it shows: how much of one he is in, folded over the ball, the shoulders turning with the ball, the weight over
## one leg (metres, + is his left), and how low a move takes him.
var handling := 0.0
var hunch := 0.0
var coil := 0.0
var shift := 0.0
var dip := 0.0
## Eyes up, not on the ball: poor handlers look down.
var eyes := 0.0
## Eyes on the rim, and the back a little arched as he goes up.
var aims := 0.0
var arch := 0.0

var _beat := 0.0
var _sink_speed := 0.0
var _drag_speed := Vector2.ZERO
var _turn_speed := 0.0
var _fell := -1.0
var _most_high := 0.0
var _clock := 0.0
var _idle := 0.0
var _was := Vector2.ZERO
var _move := ""
var _slide := Vector2.ZERO
var _air := 0.0
var _waited := 0.0
var _turns := 0


func _init() -> void:
	super()
	ball.visible = false
	_grip.active = false
	_grip.picture = null
	body = LiveBody.new()
	body.figure = self
	skeleton.add_child(body)
	body.set_up(skeleton, _rest)
	animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Small things don't need a shadow of their own.
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for name: String in _parts:
		if name.get_slice("_", 0) in ["skin", "jersey", "shorts", "shoe"]:
			(_parts[name] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	looks.head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func shape() -> BodyShape:
	return _grip.shape


## Puts him somewhere at once.
func jump_to(now: LiveFrame.Pose) -> void:
	pose = now
	place = now.at
	_was = now.speed
	high = now.high
	hips = _yaw(now.face)
	hand_at[0] = now.left
	hand_at[1] = now.right
	_slide = Vector2.ZERO
	for i in 2:
		feet[i].at = _home(i, 0.14)
		feet[i].yaw = hips
		feet[i].lift = 0.0
		feet[i].tip = 0.0
		feet[i].is_down = true
		feet[i].step = -1.0


static func _yaw(way: Vector2) -> float:
	return atan2(way.x, way.y)


## The place beside him where a foot belongs. 0 is the left one.
func _home(foot: int, wide: float, ahead := 0.0) -> Vector2:
	var forward := Vector2(sin(hips), cos(hips))
	var left := Vector2(forward.y, -forward.x)
	return place + left * wide * (1.0 if foot == 0 else -1.0) + forward * ahead


## Shows him between two moments. time is how much of the game went by since the last picture.
func show_between(before: LiveFrame.Pose, after: LiveFrame.Pose, share: float, time: float, ball_now: Vector3) -> void:
	if pose == null or seat != Vector2.INF:
		var from := place
		var sat := pose != null
		seat = Vector2.INF
		_still(false)
		jump_to(after)
		if sat:
			_slide = from - place
	pose = after
	var now := before.at.lerp(after.at, share)
	_slide = _slide.move_toward(Vector2.ZERO, 2.2 * time)
	place = now + _slide
	high = lerpf(before.high, after.high, share)
	var speed := before.speed.lerp(after.speed, share)
	if _slide != Vector2.ZERO:
		speed -= _slide.normalized() * 1.2
	var face := before.face.slerp(after.face, share) if before.face.dot(after.face) > -0.98 else after.face
	hand_at[0] = before.left.lerp(after.left, share)
	hand_at[1] = before.right.lerp(after.right, share)
	ball_at = ball_now
	sits = move_toward(sits, 0.0, time * 1.8)
	var quick := 1.0 - exp(-time * 20.0)
	bend = lerpf(bend, lerpf(before.crouch, after.crouch, share), quick)
	toes = lerpf(toes, lerpf(before.toes, after.toes, share), quick)
	stoop = lerpf(stoop, lerpf(before.stoop, after.stoop, share), quick)
	var pushing := ((speed - _was) / maxf(time, 0.001)).limit_length(8.0) if time > 0.0 and not after.up else Vector2.ZERO
	_was = speed
	lean = lean.lerp(pushing * 0.017, 1.0 - exp(-time * 6.0))
	lean += after.knock * 0.10 * minf(time * 30.0, 1.0)
	lean = lean.limit_length(0.21)
	for i in 2:
		var goes := after.goes_left if i == 0 else after.goes_right
		hand_share[i] = move_toward(hand_share[i], 1.0 if goes else 0.0, time * (9.0 if goes else 4.0))
		var on := after.on_left if i == 0 else after.on_right
		hand_ball[i] = move_toward(hand_ball[i], 1.0 if on else 0.0, time * 10.0)
	_turn(face, speed, time)
	_handle(before, after, share, time)
	_loosen(speed, pushing, time, after)
	_step(speed, time, after)
	_choose_move(speed, face, after, time)
	watch = ball_now
	if eyes > 0.0:
		var ahead := place + face * 6.0
		watch = ball_now.lerp(Vector3(ahead.x, high + 1.75, ahead.y), eyes)
	if aims > 0.0:
		watch = watch.lerp(Vector3(place.x + face.x * 6.0, 3.0, place.y + face.y * 6.0), aims)
	_stand()


func _stand() -> void:
	position = Vector3(place.x, high, place.y)
	rotation = Vector3(0, hips, 0)


## The hips turn to where he runs as far as the back lets him, and the chest stays on what he looks at.
func _turn(face: Vector2, speed: Vector2, time: float) -> void:
	var to := _yaw(face)
	var fast := speed.length()
	if fast > 1.6 and not pose.up:
		var off := angle_difference(to, _yaw(speed))
		if absf(off) < 2.0:
			to += clampf(off, -TWIST_MOST, TWIST_MOST) * smoothstep(1.6, 3.6, fast)
	# He eases into a turn and out of it.
	var off_by := angle_difference(hips, to)
	_turn_speed = lerpf(_turn_speed, clampf(off_by * 13.0, -11.0, 11.0), 1.0 - exp(-time * 22.0))
	hips = wrapf(hips + _turn_speed * time, -PI, PI)
	twist = clampf(angle_difference(hips, _yaw(face)), -TWIST_MOST, TWIST_MOST)


## What a dribble does to the body: down with the ball and up with it, the shoulders with the hand, the weight to where he goes.
func _handle(before: LiveFrame.Pose, now: LiveFrame.Pose, share: float, time: float) -> void:
	var on := now.has_ball and now.dribbles and not now.up
	handling = move_toward(handling, 1.0 if on else 0.0, time * 4.0)
	hunch = lerpf(hunch, lerpf(before.hunch, now.hunch, share), 1.0 - exp(-time * 16.0))
	var twist_to := 0.0
	var weight := 0.0
	var down := 0.0
	if on:
		_beat = lerpf(before.beat, now.beat, share) if now.beat >= before.beat else now.beat
		var side := 1.0 if now.trick_hand == 0 else -1.0
		# 0 while the ball is up in his hand, 1 as it hits the floor.
		var fall := 0.5 + 0.5 * cos(TAU * (_beat - 0.78))
		var turned := smoothstep(0.30, 0.72, _beat)
		match now.trick:
			LiveDribble.Move.CROSS:
				twist_to = lerpf(-0.34, 0.42, turned) * side
				weight = lerpf(0.10, -0.13, turned) * side
				down = 0.02 + 0.05 * fall
			LiveDribble.Move.BETWEEN:
				twist_to = lerpf(-0.18, 0.36, turned) * side
				weight = lerpf(0.05, -0.07, turned) * side
				down = 0.02 + 0.05 * fall
			LiveDribble.Move.BEHIND:
				twist_to = lerpf(-0.62, 0.20, turned) * side
				weight = lerpf(0.08, -0.10, turned) * side
				down = 0.02 + 0.04 * fall
			LiveDribble.Move.HESI:
				# Up tall as if he shoots, then down and gone.
				var tall := smoothstep(0.05, 0.25, _beat) * (1.0 - smoothstep(0.42, 0.60, _beat))
				twist_to = 0.10 * side
				down = 0.07 * fall - 0.05 * tall
			_:
				# The free shoulder is in front.
				twist_to = (-0.24 + 0.10 * fall) * side
				weight = 0.035 * side * fall
				down = 0.045 * fall
	var still := lerpf(1.0, 0.35, smoothstep(2.0, 4.5, now.speed.length()))
	var quick := 1.0 - exp(-time * 13.0)
	coil = lerpf(coil, twist_to * still, quick)
	shift = lerpf(shift, weight * still, quick)
	dip = lerpf(dip, down * still, quick)
	var shoots := now.act == LiveMan.Do.SHOOT and now.form != null
	aims = move_toward(aims, 1.0 if (shoots and (now.has_ball or now.up or now.free)) or (now.free and now.has_ball and not now.dribbles) else 0.0, time * 7.0)
	arch = move_toward(arch, 1.0 if shoots and now.up else 0.0, time * 5.0)
	if shoots:
		# The shoulder of the shooting hand is in front.
		twist_to = now.form.turned * (1.0 if now.main_hand == 1 else -1.0)
	eyes = move_toward(eyes, clampf((now.handles - 30.0) / 45.0, 0.15, 0.95) if on else 0.0, time * 3.0)


## Knees that give, weight that shifts and arms that follow late.
func _loosen(speed: Vector2, pushing: Vector2, time: float, now: LiveFrame.Pose) -> void:
	var fast := speed.length()
	_clock += time
	alert = move_toward(alert, 1.0 if now.alert else 0.0, time * 1.5)
	_idle = _idle + time if fast < 0.3 and not now.up and now.act == LiveMan.Do.NOTHING else 0.0
	# Landing: the legs take the fall. A hard stop or start also goes into the knees.
	if now.up:
		_fell = high
		_sink_speed = 0.0
		sink = move_toward(sink, 0.0, time * 0.8)
	else:
		if _air > 0.6 and _fell >= 0.0:
			_sink_speed += minf(1.2 + 1.3 * _most_high, 2.6)
			_fell = -1.0
			_most_high = 0.0
		var rest := 0.045 * alert * (1.0 - minf(bend, 1.0)) + pushing.length() * lerpf(0.007, 0.004, handling)
		for part in 2:
			_sink_speed += ((rest - sink) * 260.0 - _sink_speed * 19.0) * time * 0.5
			sink += _sink_speed * time * 0.5
		sink = clampf(sink, -0.02, 0.24)
	_most_high = maxf(_most_high, high)
	strides = move_toward(strides, clampf((fast - 0.4) / 3.2, 0.0, 1.0) if not now.up else 0.0, time * 4.0)
	swing = sin(TAU * (phase + 0.22))
	var still := 1.0 - minf(strides * 3.0, 1.0)
	var own := 0.75 + fmod(id * 0.61, 1.0) * 0.6
	sway = (sin(_clock * own * 1.25 + id) + 0.45 * sin(_clock * own * 2.9 + id * 2.0)) * still * (1.0 - _air)
	breath = sin(_clock * (2.2 + 1.3 * alert) + id)
	for part in 2:
		_drag_speed += ((pushing.limit_length(7.0) * 0.045 - drag) * 95.0 - _drag_speed * 9.0) * time * 0.5
		drag += _drag_speed * time * 0.5
	drag = drag.limit_length(0.45)


# --- Feet ---

func _step(speed: Vector2, time: float, now: LiveFrame.Pose) -> void:
	var fast := speed.length()
	_air = move_toward(_air, 1.0 if now.up else 0.0, time * (12.0 if now.up else 9.0))
	var one_leg := now.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK]
	knee = move_toward(knee, 1.0 if now.up and one_leg else 0.0, time * 5.0)
	if now.up:
		# They hang under him, the toes down.
		for i in 2:
			var foot := feet[i]
			foot.is_down = false
			foot.step = -1.0
			# One leg trails, and both reach for the floor on the way down.
			var trails := i == (now.main_hand if not one_leg else 1 - now.main_hand)
			if now.act == LiveMan.Do.SHOOT and now.form:
				# Both feet leave together, hang or swing forward, and land wide.
				var falls := smoothstep(0.0, 0.5, 1.0 - clampf(high * 5.0, 0.0, 1.0)) if now.shot >= 1.0 and not now.has_ball else 0.0
				var out := lerpf(now.form.legs, now.form.stance * 0.95, falls)
				var on := now.form.swing + (now.form.lead if i == now.main_hand else -now.form.lead) * 0.6
				foot.at = foot.at.lerp(_home(i, out, on), 1.0 - exp(-time * 9.0))
				foot.yaw = rotate_toward(foot.yaw, hips, time * 5.0)
				foot.tip = move_toward(foot.tip, lerpf(0.85, 0.25, falls), time * 7.0)
				# Straight legs: the toes reach down as far as the heels come up.
				foot.lift = move_toward(foot.lift, -0.125 * sin(foot.tip) * clampf(high * 9.0, 0.0, 1.0), time * 2.0)
				continue
			foot.at = foot.at.lerp(_home(i, 0.14 + 0.02 * (id % 3), -0.20 if trails else -0.03), 1.0 - exp(-time * 12.0))
			foot.yaw = rotate_toward(foot.yaw, hips, time * 8.0)
			foot.tip = move_toward(foot.tip, 0.75, time * 5.0)
			foot.lift = move_toward(foot.lift, (0.15 if trails else 0.04) * clampf(high * 2.5, 0.0, 1.0), time)
		return
	var wide := lerpf(0.12, 0.27, now.low) if fast < 3.0 else lerpf(0.08, 0.14, now.low)
	var planted := now.has_ball and now.dribbles and fast < 1.9
	if fast < 0.45 or planted or (now.act == LiveMan.Do.SHOOT and fast < 1.6):
		_shuffle(time, wide, now)
		return
	var forward := Vector2(sin(hips), cos(hips))
	var ahead := speed.dot(forward) / fast
	# How many double steps he takes a second, and how much of one each foot is on the floor.
	var pace := (0.62 + 0.36 * fast if fast < 1.9 else 1.02 + 0.175 * fast) * lerpf(1.35, 1.0, clampf(ahead, 0.0, 1.0))
	# Sideways he takes short quick steps and never does the splits.
	var reach_out := lerpf(0.34, 0.66, clampf(absf(ahead), 0.0, 1.0))
	pace *= lerpf(1.35, 1.0, clampf(absf(ahead), 0.0, 1.0))
	var stands := lerpf(0.62, 0.36, smoothstep(1.5, 4.8, fast))
	phase = fposmod(phase + pace * time, 1.0)
	for i in 2:
		var foot := feet[i]
		foot.step = -1.0
		var q := fposmod(phase + 0.5 * i, 1.0)
		if q < stands:
			if not foot.is_down:
				foot.is_down = true
				foot.lift = 0.0
			foot.lift = move_toward(foot.lift, 0.0, time * 3.0)
			# The heel comes up as he goes past it.
			var past := clampf((q / stands - 0.55) / 0.45, 0.0, 1.0)
			foot.tip = move_toward(foot.tip, past * clampf(fast * 0.16, 0.2, 0.75) * clampf(ahead + 0.3, 0.0, 1.0), time * 9.0)
			# He can't leave it behind for ever.
			var gap := foot.at - _home(i, wide)
			if gap.length() > reach_out:
				foot.at = _home(i, wide) + gap.limit_length(reach_out)
		else:
			if foot.is_down:
				foot.is_down = false
				foot.from = foot.at
				foot.from_yaw = foot.yaw
			var u := (q - stands) / (1.0 - stands)
			var left := (1.0 - u) * (1.0 - stands) / pace
			var lands := _home(i, wide) + speed * (left + stands / pace * 0.44)
			foot.at = foot.from.lerp(lands, u * u * (3.0 - 2.0 * u))
			foot.at = _home(i, wide) + (foot.at - _home(i, wide)).limit_length(lerpf(0.36, 0.72, clampf(absf(ahead), 0.0, 1.0)))
			foot.yaw = lerp_angle(foot.from_yaw, hips + (0.12 if i == 0 else -0.12), minf(u * 1.4, 1.0))
			foot.lift = sin(PI * minf(u * 1.08, 1.0)) * lerpf(0.05, 0.27, smoothstep(1.2, 5.5, fast)) * lerpf(0.5, 1.0, clampf(absf(ahead), 0.0, 1.0))
			foot.tip = (sin(PI * minf(u * 1.3, 1.0)) * lerpf(0.3, 1.15, smoothstep(1.2, 5.5, fast)) - 0.2 * smoothstep(0.6, 1.0, u)) * clampf(ahead + 0.2, 0.0, 1.0)


## Standing: a foot only moves when it is no longer where it belongs, one at a time.
func _shuffle(time: float, wide: float, now: LiveFrame.Pose) -> void:
	for i in 2:
		var foot := feet[i]
		var ahead := 0.04 if (i == 0) == (now.main_hand == 1) else -0.05
		var home := _home(i, wide, ahead * (1.0 + 2.0 * now.low))
		var turned := hips + (0.17 if i == 0 else -0.17) * (1.0 + now.low)
		var hurry := 1.0
		if now.has_ball and now.dribbles:
			# The foot on the side of the free hand is in front. For a ball between the legs they are far apart, one behind the other.
			var front := i != now.trick_hand
			var out := 0.21 + 0.06 * now.low
			ahead = 0.13 if front else -0.13
			if now.trick == LiveDribble.Move.BETWEEN:
				out = 0.18
				ahead = 0.36 if front else -0.32
			elif now.trick == LiveDribble.Move.CROSS:
				out = 0.31
				ahead = 0.05 if front else -0.05
			elif now.trick == LiveDribble.Move.BEHIND:
				out = 0.26
				ahead = 0.02
			home = _home(i, out, ahead) + now.speed * 0.10
			hurry = 1.55
		elif now.act == LiveMan.Do.SHOOT and now.form:
			home = _home(i, now.form.stance, now.form.lead if i == now.main_hand else -now.form.lead)
			hurry = 2.2
		var near := 0.13
		if now.free:
			# At the line: shoulder width, the foot of the shooting side a little in front.
			home = _home(i, 0.17, 0.05 if i == now.main_hand else -0.05)
			hurry = 1.0
			near = 0.05
		if foot.step < 0.0:
			var other := feet[1 - i]
			var off := foot.at.distance_to(home)
			if not foot.is_down or ((off > near or absf(angle_difference(foot.yaw, turned)) > 0.55) and (other.step < 0.0 and other.is_down or (hurry > 1.0 and other.step > 0.55))):
				foot.step = 0.0
				foot.from = foot.at
				foot.from_yaw = foot.yaw
				foot.is_down = false
			else:
				foot.lift = move_toward(foot.lift, 0.0, time * 2.0)
				# The heels come up as the legs get straight.
				var push := smoothstep(0.62, 0.95, now.shot) * 0.6 if now.act == LiveMan.Do.SHOOT and now.has_ball else 0.0
				if now.free and now.act == LiveMan.Do.SHOOT:
					foot.tip = 0.6 * toes
					continue
				foot.tip = move_toward(foot.tip, maxf(push, 0.55 * bend * bend * (0.4 if now.act == LiveMan.Do.SHOOT else 1.0)), time * 7.0)
				continue
		foot.step = minf(foot.step + time * hurry / STEP_TIME, 1.0)
		var u := foot.step
		foot.at = foot.from.lerp(home, u * u * (3.0 - 2.0 * u))
		foot.yaw = lerp_angle(foot.from_yaw, turned, u)
		foot.lift = maxf(sin(PI * u) * minf(0.03 + foot.from.distance_to(home) * 0.12, 0.10), 0.0)
		foot.tip = move_toward(foot.tip, 0.12 * sin(PI * u), time * 6.0)
		if u >= 1.0:
			foot.step = -1.0
			foot.is_down = true


# --- The rest of him ---

func _choose_move(speed: Vector2, face: Vector2, now: LiveFrame.Pose, time: float) -> void:
	var fast := speed.length()
	var ahead := speed.dot(Vector2(sin(hips), cos(hips))) / maxf(fast, 0.01)
	var was_running := _move == "run"
	var runs := fast > (2.2 if was_running else 2.7) and ahead > 0.4
	var move := "stand"
	if now.up or now.act == LiveMan.Do.SHOOT or (now.free and fast < 0.5):
		# At the line he stands tall, also while he bounces it.
		move = "stand"
	elif runs:
		move = "run"
	elif now.has_ball:
		move = "dribble" if now.dribbles else "hold"
	elif now.low > 0.45:
		move = "defend"
	elif now.low > 0.12:
		move = "ready"
	elif alert < 0.2 and _idle > 1.2 and id % 3 == 0:
		# Hands on his hips while nothing happens.
		move = "photo_hips"
	walk = move_toward(walk, clampf(fast / 1.6, 0.0, 1.0) if move == "stand" and not now.up else 0.0, time * 4.0)
	if move != _move:
		play(move, 0.22 if move != "run" else 0.16)
		_move = move
		animations.seek(phase * animations.current_animation_length if move == "run" else fmod(id * 0.37, 1.0) * animations.current_animation_length)
	animations.advance(time)
	if move == "run":
		# The arms keep time with the feet.
		animations.seek(phase * animations.current_animation_length, true)


# --- On the bench ---

func sit(where: Vector2, passed: float) -> void:
	# Nobody looks closely at the bench: once he sits, he moves a few times a second.
	_waited += passed
	_turns = (_turns + 1) % 5
	if sits >= 1.0 and seat == where and _turns != id % 5:
		_still(true)
		return
	var time := _waited
	if _still(sits >= 1.0 and seat == where):
		body.get_skeleton().advance(time)
	_waited = 0.0
	if seat != where:
		if pose == null:
			pose = LiveFrame.Pose.new()
			sits = 1.0
			place = where
		_slide = place - where
		seat = where
		_move = "stand"
		play("stand", 0.4)
		animations.seek(fmod(id * 0.37, 3.0))
	pose.act = LiveMan.Do.NOTHING
	pose.up = false
	pose.has_ball = false
	_slide = _slide.move_toward(Vector2.ZERO, 1.6 * time)
	place = where + _slide
	high = 0.0
	hips = rotate_toward(hips, 0.0, time * 5.0) if sits < 1.0 else 0.0
	twist = 0.0
	bend = 0.0
	toes = 0.0
	stoop = 0.0
	sink = 0.0
	strides = 0.0
	sway = 0.0
	alert = 0.0
	handling = 0.0
	hunch = 0.0
	coil = 0.0
	shift = 0.0
	dip = 0.0
	eyes = 0.0
	aims = 0.0
	arch = 0.0
	drag = Vector2.ZERO
	knee = 0.0
	walk = 0.0
	lean = Vector2.ZERO
	animations.advance(time)
	sits = move_toward(sits, 1.0 if _slide.length() < 0.25 else 0.0, time * 1.8)
	for i in 2:
		hand_ball[i] = 0.0
		hand_share[i] = sits
		var foot := feet[i]
		foot.at = _home(i, 0.17 + 0.03 * (id % 3), 0.42 * sits + (0.05 if (id + i) % 2 else 0.0))
		foot.yaw = hips + (0.2 if i == 0 else -0.2)
		foot.lift = 0.0
		foot.tip = 0.0
		foot.is_down = true
		foot.step = -1.0
	_stand()


## Someone who sits is worked out again only when he moves. The picture keeps his last pose in between.
func _still(on: bool) -> bool:
	var bones := body.get_skeleton()
	if bones == null:
		return false
	bones.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL if on else Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
	return on
