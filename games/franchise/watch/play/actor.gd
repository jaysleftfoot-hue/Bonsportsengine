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
var _goal := PackedFloat32Array()
var _old := PackedFloat32Array()
var _shown := PackedFloat32Array()
var _act := -1
var _hopped := false
var _since := 9.0
var _runs := 0.0
var _sweet := Vector3.INF


static func make(from: Man, club: Team, which: String, as_role: String) -> BallActor:
	var made := BallActor.new()
	made.man = from
	made.role = as_role
	made.add_child(made.figure)
	made._still = BodyPose.make({}).duplicate()
	made._goal = made._still.duplicate()
	made._old = made._still.duplicate()
	made._shown = made._still.duplicate()
	made.set_meta("club", club)
	made.set_meta("which", which)
	return made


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
	wear("bat")
	mover.bats_left = bats_left
	mover.bat_off = Vector3.ZERO
	mover.runs = 0.0
	mover.glove = 0.0
	BallMoves.sample("swing", bats_left, 0.0, mover.pose)
	mover.look = 0.0
	mover.advance(0.0)
	mover.advance(0.0)
	_sweet = mover.bat_piece.transform * Vector3(0, 0.68, 0)
	wear(was)
	return _sweet


## Shows him at a moment. dt is how far his time went on; snap after a cut.
func show_at(track: ManTrack, time: float, dt: float, ball: Vector3, snap := false) -> void:
	var gone := track.gone <= time or track.hidden
	visible = not gone
	if gone:
		return
	var place := track.place(time)
	var pace := track.pace(time)
	var fast := pace.length()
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
			from = BallMoves.starts(act["move"])
			to = BallMoves.ends(act["move"])
		if tau >= from and tau <= to and float(act["at"]) > most:
			# The next thing he does begins when the last is past its moment.
			if now >= 0 and time - float(track.acts[now]["at"]) < 0.10 and float(act["at"]) > float(track.acts[now]["at"]):
				continue
			now = i
			most = act["at"]
	var batting := job == "bat"
	var side := bats_left if batting else lefty
	var act: Dictionary = track.acts[now] if now >= 0 else {}
	var move: String = act.get("move", "")
	var tau: float = time - float(act.get("at", 0.0))
	# Which way he faces.
	var look := track.looks(time)
	var spot := ball if not look.is_finite() else look
	var leg := track._leg_at(time)
	var keeps: bool = leg.get("keeps", false)
	var wanted := yaw
	var to_spot := Vector2(spot.x - place.x, spot.z - place.z)
	if move == "slide" or fast > 2.4 and not (move != "" and move != "cheer" and fast < 4.5) and not keeps or keeps and fast > 0.5:
		if fast > 0.3:
			wanted = atan2(pace.x, pace.z)
	elif to_spot.length() > 0.6:
		wanted = atan2(to_spot.x, to_spot.y)
	if snap:
		yaw = wanted
	else:
		yaw = rotate_toward(yaw, wanted, dt * (9.0 if fast < 5.0 else 6.5))
	position = place
	rotation.y = yaw
	# The pose he is in, and what he does from it.
	var still := BallMoves.still(track.still(time), side)
	if snap:
		BodyPose.mix(_still, still, 1.0)
	else:
		BodyPose.mix(_still, still, 1.0 - exp(-7.0 * dt))
	var travel: Vector3 = BallMoves.TRAVEL.get(move, Vector3.ZERO)
	var hopped := travel != Vector3.ZERO and tau >= PlayPlan.HOP
	if move != "":
		BallMoves.sample(move, side, tau, _goal)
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
	var share := smoothstep(0.0, 0.17, _since)
	BodyPose.mix(_shown, _old, 1.0)
	BodyPose.mix(_shown, _goal, share)
	BodyPose.mix(mover.pose, _shown, 1.0)
	# How much of him runs.
	var runs := smoothstep(0.25, 1.1, fast) if not move in ["slide", "pitch"] else 0.0
	_runs = runs if snap else lerpf(_runs, runs, 1.0 - exp(-13.0 * dt))
	mover.runs = _runs
	mover.arms_run = _runs * (1.0 - share if move != "" else share)
	var turn := Basis(Vector3.UP, -yaw)
	mover.going = turn * pace
	# His eyes.
	mover.looks_at = ball if role != "pitcher" or tau > 0.0 or move != "pitch" else Vector3(0, 0.9, 0)
	var eyes := 0.9 if not batting or time < 0.4 else 0.4
	if track.still(time) == "stand" and fast > 0.5 or role == "" or move in ["out", "strike", "cheer", "homer", "slide"]:
		eyes = 0.0
	mover.look = eyes if snap else lerpf(mover.look, eyes, 1.0 - exp(-6.0 * dt))
	mover.glove = 0.0
	mover.bat_off = Vector3.ZERO
	if act.has("glove") and job == "field":
		mover.glove = smoothstep(-0.30, -0.05, tau) * (1.0 - smoothstep(0.07, 0.32, tau))
		mover.glove_at = act["glove"]
		mover.glove_from = (act["from"] as Vector3).normalized()
	if act.has("meets") and batting and (act["meets"] as Vector3).is_finite():
		var off := global_transform.affine_inverse() * (act["meets"] as Vector3) - (sweet() if move == "swing" else _bunt_spot())
		mover.bat_off = off.limit_length(0.42) * exp(-pow(tau / (0.085 if move == "swing" else 0.35), 2.0))
	mover.bats_left = bats_left
	figure.bats(bats_left)
	mover.advance(dt)


func _bunt_spot() -> Vector3:
	return Vector3(0.0, 0.95, 0.62)


## Where the ball is when he has it.
func held(how: String) -> Vector3:
	return figure.skeleton.global_transform * (mover.in_glove if how == "glove" else mover.in_hand)
