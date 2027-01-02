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
	## In the air: how fast it goes and speeds up, where it lands and in how many seconds, and how far it is on its way, from 0 to 1.
	var speed := Vector2.ZERO
	var push := Vector2.ZERO
	var goal := Vector2.ZERO
	var left := 0.0
	var way := 0.0
	var pushes := 0.0


## How far he leans for every metre per second and per second that he speeds up, in radians.
const LEANS := 0.017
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
## 1 when a free ball is nearly in his hands: they are there on time, out where it comes, and don't drift.
var meets := 0.0
## What each hand shows (see LiveGesture): empty when it does something else.
var shown: Array[Array] = [[], []]
## What they showed last, and how far the hands still are from what they do now.
var _shows := 0
var _did := [0, 0]
## How deep a shoe in the air is over somebody else's, and the room he makes for it.
var dodge: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _beside_him: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _hand_was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hand_off: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var ball_at := Vector3.ZERO
## How far from there it is drawn, as long as he isn't the one who has it, and how fast it goes.
var ball_aside := Vector3.ZERO
## Nobody has the ball, so a hand can knock it away.
var ball_loose := false
var ball_speed := Vector3.ZERO
## Told how far the ball is from there in his hands, as soon as he knows.
var takes_ball := Callable()
## How deep he sits between the ball and the hoop, from 0 to 1.
var deep := 0.0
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
## How he sits: what his hands do, how far he leans over, and what he does about a big play, for how long.
var leans_over := 0.16
var _cheers := 0
var _till_blink := 1.0
var _airs := 0.0
var _strained := 0.0
var _glad := 0.0
var _cheers_for := 0.0
## 1 at the height of a jump for a layup, with one knee up.
var knee := 0.0

## What makes a body look alive: how far he sinks (metres), the swing of the hips against the shoulders, the weight going from
## one leg to the other, arms that lag behind the body, and 1 while the game is on and he is ready for it.
var sink := 0.0
var swing := 0.0
var sway := 0.0
var drag := Vector2.ZERO
var alert := 0.0
## How far he is in the stance of a defender away from the ball: knees soft, both forearms up in front of him.
var helps := 0.0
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
## 1 while he shoots: his weight is over the front of his feet, not behind them.
var drive := 0.0
## How much his body does what it does in a recorded pass or a jump for the ball.
var throws := 0.0
## In the air as it is drawn, which ends later than for the engine.
var aloft := false

## The way he moves over the floor, from recordings of real players. And his body in a shot or a layup, with how much of it counts.
var motion := LiveMotion.new()
var shot_body := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var flies := 0.0
## How far a dribble on the spot bends him forward and to the side, in radians.
var nods := 0.0
var tipped := 0.0
## How far his legs swing out from under his shoulders while he hangs on the rim, and how far his dunk is.
var dangles := Vector2.ZERO
var dunk := -1.0
## How far he is in a jump (see LiveMotion.jump), below 0 on the floor, and the moment of the recording it looks like.
var leap := -1.0
## Whether it is a dunk that his body does.
var slams := 0.0
var leaps := PackedFloat32Array()
var _leap_kind := 2
var _leap_take := 0
var _leap_off := 0
## What a bump does to him: how far his trunk is thrown out of the upright (radians, in the world), how far it is turned, and how
## much he throws his arms out for it.
var reel := Vector2.ZERO
var wrench := 0.0
var reels := 0.0
## A fall as it shows: how far it is (see LiveMan), how much of it counts, and what his body does (see LiveFall).
var tumble := 0.0
var falls := 0.0
var fallen := PackedFloat32Array()
## How far out of the lowest stance he stands: nobody away from the ball crouches like the man on it.
var tall := 0.0
## While nothing happens some lean on their knees and breathe.
var rests := 0.0
## A defender's hand on the ball's side is the high one: 1 for his left, -1 for his right.
var guards := 0.0
var guarding := 0.0
## Springs, each with its own speed: x and y hold how far he is thrown, z how far he is turned. They are exact at any frame time.
var _reeling := BseSpring.new()
var _wrenched := BseSpring.new()
var _sinking := BseSpring.new()
## How far he fell, and how long he is down again. The recordings say how legs take that.
var _gives := 0.0
var _since_down := 9.0
var _dragging := BseSpring.new()
## Which foot has come down for a jump off both, and nothing when he is in none.
var _plants: Array = []
var _lifts: Array[LiveGlide] = [LiveGlide.new(), LiveGlide.new()]
var _tips: Array[LiveGlide] = [LiveGlide.new(), LiveGlide.new()]
## How far up each heel has to be because the leg is too short, or down when that is below 0. His body finds that out.
var heels: Array[float] = [0.0, 0.0]
var _plant_from := 0.0
var _first := 0
var _follows := false
## How far his hips come down because his feet are far apart (metres).
var spread := 0.0

var _since_up := 0.0
var _steps := false
var _beat := 0.0
var _turn_speed := 0.0
var _fell := -1.0
var _most_high := 0.0
var _clock := 0.0
var _idle := 0.0
var _waits := 0.0
var _since_free := 9.0
var _free_done := false
var _was := Vector2.ZERO
var _move := ""
var _slide := Vector2.ZERO
var _air := 0.0
var _waited := 0.0
## The time since he was drawn last, for those who aren't drawn in every picture.
var waited := 0.0
var _turns := 0
## Clothes and gear that he doesn't wear, with where they belong. In the game they would only cost time.
var _spare: Array = []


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


func wear(new_player: Player, new_team: Team, which := "home") -> void:
	for one: Array in _spare:
		(one[1] as Node).add_child(one[0])
	_spare.clear()
	super(new_player, new_team, which)
	body.own = shape().own_body(skeleton, _rest, player.gear["shorts"])
	body.solid.shape = body.own
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not part.visible and part.get_child_count() == 0 and part != ball:
			_spare.append([part, part.get_parent()])
	for one: Array in _spare:
		(one[1] as Node).remove_child(one[0])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for one: Array in _spare:
			(one[0] as Node).free()


func shape() -> BodyShape:
	return _grip.shape


## Puts him somewhere at once.
func jump_to(now: LiveFrame.Pose) -> void:
	motion = LiveMotion.new(id, shape().legs if shape() else 1.0)
	pose = now
	place = now.at
	_was = now.speed
	high = now.high
	hips = _yaw(now.face)
	hand_at[0] = now.left
	hand_at[1] = now.right
	_slide = Vector2.ZERO
	reel = Vector2.ZERO
	wrench = 0.0
	for spring: BseSpring in [_reeling, _wrenched, _sinking, _dragging]:
		spring.reset()
	if body:
		body.cut()
	rests = 0.0
	guards = 0.0
	guarding = 0.0
	deep = 0.0
	falls = 1.0 if now.fall > 0.0 else 0.0
	for i in 2:
		feet[i].at = _home(i, 0.14)
		feet[i].yaw = hips
		feet[i].lift = 0.0
		feet[i].tip = 0.0
		feet[i].is_down = true
		feet[i].left = 0.0
		feet[i].speed = Vector2.ZERO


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
	body.passes += time
	var now := before.at.lerp(after.at, share)
	# Off the bench he runs to his place, and is there before anybody hands him the ball.
	var runs := clampf(_slide.length() * 1.5, 2.2, 6.0)
	_slide = _slide.move_toward(Vector2.ZERO, runs * time)
	place = now + _slide
	high = lerpf(before.high, after.high, share)
	var speed := before.speed.lerp(after.speed, share)
	if _slide != Vector2.ZERO:
		speed -= _slide.normalized() * runs
	var face := before.face.slerp(after.face, share) if before.face.dot(after.face) > -0.98 else after.face
	hand_at[0] = LiveFrame.between(before.left, before.left_pace, after.left, after.left_pace, share)
	hand_at[1] = LiveFrame.between(before.right, before.right_pace, after.right, after.right_pace, share)
	ball_at = ball_now
	dangles = before.swing.lerp(after.swing, share)
	dunk = lerpf(before.dunk, after.dunk, share) if before.dunk >= 0.0 and after.dunk >= before.dunk else after.dunk
	leap = lerpf(before.leap, after.leap, share) if before.leap >= 0.0 and after.leap >= before.leap else after.leap
	if after.up:
		_leap_kind = after.leap_kind
		_leap_take = after.leap_take
		_leap_off = after.off_foot
	if after.up or high > 0.0:
		leaps = LiveMotion.jump(_leap_kind, _leap_take, maxf(leap, 0.0) if after.up else 2.0)
	sits = move_toward(sits, 0.0, time * 1.8)
	var quick := 1.0 - exp(-time * 20.0)
	# Legs that push are not late.
	var shoots := after.act in [LiveMan.Do.SHOOT, LiveMan.Do.LAYUP, LiveMan.Do.DUNK]
	bend = lerpf(bend, lerpf(before.crouch, after.crouch, share), 1.0 - exp(-time * 45.0) if shoots else quick)
	drive = move_toward(drive, 1.0 if after.act == LiveMan.Do.SHOOT and (after.has_ball or after.up) else 0.0, time * (6.0 if after.has_ball else 2.5))
	var was_aloft := aloft
	aloft = after.up or high > 0.0
	if was_aloft and not aloft:
		# Both feet are down where they land. They step from there.
		for foot in feet:
			foot.is_down = true
			foot.left = 0.0
			foot.speed = Vector2.ZERO
	toes = lerpf(toes, lerpf(before.toes, after.toes, share), quick)
	stoop = lerpf(stoop, lerpf(before.stoop, after.stoop, share), quick)
	var pushing := ((speed - _was) / maxf(time, 0.001)).limit_length(8.0) if time > 0.0 and not after.up else Vector2.ZERO
	_was = speed
	lean = lean.lerp(pushing * LEANS, 1.0 - exp(-time * 6.0))
	lean = lean.limit_length(0.21)
	_reel(before, after, share, time)
	_show_hands(after, time)
	for i in 2:
		var goes: bool = (after.goes_left if i == 0 else after.goes_right) or shown[i]
		if reels > 0.45 and not after.has_ball and after.act == LiveMan.Do.NOTHING:
			# Hit hard he needs his arms for himself.
			goes = false
		hand_share[i] = move_toward(hand_share[i], 1.0 if goes else 0.0, time * (9.0 if goes else 4.0))
		var on := after.on_left if i == 0 else after.on_right
		var gets := 1.0 if on else 0.0
		if on and not after.dribbles:
			# The nearer hand has it first. The other one is on it when it got there, and no longer when it can't keep up.
			var ball_is := ball_at + (body.ahead if hand_ball[i] < 1.0 else ball_aside)
			var away := body.palms[i].distance_to(ball_is)
			if away >= 0.24 and away > body.palms[1 - i].distance_to(ball_is):
				gets = 0.5
		hand_ball[i] = move_toward(hand_ball[i], gets, time * 10.0)
	var near := INF
	for i in 2:
		if not after.has_ball and hand_share[i] > 0.0 and (after.goes_left if i == 0 else after.goes_right):
			near = minf(near, hand_at[i].distance_to(ball_at))
	meets = move_toward(meets, smoothstep(3.6, 1.6, near) if after.act == LiveMan.Do.NOTHING or after.act == LiveMan.Do.POKE else 0.0, time * 10.0)
	_turn(face, speed, time)
	_handle(before, after, share, time)
	_loosen(speed, pushing, time, after)
	if tumble > 0.0:
		_tumble(after, time)
	elif before.knows_feet and after.knows_feet and not aloft and _slide.length() < 0.25:
		_follow(before, after, share, speed, time)
	else:
		_follows = false
		_step(speed, time, after)
	if after.free and not aloft:
		_behind_line(after.rim)
	_shoot(after, time)
	_choose_move(speed, face, after, time)
	for i in 2:
		if shown[i]:
			hand_at[i] = _beside(i, shown[i][0])
	# From one thing his hands did to the next there is a way, not a jump.
	for i in 2:
		var doing := _shows if shown[i] else 0
		if doing != _did[i]:
			_did[i] = doing
			_hand_off[i] = (_hand_was[i] - hand_at[i]).limit_length(1.2) if hand_share[i] > 0.0 and hand_ball[i] <= 0.0 else Vector3.ZERO
		_hand_off[i] = _hand_off[i] * exp(-time * 9.0)
		hand_at[i] += _hand_off[i]
		_hand_was[i] = hand_at[i]
	watch = ball_now
	if eyes > 0.0:
		var ahead := place + face * 6.0
		watch = ball_now.lerp(Vector3(ahead.x, high + 1.75, ahead.y), eyes)
	if aims > 0.0:
		watch = watch.lerp(after.rim, aims)
	var works := 0.0
	if after.fall > 0.0:
		works = 1.0
	elif after.act in [LiveMan.Do.DUNK, LiveMan.Do.LAYUP]:
		works = 0.9
	elif after.up or after.knock.length() > 0.6:
		works = 0.55
	elif after.act == LiveMan.Do.SHOOT:
		works = 0.25
	_live_face(time, after.tired, works, 0.8 if after.sign in [LiveGesture.CLAP, LiveGesture.CHEER] else 0.0)
	_stand()


## What he does with his hands while they have nothing to play: a signal, or how somebody stands who waits.
func _show_hands(now: LiveFrame.Pose, time: float) -> void:
	var kind := now.sign
	var since := now.signed
	_waits = _waits + time if alert < 0.2 and now.speed.length() < 0.3 and now.act == LiveMan.Do.NOTHING and not now.has_ball and not now.free and now.fall <= 0.0 else 0.0
	# After a free throw he shakes it off: he rubs his hands and waits for the next one.
	_since_free = 0.0 if now.act == LiveMan.Do.SHOOT else _since_free + time
	if now.free and now.act == LiveMan.Do.SHOOT:
		_free_done = true
	elif now.has_ball or now.speed.length() > 0.8 or _since_free > 2.6:
		_free_done = false
	if kind == 0 and _free_done and now.act == LiveMan.Do.NOTHING and _since_free > 0.05:
		kind = LiveGesture.RUB
		since = _since_free
	if kind == 0 and not staff and _waits > 1.2 and not now.goes_left and not now.goes_right:
		since = _waits
		kind = [0, 0, LiveGesture.FOLDED, 0, 0, LiveGesture.HEAD][_mood()]
	for i in 2:
		shown[i] = LiveGesture.hand(kind, i, now.main_hand, since) if kind else []
	_shows = kind


## How he waits: 0 with his hands on his hips, 1 on his knees, 2 folded, 3 and 4 hanging, 5 on his head. He changes it now and then.
func _mood() -> int:
	return (id + int((_clock + id % 7) / 9.0)) % 6


## A place seen from his chest, in shares of his height, in the world.
func _beside(i: int, at: Vector3) -> Vector3:
	var tall_now := player.height * 0.0254
	var yaw := hips + twist * 0.88 + coil
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var left := Vector3(forward.z, 0, -forward.x)
	return Vector3(place.x, high - (sink + 0.10 * bend) - 0.50 * sits, place.y) + forward * 0.45 * sits * sin(leans_over) + (left * at.x * (1.0 if i == 0 else -1.0) + Vector3.UP * at.y + forward * at.z) * tall_now


## A bump throws his trunk the way it goes, and turns him when it catches him on one side. He swings back like a spring that is a
## little loose, with his arms out. And how far a fall is.
func _reel(before: LiveFrame.Pose, after: LiveFrame.Pose, share: float, time: float) -> void:
	var now := after.knock * minf(time / LiveGame.STEP, 1.0)
	if after.up:
		now *= 0.7
	_reeling.speed += Vector3(now.x, now.y, 0.0) * 1.25
	var face := after.face
	var across := Vector2(-face.y, face.x)
	var from := -now
	# It hits him where he is widest that way: 0.12 m in front of his middle, 0.22 m beside it.
	var touched := face * 0.12 * from.normalized().dot(face) + across * 0.22 * from.normalized().dot(across)
	_wrenched.speed.x -= touched.cross(now) * 34.0
	_reeling.step(Vector3.ZERO, time, 34.0, 6.4)
	_reeling.hold_within(0.42)
	_wrenched.step(Vector3.ZERO, time, 42.0, 7.5)
	_wrenched.hold_within(0.55)
	reel = Vector2(_reeling.at.x, _reeling.at.y)
	wrench = _wrenched.at.x
	reels = move_toward(reels, clampf(reel.length() * 5.5 + _reeling.speed.length() * 0.25 - 0.45, 0.0, 1.0), time * 7.0)
	if before.fall > 0.0 and after.fall <= 0.0:
		tumble = lerpf(before.fall, 3.0, share)
	else:
		tumble = lerpf(before.fall, after.fall, share) if after.fall >= before.fall else after.fall
	falls = move_toward(falls, 1.0 if tumble > 0.0 and tumble < 2.9 else 0.0, time * (7.0 if tumble > 0.0 and tumble < 1.0 else 4.0))
	if tumble > 0.0:
		fallen = LiveFall.body(after.on_back, tumble, after.fall_hard, id % 2 == 1, after.fall_side)


## Where his feet and hands are while he falls and gets up.
func _tumble(now: LiveFrame.Pose, time: float) -> void:
	_follows = false
	_steps = false
	_plants = []
	spread = move_toward(spread, 0.0, time * 0.8)
	motion.weight = move_toward(motion.weight, 0.0, time * 5.0)
	var size := shape().legs
	var fast := 2.2 + now.speed.length() * float(tumble < 2.0)
	for i in 2:
		var foot := feet[i]
		var k := LiveFall.L_AHEAD if i == 0 else LiveFall.R_AHEAD
		var goal := _home(i, fallen[LiveFall.WIDE] - fallen[LiveFall.SHIFT] * (1.0 if i == 0 else -1.0), fallen[k] * size)
		var gap := goal - foot.at
		# On his way up his feet stand still, and he comes over them.
		var stays := tumble > 2.15 and fallen[k + 1] <= 0.01 and gap.length() < 0.24
		if not stays:
			foot.at += gap.limit_length(minf(gap.length() * (1.0 - exp(-time * 16.0)), fast * time))
		foot.yaw = rotate_toward(foot.yaw, hips, time * 6.0)
		foot.lift = move_toward(foot.lift, maxf(fallen[k + 1], 0.0) * size, time * 2.5)
		foot.tip = move_toward(foot.tip, fallen[k + 2], time * 6.0)
		foot.is_down = foot.lift < 0.004
		var h := LiveFall.L_HAND if i == 0 else LiveFall.R_HAND
		var hand := _home(i, fallen[h], fallen[h + 2] * size)
		hand_at[i] = Vector3(hand.x, high + fallen[h + 1], hand.y)
		hand_share[i] = move_toward(hand_share[i], 1.0 if tumble < 2.85 else 0.0, time * 6.0)
		hand_ball[i] = 0.0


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
	twist = clampf(angle_difference(hips, _yaw(face)) + wrench, -TWIST_MOST, TWIST_MOST)


## What a dribble does to the body: down with the ball and up with it, the shoulders with the hand, the weight to where he goes.
func _handle(before: LiveFrame.Pose, now: LiveFrame.Pose, share: float, time: float) -> void:
	var on := now.has_ball and now.dribbles and not now.up
	handling = move_toward(handling, 1.0 if on else 0.0, time * 4.0)
	hunch = lerpf(hunch, lerpf(before.hunch, now.hunch, share), 1.0 - exp(-time * 16.0))
	var twist_to := 0.0
	var weight := 0.0
	var down := 0.0
	var nod := 0.0
	var tip := 0.0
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
				# The free shoulder is in front, and all of him goes with the ball.
				var body_now := LiveMotion.bounce(_beat - LiveDribble.HELD, clampf(now.hunch * 0.8 + now.low * 0.5, 0.0, 1.0))
				twist_to = (-0.19 - body_now[2]) * side
				weight = -body_now[0] * side
				down = -body_now[1] * 0.9 + 0.012
				nod = body_now[3]
				tip = -body_now[4] * 0.5 * side
	var still := lerpf(1.0, 0.35, smoothstep(2.0, 4.5, now.speed.length()))
	var quick := 1.0 - exp(-time * 13.0)
	coil = lerpf(coil, twist_to * still, quick)
	shift = lerpf(shift, weight * still, quick)
	dip = lerpf(dip, down * still, quick)
	nods = lerpf(nods, nod * still, quick)
	tipped = lerpf(tipped, tip * still, quick)
	var shoots := now.act == LiveMan.Do.SHOOT and now.form != null
	var finishes := now.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK] and (now.has_ball or now.up)
	aims = move_toward(aims, 1.0 if finishes or (shoots and (now.has_ball or now.up or now.free)) or (now.free and now.has_ball and not now.dribbles) else 0.0, time * 7.0)
	arch = move_toward(arch, 1.0 if shoots and now.up else 0.0, time * 5.0)
	eyes = move_toward(eyes, clampf((now.handles - 30.0) / 45.0, 0.15, 0.95) if on else 0.0, time * 3.0)


## How long before he leaves the floor his body starts a dunk, in seconds.
const GATHERS := 1.0 / 3.0


## Knees that give, weight that shifts and arms that follow late.
func _loosen(speed: Vector2, pushing: Vector2, time: float, now: LiveFrame.Pose) -> void:
	var fast := speed.length()
	_clock += time
	alert = move_toward(alert, 1.0 if now.alert else 0.0, time * 1.5)
	_idle = _idle + time if fast < 0.3 and not now.up and now.act == LiveMan.Do.NOTHING else 0.0
	# Landing: the legs take the fall. A hard stop or start also goes into the knees.
	if aloft:
		_fell = high
		sink = move_toward(sink, 0.0, time * 0.8)
		_sinking.at.x = sink
		_sinking.speed.x = 0.0
	else:
		if _air > 0.6 and _fell >= 0.0:
			# As deep as he fell far, and deeper when he is tired or heavy.
			_gives = clampf(_most_high, 0.10, 0.70) * (1.0 + 0.30 * now.tired) * clampf(player.weight / 215.0, 0.90, 1.25)
			_since_down = 0.0
			_fell = -1.0
			_most_high = 0.0
		var rest := lerpf(0.010, 0.030, fmod(id * 0.43, 1.0)) * alert * (1.0 - minf(bend, 1.0)) + pushing.length() * lerpf(0.0055, 0.004, handling)
		_sinking.step(Vector3(rest, 0, 0), time, 260.0, 19.0)
		_sinking.hold_within(0.24)
		_since_down += time
		sink = maxf(_sinking.at.x + _gives * LiveMotion.landing(_since_down), -0.02)
	_most_high = maxf(_most_high, high)
	strides = move_toward(strides, clampf((fast - 0.4) / 3.2, 0.0, 1.0) if not now.up else 0.0, time * 4.0)
	swing = sin(TAU * (phase + 0.22))
	var still := 1.0 - minf(strides * 3.0, 1.0)
	var own := 0.75 + fmod(id * 0.61, 1.0) * 0.6
	sway = (sin(_clock * own * 1.25 + id) + 0.45 * sin(_clock * own * 2.9 + id * 2.0)) * still * (1.0 - _air)
	breath = sin(_clock * (2.2 + 1.3 * alert) + id)
	var pushed := pushing.limit_length(7.0) * 0.045
	_dragging.step(Vector3(pushed.x, pushed.y, 0.0), time, 95.0, 9.0)
	_dragging.hold_within(0.45)
	drag = Vector2(_dragging.at.x, _dragging.at.y)


## His body in a shot, a free throw or a layup.
func _shoot(now: LiveFrame.Pose, time: float) -> void:
	_since_up = _since_up + time if aloft else 0.0
	var off_hand := -1.0 if now.main_hand == 0 else 1.0
	# The last steps before a dunk belong to it too.
	var gathers := now.act == LiveMan.Do.DUNK and now.leaves > 0.0 and now.leaves < GATHERS and not aloft
	var finishes := (now.act in [LiveMan.Do.LAYUP, LiveMan.Do.DUNK] and aloft) or gathers
	flies = move_toward(flies, 1.0 if finishes else 0.0, time * (7.0 if finishes else 4.0))
	var to := PackedFloat32Array()
	var dunks := gathers or (finishes and dunk >= 0.0)
	# His body comes down with him.
	var lands := slams > 0.5 and not aloft and not gathers and _since_down < 0.3
	if not lands:
		slams = move_toward(slams, 1.0 if dunks else 0.0, time * 7.0)
	if gathers:
		motion.weight = move_toward(motion.weight, 0.0, time * 6.0)
		to = LiveDunk.body(LiveMotion.jump(now.leap_kind, now.leap_take, -now.leaves / GATHERS), now.off_foot, now.main_hand, now.square, 0.0)
	elif finishes and dunk >= 0.0:
		to = LiveDunk.body(leaps, _leap_off, now.main_hand, now.square, dunk)
		if _leap_kind == 1:
			# Nor does he lean back.
			to[1] += 0.14
	elif lands:
		to = LiveDunk.body(LiveMotion.jump(_leap_kind, _leap_take, 2.0 + _since_down / 0.4), _leap_off, now.main_hand, now.square, 2.0)
	elif finishes:
		to = LiveMotion.shot("layup", 1.0, _since_up)
	elif now.act == LiveMan.Do.SHOOT:
		to = LiveMotion.shot("free" if now.free else "jump", now.shot, _since_up)
		if now.form:
			# Some turn into it more than others.
			to[3] *= 0.6 + now.form.turned * 3.0
	elif now.act == LiveMan.Do.PASS:
		to = LiveMotion.shot("pass", now.shot, now.gone)
	elif aloft:
		to = LiveMotion.shot("board", 1.0, _since_up)
	elif now.crouch > 0.0 and now.act in [LiveMan.Do.NOTHING, LiveMan.Do.CONTEST]:
		to = LiveMotion.shot("board", now.crouch * 2.0, 0.0)
	throws = move_toward(throws, 1.0 if not to.is_empty() and not finishes and now.act != LiveMan.Do.SHOOT else 0.0, time * 7.0)
	if to.is_empty():
		return
	for k in 6:
		shot_body[k] = lerpf(shot_body[k], to[k] * (off_hand if k >= 3 and now.act != LiveMan.Do.PASS and not dunks and not lands else 1.0), 1.0 - exp(-time * 22.0))


# --- Feet ---

## A leg in the air, as recorded. In a dunk it hangs from his hips, and swings with them.
func _leap_leg(i: int, now: LiveFrame.Pose, lands_soon: bool, time: float) -> void:
	var foot := feet[i]
	var legs := shape().legs * LiveBody.LEG
	var from := LiveMotion.LAST_LEG if i == _leap_off else LiveMotion.FIRST_LEG
	var goal := leaps.slice(from, from + 4)
	var falls := 1.0 - clampf(high * 3.4, 0.0, 1.0) if lands_soon else 0.0
	var ahead := lerpf(goal[0], 0.05, falls)
	var up := lerpf(maxf(goal[1], 0.0), 0.02, falls)
	if _leap_kind == 1:
		# The recorded men jumped over something and tucked their legs. Under a basket they hang long.
		up *= 0.35
		ahead *= 0.7
	var out := Vector3(sin(dangles.x), 0, sin(dangles.y))
	var quick := 1.0 - exp(-time * 30.0)
	# He lands on both feet, wide.
	var place_now := _home(i, lerpf(clampf(goal[2], 0.07, 0.30) * legs + 0.01 * (id % 3), 0.20, falls), ahead * legs) + Vector2(out.x, out.z) * 1.35 * legs
	foot.at = foot.at.lerp(place_now, quick)
	foot.yaw = rotate_toward(foot.yaw, hips, time * 9.0)
	foot.tip = lerpf(foot.tip, lerpf(clampf(goal[3], 0.0, 1.15), 0.20, falls), quick)
	# Leaning back on the rim the feet come up with the swing.
	var lift := up + (1.0 - cos(minf(dangles.length(), 1.2))) * 1.35
	foot.lift = lerpf(foot.lift, lift * legs - (0.10 * sin(foot.tip) * (1.0 - minf(up * 4.0, 1.0))) * clampf(high * 9.0, 0.0, 1.0), quick)


## The last two steps before he jumps off both feet: one after the other comes down under where he will be.
func _plant(speed: Vector2, leaves: float, time: float) -> void:
	if _plants.is_empty():
		_steps = false
		_first = 0 if not feet[0].is_down or (feet[1].is_down and feet[0].at.dot(speed) < feet[1].at.dot(speed)) else 1
		_plants = [false, false]
		_plant_from = leaves
	for i in 2:
		var foot := feet[i]
		var starts := _plant_from if i == _first else minf(_plant_from, 0.22)
		var ends := starts * (0.50 if i == _first else 0.22)
		if not _plants[i] and foot.is_down and leaves <= starts:
			_takes_off(i, leaves - ends)
		if not foot.is_down:
			var goal := _home(i, 0.19, 0.06 if i == _first else 0.14) + speed * leaves
			# Heels first.
			_plants[i] = _flies(i, goal, maxf(leaves - ends, 0.0), hips, 0.10 * sin(PI * foot.way), -0.10, time)
		else:
			# And up on the toes as he pushes.
			_rests(i, 0.75 * smoothstep(0.09, 0.0, leaves), time)


# A foot is down and stays where it is, or it flies to where it comes down. It always flies on from where it is and as fast as it goes,
# whoever says where to: the engine, the steps of a run, or a little step as he stands. So no change from one to the other can be seen.

## A foot leaves the floor and is down again after this time.
func _takes_off(i: int, left: float, pushes := 0.0) -> void:
	var foot := feet[i]
	foot.is_down = false
	foot.from = foot.at
	foot.from_yaw = foot.yaw
	foot.left = maxf(left, 0.03)
	foot.way = 0.0
	foot.speed = Vector2.ZERO
	foot.push = Vector2.ZERO
	foot.pushes = pushes
	foot.goal = Vector2.INF


## Where a foot comes down it has the room of a shoe: not on his other one, but beside it, on its own side.
func _beside_other(i: int, goal: Vector2, yaw: float) -> Vector2:
	if not LiveBody.minds_himself:
		return goal
	var other := feet[1 - i]
	var there := other.at if other.is_down or other.goal == Vector2.INF else other.goal
	var long := shape().even * shape().feet
	if goal.distance_squared_to(there) > 0.16 * long * long:
		return goal
	var on := Vector2(sin(yaw), cos(yaw)) * long
	var with := Vector2(sin(other.yaw), cos(other.yaw)) * long
	var out := Vector2(cos(hips), -sin(hips)) * (1.0 if i == 0 else -1.0)
	return LiveBody.beside(goal, on, there, with, out, 2.0 * LiveBody.SHOE_WIDE * long + 0.012)


## A foot in the air goes on towards the place where it lands in `left` seconds, the smoothest way there is from how it moves now. lift and
## tip are what the recordings or the step have for it. True as it comes down.
func _flies(i: int, goal: Vector2, left: float, yaw: float, lift: float, tip: float, time: float) -> bool:
	var foot := feet[i]
	if time <= 0.0:
		return false
	goal = _beside_other(i, goal, yaw)
	if foot.goal != Vector2.INF:
		# Where it lands is settled in the last moment.
		var other := foot.goal.distance_to(goal)
		if foot.left < 0.05 and other < 0.30:
			goal = foot.goal
	foot.goal = goal
	var lands := left <= time * 0.5 and foot.at.distance_to(goal) < 0.03 + foot.speed.length() * time
	left = maxf(left, 0.0 if lands else time)
	if foot.pushes > 0.0 and foot.way == 0.0:
		# A foot that leaves the floor on the run is fast at once.
		foot.push = (goal - foot.at) * foot.pushes / maxf(left * left, 0.01)
	if left > foot.left + 0.02:
		# It was about to come down and now goes on: it doesn't brake for a landing that isn't there, or it would fly off backwards.
		foot.push *= foot.left * foot.left / (left * left)
	if lands:
		foot.at = goal
		foot.speed = Vector2.ZERO
		foot.push = Vector2.ZERO
		left = 0.0
	else:
		var all := left + time
		var gap := goal - foot.at
		var goes: Vector2
		var bends: Vector2
		var c: Vector2
		var d: Vector2
		var e: Vector2
		# And it brakes as hard just before it is down. So it is never much faster than it has to be.
		var takes := (left + time) / maxf(1.0 - foot.way, 0.05)
		var stops := (goal - foot.from) * -foot.pushes / maxf(takes * takes, 0.01)
		for tries in 8:
			goes = foot.speed * all
			bends = foot.push * all * all
			var ends := stops * all * all
			c = (gap * 20.0 - goes * 12.0 - bends * 3.0 + ends) * 0.5
			d = (gap * -30.0 + goes * 16.0 + bends * 3.0 - ends * 2.0) * 0.5
			e = (gap * 12.0 - goes * 6.0 - bends + ends) * 0.5
			# If a leg would have to pull harder than legs can, it gets there later.
			var hard := FOOT_HARD * all * all
			if (bends + (c * 6.0 + (d * 12.0 + e * 6.0) * 0.3) * 0.3).length() < hard and (bends + (c * 6.0 + (d * 12.0 + e * 15.0) * 0.75) * 0.75).length() < hard:
				break
			all *= 1.12
		left = all - time
		var u := time / all
		foot.at += goes * u + bends * (0.5 * u * u) + (c + (d + e * u) * u) * (u * u * u)
		foot.speed = (goes + bends * u + (c * 3.0 + (d * 4.0 + e * 5.0 * u) * u) * (u * u)) / all
		foot.push = (bends + (c * 6.0 + (d * 12.0 + e * 20.0 * u) * u) * u) / (all * all)
	# If it is on its way for longer than it was meant to be, it isn't as far on it, and comes up again.
	var later := left - (foot.left - time) - 0.02
	if later > 0.0:
		var gone := foot.way / maxf(1.0 - foot.way, 0.02) * maxf(foot.left, 0.0)
		foot.way = minf(foot.way, gone / (gone + left))
	foot.left = left
	foot.way = 1.0 if lands else foot.way + (1.0 - foot.way) * time / (left + time)
	var way := foot.way
	foot.yaw = rotate_toward(foot.yaw, lerp_angle(foot.from_yaw, yaw, smoothstep(0.0, 0.85, way)), time * 14.0)
	# It leaves the floor before it goes anywhere, and is over the place where it lands before it comes down.
	var clears := CLEARS * smoothstep(0.0, 0.16, way) * smoothstep(1.0, 0.74, way)
	lift *= smoothstep(0.0, 0.20, way) * smoothstep(1.0, 0.80, way)
	lift = (lift + clears + sqrt((lift - clears) * (lift - clears) + 0.0001 * smoothstep(0.0, 0.2, way) * smoothstep(1.0, 0.8, way))) * 0.5
	_raise(i, 0.0 if lands else lift, tip, time)
	foot.is_down = lands
	return lands


## A foot on the floor: only its heel moves.
func _rests(i: int, tip: float, time: float) -> void:
	feet[i].left = 0.0
	feet[i].speed = Vector2.ZERO
	feet[i].push = Vector2.ZERO
	_raise(i, 0.0, tip, time)


## No foot comes up and no heel turns by jerks.
func _raise(i: int, lift: float, tip: float, time: float) -> void:
	var foot := feet[i]
	if absf(_lifts[i].at - foot.lift) > 0.00001:
		_lifts[i].put(foot.lift)
	if absf(_tips[i].at - foot.tip) > 0.00001:
		_tips[i].put(foot.tip)
	if heels[i] > 0.0:
		tip = maxf(tip, heels[i])
	elif heels[i] < 0.0:
		tip = minf(tip, heels[i])
	foot.tip = _tips[i].step(tip, time, 38.0, 9.0)
	foot.lift = _lifts[i].step(lift, time, 44.0, 2.5)
	if foot.lift < 0.0:
		foot.lift = 0.0
		_lifts[i].at = 0.0
		_lifts[i].speed = 0.0


## The engine keeps the feet of whoever has the ball or is about to get it. They go exactly there.
func _follow(before: LiveFrame.Pose, now: LiveFrame.Pose, share: float, speed: Vector2, time: float) -> void:
	var fast := speed.length()
	_air = move_toward(_air, 0.0, time * 9.0)
	knee = move_toward(knee, 0.0, time * 5.0)
	_steps = false
	_plants = []
	var forward := Vector2(sin(hips), cos(hips))
	if now.act == LiveMan.Do.SHOOT:
		motion.weight = move_toward(motion.weight, 0.0, time * 4.0)
	else:
		motion.choose(speed.dot(forward), speed.dot(Vector2(forward.y, -forward.x)), maxf(now.low, 0.45 * handling + 0.55 * hunch), time, lean.dot(speed) / maxf(speed.length(), 0.5) / LEANS)
		if now.has_ball and not now.walks and now.leaves <= 0.0:
			# With his feet on the floor his hips don't walk.
			motion.weight = move_toward(motion.weight, 0.0, time * 9.0)
	if now.walks:
		# The arms and the hips keep time with the feet.
		# The engine only knows them once a step: in between they go on evenly, or his hips move by jerks.
		var beat := now.phase
		if before.walks:
			beat = before.phase + (fposmod(now.phase - before.phase + 0.5, 1.0) - 0.5) * share
		var late := fposmod(beat - phase + 0.5, 1.0) - 0.5
		phase = fposmod(phase + clampf(late, -0.5 * time, (motion.pace + 1.5) * time), 1.0)
	motion.feel(phase)
	var holds := now.has_ball and not now.dribbles
	var rest := (1.0 - share) * LiveGame.STEP
	var widest := 0.0
	for i in 2:
		var foot := feet[i]
		var at := before.foot_at[i].lerp(now.foot_at[i], share)
		var down := now.foot_down[i]
		# Where the engine sets it down, and when.
		var goal := now.foot_at[i] if down else now.foot_to[i]
		var left := (0.0 if before.foot_down[i] else rest) if down else now.foot_left[i] + rest
		if foot.is_down:
			var off := foot.at.distance_to(goal)
			var far := foot.at.distance_to(place)
			if down and (off > 0.45 or (off > 0.10 and far > 0.80) or far > LEFT_BEHIND):
				# No leg is that long: he takes another step.
				_takes_off(i, CATCH_TIME, 3.0)
			elif not down and (now.foot_hangs[i] or left > 0.08 or off > 0.20):
				# So is one that his body has left behind.
				_takes_off(i, maxf(left, 0.10), 5.5 * maxf(smoothstep(1.0, 4.5, fast), smoothstep(0.45, 0.80, foot.at.distance_to(place))))
		if foot.is_down:
			# It stays where it is and only turns on the ball of the foot.
			foot.yaw = rotate_toward(foot.yaw, now.foot_yaw[i], time * 8.0)
			var trails := -(foot.at - place).dot(speed.normalized() if fast > 0.5 else forward)
			var heel := clampf((trails - 0.20) * 1.7, 0.0, 0.75)
			if now.act == LiveMan.Do.SHOOT and now.has_ball:
				heel = maxf(heel * 0.6, smoothstep(0.62, 0.95, now.shot) * 0.6)
			elif now.leaves > 0.0 and i == now.off_foot or now.feet == 2 and now.leaves > 0.0:
				heel = maxf(heel, 0.75 * smoothstep(0.09, 0.0, now.leaves))
			_rests(i, heel, time)
			widest = maxf(widest, foot.at.distance_to(place) - foot.tip * 0.2)
		else:
			if not down and now.foot_hangs[i]:
				# It is up and doesn't know yet where it comes down.
				goal = at
				left = 0.15
				foot.way = minf(foot.way, 0.45)
			else:
				# It is there when the engine has it there, if a leg can do that.
				var needs := sqrt(5.8 * foot.at.distance_to(goal) / (250.0 if holds else 120.0))
				left = maxf(left, minf(foot.left - time, needs))
				# Nobody steps further than a leg goes from where he is by then.
				var then := place + speed * left
				if not down or goal.distance_to(then) > LEFT_BEHIND:
					goal = then + (goal - then).limit_length(LANDS_FAR)
			# He sets it down beside somebody's shoe and not on it.
			_beside_him[i] = (_beside_him[i] + dodge[i] * minf(time * 25.0, 1.0)).limit_length(0.16)
			if dodge[i] == Vector2.ZERO:
				_beside_him[i] = _beside_him[i].move_toward(Vector2.ZERO, time * 0.25)
			var u := foot.way
			var swings := motion.swing(i, u)
			var step := sin(PI * u) * clampf(0.03 + foot.from.distance_to(goal) * 0.13, 0.03, 0.11)
			_flies(i, goal + _beside_him[i], left, now.foot_yaw[i], lerpf(step, _lifted(swings.y, fast, foot.tip), motion.weight), lerpf(0.12 * sin(PI * u), clampf(swings.z, -0.25, 1.15), motion.weight), time)
		dodge[i] = Vector2.ZERO
	_follows = true
	# Legs are only so long: with his feet far apart he sinks.
	var leg := LiveBody.LEG * shape().legs
	var needs := leg - sqrt(maxf(leg * leg - widest * widest, 0.2)) - 0.05
	spread = lerpf(spread, clampf(needs, 0.0, 0.22) * (1.0 - motion.weight), 1.0 - exp(-time * 14.0))


## The time of a quick step in between, in seconds.
const CATCH_TIME := 0.20
## The hardest a leg pulls its foot along, in metres per second and per second.
const FOOT_HARD := 190.0
## The furthest from the middle of him that a foot comes down, in metres.
const LANDS_FAR := 0.62
## And how far behind him one on the floor is at the most before he picks it up.
const LEFT_BEHIND := 0.92
## How high a shoe is at least as soon as it goes anywhere, in metres.
const CLEARS := 0.030

## How high a shoe is in a step. The recordings have the ankle, and that is already up when the toes leave the floor.
func _lifted(ankle: float, fast: float, tip: float) -> float:
	return ankle * LiveBody.LEG * shape().legs * sqrt(clampf(fast / 3.5, 0.5, 1.4)) - LiveBody.risen(tip)


## The shoe came down this far from where it was meant to. There it stays, no shoe slides the rest of the way.
func landed(i: int, off: Vector2) -> void:
	feet[i].at += off


func _step(speed: Vector2, time: float, now: LiveFrame.Pose) -> void:
	spread = move_toward(spread, 0.0, time * 0.8)
	var fast := speed.length()
	_air = move_toward(_air, 1.0 if now.up else 0.0, time * (12.0 if now.up else 9.0))
	var one_leg := now.one_foot
	# The knee goes up with the jump and is down again before he lands.
	var forward := Vector2(sin(hips), cos(hips))
	var beside := speed.dot(Vector2(forward.y, -forward.x))
	if aloft or now.act == LiveMan.Do.SHOOT:
		motion.weight = move_toward(motion.weight, 0.0, time * 4.0)
	else:
		motion.choose(speed.dot(forward), beside, maxf(now.low, 0.45 * handling + 0.55 * hunch), time, lean.dot(speed) / maxf(speed.length(), 0.5) / LEANS)
	motion.feel(phase)
	var lands_soon := high < _most_high - 0.02 and high < 0.38
	knee = move_toward(knee, 1.0 if aloft and one_leg and not lands_soon and leap < 0.0 else 0.0, time * (6.0 if lands_soon else 5.0))
	var stepped := _steps
	_steps = false
	if aloft:
		# They hang under him, the toes down.
		for i in 2:
			var foot := feet[i]
			foot.is_down = false
			# One leg trails, and both reach for the floor on the way down.
			var trails := i == (now.main_hand if not one_leg else now.off_foot)
			if now.act == LiveMan.Do.SHOOT and now.form:
				# Both feet leave together, hang or swing forward, and land wide.
				var falls := smoothstep(0.0, 0.5, 1.0 - clampf(high * 5.0, 0.0, 1.0)) if now.shot >= 1.0 and not now.has_ball else 0.0
				var out := lerpf(now.form.legs, now.form.stance * 0.95, falls)
				var on := now.form.swing + (now.form.lead if i == now.main_hand else -now.form.lead) * 0.6
				foot.at = foot.at.lerp(_home(i, out, on), 1.0 - exp(-time * 9.0))
				foot.yaw = rotate_toward(foot.yaw, hips, time * 5.0)
				foot.tip = move_toward(foot.tip, lerpf(0.85, 0.25, falls), time * 7.0)
				# Straight legs: his hips went up as far as the heels did (see LiveBody).
				foot.lift = move_toward(foot.lift, -0.03 * sin(foot.tip) * clampf(high * 9.0, 0.0, 1.0), time * 2.0)
				continue
			if leap >= 0.0 and not leaps.is_empty():
				_leap_leg(i, now, lands_soon, time)
				continue
			foot.at = foot.at.lerp(_home(i, 0.14 + 0.02 * (id % 3), -0.12 if trails else -0.03), 1.0 - exp(-time * 12.0))
			foot.yaw = rotate_toward(foot.yaw, hips, time * 8.0)
			foot.tip = move_toward(foot.tip, 0.25 if lands_soon else 0.75, time * 5.0)
			# The leg he jumped off is long, the toes the last to leave the floor.
			foot.lift = move_toward(foot.lift, (-0.125 * sin(foot.tip) if trails else -0.04) * clampf(high * 9.0, 0.0, 1.0), time * 2.0)
		return
	if now.feet == 2 and now.leaves > 0.0 and (fast > 1.0 or not _plants.is_empty()):
		_plant(speed, now.leaves, time)
		return
	_plants = []
	var wide := lerpf(0.15, 0.33, now.low) if fast < 3.0 else lerpf(0.08, 0.14, now.low)
	# To the side, a dribbler keeps his wide stance for longer than on his way ahead.
	var planted := now.has_ball and now.dribbles and fast < lerpf(1.1, 1.9, absf(beside) / maxf(fast, 0.1))
	wide = lerpf(wide, maxf(wide, 0.24), absf(motion.sideways))
	if fast < 0.45 or planted or (now.act == LiveMan.Do.SHOOT and fast < 1.6):
		_shuffle(time, wide, now)
		return
	_steps = true
	var ahead := speed.dot(forward) / fast
	var legs := shape().legs
	# Sideways he never does the splits.
	var reach_out := lerpf(0.34, 0.66, clampf(absf(ahead), 0.0, 1.0))
	# How many double steps he takes a second, and how much of one each foot is on the floor: no longer than his legs reach.
	var pace := motion.pace
	# A foot is off the floor again before the leg is too short for it.
	var stands := minf(motion.stand, reach_out * minf(1.55, 0.92 / maxf(1.0 - motion.land, 0.3)) * pace / fast)
	if not stepped:
		# A foot that is on its way goes on with it. If both are down the one that is further behind goes first.
		var first := 0 if feet[0].at.dot(speed) < feet[1].at.dot(speed) else 1
		phase = fposmod(stands * 0.97 + motion.gap * first, 1.0)
		if not feet[0].is_down or not feet[1].is_down:
			first = 0 if not feet[0].is_down and (feet[1].is_down or feet[0].left < feet[1].left) else 1
			phase = fposmod(1.0 - minf(feet[first].left * pace, (1.0 - stands) * 0.98) + motion.gap * first, 1.0)
		motion.feel(phase)
	if now.leaves > 0.0 and one_leg:
		# The steps are timed so that he leaves from the foot across from the hand he finishes with.
		var last := fposmod(stands * 0.80 - (phase + 0.5 * (1 - now.main_hand)), 1.0)
		if last < pace * now.leaves * 0.55:
			last += 1.0
		pace = clampf(last / maxf(now.leaves, 0.02), pace * 0.65, pace * 1.7)
	phase = fposmod(phase + pace * time, 1.0)
	for i in 2:
		var foot := feet[i]
		var q := fposmod(phase - motion.gap * i, 1.0)
		var rests := q < stands
		var left := 0.0 if rests else (1.0 - q) / pace
		if foot.is_down:
			# He can't leave it behind for ever: then he takes a quick step with it, and never drags it.
			var behind := foot.at.distance_to(_home(i, wide)) > reach_out
			if not rests and (left > 0.10 or behind):
				_takes_off(i, maxf(left, 0.12), 5.5 * smoothstep(1.0, 4.5, fast))
			elif rests and behind:
				_takes_off(i, CATCH_TIME, 3.0)
		if foot.is_down:
			# The heel comes up as he goes past it.
			_rests(i, clampf(motion.rolls(i, minf(q / stands, 1.0)), -0.15, 0.85), time)
			continue
		# It keeps its own time until it is in step with the others again.
		var own := foot.left - time
		if not rests:
			own = move_toward(own, left, time * 0.6) if absf(own - left) > 0.002 else left
		var stays := (stands - q) / pace - own if rests else stands / pace
		var lands := _home(i, wide) + speed * (maxf(own, 0.0) + maxf(stays, 0.06) * motion.land)
		var swings := motion.swing(i, foot.way)
		_flies(i, lands, own, hips + (0.12 if i == 0 else -0.12), _lifted(swings.y, fast, foot.tip), clampf(swings.z, -0.25, 1.15), time)


## A shooter at the line knows where it is: no toe of his is on it.
func _behind_line(rim: Vector3) -> void:
	for foot in feet:
		var toe := foot.at.x + sin(foot.yaw) * 0.19 * player.height * 0.0254 / 1.95
		var over := LiveGame.LINE + 0.01 - absf(rim.x - toe)
		if over > 0.0 and over < 0.20:
			foot.at.x -= signf(rim.x) * over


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
		var near := lerpf(0.13, 0.09, now.low)
		if reels > 0.0:
			# Thrown off balance he steps under himself, and quickly.
			home += reel * 0.9
			hurry += 0.6 * reels
			near = 0.10
		if now.free:
			# At the line: shoulder width, the foot of the shooting side a little in front.
			home = _home(i, 0.17, 0.05 if i == now.main_hand else -0.05)
			hurry = 1.0
			near = 0.05
		if not now.free and now.act != LiveMan.Do.SHOOT:
			# Somebody who pushes his body aside moves his feet too, or he would sit there without a chair.
			home += Vector2(body.solid.aside[4].x, body.solid.aside[4].z) * 0.9
		if foot.is_down:
			var other := feet[1 - i]
			var off := foot.at.distance_to(home)
			if (off > near or absf(angle_difference(foot.yaw, turned)) > 0.55) and (other.is_down or (hurry > 1.0 and other.way > 0.55)):
				_takes_off(i, maxf(STEP_TIME / hurry, sqrt(5.8 * off / 80.0)))
			else:
				# The heels come up as the legs get straight.
				var push := smoothstep(0.62, 0.95, now.shot) * 0.6 if now.act == LiveMan.Do.SHOOT and now.has_ball else 0.0
				if now.free and now.act == LiveMan.Do.SHOOT:
					_rests(i, 0.6 * toes, time)
					continue
				_rests(i, maxf(push, 0.55 * bend * bend * (0.4 if now.act == LiveMan.Do.SHOOT else 1.0)), time)
				continue
		var left := foot.left - time
		_flies(i, home + now.speed * maxf(left, 0.0), left, turned, sin(PI * foot.way) * minf(0.03 + foot.from.distance_to(home) * 0.12, 0.10), 0.12 * sin(PI * foot.way), time)


# --- The rest of him ---

## How much of standing tall a defender away from the ball gives up.
const HELP_SITS := 0.55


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
	elif now.low > (0.38 if _move == "defend" else 0.45):
		move = "defend"
	elif now.low > 0.12:
		move = "ready"
	elif alert < 0.2 and _idle > 1.2 and _mood() == 0 and now.sign == 0:
		# Hands on his hips while nothing happens.
		move = "photo_hips"
	var tired := move == "stand" and alert < 0.2 and _idle > 1.0 and _mood() == 1 and not staff and now.sign == 0 and not now.has_ball and fast < 0.15 and now.act == LiveMan.Do.NOTHING and high < 0.01
	rests = move_toward(rests, 1.0 if tired else 0.0, time * (1.3 if tired else 2.4))
	var beside := Vector2(cos(hips), -sin(hips)).dot(Vector2(watch.x, watch.z) - place)
	guards = lerpf(guards, clampf(beside * 1.6, -1.0, 1.0), 1.0 - exp(-time * 5.0))
	deep = move_toward(deep, smoothstep(0.45, 0.85, now.low) if move == "defend" else 0.0, time * 3.0)
	guarding = move_toward(guarding, {"defend": 1.0, "ready": 0.5}.get(move, 0.0), time * 4.0)
	if rests > 0.0:
		for i in 2:
			hand_share[i] = maxf(hand_share[i], rests)
	walk = move_toward(walk, clampf(fast / 1.6, 0.0, 1.0) if move == "stand" and not now.up else 0.0, time * 4.0)
	helps = move_toward(helps, 1.0 if move == "ready" and now.defends else 0.0, time * 3.0)
	tall = move_toward(tall, clampf((1.10 - now.low) / 0.92, 0.0, 1.0) * (1.0 - HELP_SITS * smoothstep(0.0, 1.0, helps)) if move in ["ready", "defend"] else 0.0, time * 3.0)
	if move != _move:
		play(move, 0.22 if move != "run" else 0.16)
		_move = move
		animations.seek(phase * animations.current_animation_length if move == "run" else fmod(id * 0.37, 1.0) * animations.current_animation_length)
	animations.advance(time)
	if move == "run":
		# The arms keep time with the feet.
		animations.seek(phase * animations.current_animation_length, true)


# --- On the bench ---

func sit(where: Vector2, passed: float, unseen := false) -> void:
	# Nobody looks closely at the bench: once he sits, he moves a few times a second.
	_waited += passed
	_turns = (_turns + 1) % (20 if unseen else 5)
	var stays := sits >= 1.0 and seat == where
	_still(stays)
	if stays and _turns != id % (20 if unseen else 5) and (unseen or _cheers_for <= 0.0):
		return
	var time := _waited
	body.passes += time
	if stays:
		skeleton.advance(time)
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
	drive = 0.0
	aloft = false
	drag = Vector2.ZERO
	knee = 0.0
	motion.weight = 0.0
	flies = 0.0
	nods = 0.0
	tipped = 0.0
	walk = 0.0
	lean = Vector2.ZERO
	animations.advance(time)
	sits = move_toward(sits, 1.0 if _slide.length() < 0.25 else 0.0, time * 1.8)
	_clock += time
	_cheers_for = maxf(_cheers_for - time, 0.0)
	_live_face(time, 0.0, 0.0, 0.9 if _cheers_for > 0.0 and _cheers in [LiveGesture.CLAP, LiveGesture.CHEER] else 0.0)
	# Everybody sits in his own way, and not all night.
	var kind: int = _cheers if _cheers_for > 0.0 else [LiveGesture.NONE, LiveGesture.LEAN, LiveGesture.FOLDED, LiveGesture.BACK, LiveGesture.CHIN, LiveGesture.LAP, LiveGesture.LEAN][(id * 3 + int((_clock + id * 1.7) / 14.0)) % 7]
	leans_over = lerpf(leans_over, LiveGesture.leans(kind) + 0.05 * sin(id * 1.3), 1.0 - exp(-time * 3.5))
	for i in 2:
		shown[i] = LiveGesture.hand(kind, i, id % 2, _clock) if kind else []
		if shown[i] and shown[i].size() == 4:
			hand_at[i] = _beside(i, shown[i][0])
	for i in 2:
		hand_ball[i] = 0.0
		hand_share[i] = sits
		var foot := feet[i]
		foot.at = _home(i, 0.17 + 0.035 * (id % 3), (0.38 + 0.05 * (id % 4)) * sits + (0.09 if (id + i) % 2 else 0.0) * float(id % 3))
		foot.yaw = hips + (0.2 if i == 0 else -0.2)
		foot.lift = 0.0
		foot.tip = 0.0
		foot.is_down = true
	_stand()


## His face: he blinks, breathes through his mouth when he is tired, strains when he goes up or fights, and is glad.
func _live_face(time: float, tired: float, strain: float, joy: float) -> void:
	_till_blink -= time
	if _till_blink < -0.17:
		_till_blink = 1.2 + 3.8 * fposmod(sin(_clock * 91.7 + id * 12.9) * 4375.5, 1.0)
	var shut := clampf(1.9 * sin(PI * clampf(-_till_blink / 0.17, 0.0, 1.0)), 0.0, 1.0) if _till_blink < 0.0 else 0.0
	_airs += time * lerpf(1.6, 4.4, tired)
	var puffs := smoothstep(0.22, 0.65, tired) * (0.62 + 0.38 * sin(_airs))
	var quick := 1.0 - exp(-time * 9.0)
	_strained = lerpf(_strained, strain, quick)
	_glad = lerpf(_glad, joy, quick * 0.6)
	looks.move_face(shut, puffs * (1.0 - maxf(_strained, _glad)), _strained * (1.0 - _glad), _glad)


## The bench likes it, or doesn't.
func react(kind: int, seconds: float) -> void:
	if sits >= 1.0:
		_cheers = kind
		_cheers_for = seconds


## Somebody who sits is only worked out when he moves. In between the picture keeps his last pose.
## Whether his bones are only worked out when he is told to.
func rest_bones(on: bool) -> void:
	_still(on)


func _still(on: bool) -> void:
	var how := Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL if on else Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
	if skeleton.modifier_callback_mode_process != how:
		skeleton.modifier_callback_mode_process = how
