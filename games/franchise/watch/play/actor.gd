class_name BallActor
extends Node3D
## One man on the field: takes where he is and what he does from a track, and moves the figure.

var figure := BallFigure.new()
var mover: BodyMover
var man: Man
## Throws with his left hand; bats from the left side now.
var lefty := false
var bats_left := false
var role := ""
var yaw := 0.0
var job := ""
## How long ago, in his time, the bat was let go. -1 while he has it.
var _still := PackedFloat32Array()
var _stands := BodyPose.make({})
var _goal := PackedFloat32Array()
var _old := PackedFloat32Array()
var _shown := PackedFloat32Array()
var _act := -1
var _hopped := false
var _since := 9.0
var _runs := 0.0
var _spin := 0.0
## What is left of a jump in his way: nobody stops or turns back at once.
var _slip := Vector3.ZERO
var _slips := Vector3.ZERO
var _was := Vector3.ZERO
var _went := Vector3.ZERO
var _hops := false
var _sweet := Vector3.INF
## His own clock for all that never stops: breath, weight, eyes. And how much of it shows.
var _alive := 0.0
var _calm := 0.0
## Which of the ways to stand at the plate and to pitch is his.
var style := 0
## His stance at the plate, as its place in BattingStances.ALL, and the one he has with two strikes.
var stance := 0
## How he pitches, as its place in Deliveries.ALL.
var delivery := 0
var _short := 0
var two_strikes := false
## How far he has brought glove and hand together before his chest, to take the ball out. 0 to 1.
var gathers := 0.0
var _gathered := 0.0


static func make(from: Man, club: Team, which: String, as_role: String) -> BallActor:
	var made := BallActor.new()
	made.man = from
	made.role = as_role
	made._alive = float(absi(from.id * 6151) % 4000) * 0.01
	made.style = absi(from.id * 7919 / 13) % BallMoves.STYLES
	made.take_stance(from.stance if BatStance.good(from.stance) else BatStance.of(from))
	made.take_delivery(from.delivery if PitchStyle.good(from.delivery) else PitchStyle.of(from))
	made.figure.leather = from.glove if GloveStyle.good(from.glove) else GloveStyle.of(from)
	made.add_child(made.figure)
	made._still = BodyPose.make({}).duplicate()
	made._goal = made._still.duplicate()
	made._old = made._still.duplicate()
	made._shown = made._still.duplicate()
	made.set_meta("club", club)
	made.set_meta("which", which)
	return made


func take_delivery(word: String) -> void:
	delivery = Deliveries.of(word) if role == "pitcher" else 0


func take_stance(word: String) -> void:
	stance = BattingStances.of(word)
	_short = BattingStances.of(BatStance.with_two_strikes(word))


## How much farther from the runner he holds the glove than he was told to.
var _off_him := Vector3.ZERO


## Once he is in the scene.
func dress() -> void:
	var who := Player.new()
	who.id = man.id
	who.first_name = man.first
	who.last_name = man.last
	who.number = man.number
	who.hand = man.hand
	who.age = man.age
	PlayerRandomizer.fill(who, "ball %d %s" % [man.id, man.last])
	who.height = man.height
	# Only for the picture: most reach a little farther than they are tall, some much farther.
	var luck := RandomNumberGenerator.new()
	luck.seed = man.id * 7919 + 17
	who.wingspan = man.height + roundi(clampf(luck.randfn(2.6, 1.8), -1.0, 7.0))
	who.weight = man.weight
	lefty = man.hand == "L"
	figure.dress(who, get_meta("club"), get_meta("which"), role)
	mover = figure.mover
	mover.ground = BallFlight.high


func wear(new_job: String) -> void:
	if job != new_job and not role in ["umpire", "coach"]:
		job = new_job
		figure.job(new_job)


## Where his bat is at the moment of contact with nothing to reach for, in his own frame.
func sweet() -> Vector3:
	if _sweet.is_finite():
		return _sweet
	var was := job
	var held := mover.keep()
	wear("bat")
	mover.bats_left = bats_left
	mover.bat_off = Vector3.ZERO
	mover.runs = 0.0
	mover.glove = 0.0
	mover.look = 0.0
	_sweet = _swings_once(Vector3.ZERO) * Vector3(0, 0.68, 0)
	wear(was)
	mover.put_back(held)
	return _sweet


## Where his bat is at contact when he goes for a ball that far from his sweet spot. He really swings: a body on its way is not where
## it would stand.
func _swings_once(off: Vector3, first := 0, last := 31) -> Transform3D:
	for k in range(first, last):
		BallMoves.sample("swing", bats_left, (k - 30) / 120.0, mover.pose, 1.0, _own("swing"))
		reaches_for(off, (k - 30) / 120.0)
		if k == 0:
			mover.reset()
		mover.advance(1.0 / 120.0)
	return mover.bat_piece.transform


## Before he swings he goes through it once in his mind, and aims a little differently the next time. meets in his own frame.
func aims(off: Vector3, meets: Vector3) -> Vector3:
	var held := mover.keep()
	var had := mover.pose.duplicate()
	mover.runs = 0.0
	mover.look = 0.0
	var bat := _swings_once(off)
	var on := Geometry3D.get_closest_point_to_segment(meets, bat * Vector3(0, 0.58, 0), bat * Vector3(0, 0.78, 0))
	mover.put_back(held)
	BodyPose.mix(mover.pose, had, 1.0)
	return off + meets - on


## The same, a few pictures of it at a time, so that no frame of the game waits for it.
func _rehearses(act: Dictionary, off: Vector3) -> void:
	var at: int = act.get("step", 0)
	var held := mover.keep()
	var had := mover.pose.duplicate()
	if at > 0:
		mover.put_back(act["mind"])
	mover.runs = 0.0
	mover.look = 0.0
	var aim: Vector3 = act.get("aims", off)
	var bat := _swings_once(aim, at, mini(at + 6, 31))
	act["step"] = at + 6
	if at + 6 < 31:
		act["mind"] = mover.keep()
	else:
		var meets: Vector3 = global_transform.affine_inverse() * (act["meets"] as Vector3)
		act["aims"] = aim + meets - Geometry3D.get_closest_point_to_segment(meets, bat * Vector3(0, 0.58, 0), bat * Vector3(0, 0.78, 0))
		act["step"] = 0
		act["tries"] = act.get("tries", 0) + 1
	mover.put_back(held)
	BodyPose.mix(mover.pose, had, 1.0)


## Where the ball leaves his hand in his own frame, when he pitches or throws.
func lets_go(move: String) -> Vector3:
	var was := job
	var held := mover.keep()
	wear("field")
	mover.runs = 0.0
	mover.glove = 0.0
	mover.look = 0.0
	BallMoves.sample(move, lefty, 0.0, mover.pose, 1.0, _own(move))
	mover.advance(0.0)
	var made := mover.in_hand
	wear(was)
	mover.put_back(held)
	return made


## Shows him at a moment. dt is how far his time went on; snap after a cut.
func show_at(track: ManTrack, time: float, dt: float, ball: Vector3, snap := false) -> void:
	var gone := track.gone <= time or track.hidden
	visible = not gone
	if gone:
		return
	var place := track.place(time)
	var pace := track.pace(time)
	var fast := pace.length()
	var leg := track._leg_at(time)
	var hops := leg.has("hop")
	if snap or dt <= 0.0:
		if snap:
			_slip = Vector3.ZERO
			_slips = Vector3.ZERO
	else:
		var gone_on := place - _was - (pace + _went) * 0.5 * dt
		if gone_on.length() > 0.02 and hops == _hops:
			_slip -= gone_on
		elif hops and not _hops and track.acts.any(func(one: Dictionary) -> bool: return BallMoves.TRAVEL.has(one["move"]) and absf(time - float(one["at"]) - PlayPlan.HOP) < 0.04):
			# His body went the way he faced, his place the way of the ball. He evens it out while he goes on.
			var does: Dictionary = track.acts.filter(func(one: Dictionary) -> bool: return BallMoves.TRAVEL.has(one["move"]) and absf(time - float(one["at"]) - PlayPlan.HOP) < 0.04)[0]
			_slip -= (place - _was - Vector3(sin(yaw), 0, cos(yaw)) * (BallMoves.TRAVEL[does["move"]] as Vector3).z).limit_length(0.5) * Vector3(1, 0, 1)
		var more := pace - _went
		if more.length() > 0.7 + 12.0 * dt:
			_slips -= more
		_slip = _slip.limit_length(1.2)
		_slips += (_slip * -64.0 - _slips * 16.0) * minf(dt, 0.03)
		_slip += _slips * dt
	_was = place
	_went = pace
	_hops = hops
	var slipped := place + _slip
	for i in 3:
		slipped = FieldPlan.inside(slipped, 0.4)
	# In a corner of the wall that may not be enough. The planned spot is always on the field.
	place = slipped if FieldPlan.inside(slipped, 0.2).distance_to(slipped) < 0.1 else place
	pace += _slips
	fast = pace.length()
	place.y = BallFlight.high(place)
	# What he does now.
	var now := -1
	var most := -INF
	for i in track.acts.size():
		var act := track.acts[i]
		var tau: float = time - float(act["at"])
		var from := -0.32
		var to := 0.35
		if act["move"] != "":
			from = BallMoves.starts(act.get("as", act["move"]), _own(act["move"]))
			to = BallMoves.ends(act.get("as", act["move"]))
		if tau >= from and tau <= to and float(act["at"]) > most:
			# The next thing he does begins when the last is past its moment.
			if now >= 0 and time - float(track.acts[now]["at"]) < 0.10 and float(act["at"]) > float(track.acts[now]["at"]):
				continue
			now = i
			most = act["at"]
	var batting := job == "bat"
	var act: Dictionary = track.acts[now] if now >= 0 else {}
	var move: String = act.get("move", "")
	var drawn: String = act.get("as", move) ## What it looks like: there are more ways to do a thing than things to do.
	# A swing stays on the side where it began, also after he has let go of the bat.
	var side := bats_left if batting or move in ["swing", "bunt", "take"] else lefty
	var tau: float = time - float(act.get("at", 0.0))
	# Which way he faces.
	var look := track.looks(time)
	var spot := ball if not look.is_finite() else look
	var keeps: bool = leg.get("keeps", false)
	var wanted := yaw
	var to_spot := Vector2(spot.x - place.x, spot.z - place.z)
	# Who only goes somewhere looks where he goes.
	var strolls := fast > 0.7 and batting and (move == "" or tau > 0.45)
	# For a longer way he turns and goes, and only looks round again when he is nearly there.
	if not leg.is_empty() and fast > 0.25 and (move == "" or tau > 0.40):
		strolls = strolls or leg["far"][-1] > 2.5 and time - float(leg["from"]) < 0.8
	var takes: bool = act.has("glove") and tau > -0.40 and tau < 0.12
	if takes and fast > 0.8 and not move in ["dive", "stretch"]:
		# On the run he turns to the ball only as far as his legs still carry him where he goes.
		var to_ball := atan2((act["glove"] as Vector3).x - place.x, (act["glove"] as Vector3).z - place.z)
		var ahead := atan2(pace.x, pace.z)
		wanted = ahead + clampf(angle_difference(ahead, to_ball), -0.8, 0.8)
	elif strolls or move in ["slide", "dive"] or fast > 2.4 and not (move != "" and move != "cheer" and fast < 4.5) and not keeps or keeps and fast > 0.5:
		if fast > 0.3:
			wanted = atan2(pace.x, pace.z)
	elif to_spot.length() > 0.6:
		wanted = atan2(to_spot.x, to_spot.y)
	if snap:
		yaw = wanted
		_spin = 0.0
	elif dt > 0.0:
		# He starts and ends a turn softly, and never spins like a top.
		var top := (6.6 if move != "" else 4.4) if fast < 5.0 else 5.0
		var spins := clampf(angle_difference(yaw, wanted) * 9.0, -top, top)
		_spin = move_toward(_spin, spins, dt * 46.0)
		yaw = wrapf(yaw + _spin * dt, -PI, PI)
	position = place
	rotation.y = yaw
	# The pose he is in, and what he does from it.
	var still := BallMoves.still(track.still(time), side, _own(track.still(time)))
	if snap:
		BodyPose.mix(_stands, still, 1.0)
		BodyPose.mix(_still, still, 1.0)
	else:
		# Twice, so that it starts softly too.
		BodyPose.mix(_stands, still, 1.0 - exp(-11.0 * dt))
		BodyPose.mix(_still, _stands, 1.0 - exp(-11.0 * dt))
	var travel: Vector3 = BallMoves.TRAVEL.get(move, Vector3.ZERO)
	var hopped := travel != Vector3.ZERO and (hops if absf(tau - PlayPlan.HOP) < 0.04 else tau >= PlayPlan.HOP)
	if move != "":
		BallMoves.sample(drawn, side, tau * _tempo(act, drawn), _goal, float(act.get("hard", 1.0)), _which(act, drawn))
		_varies(act, drawn, tau, side)
		if hopped:
			for i: int in [BodyPose.HIPS, BodyPose.FOOT_L, BodyPose.FOOT_R]:
				_goal[i + 2] -= travel.z
	else:
		BodyPose.mix(_goal, _still, 1.0)
	if now != _act or hopped != _hopped:
		BodyPose.mix(_old, _shown, 1.0)
		if hopped and not _hopped:
			for i: int in [BodyPose.HIPS, BodyPose.FOOT_L, BodyPose.FOOT_R]:
				_old[i + 2] -= travel.z
		_since = 0.0 if not snap else 9.0
		_act = now
		_hopped = hopped
	_since += dt
	# Into something he goes quickly, out of it he takes his time.
	var share := smoothstep(0.0, 0.17 if move != "" else (0.55 if batting else 0.30), _since)
	BodyPose.mix(_shown, _old, 1.0)
	BodyPose.mix(_shown, _goal, share)
	BodyPose.mix(mover.pose, _shown, 1.0)
	if not track.leaps.is_empty():
		_leaps(time - float(track.leaps[0]), track.leaps[1], side)
	# With the ball in his glove and nothing to do he holds it at his chest: it would fall out of a glove that hangs down.
	var holds := 0.55 if mover.gloved_ball and move == "" and fast < 2.0 else 0.0
	_gathered = maxf(gathers, holds if snap else move_toward(_gathered, holds, dt * (7.0 if holds < _gathered else 2.5)))
	var together := smoothstep(0.0, 0.55, _gathered) if not batting else 0.0
	if together > 0.0:
		var chest := BallMoves.still("chest", side, 0)
		for at: int in [BodyPose.HAND_L, BodyPose.HAND_R, BodyPose.PALM_L, BodyPose.PALM_R, BodyPose.ELBOW_L, BodyPose.ELBOW_R]:
			for i in 3:
				mover.pose[at + i] = lerpf(mover.pose[at + i], chest[at + i], together)
	_calm = move_toward(_calm, 1.0 if move == "" and fast < 0.4 else 0.0, dt * 2.5)
	_lives(dt, batting, side)
	if batting and move != "bunt":
		_waggles(dt, side, tau if move in ["swing", "take"] else INF, time)
	# How much of him runs.
	var runs := smoothstep(0.10, 0.55, fast) if not (move in ["slide", "dive", "pitch"] or move == "block" and tau < 0.5) else 0.0
	mover.on_bag = 0.0
	if move == "stretch":
		# He may be there in the last moment, but then he stands on the bag.
		runs *= 1.0 - smoothstep(-0.34, -0.12, tau)
		if tau > -0.42 and tau < 0.34:
			mover.bag_foot = 0 if side else 1
			mover.bag_at = PlayPlan.on_bag(position)
			mover.on_bag = smoothstep(-0.42, -0.12, tau)
	_runs = runs if snap else lerpf(_runs, runs, 1.0 - exp(-13.0 * dt))
	mover.runs = _runs
	mover.arms_run = _runs * (1.0 - share if move != "" else share) * (1.0 - together)
	var turn := Basis(Vector3.UP, -yaw)
	mover.going = turn * pace
	if snap:
		mover.reset()
	# His eyes.
	mover.looks_at = ball if role != "pitcher" or tau > 0.0 or move != "pitch" else Vector3(0, 0.9, 0)
	var eyes := 0.9 if not batting or time < 0.4 else 0.4
	if _glances(time) and move == "":
		eyes = minf(eyes, 0.15)
	if track.still(time) == "stand" and fast > 0.5 or role == "" or move in ["out", "strike", "cheer", "homer", "slide", "dive"]:
		eyes = 0.0
	mover.look = eyes if snap else lerpf(mover.look, eyes, 1.0 - exp(-6.0 * dt))
	mover.glove = 0.0
	mover.squats = role == "catcher" and (move == "block" or move == "" and track.still(time) == "crouch")
	mover.quick = 1.0 if snap else move_toward(mover.quick, 1.0 if move in ["pitch", "throw"] else 0.0, dt * 8.0)
	mover.steady = batting and move == ""
	mover.whips = move != "throw" or tau > -0.17
	mover.bat_off = Vector3.ZERO
	var tags: BallActor = null
	if act.has("glove") and job == "field":
		# For a low ball he starts to go down earlier and takes longer to come up.
		var low := 1.0 if (act["glove"] as Vector3).y - place.y < 0.8 else 0.0
		mover.glove = smoothstep(maxf(-0.30 - low * 0.30, BallMoves.starts(drawn) if move != "" else -0.32), -0.06 - low * 0.05, tau) * (1.0 - smoothstep(0.07, 0.32 + low * 0.14, tau))
		mover.glove_at = act["glove"]
		if act.has("scoops"):
			# The ball lies still: the glove comes along the ground from his side and goes in under it.
			mover.glove_at -= (act["scoops"] as Vector3) * (1.0 - smoothstep(-0.15, -0.01, tau))
		if tau > 0.0:
			# What he has caught goes on with him.
			mover.glove_at += (track.place(time) - track.place(act["at"])) * Vector3(1, 0, 1)
		mover.glove_from = (act["from"] as Vector3).normalized()
		if act.has("touch") and tau > 0.0 and (act["touch"][0] as Vector3).is_finite():
			# The ball goes on the runner: down to him, on him for a moment, and away.
			var over := smoothstep(0.03, 0.26, tau)
			mover.glove = maxf(mover.glove, 1.0 - smoothstep(0.50, 0.80, tau))
			mover.glove_at = mover.glove_at.lerp(act["touch"][0], over)
			# Round his own knee, not through it.
			mover.glove_at += (Vector3(act["touch"][0].x - position.x, 0, act["touch"][0].z - position.z)).limit_length(1.0) * 0.28 * sin(PI * over)
			mover.glove_from = mover.glove_from.lerp(act["touch"][1], over).normalized()
			mover.glove_at = (act["runner"] as BallActor).beside(mover.glove_at) + _off_him
			tags = act["runner"]
	if act.has("meets") and batting and (act["meets"] as Vector3).is_finite():
		var off := global_transform.affine_inverse() * (act["meets"] as Vector3) - (sweet() if move == "swing" else _bunt_spot())
		if move == "swing":
			if act.get("tries", 0) < 3 and tau < -0.22:
				_rehearses(act, off)
			reaches_for(act.get("aims", off), tau)
		else:
			mover.bat_off = off.limit_length(0.42) * exp(-pow(tau / 0.35, 2.0))
	mover.bats_left = bats_left
	figure.bats(bats_left)
	mover.advance(dt)
	if tags != null:
		# His arm doesn't get exactly where it is told: by as much as the ball is still in the runner he holds it farther off.
		var ball_is := held("glove")
		_off_him = (_off_him * exp(-3.0 * dt) + (tags.beside(ball_is) - ball_is) * 0.7).limit_length(0.08)
	else:
		_off_him = Vector3.ZERO
	_scrapes(fast, dt)
	_blinks()


## Nobody does a thing twice in exactly the same way. Which way it is this time belongs to what he does, so a replay shows it again.
func _way(act: Dictionary) -> int:
	if not act.has("way"):
		act["way"] = absi(hash([man.id, act["at"], act["move"]]))
	return act["way"]


## Which of the versions of a move it is.
func _which(act: Dictionary, drawn: String) -> int:
	if drawn == "throw":
		return _way(act) % 2 if act.get("short", false) else 0
	return _way(act) if drawn in ["strike", "out"] else _own(drawn)


## One of his ways from -1 to 1, for each thing that can be different.
func _differs(act: Dictionary, what: int) -> float:
	return float(absi(hash([_way(act), what])) % 2001) * 0.001 - 1.0


## A little quicker or slower. The moment itself stays where it is.
func _tempo(act: Dictionary, drawn: String) -> float:
	return 1.0 if drawn in NEVER_VARIES or drawn == "swing" else 1.0 + 0.07 * _differs(act, 0)


const NEVER_VARIES := ["bunt"]
## Where his feet have to be somewhere.
const STANDS_RIGHT := ["pitch", "windup", "block", "throw", "stretch", "slide", "slide_pop", "slide_head", "dive", "take", "regrip", "swing", "tag_down"]


func _varies(act: Dictionary, drawn: String, tau: float, from_left: bool) -> void:
	if drawn in NEVER_VARIES:
		return
	var much := 0.5 if drawn in ["pitch", "windup", "take", "regrip"] else 1.0
	# Where the ball leaves his hand, or comes into it, he is where he is needed.
	var loose := much * (1.0 - 0.85 * exp(-pow(tau / 0.10, 2.0))) if drawn in ["pitch", "windup", "throw", "toss"] else much
	if drawn == "swing":
		# All of him is at the ball. How he loads and where he ends are his own.
		much *= 1.0 - exp(-pow(tau / 0.22, 2.0))
		loose = much
	_goal[BodyPose.HIPS + 1] -= 0.022 * (1.0 + _differs(act, 1)) * much
	_goal[BodyPose.HIPS] += 0.025 * _differs(act, 2) * much
	_goal[BodyPose.TRUNK] += 0.12 * _differs(act, 3) * loose
	_goal[BodyPose.TRUNK + 1] += 0.08 * _differs(act, 4) * loose
	_goal[BodyPose.TRUNK + 2] += 0.07 * _differs(act, 5) * loose
	_goal[BodyPose.HEAD] -= 0.12 * _differs(act, 3) * loose
	if not drawn in STANDS_RIGHT:
		var wide := 0.035 * _differs(act, 6)
		var ahead := 0.05 * _differs(act, 7)
		_goal[BodyPose.FOOT_L] += wide
		_goal[BodyPose.FOOT_R] -= wide
		_goal[BodyPose.FOOT_L + 2] += ahead
		_goal[BodyPose.FOOT_R + 2] -= ahead
		_goal[BodyPose.FOOT_L + 3] += 0.10 * _differs(act, 8)
		_goal[BodyPose.FOOT_R + 3] += 0.10 * _differs(act, 9)
	for side in 2:
		var glove_hand := (side == 1) == from_left
		if drawn in ["take", "regrip", "swing"] or glove_hand and act.has("glove"):
			continue
		var share := (0.45 if glove_hand else 1.0) * loose
		var hand: int = [BodyPose.HAND_L, BodyPose.HAND_R][side]
		for k in 3:
			_goal[hand + k] += [0.045, 0.06, 0.05][k] * _differs(act, 10 + side * 3 + k) * share


## The ball is not where his swing goes by itself: he sinks or rises to it, goes out over the plate from the hips, drops the barrel or
## keeps it up, and only what is left his arms do.
func reaches_for(off: Vector3, tau: float) -> void:
	off = off.limit_length(0.42)
	var body := exp(-pow(tau / 0.16, 2.0))
	var arms := exp(-pow(tau / 0.085, 2.0))
	var pose := mover.pose
	var down := clampf(off.y * 0.45, -0.07, 0.05)
	var out := clampf(off.z * (0.75 if off.z > 0.0 else 0.35), -0.05, 0.10)
	pose[BodyPose.HIPS + 1] += down * body
	pose[BodyPose.HIPS + 2] += out * body
	# The barrel goes round his hands.
	var chest := BodyPose.chest(pose)
	var bat := chest.basis * BodyPose.read(pose, BodyPose.BAT)
	var tip := clampf(off.y * 0.40, -0.10, 0.08) * arms
	bat = (bat.normalized() + Vector3(0, tip / BARREL, 0)).normalized()
	BodyPose.write(pose, BodyPose.BAT, chest.basis.inverse() * bat)
	mover.bat_off = (off - Vector3(0, clampf(off.y * 0.40, -0.10, 0.08), 0)) * arms - Vector3(0, down, out) * body


## From the hand at the knob to where the barrel is best.
const BARREL := 0.62


## Off both feet, knees up, and down again into his knees. Up in the air his body goes the way anything thrown goes.
func _leaps(t: float, high: float, from_left: bool) -> void:
	var up := sqrt(2.0 * BallFlight.G * high)
	var air := 2.0 * up / BallFlight.G
	var pose := mover.pose
	if t < 0.0 or t > air:
		# Into his knees before, and to soften it after.
		var sinks := smoothstep(-0.22, -0.07, t) * (1.0 - smoothstep(-0.07, 0.0, t)) * 0.05 if t < 0.0 else smoothstep(air, air + 0.08, t) * (1.0 - smoothstep(air + 0.10, air + 0.40, t)) * 0.09
		pose[BodyPose.HIPS + 1] -= sinks
		return
	var rise := up * t - 0.5 * BallFlight.G * t * t
	var tuck := sin(PI * t / air)
	pose[BodyPose.HIPS + 1] += rise
	for foot: int in [BodyPose.FOOT_L, BodyPose.FOOT_R]:
		# The front leg comes up highest, the other trails.
		var front := (foot == BodyPose.FOOT_L) != from_left
		pose[foot + 1] = lerpf(pose[foot + 1], 0.0, tuck) + rise + tuck * (0.20 if front else 0.13)
		pose[foot + 2] -= tuck * (0.05 if front else 0.12)


var _dust: DirtCloud
var _thud := 0.0


## Dirt flies while he slides over it.
func _scrapes(fast: float, dt: float) -> void:
	var lies := mover.pose[BodyPose.LIES]
	var share := lies * smoothstep(0.2, 2.4, fast) if lies > 0.45 else 0.0
	# Where he comes down a whole cloud goes up, and that takes a moment.
	_thud = maxf(move_toward(_thud, 0.0, dt * 2.4), share) if lies > 0.45 else 0.0
	share = maxf(share, _thud * 0.8)
	if _dust == null:
		if share <= 0.0:
			return
		_dust = DirtCloud.new()
		add_child(_dust)
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	_dust.throws(Vector3(position.x, BallFlight.high(position), position.z) - ahead * (-0.40 if mover.pose[BodyPose.PELVIS + 1] > 0.8 else -0.10), yaw, share, clampf(dt / maxf(get_process_delta_time(), 0.001), 0.02, 4.0))


const LEGS := [["shin_L", "foot_L", 0.052], ["shin_R", "foot_R", 0.052], ["thigh_L", "shin_L", 0.075], ["thigh_R", "shin_R", 0.075]]
const ARMS := [["forearm_L", "hand_L", 0.040], ["forearm_R", "hand_R", 0.040], ["upper_arm_L", "forearm_L", 0.055], ["upper_arm_R", "forearm_R", 0.055]]


## Where somebody with the ball touches him: the nearest place on his legs or arms, and the way from the glove to it. INF when he is too
## far away for that.
func touched(by: BallActor) -> Array:
	var from := by.position + Vector3(0, 0.55, 0)
	var least := 1.45
	var made := [Vector3.INF, Vector3.DOWN]
	var frame := figure.skeleton.global_transform
	var parts := LEGS
	if mover.pose[BodyPose.LIES] > 0.5 and mover.pose[BodyPose.PELVIS + 1] > 0.8:
		parts = ARMS # He came in with his hands ahead.
	for row: Array in parts:
		var a: Vector3 = frame * mover._at[mover._bone[row[0]]]
		var b: Vector3 = frame * mover._at[mover._bone[row[1]]]
		var on := Geometry3D.get_closest_point_to_segment(from, a, b)
		var off := from - on
		if off.length() < least:
			least = off.length()
			made = [on + off.normalized() * (float(row[2]) + BallFlight.ROUND), -off.normalized()]
	if least < 1.45:
		# On that limb, and not in another one.
		made[0] = beside(made[0])
	return made


## The nearest place to this one where a ball is in none of his limbs.
func beside(spot: Vector3) -> Vector3:
	var frame := figure.skeleton.global_transform
	for go in 2:
		for row: Array in LEGS + ARMS:
			var off := spot - Geometry3D.get_closest_point_to_segment(spot, frame * mover._at[mover._bone[row[0]]], frame * mover._at[mover._bone[row[1]]])
			var room := float(row[2]) + BallFlight.ROUND - off.length()
			if room > 0.0:
				spot += off.normalized() * room
	return spot


## A ball that comes to his glove is in front of the leather, never in it or behind it.
func before_glove(ball: Vector3, over_the_tips := false) -> Vector3:
	var frame := figure.skeleton.global_transform
	var hand: int = mover._bone["hand_" + mover.glove_side]
	var front := (frame.basis * (mover._turned[hand] * mover._hand_frame[0 if mover.glove_side == "L" else 1]).z).normalized()
	var off := ball - held("glove")
	var ahead := off.dot(front)
	var beside := (off - front * ahead).length()
	if beside > 0.20:
		return ball
	if over_the_tips:
		# Scooped up it has to roll over the curled fingers first.
		return ball + front * maxf(minf(beside * 1.0, 0.118) - ahead, 0.0) * smoothstep(0.20, 0.155, beside)
	return ball + front * maxf(beside * 0.55 - ahead, 0.0)


## Every few seconds his lids go down and up again.
var _lids := 0.0


func _blinks() -> void:
	var turn := _alive / 3.4 + float(man.id % 17) * 0.13
	var late := (fposmod(turn, 1.0) - float(absi(hash(int(turn) * 7 + man.id)) % 60) / 100.0) * 3.4
	var shut := clampf(minf(late / 0.06, (0.20 - late) / 0.11), 0.0, 1.0)
	if shut != _lids:
		_lids = shut
		figure.looks.head.set_instance_shader_parameter("shut", shut)


## Nobody stands like a statue: he breathes, his weight goes from one foot to the other, and a batter keeps his bat moving.
func _lives(dt: float, batting: bool, from_left: bool) -> void:
	_alive += dt
	var pose := mover.pose
	var breath := sin(_alive * 1.75)
	pose[BodyPose.TRUNK + 1] -= breath * 0.014
	pose[BodyPose.HEAD + 1] += breath * 0.009
	pose[BodyPose.HAND_L + 1] += breath * 0.005
	pose[BodyPose.HAND_R + 1] += breath * 0.005
	if _calm <= 0.0:
		return
	var share := smoothstep(0.0, 1.0, _calm)
	# Two slow waves that never meet the same way twice.
	var sways := (sin(_alive * 0.83) + 0.6 * sin(_alive * 0.37 + 1.0)) * share
	pose[BodyPose.HIPS] += sways * 0.020
	pose[BodyPose.HIPS + 1] -= absf(sways) * 0.006
	pose[BodyPose.PELVIS + 2] += sways * 0.022
	pose[BodyPose.TRUNK + 2] -= sways * 0.026
	pose[BodyPose.TRUNK] += sin(_alive * 0.51) * 0.035 * share
	pose[BodyPose.HEAD] -= sin(_alive * 0.51) * 0.035 * share
	if role == "umpire" or role == "coach":
		return
	if not batting:
		pose[BodyPose.HAND_L] += sin(_alive * 1.1) * 0.012 * share
		pose[BodyPose.HAND_R + 2] += sin(_alive * 0.93 + 2.0) * 0.016 * share


## Which way of his own a move or still is drawn.
func _own(what: String) -> int:
	if what in BallMoves.AT_BAT:
		return _short if two_strikes else stance
	if what in ["pitch", "windup"]:
		return delivery
	return style


## How much of his waggle shows, and the moment in _alive when a slow swing of the bat before the pitch began.
var _loose := 0.0
var _habit := -99.0


## He keeps his bat moving till he loads. It is turned about the grip on top of the pose, anew in every picture.
func _waggles(dt: float, from_left: bool, tau: float, time: float) -> void:
	var from: Dictionary = BattingStances.ALL[_own("bat")]
	var wants := _calm
	if tau != INF:
		wants = 1.0 - smoothstep(from["loads"].x, from["loads"].y, tau) if tau < 0.0 else 0.0
	_loose = move_toward(_loose, wants, dt * 3.0)
	if _loose <= 0.0:
		return
	var share := smoothstep(0.0, 1.0, _loose)
	var round := _alive * TAU / float(from["cycle"])
	var most := deg_to_rad(from["waggle"]) * share
	var x := -1.0 if from_left else 1.0
	# Now and then, well before the pitch, he lets the barrel drop towards the pitcher once and brings it back.
	var beat := floorf(_alive / 6.0) * 6.0
	if time < -2.4 and _alive - beat < 0.1 and hash(int(beat) + man.id) % 5 < 2:
		_habit = beat
	var drops := sin(PI * clampf((_alive - _habit) / 1.5, 0.0, 1.0))
	# With his hands up by his ear there is less room for that.
	drops = drops * drops * lerpf(0.65, 0.22, smoothstep(1.48, 1.62, (from["still"]["hl"] as Vector3).y)) * share
	var pose := mover.pose
	# The barrel goes round in front of him, not through his helmet.
	var turn := Basis(Vector3.BACK, -x * (sin(round) * most + drops)) * Basis(Vector3.RIGHT, cos(round) * most * float(from["oval"]) + sqrt(drops) * 0.54)
	BodyPose.write(pose, BodyPose.BAT, turn * BodyPose.read(pose, BodyPose.BAT))
	for i: int in [BodyPose.HAND_L, BodyPose.HAND_R]:
		pose[i + 1] += sin(round) * most * 0.09 * share
		pose[i + 2] += cos(round) * most * 0.07 * share + drops * 0.10


## Between pitches he looks round for a moment: at the bases, at the others.
func _glances(time: float) -> bool:
	if _calm < 0.5 or time > -1.9 and time < 2.5 or role == "umpire":
		return false
	var beat := _alive / 2.7
	var one := absi(hash(int(beat) * 31 + man.id))
	if one % 3 > 0 or fposmod(beat, 1.0) > 0.45:
		return false
	mover.pose[BodyPose.HEAD] = (0.75 if one % 2 == 0 else -0.75) * (0.6 + (one / 7 % 5) * 0.1)
	return true


func _bunt_spot() -> Vector3:
	return Vector3(0.0, 0.95, 0.62)


## Where the ball is when he has it.
func held(how: String) -> Vector3:
	return figure.skeleton.global_transform * (mover.in_glove if how == "glove" else mover.in_hand)


## How the hand or the glove that has the ball is turned: x across it, y along the fingers, z out of the palm.
func holds_by(how: String) -> Basis:
	var left := (mover.glove_side == "L") == (how == "glove")
	return figure.skeleton.global_basis.orthonormalized() * (mover._turned[mover._bone["hand_L" if left else "hand_R"]] * mover._hand_frame[0 if left else 1])
